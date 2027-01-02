# agent-skills

Personal plugin `grmlin` for **Claude Code, Codex and Antigravity (`agy`)**: a GitHub-issue-driven workflow with a review in a fresh context, setup/migration tooling, and engineering skills. One repository serves all three; works across solo projects and team repos.

Every part is a skill. Claude Code and Codex prefix plugin skills (`grmlin:ticket`), Antigravity does not (`ticket`). Each one is started by you, or picked by the model on its own when your request fits its description, except `setup`, which only you start:

| Skill | Start it with | Use |
| --- | --- | --- |
| `ticket` | Claude Code `/grmlin:ticket <nr>...` · Codex `$grmlin:ticket <nr>...` · agy `/ticket <nr>...`, flags `[--go] [--spike \| --decision \| --design] [--delegate] [--cloud] [--in-place]`, any further text a note for this run | The workflow: works in an isolated worktree by default (`~/.worktrees/<repo>/…` from `origin/<default-branch>`, or reuses an active Orca/Herdr worktree), checks evidence, clears open questions, plans, implements and commits task by task in the same session, tries the result end to end in the running product (`verify-change`), has the whole ticket reviewed once at the end in a fresh context, opens a PR (or posts spike findings). Design tickets (`--design`) run in stages instead, by the skill `design`. With `--delegate`, every task goes to an implementer subagent instead. Several numbers (`12 13 14`) make one ticket of several issues: one worktree, plan, review and PR that closes all of them. |
| `issue` | `/grmlin:issue [idea]` · `$grmlin:issue` · `/issue` | Inspects code/data briefly, drafts a structured GitHub issue (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`), and creates it via `gh`. |
| `setup` | `/grmlin:setup [--audit-only] [--in-place]` · `$grmlin:setup` · `/setup` | Audits a repo against the current plugin version (`AGENTS.md`, `CLAUDE.md`, the profile, issue template, hygiene, squash-merged worktrees) and opens a setup/migration PR. |
| `review-pr` | `/grmlin:review-pr <pr>` · `$grmlin:review-pr <pr>` · `/review-pr <pr>` | Optional read-only PR review in a fresh context (reads exact PR files via the fetched commit SHA and reports CI checks). For colleagues' PRs or manual PRs — not needed for PRs built by `ticket`. |
| `rex-ticket` | `/grmlin:rex-ticket <nr>... [--spike] [--agent claude\|codex\|agy] [prompt]` · `$grmlin:rex-ticket …` · `/rex-ticket …` | In a Rex terminal: opens the window the Rex action *Ticket: Start…* opens, with the agent running `ticket` in the ticket's worktree, but from the session you are in, where the prompt is easy to write and paste. Needs only the installed plugin, neither `ticket` on `PATH` nor the Rex actions in your config. See [The `ticket` script](#the-ticket-script). |
| `change-reviewer` | loaded by the review | The review rules: a diff against acceptance criteria, without knowing the reasoning behind the plan. |
| `implement` | loaded by `ticket` | The rules for carrying out a planned task: smallest change, verification chain before the commit, deviations and leftovers named. |
| `delegate` | loaded by `ticket` when a task is delegated | How a planned task is handed to an implementer subagent: model and effort, an assignment that stands on its own, what happens with its report. |
| `review-findings` | loaded by `ticket` when the review does not say `ship` | What follows a `fix-first` (on risk paths a second fresh context confirms each `MUST_FIX`; then fix, verify and review again) or a `reject` (a new plan). |
| `verify-change` | run by `ticket`, or whenever a finished change should be tried | Exercises a finished change end to end in the running product (the changed flow, its edge cases, how it looks), the way the profile's `## Verify` or a repo's own `verify` skill says, with throwaway data only. Reports what was done, what was seen with evidence under `/tmp/grmlin-verify/`, findings, and what it could not verify. It finds problems; it does not fix them. |
| `ticket-notes` | loaded by `ticket`, or by any session working on a ticket, when the profile has a `## Ticket notes` section that is not `off`, or `AGENTS.md` carries the [Agent Reporting](https://github.com/we-are-the-borg/agent-reporting) rule, whose form then wins | Puts what you need to see after an unattended run (at night, in the cloud) on the issue and the PR instead of only in the chat: the plan as one `## Plan` comment kept current, each question as a `## Question` with a recommendation, answers as `## Answer` (an approving one releases the plan; never a stand-in for your yes in the chat before deleting, installing, paying, publishing or a risk-path merge), also for decisions you make in the chat unasked, and `## New` and `## Try` at the top of the PR; the plan and the PR end with the link to the session. |
| `cloud-handoff` | loaded by `ticket --cloud` (Claude Code only), when the profile's `## Cloud` allows it | Hands the tasks of an approved plan to a Claude Code cloud session that runs while your machine sleeps: a task text that stands on its own, `claude --cloud`, commits marked `Grmlin-Ticket: <nr>`. Resuming the ticket takes its pushed `claude/…` branch over into the ticket branch; verify, the review and the PR run locally as always. |
| `design` | loaded for design tickets | The staged flow of a design ticket: a rough sketch of the core model, the user's pick, details for the chosen model, then the handoff. |
| `spike` | loaded for spike tickets | How a spike runs: a measurement on a throwaway branch, its findings as a comment on the issue, no PR. |
| `tdd` | when it fits | Test-first discipline: red → green → tidy new code in vertical slices at named seams. |
| `diagnose` | when it fits | Bug, flake, visual and performance diagnosis: red feedback loop first, then hypotheses, then a test-first fix. |

Other parts:

| Part | Use |
| --- | --- |
| `agents/change-reviewer.md`, `agents/implementer.md` | Claude Code subagents that load the skill of the same name. Codex runs the review in a `spawn_agent` without the conversation (`fork_turns: "none"`), Antigravity in its built-in `self` subagent; there these files stay hidden. |
| `scripts/ticket` | `ticket <nr> [agent]` in any terminal: one worktree per issue, without an agent session; starts Claude, Codex, agy or any other agent in it. The `ticket` skill calls the same script. See [The `ticket` script](#the-ticket-script). |
| `rex/tickets.lua` | Optional Rex actions `Ticket: …`: start tickets and manage their worktrees from the Rex command palette. |

## Per-repo setup (`AGENTS.md` + `.agents/workflow.md`)

- **`AGENTS.md`** is the single source of truth for project context, architecture rules, conventions and verification commands (works with Claude Code, Codex, Antigravity and other tools).
- **`CLAUDE.md`** contains a single line: `@AGENTS.md` (zero drift, Windows-safe).
- **`.agents/workflow.md`** holds only the process profile for the `ticket` skill (`<!-- profile_version: 3 -->`); older setups have it at `.claude/workflow.md`, which still works and which `setup` moves: models per area, `Read first` map, worktree bootstrap/overrides, test/fixture deltas, PR/commit overrides, how to start and drive the product for `verify-change` (`## Verify`), the risk paths (in `## Review`), whether tickets may run in the cloud (`## Cloud`), and whether ticket notes are on (`## Ticket notes`, optional; then `AGENTS.md` carries one line about them for sessions without the plugin, unless it (fallback `CLAUDE.md`) has the Agent Reporting rule, from `<!-- agent-reporting <version> -->` to `<!-- /agent-reporting -->`, which turns the notes on by itself, also where the profile says `off`). It does **not** repeat rules from `AGENTS.md`. Format: [`docs/workflow-profile.md`](docs/workflow-profile.md).
- **GitHub is the single source of truth for issues and status** (milestones, parent issues with tasklists, PR bodies that start with `## New` and with `## Try`, the manual checks verify could not do, then results and verify's report; with ticket notes on, by the profile's `## Ticket notes` or by the Agent Reporting rule in `AGENTS.md`, the plan, questions and answers as issue comments). No bookkeeping PRs to mirror issues in `tasks/todo.md`.

A repo must not keep its own `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md` or stale `.codex/agents/` copies — they drift. Run the `setup` skill to onboard a new repo or migrate an existing one to v3.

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

`ticket`, the Rex actions and the skills then read the issue there and keep code, branch, worktree and pull request in the repository you start from; `GRMLIN_ISSUES` overrides it for one call. The pull request refers to the issue as `<org>/<issues-repo>#<nr>`. A ticket that needs changes in several repositories is run once in each: the plan says which part belongs where, and every pull request uses `Refs` instead of `Closes`, so the issue stays open; you close it once every part is merged.

If the issue is on a GitHub project, the `ticket` skill moves it to the status that means "in progress" when it starts and to "in review" once the pull request is open, if the project has such options. It reads the project's options each time, since they change, and asks when it cannot tell which one is meant. It needs the `project` scope: `gh auth refresh -s project`.

## Why it is split this way

- **Planning and implementing are one session** — whoever read the code and wrote the plan carries it out and can correct it on the way. A subagent would start cold, read the same files again and hand back a summary. Delegation stays possible where it pays: `--delegate`, bulk work, very long tickets; and with `--cloud` a Claude Code cloud session implements an approved plan while your machine sleeps (`cloud-handoff`).
- **Implementing and reviewing are separate** — the reviewer runs in a fresh context, does not know the reasoning behind the plan and so does not fall for it. No ticket skips this review.
- **Verifying comes before reviewing** — on `standard` tickets, after the last task the session tries the change in the running product (`verify-change`) and fixes what that shows, so the review reads a change that has run, and only what verify cannot do is left to you as a manual check. The reviewer never sees verify's report.
- **Reviewing and shipping are separate** — task commits are local checkpoints; nothing is pushed or opened as a PR before the reviewer says `ship` (with `--cloud`, only the cloud's own `claude/…` branch, which the ticket branch then takes over).
- **Risk paths get one extra safeguard, not more reviews** — for paths the profile lists (writes to a forge, deleting, input into other programs), a second fresh context confirms each `MUST_FIX` before it is fixed, and the PR is merged only on your OK for it at its head commit.

## Install and update

**Claude Code**

```sh
claude plugin marketplace add grmlin/agent-skills
claude plugin install grmlin@grmlin --scope user
# update
claude plugin marketplace update grmlin
claude plugin update grmlin@grmlin
```

**Codex**

```sh
codex plugin marketplace add grmlin/agent-skills
codex plugin add grmlin@grmlin
# update: refresh the marketplace, then add the plugin again to install the new version
codex plugin marketplace upgrade grmlin
codex plugin add grmlin@grmlin
```

**Antigravity** installs from a folder, so from a clone of this repository:

```sh
git clone https://github.com/grmlin/agent-skills.git
agy plugin install ./agent-skills
# update: install again, which replaces the old copy
git -C agent-skills pull && agy plugin install ./agent-skills
```

`agy plugin list --json` shows the installed skills. Antigravity keeps a ticket's worktree out of the workspace when you start in the main checkout: start the ticket inside its worktree with `ticket <nr> agy`, or run `/add-dir <worktree>` when the skill asks.

Restart running sessions after an update, then run the `setup` skill in repos that show a profile notice.

## The `ticket` script

`scripts/ticket` does the worktree part of the workflow in plain `git`, `gh` and `sh`, so it works in every terminal and with every coding agent. Branch names and paths are the ones the `ticket` skill uses: either can start a ticket and the other resume it.

```sh
ticket 42            # worktree for issue #42, then claude with "/grmlin:ticket 42" (from the second time on: claude --continue)
ticket 42 codex      # same, with codex '$grmlin:ticket 42' (then: codex resume --last)
ticket 42 agy        # same, with agy -i '/ticket 42' (then: agy -c)
ticket 42 sh         # any other agent, or one with arguments, is run as given inside the worktree
ticket 42 --print    # only create or reuse the worktree and print its path
ticket ls            # this repo's ticket worktrees: clean or dirty, pull request state
ticket rm 42         # remove worktree and local branch — once the pull request is merged and nothing is uncommitted; otherwise it asks first
ticket 42 43 44      # one ticket of several issues: worktree and branch of #42, "/grmlin:ticket 42 43 44", one PR closing all three
ticket 42 --spike    # a spike: branch spike/42-<slug>; resume and remove it with --spike too
ticket 42 --prompt '--go mind the migration'   # extra text for the skill ("/grmlin:ticket 42 --go mind the migration"); on resume only a message, flags included
```

A new branch is cut from `origin/<default-branch>`; a branch the ticket already has, local or only on `origin`, is continued. The main checkout is never touched. A number has one local branch at a time: while its spike branch exists, `ticket 42` refuses and says how to go on, and so does a number with several branches. A ticket of several issues belongs to its first number: `ticket 42` resumes it and `ticket rm 42` removes it, and the branch keeps the other numbers (in `git config branch.<branch>.grmlinIssues`), so every agent that starts there later gets all of them. `ticket 43` then points to `ticket 42` instead of making a second branch. Each issue must be open and not part of another ticket, a running ticket takes no further issues, and a spike has one number. The other numbers stay on this machine: to continue such a ticket elsewhere from `origin`, name all of them again. A profile (`.agents/workflow.md` or `.claude/workflow.md`) that the repo keeps out of git is copied into the worktree. Each of claude, codex and agy remembers on its own whether it already has a session in the worktree, so each one starts the ticket the first time and resumes after that. `GRMLIN_AGENT` sets the default agent, `GRMLIN_WORKTREES` the worktree root, `GRMLIN_BASE` the base branch.

Install it from a clone of this repo (the plugin itself needs no install step, it calls its own copy):

```sh
ln -s "$PWD/scripts/ticket" ~/.local/bin/ticket
```

**Rex** — three actions for the command palette. They work in the repository of the focused terminal, ask and answer in the palette, and open no window except the one an agent runs in:

- *Ticket: Start…* asks for the issue number (or several, `42 43 44`, for one ticket of several issues), the agent and an optional prompt: text that follows the number when the ticket skill starts (skill flags like `--go` included), or the next message when the agent resumes (there a flag like `--go` is plain text). A refusal (closed issue, wrong number) is shown in the palette.
- *Ticket: Start Spike…* does the same on a `spike/<nr>-…` branch.
- *Ticket: Worktree…* — inside a ticket's worktree it offers what can be done with this one: start another agent here (with an optional prompt, as above), or remove it (asking first unless the pull request is merged and nothing is uncommitted; the ticket's agent windows close with it). Elsewhere it lists the repository's ticket worktrees to pick from. No number to type, so none to get wrong.

They need `ticket` on the `PATH` of your login shell: the actions ask the shell for it, because the Rex app itself starts with the bare system one.

```sh
ln -s "$PWD/rex/tickets.lua" ~/.config/rex/tickets.lua
echo 'pcall(require, "tickets")' >> ~/.config/rex/init.lua   # pcall: a missing file must not break the rest of the config
rex config reload
```

They also run from a terminal: `rex do ticket_start nr="42 43" agent=codex prompt="--go"`, `rex do ticket_worktree nr=42 do=remove`. Say everything there, since whatever is missing is asked in the Rex app, and so is a refusal: that one waits until you close it. The skill `rex-ticket` does this for you, without any dialog: from a session in Rex, `/grmlin:rex-ticket 42 43 --go mind the migration` opens the same window. It runs the plugin's own copies of `rex/tickets.lua` and `scripts/ticket` (`rex do <file> --action …`, with `ticket=<path>`), so it shows a refusal in the session instead and needs neither of the installs above.

Tests: `sh tests/ticket.test.sh` and `sh tests/plugin.test.sh`.

## Release a change

Bump `version` in `.claude-plugin/plugin.json` and `.antigravity-plugin/plugin.json` (`tests/plugin.test.sh` checks they match), push, then update in each harness as above.

## Credits

`tdd` and `diagnose` are condensed and adapted from [`mattpocock/skills`](https://github.com/mattpocock/skills) (`tdd`, `diagnosing-bugs`), MIT License, Copyright (c) 2026 Matt Pocock. See `LICENSE`.
