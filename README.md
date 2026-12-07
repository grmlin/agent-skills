# agent-skills

Personal Claude Code plugin `grmlin`: a GitHub-issue-driven workflow with an independent review subagent, setup/migration tooling, and engineering skills. Works across solo projects and team repos.

| Part | Name in Claude Code | Use |
| --- | --- | --- |
| `commands/ticket.md` | `/grmlin:ticket <nr> [--go] [--spike \| --decision \| --design] [--delegate] [--in-place]` | The workflow: works in an isolated worktree by default (`~/.worktrees/<repo>/…` from `origin/<default-branch>`, or reuses an active Orca/Herdr worktree), checks evidence, clears open questions, plans, implements and commits task by task in the same session, has the whole ticket reviewed once at the end by a subagent, opens a PR (or posts spike findings). Design tickets (`--design`) run in stages instead, by the skill `grmlin:design`. With `--delegate`, every task goes to an `implementer` subagent instead. |
| `commands/issue.md` | `/grmlin:issue [idea]` | Inspects code/data briefly, drafts a structured GitHub issue (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`), and creates it via `gh`. |
| `commands/setup.md` | `/grmlin:setup [--audit-only] [--in-place]` | Audits a repo against the current plugin version (`AGENTS.md`, `CLAUDE.md`, `.claude/workflow.md`, issue template, hygiene, squash-merged worktrees) and opens a setup/migration PR. |
| `commands/review-pr.md` | `/grmlin:review-pr <pr>` | Optional read-only PR review via `change-reviewer` (reads exact PR files via the fetched commit SHA and reports CI checks). For colleagues' PRs or manual PRs — not needed for PRs already built by `/grmlin:ticket`. |
| `agents/implementer.md` | `grmlin:implementer` | Optional: implements one delegated task inside the assigned worktree, by the rules of `grmlin:implement`. Never commits. Used with `--delegate`, for bulk work or very long tickets. |
| `agents/change-reviewer.md` | `grmlin:change-reviewer` | Reviews a diff against acceptance criteria with fresh eyes, without knowing the reasoning behind the plan. |
| `scripts/ticket` | `ticket <nr> [agent]` in any terminal | One worktree per issue, without a Claude session: creates or reuses `~/.worktrees/<repo>/ticket-<nr>-<slug>` and starts Claude, Codex or any other agent in it. `/grmlin:ticket` calls the same script. See [The `ticket` script](#the-ticket-script). |
| `rex/tickets.lua` | Rex actions `Ticket: …` | Optional: start tickets and manage their worktrees from the Rex command palette. |
| `skills/implement` | `grmlin:implement` | The rules for carrying out a planned task: smallest change, verification chain before the commit, deviations and leftovers named. Loaded by `/grmlin:ticket` and by `implementer`. |
| `skills/design` | `grmlin:design` | The staged flow of a design ticket: a rough sketch of the core model, the user's pick, details for the chosen model, then the handoff. Loaded only for design tickets. |
| `skills/tdd` | `grmlin:tdd` | Test-first discipline: red → green → tidy new code in vertical slices at named seams. |
| `skills/diagnose` | `grmlin:diagnose` | Bug, flake, visual and performance diagnosis: red feedback loop first, then hypotheses, then a test-first fix. |

## Per-repo setup (`AGENTS.md` + `.claude/workflow.md`)

- **`AGENTS.md`** is the single source of truth for project context, architecture rules, conventions and verification commands (works with Claude Code, Codex, Antigravity and other tools).
- **`CLAUDE.md`** contains a single line: `@AGENTS.md` (zero drift, Windows-safe).
- **`.claude/workflow.md`** holds only the process profile for `/grmlin:ticket` (`<!-- profile_version: 2 -->`): models per area, `Read first` map, worktree bootstrap/overrides, test/fixture deltas, PR/commit overrides and optional visual check command. It does **not** repeat rules from `AGENTS.md`. Format: [`docs/workflow-profile.md`](docs/workflow-profile.md).
- **GitHub is the single source of truth for issues and status** (milestones, parent issues with tasklists, PR bodies for results and manual/device checks). No bookkeeping PRs to mirror issues in `tasks/todo.md`.

A repo must not keep its own `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md` or stale `.codex/agents/` copies — they drift. Run `/grmlin:setup` to onboard a new repo or migrate an existing one to v2.

## Issues in a central repository

When a team keeps its issues in one repository and the code in others, tell the workflow where the issues are. Per repository:

```sh
git config grmlin.issues <org>/<issues-repo>
```

Or once for every repository under a workspace folder, in `~/.gitconfig`:

```ini
[includeIf "gitdir:~/work/"]
    path = ~/.gitconfig-work
```

with `~/.gitconfig-work`:

```ini
[grmlin]
    issues = <org>/<issues-repo>
```

`ticket`, the Rex actions and the `/grmlin:*` commands then read the issue there and keep code, branch, worktree and pull request in the repository you start from; `GRMLIN_ISSUES` overrides it for one call. The pull request refers to the issue as `<org>/<issues-repo>#<nr>`. A ticket that needs changes in several repositories is run once in each: the plan says which part belongs where, and every pull request uses `Refs` instead of `Closes`, so the issue stays open; you close it once every part is merged.

If the issue is on a GitHub project, `/grmlin:ticket` moves it to the status that means "in progress" when it starts and to "in review" once the pull request is open, if the project has such options. It reads the project's options each time, since they change, and asks when it cannot tell which one is meant. It needs the `project` scope: `gh auth refresh -s project`.

## Why it is split this way

- **Planning and implementing are one session** — whoever read the code and wrote the plan carries it out and can correct it on the way. A subagent would start cold, read the same files again and hand back a summary. Delegation stays possible where it pays: `--delegate`, bulk work, very long tickets.
- **Implementing and reviewing are separate** — the reviewer does not know the reasoning behind the plan and so does not fall for it. No ticket skips this review.
- **Reviewing and shipping are separate** — task commits are local checkpoints; nothing is pushed or opened as a PR before the reviewer says `ship`.

## Install

```sh
claude plugin marketplace add grmlin/agent-skills
claude plugin install grmlin@grmlin --scope user
```

## The `ticket` script

`scripts/ticket` does the worktree part of the workflow in plain `git`, `gh` and `sh`, so it works in every terminal and with every coding agent. Branch names and paths are the ones `/grmlin:ticket` uses: either can start a ticket and the other resume it.

```sh
ticket 42            # worktree for issue #42, then claude with "/grmlin:ticket 42" (from the second time on: claude --continue)
ticket 42 codex      # same worktree, another agent — anything after the number is run inside the worktree
ticket 42 --print    # only create or reuse the worktree and print its path
ticket ls            # this repo's ticket worktrees: clean or dirty, pull request state
ticket rm 42         # remove worktree and local branch — once the pull request is merged and nothing is uncommitted; otherwise it asks first
ticket 42 --spike    # a spike: branch spike/42-<slug>; resume and remove it with --spike too
```

A new branch is cut from `origin/<default-branch>`; a branch the ticket already has, local or only on `origin`, is continued. The main checkout is never touched. A number has one local branch at a time: while its spike branch exists, `ticket 42` refuses and says how to go on, and so does a number with several branches. A `.claude/workflow.md` that the repo keeps out of git is copied into the worktree. `GRMLIN_AGENT` sets the default agent, `GRMLIN_WORKTREES` the worktree root, `GRMLIN_BASE` the base branch.

Install it from a clone of this repo (the plugin itself needs no install step, it calls its own copy):

```sh
ln -s "$PWD/scripts/ticket" ~/.local/bin/ticket
```

**Rex** — three actions for the command palette. They work in the repository of the focused terminal, ask and answer in the palette, and open no window except the one an agent runs in:

- *Ticket: Start…* asks for the issue number and the agent. A refusal (closed issue, wrong number) is shown in the palette.
- *Ticket: Start Spike…* does the same on a `spike/<nr>-…` branch.
- *Ticket: Worktree…* — inside a ticket's worktree it offers what can be done with this one: start another agent here, or remove it (asking first unless the pull request is merged and nothing is uncommitted; the ticket's agent windows close with it). Elsewhere it lists the repository's ticket worktrees to pick from. No number to type, so none to get wrong.

They need `ticket` on the `PATH` of your login shell: the actions ask the shell for it, because the Rex app itself starts with the bare system one.

```sh
ln -s "$PWD/rex/tickets.lua" ~/.config/rex/tickets.lua
echo 'pcall(require, "tickets")' >> ~/.config/rex/init.lua   # pcall: a missing file must not break the rest of the config
rex config reload
```

They also run from a script, where Rex shows no prompts, so say everything: `rex do ticket_start nr=42 agent=codex`, `rex do ticket_worktree nr=42 do=remove`.

Tests: `sh tests/ticket.test.sh`.

## Update after a change

Bump `version` in `.claude-plugin/plugin.json`, push, then:

```sh
claude plugin marketplace update grmlin
claude plugin update grmlin@grmlin
```

Restart running sessions to pick it up, then run `/grmlin:setup` in repos that show a profile version notice.

## Credits

`tdd` and `diagnose` are condensed and adapted from [`mattpocock/skills`](https://github.com/mattpocock/skills) (`tdd`, `diagnosing-bugs`), MIT License, Copyright (c) 2026 Matt Pocock. See `LICENSE`.
