---
description: Plan a GitHub issue, delegate it task-by-task to subagents, have each reviewed, commit and open a PR
argument-hint: <issue-number> [--go] [--small | --spike | --decision] [--in-place]
---

# /ticket

Work on GitHub issue **$1** in the current repo. Flags:
- `--go` — skip approval after the plan
- `--small` — fast track for well-scoped 1–2 file changes with no architectural, contract, API or security impact (runs without waiting for plan approval when there are no open questions or spec conflicts)
- `--spike` — exploration/measurement on a throwaway branch `spike/$1-<short-name>`, no TDD dogma, no PR to `main`; post structured findings to the issue
- `--decision` — ADR, RFC or spec-only ticket; no TDD or code verification chain, focus on evidence and consistency
- `--in-place` — work in the current checkout instead of a dedicated git worktree (only when explicitly requested)

**Rule one: You plan and delegate. You write no code yourself.** Not even "just the one line". Every change to files goes through `grmlin:implementer`.

Subagents: `grmlin:implementer` and `grmlin:change-reviewer`.

## 0. Profile and git preflight

1. Read **`.claude/workflow.md`** in the repo root. If it is missing, stop and suggest running `/grmlin:setup`. Where the profile differs from this file, the profile wins.
2. Check for `<!-- profile_version: 2 -->`. If missing or older than `2`, keep going, but print one line up front: `Note: .claude/workflow.md is older than v2 — run /grmlin:setup when convenient.`
3. Run `git worktree list`, check whether you are already inside a linked worktree (`git rev-parse --git-dir` ≠ `git rev-parse --git-common-dir`), and inspect `git status --porcelain`:
   - If a linked worktree for `ticket/$1-*` or `spike/$1-*` already exists, resume work in that worktree.
   - If you are already inside a linked worktree (e.g. opened via Orca or Herdr), reuse it directly — never nest a worktree inside a worktree. If it has unrelated uncommitted changes, **stop and ask**.
   - If you are in the main checkout: by default you will work in a new isolated worktree (leaving the main checkout untouched). Only block on dirty files in the main checkout if `--in-place` was explicitly passed.

## 1. Read the ticket, determine the type, and gather evidence

```bash
gh issue view $1 --json number,title,body,labels,state,comments
```

If the issue is closed, missing, or blocked by an open issue, stop and say so.

1. Read `AGENTS.md` (fallback `CLAUDE.md`) and only the relevant sections listed in profile `## Read first`.
2. Determine the ticket type (`standard` | `small` | `spike` | `decision`) from flags, labels or scope. Only use `small` when all criteria hold (1–2 files, no architectural/contract/API/security impact, no open questions).
3. **Ground truth before questions or plans:**
   - Grep and read the relevant code paths (`path:line`), fixtures, data or docs **before** forming recommendations or plans.
   - If the issue names concrete objects, data or UI spots, inspect them directly. If concrete cases are needed to understand the problem and are missing, ask for concrete cases first before asking abstract design questions.
   - **Never recommend an option based on an unverified assumption.** State the counting basis for every number you cite; mark any unmeasured assumption explicitly as an assumption.

→ profile `## Read first`

## 2. Clear open questions — when active or blocking

If profile `## Open questions` is `on` (or a genuine conflict with `AGENTS.md`, design docs, ADRs or contracts comes up):
- Ask every unticked question in `## Open questions` **before planning** — also with `--go` or `--small` — with an evidence-backed recommendation per question.
- Record answers in the issue (`- [x] Question? — Answer`, `gh issue edit $1 --body-file …`) and update `## Acceptance criteria` in the same edit if an answer changes them.
- If a question stays open, stop.

## 3. Plan and worktree

Tailor the plan to the ticket type:
- **`standard`:** Entry points (`path:line`), verifiable acceptance criteria (rephrase vague items verifiably), decomposition into logical tasks (= one commit each), named TDD seams (`grmlin:tdd`) or diagnosis loop (`grmlin:diagnose` for bugs/flakes/slowdowns), explicit manual/device check (or explicitly none), model + effort per task, and any blockers or conflicts with existing decisions.
- **`small`:** 3–5 lines: entry points (`path:line`), exact change, verification command, model.
- **`spike`:** Measurement question, throwaway variants/harness, exact counting basis / screenshot protocol, explicitly no merge to `main`.
- **`decision`:** Decision question, options with evidence/measurements, target doc/ADR path.

→ profile `## Plan`

**Worktree by default (never work on `main`):**
- Branch name: `ticket/$1-<short-name>` (or `spike/$1-<short-name>` for spikes).
- **Already inside a linked worktree** (e.g. Orca / Herdr): stay in this worktree and ensure the ticket/spike branch is checked out.
- **Started from the main checkout** (unless `--in-place` or an explicit user instruction says otherwise): create a dedicated worktree **outside the repo** at `~/.worktrees/<repo>/ticket-$1-<short-name>` (or `spike-$1-<short-name>`), keeping the main checkout untouched. Run any worktree bootstrap command configured in the profile (e.g. `pnpm install`, `git lfs pull`).
- **Explicit `--in-place`:** create/switch to the branch in the current checkout.

