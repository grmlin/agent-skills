---
description: Plan a GitHub issue, delegate it task-by-task to subagents in a worktree, have the result reviewed, and open a PR
argument-hint: <issue-number> [--go] [--small | --spike | --decision | --design] [--in-place]
---

# /ticket

Parse **$ARGUMENTS**: the numeric token is the GitHub issue number (`<nr>`). Optional flags:
- `--go` — skip approval after the plan
- `--small` — fast track for well-scoped 1–2 file changes with no architectural, contract, API or security impact (skips plan approval only when passed explicitly and no open questions or spec conflicts exist)
- `--spike` — exploration/measurement on a throwaway branch `spike/<nr>-<short-name>`, no TDD dogma, no PR to the default branch; post structured findings to the issue
- `--decision` — ADR, RFC or spec-only ticket; no TDD or code verification chain, focus on evidence and consistency
- `--design` — design ticket drawn on the repo's design canvas: a rough sketch of the core model first, a hard stop for the user's pick, details only for the chosen model, then the handoff into the repo (see "Design tickets" in Section 5); no app code, no TDD
- `--in-place` — work in the current checkout instead of a dedicated git worktree (only when explicitly requested)

**Rule one: You plan and delegate. You write no code yourself.** Not even "just the one line". Every change to files goes through `grmlin:implementer`.

Subagents: `grmlin:implementer` and `grmlin:change-reviewer`.

## 0. Profile and git preflight

1. Record the **real main checkout root** (even if invoked inside a linked worktree) and detect the default branch:
   ```bash
   dirname "$(git rev-parse --path-format=absolute --git-common-dir)"   # → main_repo_path
   git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||'
   ```
   (Fallback: `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`, or override from profile `## Branch and worktree`.) Call it `<default-branch>` below.
2. Read **`.claude/workflow.md`** from the current repo root (fallback: `$main_repo_path/.claude/workflow.md` if untracked/excluded). If it is missing, stop and suggest running `/grmlin:setup`. Where the profile differs from this file, the profile wins.
3. Check for `<!-- profile_version: 2 -->`. If missing or older than `2`, keep going (honoring legacy `## Branch` if `## Branch and worktree` is absent), and print a clear notice up front:
   `Note: .claude/workflow.md is v1 — v2 defaults apply (isolated worktrees under ~/.worktrees, open questions active when unchecked items exist, Conventional Commits unless overridden). Run /grmlin:setup when convenient.`
4. Detect whether you are already inside a linked git worktree by comparing **absolute** paths:
   ```bash
   git rev-parse --path-format=absolute --git-dir
   git rev-parse --path-format=absolute --git-common-dir
   ```
   Check `git worktree list` and `git status --porcelain`:
   - If a linked worktree for `ticket/<nr>-*` or `spike/<nr>-*` already exists, resume work there: load the `EnterWorktree` tool (if deferred) and enter that worktree path.
   - If the two paths above differ, you are already inside a linked worktree (e.g. opened via Orca or Herdr): reuse it directly — never nest a worktree inside a worktree. If it has unrelated uncommitted changes, **stop and ask**.
   - If you are in the main checkout: by default you will work in a new isolated worktree (leaving the main checkout untouched). Only block on dirty files in the main checkout if `--in-place` was explicitly passed. Run `git fetch origin <default-branch>` so evidence and worktree creation use the current remote base.

## 1. Read the ticket, determine the type, and gather evidence

```bash
gh issue view <nr> --json number,title,body,labels,state,comments
```

If the issue is closed, missing, or blocked by an open issue, stop and say so.

1. Read `AGENTS.md` (fallback `CLAUDE.md`) and only the relevant sections listed in profile `## Read first`.
2. Determine the ticket type (`standard` | `small` | `spike` | `decision` | `design`) from explicit flags or the issue's scope; an issue labelled `design`, or one whose result is drawings on the design canvas, is `design`. Note: only an **explicit `--small` flag** skips plan approval; if you classify a ticket as `small` from scope alone, still wait for plan approval (unless `--go` was passed).
3. **Ground truth before questions or plans:**
   - Grep and read the relevant code paths (`path:line`), fixtures, data or docs **before** forming recommendations or plans. If you are still in the main checkout and local `HEAD` differs from `origin/<default-branch>` (and `--in-place` was not passed), inspect files against `origin/<default-branch>` (`git show origin/<default-branch>:<path>`) and re-verify `path:line` inside the new worktree in Section 3.
   - If the issue names concrete objects, data or UI spots, inspect them directly. If concrete cases are needed to understand the problem and are missing, ask for concrete cases first before asking abstract design questions.
   - **Never recommend an option based on an unverified assumption.** State the counting basis for every number you cite; mark any unmeasured assumption explicitly as an assumption.

