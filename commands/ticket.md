---
description: Plan a GitHub issue, delegate it to subagents, have it reviewed, commit and open a PR
argument-hint: <issue-number> [--go]
---

# /ticket

Work on issue **$1** in the repo of the current working directory. `--go` skips the approval after the plan.

**Rule one: You plan and delegate. You write no code yourself.** Not even "just the one line". Every change to files goes through an `implementer`.

The subagents come with this plugin: `subagent_type` `grmlin:implementer` and `grmlin:change-reviewer`.

## 0. Read the profile

Read **`.claude/workflow.md`** in the repo root first. It holds everything specific to this repo: repo and language rules, what to read, extra plan items, models per area, commit and PR policy, and the sections for the implementer and the reviewer. **Where the profile says something different from this file, the profile wins.** Each step below ends with the profile section that extends or overrides it.

If the profile is missing, stop and say so — do not guess the project rules.

## 1. Read the ticket and the state

```bash
gh issue view $1 --json number,title,body,labels,state,comments
```

If the issue is closed or does not exist, stop and say so. If it is blocked by an open issue, stop and say so. Then read what the profile lists. → profile `## Read first`

## 2. Clear the open questions — only if the profile turns it on

If the profile's `## Open questions` turns this step on: an unticked question in the issue's `## Open questions` is a decision for the user, not for you. Ask **before you plan** — also with `--go` — with a recommendation per question. Record every answer in the issue (`- [x] Question? — Answer`, `gh issue edit $1 --body-file …`), and update the acceptance criteria in the same edit if an answer changes them. Without answers there is no plan. Questions that come up while planning are handled the same way.

## 3. Plan — by reading, not by guessing

Grep and read the repo before you claim anything. The plan contains:

- **Entry points as `path:line`** — no vague locations
- **Verifiable acceptance criteria.** The ticket's checklist is the lower bound, not the upper bound. Anything not phrased verifiably, you rephrase verifiably.
- **Decomposition:** Can the work be sliced into independent tasks? Which depend on each other?
- **The TDD seams, named explicitly.** An unnamed seam is an untested seam. Name the skill `grmlin:tdd` in the assignment; for a bug, flaky test or slowdown, name `grmlin:diagnose` too.
- **Manual check:** Does the change need a look by the user (running app, device, browser), or explicitly not? Both are answers, silence is not. Agents can build and test but cannot judge what they cannot see; a manual check is a step for the user, with what to look for.
- **Model and effort per task** (step 4).
- **Blockers and open decisions.** If the task touches something the repo's decisions, design reference or contracts specify differently, stop and ask. Silently reinterpreting decisions is the most expensive mistake.
- → profile `## Plan` (extra items such as fixtures, formats, where decisions live)

Create a branch if you are on `main`: `ticket/$1-<short-name>`. **Never work on `main`.** → profile `## Branch`

Then **stop and wait for approval** — unless `--go` was passed.

## 4. Delegate

Model and effort per assignment:

- **Sonnet** when the task is fully pinned down and contains no decision: moving files, adding tests for already specified behavior, entering texts, updating docs, wiring something exactly as specified.
- **Opus, effort `medium`** for ordinary logic and UI that needs judgment but stays off the core paths.
- **Opus, effort `high`** for the core paths, and anything touching the decisions, the design reference or a contract.
- **When in doubt, one step up** — but the doubt is stated with reasons in the plan, otherwise the lower step applies.
- → profile `## Models` (what counts as which in this repo)

Pass the effort explicitly with the Agent tool's `effort` parameter on every Opus assignment; this file is the instruction that asks for it. Sonnet assignments get no `effort`.

**"Too big for Opus" does not exist.** If a task is too big, it is sliced wrongly: slice narrower instead of switching the model or raising the effort.

Independent assignments go out **in one message** so they run concurrently. Dependent ones one after another.

**Each assignment stands on its own** — the subagent does not see this conversation. The assignment must contain: repo (or worktree) path, ticket number, the one task, entry points as `path:line`, acceptance criteria, named TDD seams, the fixtures to use, and the project rules as far as they concern the task. The implementer reads the profile's `## Implementer` section itself; you do not need to copy it.

## 5. Have it reviewed

Send `change-reviewer` off with **only** the repo (or worktree) path and the acceptance criteria — **not** with your reasoning for the plan. Fresh eyes are the point. Effort `high` when the diff touches a core path, otherwise `medium`.

On `fix-first`: `MUST_FIX` goes to a **new** `implementer` (model and effort as in step 4), then have it reviewed again. Do the `SHOULD_FIX` items too, unless one needs a decision. **Keep going until the reviewer says `ship`** — there is no round cap. Put it to the user only for a real decision (a conflict with the spec, the decisions or a contract), not because of the round count.

On `reject`: do not patch, go back to step 3.

→ profile `## Review` (changes to this loop, e.g. which paths the reviewer gets or when to escalate, and extra steps after `ship`, e.g. a visual check you can do yourself)

## 6. Commit and PR

Only when the reviewer says `ship`. One commit per logical task. Commit messages and the PR title follow the profile; without a rule there, follow the style of `git log --format=%s -20`. Then push the branch and open a PR. The PR body ends with `Closes #$1` — GitHub only recognizes `closes`, `fixes` and `resolves` — and a test plan with what was verified and what was not, including the manual check for the user.

**Never merge on your own.** Merge (squash) only when the user explicitly says so in that moment.

→ profile `## Commit and PR` (language, ticking the plan, CI, or no push/PR at all)

## 7. Report

Briefly: what was changed, result of the verification chain, the reviewer's verdict, commit SHAs, PR link, the manual check the user still has to do (if any), and **what you left out**. What was left out is the most important part. → profile `## Report`
