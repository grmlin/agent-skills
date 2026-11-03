# The workflow profile `.claude/workflow.md`

Every repo that uses `/grmlin:ticket` has one file `.claude/workflow.md`. It holds only what is specific to that repo; the process itself lives in this plugin (`commands/ticket.md`, `agents/implementer.md`, `agents/change-reviewer.md`). Where the profile says something different from the plugin, the profile wins.

The orchestrator reads the whole profile. The `implementer` reads only `## Implementer`, the `change-reviewer` only `## Reviewer`, so those two sections must stand on their own.

Use these headings, in this order. Leave a section out when the plugin default is right; say "none" where a default must be switched off.

```markdown
# Workflow profile

## Repo
Absolute path, GitHub repo (`owner/name`) if `gh` needs `-R`, language rules (what is English, what is German).

## Read first
What the orchestrator reads in step 1 besides the issue: plans, decisions, design references, contracts — and when.

## Open questions
`on` with any repo-specific detail, or leave the section out (default: off).

## Plan
Extra plan items beyond the plugin's list (fixtures, formats, effect on other repos …), what the manual check means here (running app, device, browser), and where decisions live.

## Branch
Only if different from `ticket/$1-<short-name>` on a branch (e.g. a worktree, same branch name in a second repo).

## Models
- Sonnet: examples of fully pinned-down work in this repo
- Opus `medium`: ordinary logic and UI here
- Opus `high` (core paths): the areas that carry decisions

## Review
Changes to the review loop (which repos or paths the reviewer gets, when to escalate) and extra steps after `ship`, e.g. a visual check the orchestrator does itself.

## Commit and PR
Only what differs from the plugin: commit language, ticking a plan in `tasks/`, waiting for CI, no push or PR without a request, merge rules.

## Report
Extra items for the report.

## Implementer
Test framework and how to run one suite, what new logic needs tests, fixtures and captures, the system boundaries a test may fake, feedback loops for `diagnose`, the verification chain (commands), the project rules most easily broken, what goes under `MANUAL_CHECK`.

## Reviewer
The verification chain (commands), what tests must be backed by, the project rules to check as a list.
```