→ profile `## Read first`

## 2. Clear open questions — default on when items exist

Unless profile `## Open questions` explicitly sets `off`: if the issue's `## Open questions` section contains any non-empty unchecked item (`- [ ] <text>`; ignore empty template `- [ ]` lines), or if a genuine conflict with `AGENTS.md`, design docs, ADRs or contracts comes up:
- Ask every open question **before planning** — also with `--go` or `--small` — with an evidence-backed recommendation per question.
- Record answers in the issue (`- [x] Question? — Answer`, `gh issue edit <nr> --body-file …`) and update `## Acceptance criteria` in the same edit if an answer changes them.
- Questions that come up while planning are handled the same way. If a question stays open, stop.
- **`design` tickets:** ask in text only what does not depend on seeing it (scope, constraints, binding decisions). A question about look, layout or structure is **not** answered in text — it becomes an alternative on the sketch (Section 5), and its answer is recorded in the issue after the user picked. An answer given before anything was drawn is the one most likely to be revised.

## 3. Worktree and plan

**Prepare the worktree first** (never work on `<default-branch>`) so every `path:line` in the plan is verified against the exact worktree state:
- Branch name: `ticket/<nr>-<short-name>` (or `spike/<nr>-<short-name>` for spikes).
- **Already inside a linked worktree** (e.g. Orca / Herdr, or resumed from Section 0): stay in this worktree and ensure the ticket/spike branch is checked out.
- **Started from the main checkout** (unless `--in-place` or an explicit user instruction says otherwise):
  1. Run `git fetch origin`, then look for a branch this ticket already has, local or remote (`git branch -a --list '*ticket/<nr>-*' '*spike/<nr>-*'`), and reuse its name instead of inventing a new short name.
  2. Create a dedicated worktree **outside the repo** at `~/.worktrees/<repo>/<branch-slug>` (where `<branch-slug>` replaces `/` with `-`, e.g. `ticket-42-fix-parser`):
     - If `<branch>` exists neither locally nor on `origin`:
       ```bash
       git worktree add -b <branch> ~/.worktrees/<repo>/<branch-slug> origin/<default-branch>
       ```
     - If `<branch>` exists only on `origin` (e.g. started on another machine), continue it instead of branching anew:
       ```bash
       git worktree add --track -b <branch> ~/.worktrees/<repo>/<branch-slug> origin/<branch>
       ```
     - If `<branch>` already exists locally without a worktree:
       ```bash
       git worktree add ~/.worktrees/<repo>/<branch-slug> <branch>
       ```
  3. Load the `EnterWorktree` tool (if deferred) and enter the new `worktree_path` so file reads/writes stay inside the session workspace cleanly.
  4. Run any worktree bootstrap command configured in the profile (e.g. `pnpm install`, `git lfs pull`).
- **Explicit `--in-place`:** create/switch to the branch in the current checkout.

→ profile `## Branch and worktree` (fallback: `## Branch`)

