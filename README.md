# agent-skills

Personal Claude Code plugin `grmlin`: a GitHub-issue-driven workflow with subagents, setup/migration tooling, and engineering skills. Works across solo projects and team repos.

| Part | Name in Claude Code | Use |
| --- | --- | --- |
| `commands/ticket.md` | `/grmlin:ticket <nr> [--go] [--small \| --spike \| --decision \| --design] [--in-place]` | Orchestrator: works in an isolated worktree by default (`~/.worktrees/<repo>/…` from `origin/<default-branch>`, or reuses an active Orca/Herdr worktree), checks evidence, clears open questions, plans, delegates and commits task-by-task, has the whole ticket reviewed once at the end (single tasks only where the risk warrants it), opens a PR (or posts spike findings). Design tickets (`--design`) run in stages instead: a rough sketch of the core model, the user's pick, details for the chosen model, then the handoff. Writes no code itself. |
| `commands/issue.md` | `/grmlin:issue [idea]` | Inspects code/data briefly, drafts a structured GitHub issue (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`), and creates it via `gh`. |
| `commands/setup.md` | `/grmlin:setup [--audit-only] [--in-place]` | Audits a repo against the current plugin version (`AGENTS.md`, `CLAUDE.md`, `.claude/workflow.md`, issue template, hygiene, squash-merged worktrees) and opens a setup/migration PR. |
| `commands/review-pr.md` | `/grmlin:review-pr <pr>` | Optional read-only PR review via `change-reviewer` (reads exact PR files via the fetched commit SHA and reports CI checks). For colleagues' PRs or manual PRs — not needed for PRs already built by `/grmlin:ticket`. |
| `agents/implementer.md` | `grmlin:implementer` | Implements exactly one assigned task inside the assigned worktree. Never commits. |
| `agents/change-reviewer.md` | `grmlin:change-reviewer` | Reviews a diff against acceptance criteria with fresh eyes, without knowing the reasoning behind the plan. |
| `skills/tdd` | `grmlin:tdd` | Test-first discipline: red → green → tidy new code in vertical slices at named seams. |
| `skills/diagnose` | `grmlin:diagnose` | Bug, flake, visual and performance diagnosis: red feedback loop first, then hypotheses, then a test-first fix. |

## Per-repo setup (`AGENTS.md` + `.claude/workflow.md`)

- **`AGENTS.md`** is the single source of truth for project context, architecture rules, conventions and verification commands (works with Claude Code, Codex, Antigravity and other tools).
- **`CLAUDE.md`** contains a single line: `@AGENTS.md` (zero drift, Windows-safe).
- **`.claude/workflow.md`** holds only the process profile for `/grmlin:ticket` (`<!-- profile_version: 2 -->`): models per area, `Read first` map, worktree bootstrap/overrides, test/fixture deltas, PR/commit overrides and optional visual check command. It does **not** repeat rules from `AGENTS.md`. Format: [`docs/workflow-profile.md`](docs/workflow-profile.md).
- **GitHub is the single source of truth for issues and status** (milestones, parent issues with tasklists, PR bodies for results and manual/device checks). No bookkeeping PRs to mirror issues in `tasks/todo.md`.

A repo must not keep its own `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md` or stale `.codex/agents/` copies — they drift. Run `/grmlin:setup` to onboard a new repo or migrate an existing one to v2.

## Why three parts

- **Planning and implementing are separate** — the orchestrator reads reports and keeps the overview instead of drowning in code edits.
- **Implementing and reviewing are separate** — the reviewer does not know the reasoning behind the plan and so does not fall for it.
- **Reviewing and shipping are separate** — task commits are local checkpoints; nothing is pushed or opened as a PR before the reviewer says `ship`. One review of the whole ticket is the default; a task is reviewed on its own only where the risk warrants it (core paths, tasks others build on, reported deviations).

## Install

```sh
claude plugin marketplace add grmlin/agent-skills
claude plugin install grmlin@grmlin --scope user
```

## Update after a change

Bump `version` in `.claude-plugin/plugin.json`, push, then:

```sh
claude plugin marketplace update grmlin
claude plugin update grmlin@grmlin
```

Restart running sessions to pick it up, then run `/grmlin:setup` in repos that show a profile version notice.

## Credits

`tdd` and `diagnose` are condensed and adapted from [`mattpocock/skills`](https://github.com/mattpocock/skills) (`tdd`, `diagnosing-bugs`), MIT License, Copyright (c) 2026 Matt Pocock. See `LICENSE`.
