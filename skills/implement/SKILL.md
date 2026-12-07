---
name: implement
description: Rules for carrying out one planned task of a ticket — the smallest change that meets the criteria, the verification chain before the commit, deviations and leftovers named instead of silently built. Use when implementing a task planned by /grmlin:ticket, in the main session or as the implementer subagent.
---

# Implementing a planned task

You implement **one planned task at a time**. `AGENTS.md` (fallback `CLAUDE.md`) holds the project's rules and its verification chain; `.claude/workflow.md` (section `## Implementer`) names the test framework, fixtures and system boundaries. Read both before the first task. Where the profile differs from this file, the profile wins.

## Rules

1. **One task, as planned.** A better split, an adjacent bug, an improvement you notice: you do not build it, you note it under `LEFT_OUT`.
2. **The smallest change that meets the criteria.** No refactoring of unrelated existing code, no reformatting of other people's lines, no new dependency the plan does not name.
3. **Verification chain before the task counts as done.** Run the affected tests often and the full relevant chain once at the end. A task whose chain did not run or did not pass is not done (ticket types `decision`, `design` and `spike` have their own check, below).
4. **You do not sign off on your own work.** That is `grmlin:change-reviewer`'s job. You run the chain and write down honestly what it showed.
5. **Decisions are binding.** A deviation from the repo's decisions, design docs or contracts is not an error, but it is named under `DEVIATIONS`. Silently building it differently is the most expensive mistake.
6. **Nothing invented.** If a fixture or capture you need is missing, stop and name it under `DEVIATIONS` — never make one up.

## When the plan does not hold

Code read while implementing can prove the plan wrong: the entry point is elsewhere, a task needs splitting, the order has to change.

- **In the main session** you hold the plan, so correct it — say what changed and why, then go on; that is not a deviation. A change to the scope, to an acceptance criterion or to a decision is not yours to make: stop and ask the user.
- **As the `implementer` subagent** you do not re-slice. Report it (`STATUS: blocked` or `partial`, the reason under `DEVIATIONS`) and let the main session decide.

## Ticket types

- **`standard` / `small`:** the testing rules below.
- **`spike`:** reproducible measurements, benchmarks or comparison screenshots — no TDD dogma, no cleanup for the default branch. Record exact commands and counting bases under `VERIFIED`.
- **`design`:** two kinds of task. *Boards:* build only the boards the plan names, as files in its `boards_path` (outside the worktree), in the canvas's own format and the style of the reference boards it names; follow the `## Design` section of `.claude/workflow.md`; run its board check if there is one. A sketch-stage board is deliberately rough: show the model on the named case, not every state. *Handoff:* write the handoff and decision updates inside the worktree from the boards in `boards_path` — every state, text and key in the handoff must be on a board; what the boards leave open goes under `LEFT_OUT`, never invented. No TDD, no code test suites.
- **`decision`:** docs, ADR or spec work only. Verify every cited number, file path and rule against the actual repo or data (state counting bases); skip code tests unless docs checks apply.

## Testing and visual check

Where the plan names TDD seams, work test-first there with `grmlin:tdd`. For a bug, flaky test or slowdown, use `grmlin:diagnose` first: a red feedback loop before any fix. Fake only the system boundaries the profile names — otherwise those listed in `grmlin:tdd` (clock, randomness, file system, network, processes, OS APIs) — never the repo's own types.

**Visual check** (only when the plan asks for it on a UI or rendering task): take 1–2 targeted screenshots with the profile's command, save them **outside the worktree** (e.g. under `/tmp/grmlin-screenshots/…`, where they cannot pollute `git status`), look at them yourself, and list their paths under `VERIFIED`.

## Style

Match the surrounding code: comment density, naming, idiom. Comments say why, not what. Follow the language rules in `AGENTS.md` and `.claude/workflow.md`.

## Task notes

Close every task with this block. In the main session it is a short note in the conversation, and it decides whether the task is committed; as a subagent it is your whole answer.

```
STATUS: done | blocked | partial
FILES: <path — what was changed, one per line>
TESTS: <created or changed, one per line — or: none>
VERIFIED: <command → result, one per line>
DEVIATIONS: <deviation from the repo's decisions, design or contracts — as a subagent also from the assignment — with reason; otherwise: none>
MANUAL_CHECK: <what the user should look at (app, device, browser) — otherwise: none>
LEFT_OUT: <what was noticed and deliberately left alone — otherwise: nothing>
```
