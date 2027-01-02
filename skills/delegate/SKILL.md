---
name: delegate
description: How to hand a planned task of a ticket to an implementer subagent — model and effort, an assignment that stands on its own, what to do with its report. Use when the ticket skill's plan delegates a task or --delegate was given, before the first assignment.
---

# Delegating a task

When to delegate is decided in the `ticket` skill, Section 4; how each harness starts a subagent in a fresh context stands at its top (**Subagents**). This is how the work is handed over and taken back.

**Models.** In Claude Code, pass `model: sonnet` for fully pinned-down work with no judgment in it; otherwise pass no model (the implementer then runs on the session's model) and pass effort `high` on core paths (contracts, formats, migrations, security), else `medium`. In Codex and Antigravity, keep the session's model and set only the effort where the harness takes one. Where the profile's `## Models` lists what goes to which model, follow it. A task that seems too big for one assignment is sliced narrower, not given more effort.

**Each assignment stands on its own.** Always include `worktree_path` (where all file, git and test work happens), `main_repo_path` (to read a profile the repo keeps out of git), the ticket number and type, the one task, entry points as `path:line`, verifiable acceptance criteria, named TDD seams, and fixtures. Do not copy `AGENTS.md`, the profile's `## Implementer` or the rules of `implement`: the subagent reads them itself.

**One implementer at a time,** and do not edit in the worktree yourself while it runs: diffs and build caches would collide.

**Its report.** Read it and commit the task yourself, by the same rule as for your own tasks (the `ticket` skill's Section 5, step 1). On `blocked` or `partial`, do not move on: finish the remainder yourself — or, when every task is delegated, send it to a **new** implementer — or escalate to the user if it needs a decision. If the report proves the plan wrong, correct the plan and say so; a change to the scope, to an acceptance criterion or to a decision goes to the user first.

→ profile `## Models`
