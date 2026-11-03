# agent-skills

Personal Claude Code plugin `grmlin`: a `/ticket` workflow for working GitHub issues with subagents, plus the skills it relies on.

| Part | Name in Claude Code | Use |
| --- | --- | --- |
| `commands/ticket.md` | `/grmlin:ticket <nr> [--go]` | Orchestrator: reads the issue, plans by reading the repo, delegates, has it reviewed, commits, opens a PR. Writes no code itself. |
| `agents/implementer.md` | `grmlin:implementer` | Implements exactly one task. Never commits. |
| `agents/change-reviewer.md` | `grmlin:change-reviewer` | Reviews the uncommitted diff against the criteria, without knowing the reasoning behind the plan. |
| `skills/tdd` | `grmlin:tdd` | Test-first discipline: red → green in vertical slices at named seams. |
| `skills/diagnose` | `grmlin:diagnose` | Bug, flake and performance diagnosis: red feedback loop first, then hypotheses, then a test-first fix. |

## Per-repo profile

The plugin holds the process; each repo holds what is specific to it in **`.claude/workflow.md`**: paths, language, what to read, models per area, commit and PR policy, and the sections the implementer and reviewer read. The profile wins over the plugin. Format: [`docs/workflow-profile.md`](docs/workflow-profile.md).

A repo must not keep its own `.claude/commands/ticket.md` or `.claude/agents/implementer.md` / `change-reviewer.md` — they would be a second, drifting copy.

## Why three parts

- **Planning and implementing are separate** — the expensive model reads reports instead of code and keeps the overview.
- **Implementing and reviewing are separate** — the reviewer does not know the reasoning behind the plan and so does not fall for it.
- **Reviewing and committing are separate** — nothing lands before the reviewer says `ship`.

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

Restart running sessions to pick it up.

## Credits

`tdd` and `diagnose` are condensed and adapted from [`mattpocock/skills`](https://github.com/mattpocock/skills) (`tdd`, `diagnosing-bugs`), MIT License, Copyright (c) 2026 Matt Pocock. See `LICENSE`.