→ profile `## Branch and worktree`

Then **stop and wait for approval** — unless `--go` was passed, or the ticket is `small` (with no open questions and no conflicts).

## 4. Model selection and delegation

Model and effort per assignment:
- **Sonnet:** fully pinned-down work with no design judgment (moving files, adding tests for specified behavior, entering texts, updating docs, exact wiring). Pass no `effort`.
- **Opus, effort `medium`:** ordinary logic and UI needing judgment off the core paths.
- **Opus, effort `high`:** core paths, contracts, formats, geometry/state machines, security, shaders, input, migrations, ADRs/design docs.
- **When in doubt, one step up** — state the reason in the plan, otherwise use the lower step.
- → profile `## Models`

Always pass `model` explicitly (`sonnet` or `opus`), and pass `effort` explicitly on every Opus call.

**"Too big for Opus" does not exist.** Slice narrower instead of raising effort.

**Each assignment stands on its own** (the subagent does not see this conversation). Include: repo (or worktree) path, ticket number, ticket type (`standard`/`small`/`spike`/`decision`), the one task, entry points as `path:line`, verifiable acceptance criteria, named TDD seams (`grmlin:tdd` / `grmlin:diagnose`), fixtures, and whether a targeted visual screenshot check applies. Do not copy `AGENTS.md` or profile `## Implementer` — the subagent reads both itself.

## 5. Per-task cycle: implement → review → commit

Run each logical task as its own closed loop:

1. **Implement** the task via `grmlin:implementer`.
   - **Parallelism guard:** Launch concurrent implementers **only** when their file sets are strictly disjoint **and** they do not share a mutable build/import cache (e.g. never two concurrent Godot imports on the same `.godot/`). If you isolate concurrent tasks in temporary sub-worktrees (under `~/.worktrees/<repo>/…`), merge them back into the ticket worktree and remove the temporary sub-worktrees immediately (`git worktree remove`).
2. **Review** via `grmlin:change-reviewer` (`model: opus`, effort `high` on core paths, else `medium`). Pass **only** the repo/worktree path, ticket type, diff scope (`uncommitted`), and the task's acceptance criteria — **never** your reasoning for the plan.
3. **Act on the verdict:**
   - **`ship`:** Commit this task immediately (one clean commit per logical task). Do **not** trigger another round for `SHOULD_FIX` items — collect them verbatim (with `path:line`) for the final report so the user can decide.
   - **`fix-first`:** Send the reviewer's exact `MUST_FIX` list (with `path:line`) plus any sensible `SHOULD_FIX` items to a **new** `grmlin:implementer`, then review again.
   - **Circuit breaker:** If the **same `MUST_FIX` returns a second time**, or after **3 review rounds** without `ship`, **stop and escalate to the user** — that usually signals an ambiguous criterion or wrong slice, not an implementation slip.
   - **`reject`:** Do not patch; go back to step 3.

**After the last task (multi-commit tickets):** If the ticket produced multiple commits, run a light final `grmlin:change-reviewer` check with diff scope `main...HEAD` against the whole issue's acceptance criteria (skipping a redundant full test re-run if the final task's review just passed the full verification chain).

**Visual check (UI / rendering changes only):** If the profile defines a visual/screenshot check under `## Review` and this ticket changes visible UI or rendering, capture 1–2 targeted screenshots of the affected view, inspect them before opening the PR, and note them for the PR description. Skip completely on non-visual tickets.

→ profile `## Review`

## 6. Push and PR (or spike findings)

- **`standard`, `small`, `decision`:**
  - Commit messages and PR titles default to **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`) unless profile `## Commit and PR` specifies otherwise.
  - Push the branch and open a PR. The PR body ends with `Closes #$1` and includes: concise summary, relevant measurements/counts (with basis), what was verified, and the **manual/device check as a checkbox list** (so the user can tick it on the PR before merging — no follow-up bookkeeping PRs). For visual/UI changes, include or reference the before/after screenshot when helpful.
  - **Never merge on your own.** Squash-merge only when the user explicitly says so in that moment **and** CI checks are green.
  - **Keep the ticket worktree until after merge** so the user can run device/manual checks or ask for follow-up fixes. Remove it only after merge on user instruction (or via `/grmlin:setup` cleanup).
- **`spike`:**
  - Do **not** open a PR against `main`. Post a structured comment to issue `$1` (`gh issue comment $1`) with findings, numbers (with basis), screenshot paths/notes, recommendation, and branch/SHA reference.

→ profile `## Commit and PR`

## 7. Report

Briefly report:
- What changed and the ticket type used
- Verification chain result and reviewer verdict(s)
- Commit SHAs, worktree path, and PR link (or spike comment link)
- Manual/device check still for the user (if any)
- **`SHOULD_FIX` items** left unaddressed on `ship` (each with `path:line` and 1-line reason, so the user can decide)
- **`LEFT_OUT`** — what was noticed and deliberately left alone (most important part)

→ profile `## Report`