Then tailor the plan to the ticket type (verifying entry points `path:line` inside `worktree_path`):
- **`standard`:** Entry points (`path:line`), verifiable acceptance criteria (the ticket's checklist is the lower bound, not the upper bound — rephrase vague items verifiably), decomposition into logical tasks (= one commit each), which tasks — if any — get a per-task review before their commit and why (default: none, one final review; see Section 5), named TDD seams (`grmlin:tdd`) or diagnosis loop (`grmlin:diagnose` for bugs/flakes/slowdowns), explicit manual/device check (or explicitly none), whether a targeted visual screenshot check applies (UI/rendering changes only), model + effort per task, and any blockers or conflicts with existing decisions.
- **`small`:** 3–5 lines: entry points (`path:line`), exact change, verification command, model.
- **`spike`:** Measurement question, throwaway variants/harness, exact counting basis / screenshot protocol, explicitly no PR to `<default-branch>`.
- **`decision`:** Decision question, options with evidence/measurements, target doc/ADR path.
- **`design`:** The one core question the sketch must settle (usually the model: what is on screen and how it is arranged), the 2–3 alternatives to draw, the hardest real case from the issue to draw them on, which look/structure questions ride along as alternatives, the detail boards that follow **only after** the pick, the handoff path, and — if the issue's list of things to draw spans more than one theme — which themes this ticket covers and which become follow-up design issues.

→ profile `## Plan`

Then **stop and wait for approval** — unless `--go` was passed, or `--small` was **explicitly** passed (with no open questions and no conflicts).

## 4. Model selection and delegation

Model and effort per assignment:
- **Sonnet:** fully pinned-down work with no design judgment (moving files, adding tests for specified behavior, entering texts, updating docs, exact wiring). Pass no `effort`.
- **Opus, effort `medium`:** ordinary logic and UI needing judgment off the core paths.
- **Opus, effort `high`:** core paths, contracts, formats, geometry/state machines, security, shaders, input, migrations, ADRs/design docs.
- **When in doubt, one step up** — state the reason in the plan, otherwise use the lower step.
- → profile `## Models`

Always pass `model` explicitly (`sonnet` or `opus`), and pass `effort` explicitly on every Opus call.

**"Too big for Opus" does not exist.** Slice narrower instead of raising effort.

**Each assignment stands on its own** (the subagent does not see this conversation). Always include:
- `worktree_path` (absolute path where all file/git/test operations must happen)
- `main_repo_path` (so the subagent can still read `.claude/workflow.md` if it is untracked/excluded in `.git/info/exclude`)
- Ticket number, ticket type (`standard`/`small`/`spike`/`decision`/`design`), the one task, entry points as `path:line`, verifiable acceptance criteria, named TDD seams (`grmlin:tdd` / `grmlin:diagnose`), fixtures, and — only on UI/rendering tasks when the profile defines a screenshot command — the visual screenshot check (saving 1–2 screenshots to `/tmp/grmlin-screenshots/<repo>-<nr>/`, **never** inside the worktree).

Do not copy `AGENTS.md` or profile `## Implementer` — the subagent reads both itself.

## 5. Implement and commit per task, review once at the end

Task commits are local checkpoints (the PR is squash-merged by default), not a sign-off. **Nothing is pushed and no PR is opened before the final review says `ship`.**

1. **Implement and commit, one task after another.** For each task:
   - Delegate it to `grmlin:implementer` inside `worktree_path`. **Never run two implementers concurrently in the same worktree** (their diffs and build caches would collide).
   - If two tasks are genuinely independent and worth running concurrently: give each its own temporary sub-worktree under `~/.worktrees/<repo>/sub-<nr>-<task>` branched from the current ticket `HEAD` → run one `implementer` in each → commit inside each sub-worktree → `git cherry-pick` the commits onto the ticket worktree → immediately remove the temporary sub-worktrees (`git worktree remove` + delete temp branches).
   - Read the report. **Commit the task** inside `worktree_path` (one commit per logical task) when it says `STATUS: done`, every command under `VERIFIED` passed and `DEVIATIONS` is `none` — unless the task needs a per-task review first (item 2 below).
   - On `blocked` or `partial`: do not move on. Send the remainder to a **new** `grmlin:implementer`, or escalate to the user if it needs a decision.
2. **Per-task review — only when warranted.** Have a task reviewed **before** committing it (diff scope `uncommitted`, the task's acceptance criteria) only if further tasks follow it **and** at least one of these holds:
   - it is planned at Opus effort `high` (core paths, contracts, formats, migrations, security);
   - later tasks build on it, so a flaw would carry through them;
   - the implementer reports `DEVIATIONS`, or the report leaves real doubt that the task meets its criteria;
   - profile `## Review` asks for it.

   The last (or only) task never needs one — the final review covers it.
3. **Final review — always.** After the last task is committed, run `grmlin:change-reviewer` with diff scope `origin/<default-branch>...HEAD` against the **whole issue's** acceptance criteria. The reviewer runs the verification chain itself.
4. **Every review** goes to `grmlin:change-reviewer` with `model: opus`, effort `high` if the diff touches core paths, else `medium`. Pass **only** `worktree_path`, `main_repo_path`, ticket type, diff scope and the acceptance criteria — **never** your reasoning for the plan.
5. **Act on the verdict:**
   - **`ship`:** Per-task review → commit the task and continue. Final review → go to Section 6. Do **not** trigger another round for `SHOULD_FIX` items — collect them verbatim (with `path:line`) for the PR body and final report so the user can decide.
   - **`fix-first`:** Send the reviewer's exact `MUST_FIX` list (with `path:line`) plus any sensible `SHOULD_FIX` items to a **new** `grmlin:implementer`, then review again with the same diff scope. After a per-task review the fix stays uncommitted for the re-review; after a final review, commit the fix as its own commit before re-running the final review.
   - **Circuit breaker:** If the **same `MUST_FIX` returns a second time**, or after **3 review rounds** without `ship`, **stop and escalate to the user** — that usually signals an ambiguous criterion or wrong slice, not an implementation slip.
   - **`reject`:** Do not patch; return to **Section 3 (Worktree and plan)**.

### Design tickets (`design`)

A design ticket fails when everything is drawn in full detail on a model the user has not seen yet. So it runs in three stages, and the user's look — not `change-reviewer` — is the gate for the first two. Boards are files: implementers build them in a `boards_path` **outside the worktree** that you name in the assignment — a stable one such as `~/.cache/grmlin-design/<repo>-<nr>/`, not `/tmp`, because days can pass between the stages — and you publish them to the canvas. The canvas is the source of truth: if `boards_path` is gone or stale when you come back, export the published boards from the canvas again before going on. Items 1–5 above apply only to stage 3.

- **Stage 1 — sketch.** Have one implementer build one or two boards that show **only the core model**, in the 2–3 alternatives from the plan, each on the hardest real case the issue names. Look/structure questions appear as alternatives or on a questions board with your recommendation. Rough is right: no states, keyboard, narrow windows or edge cases yet. Run the profile's board check if there is one, look at the published page yourself, then **stop** — also with `--go` — and give the user the page, what each alternative is, and your recommendation.
- **Stage 2 — details, only for the chosen model.** Have one implementer draw the remaining boards of this ticket's themes; run the profile's board check if there is one, publish, look at the page yourself, then **stop** for the user's look again. At most **two correction rounds** on the chosen model; after that, stop and escalate instead of drawing a third.
- **Premise change.** If the user rejects the model, or a decision from outside changes a premise mid-ticket, go back to stage 1 with **one** new sketch. Never bolt a board onto the old model, and never redraw the detail boards before the new model is picked. Record the revision in the issue.
- **Cold read (optional, cheap).** Before a stop, give a fresh subagent (`model: sonnet`) only the board files and the issue's goal, and ask what the board shows, how the thing works, and what is unclear, duplicated or contradictory. Fix what it could not explain. It gives no verdict and judges no taste.
- **Stage 3 — handoff.** Once the user accepted the detail boards: make sure the chosen boards, as published, are in `boards_path`; have one implementer write the handoff and the decision updates in the repo from them; commit; and run the final review (item 3 above) — the reviewer also gets `boards_path`. Then Section 6.
- **No `change-reviewer` on boards**, and none before the user's first look: it can compare a board with a spec, not tell whether the model is understandable.

→ profile `## Design`, `## Review`

## 6. Push and PR (or spike findings)

- **`standard`, `small`, `decision`, `design`** (for `design`: the PR holds the handoff and decision updates, its body links the canvas page and names the chosen alternative and any follow-up design issues):
  - Commit messages and PR titles default to **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`) unless profile `## Commit and PR` specifies otherwise.
  - Once the final review says `ship`: push the branch and open a PR against `<default-branch>`. The PR body ends with `Closes #<nr>` and includes: concise summary, relevant measurements/counts (with basis), what was verified, any unaddressed `SHOULD_FIX` notes (with `path:line`), the **manual/device check as a checkbox list** (ticked on the PR before merge — no follow-up bookkeeping PRs), and for visual/UI tickets a brief note of the verified views and local `/tmp/…` screenshot path (since `gh` cannot upload images directly).
  - Check CI status after opening the PR (`gh pr checks <pr> --watch` if workflows exist, or check current status if none/long-running) and include the result in the final report; if a CI check fails, report the failure explicitly instead of claiming success.
  - **Never merge on your own.** Squash-merge only when the user explicitly says so in that moment **and** CI checks are green.
  - **Keep the ticket worktree until after merge** so the user can run device/manual checks or request follow-up fixes. When the user later asks to clean up after a squash-merge, remove the worktree (`git worktree remove <path>`) and delete the branch (`git branch -D <branch>`, since `git branch --merged` does not detect squash merges).
- **`spike`:**
  - Commit the throwaway harness/results inside the spike worktree so there is a stable local SHA, and do **not** open a PR against `<default-branch>` (do not push unless asked).
  - Post a structured comment to issue `<nr>` (`gh issue comment <nr>`) with the findings, numbers (with counting basis), comparison notes and recommendation — do **not** put local filesystem paths or unpushed local SHAs into the GitHub comment (report those only in Section 7).
  - Keep the spike worktree until the user confirms they have reviewed the results or asks to discard it (`git worktree remove <path>` + `git branch -D <branch>`).

→ profile `## Commit and PR`

## 7. Report

Briefly report:
- What changed and the ticket type used
- Verification chain result, reviewer verdict(s), and PR CI check status
- Commit SHAs, `worktree_path`, and PR link (or spike comment link + local spike branch)
- Manual/device check still for the user (if any)
- **`SHOULD_FIX` items** left unaddressed on `ship` (each with `path:line` and 1-line reason, so the user can decide)
- **`LEFT_OUT`** — what was noticed and deliberately left alone (most important part)

→ profile `## Report`
