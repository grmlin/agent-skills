---
description: Plan a GitHub issue, implement it task by task in a worktree, have the result reviewed by a subagent, and open a PR
argument-hint: <issue-number> [--go] [--spike | --decision | --design] [--delegate] [--in-place]
---

# /ticket

Parse **$ARGUMENTS**: the numeric token is the GitHub issue number (`<nr>`). Optional flags:
- `--go` — skip approval after the plan
- `--spike` — exploration/measurement on a throwaway branch `spike/<nr>-<short-name>`, no TDD dogma, no PR to the default branch; post structured findings to the issue
- `--decision` — ADR, RFC or spec-only ticket; no TDD or code verification chain, focus on evidence and consistency
- `--design` — design ticket drawn on the repo's design canvas, in stages with the user's look as the gate (skill `grmlin:design`); no app code, no TDD
- `--delegate` — hand every task to a `grmlin:implementer` subagent instead of implementing it in this session (Section 4)
- `--in-place` — work in the current checkout instead of a dedicated git worktree (only when explicitly requested)

**Rule one: You plan and implement in this session, and you never sign off on your own work.** You have read the code and you hold the plan, so you carry it out and correct it when the code proves it wrong. The check is not yours: every ticket ends with a review by `grmlin:change-reviewer`, which gets the diff and the criteria but never your reasoning.

Subagents: `grmlin:change-reviewer` for every review, and `grmlin:implementer` only for the tasks the plan delegates (Section 4).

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
5. **Where the issues live.** A team that keeps its issues in one central repository sets it once:
   ```bash
   echo "${GRMLIN_ISSUES:-$(git config --get grmlin.issues)}"   # → <issues_repo> (owner/name), empty: this repository
   ```
   With an `<issues_repo>`, pass `-R <issues_repo>` to every `gh issue` command of this ticket (here and in the skills it loads), and write the issue as `<issues_repo>#<nr>` wherever it is referenced from this repository (PR body, commits). Code, branch, worktree and PR stay in this repository; the bundled script reads the same setting.

## 1. Read the ticket, determine the type, and gather evidence

```bash
gh issue view <nr> --json number,title,body,labels,state,comments
```

If the issue is closed, missing, or blocked by an open issue, stop and say so.

**Project status.** If the issue is on a GitHub project (`gh issue view <nr> --json projectItems`), move it to the status that means it is being worked on, now, before planning. Projects change, so never assume names: read the project's current fields and options (`gh project field-list <project-nr> --owner <owner> --format json`), take the field that holds the work state (usually `Status`) and the option that clearly means "in progress". If none or several fit, ask the user once. Set it with `gh project item-edit <project-nr> --owner <owner> --url <issue-url> --field <field> --value <option>`. If `gh` lacks the `project` scope, tell the user to run `gh auth refresh -s project`; if it does not know `--field`, to update `gh`. Either way, go on without the status. Never set a "done" status: merging closes the issue, and the project's own automation takes it from there.

1. Read `AGENTS.md` (fallback `CLAUDE.md`) and only the relevant sections listed in profile `## Read first`.
2. Determine the ticket type (`standard` | `spike` | `decision` | `design`) from explicit flags or the issue's scope; an issue labelled `design`, or one whose result is drawings on the design canvas, is `design`. **For a `design` ticket, load the skill `grmlin:design` now:** it says what changes in Sections 2, 3, 5 and 6.
3. **Ground truth before questions or plans:**
   - Grep and read the relevant code paths (`path:line`), fixtures, data or docs **before** forming recommendations or plans. If you are still in the main checkout and local `HEAD` differs from `origin/<default-branch>` (and `--in-place` was not passed), inspect files against `origin/<default-branch>` (`git show origin/<default-branch>:<path>`) and re-verify `path:line` inside the new worktree in Section 3.
   - If the issue names concrete objects, data or UI spots, inspect them directly. If concrete cases are needed to understand the problem and are missing, ask for concrete cases first before asking abstract design questions.
   - **Never recommend an option based on an unverified assumption.** State the counting basis for every number you cite; mark any unmeasured assumption explicitly as an assumption.

→ profile `## Read first`

## 2. Clear open questions — default on when items exist

Unless profile `## Open questions` explicitly sets `off`: if the issue's `## Open questions` section contains any non-empty unchecked item (`- [ ] <text>`; ignore empty template `- [ ]` lines), or if a genuine conflict with `AGENTS.md`, design docs, ADRs or contracts comes up:
- Ask every open question **before planning** — also with `--go` — with an evidence-backed recommendation per question.
- Record answers in the issue (`- [x] Question? — Answer`, `gh issue edit <nr> --body-file …`) and update `## Acceptance criteria` in the same edit if an answer changes them.
- Questions that come up while planning are handled the same way. If a question stays open, stop.

## 3. Worktree and plan

**Prepare the worktree first** (never work on `<default-branch>`) so every `path:line` in the plan is verified against the exact worktree state:
- Branch name: `ticket/<nr>-<slug>` (or `spike/<nr>-<slug>` for spikes). The script below derives the slug from the issue title; a branch the ticket already has keeps its name.
- **Already inside a linked worktree** (started with `ticket <nr>`, by Orca / Herdr, or resumed from Section 0): stay in this worktree and ensure the ticket/spike branch is checked out.
- **Started from the main checkout** (unless `--in-place` or an explicit user instruction says otherwise):
  1. Create or reuse the ticket's worktree with the bundled script. It fetches `origin`, continues a branch the ticket already has (local or only on `origin`), otherwise cuts a new one from `origin/<default-branch>`, never touches the main checkout, and prints the path — your `worktree_path`:
     ```bash
     "${CLAUDE_PLUGIN_ROOT}/scripts/ticket" <nr> --print    # spike: add --spike
     ```
     Profile overrides go in as environment: `GRMLIN_WORKTREES=<root>` for a custom worktree root, `GRMLIN_BASE=<branch>` for an explicit default branch. If the script fails, stop and report its message — do not rebuild the worktree by hand.
  2. Load the `EnterWorktree` tool (if deferred) and enter `worktree_path` so file reads/writes stay inside the session workspace cleanly.
  3. Run any worktree bootstrap command configured in the profile (e.g. `pnpm install`, `git lfs pull`).
- **Explicit `--in-place`:** create/switch to the branch in the current checkout.

→ profile `## Branch and worktree` (fallback: `## Branch`)

Then tailor the plan to the ticket type (verifying entry points `path:line` inside `worktree_path`). Keep it as short as the ticket allows: a change to one or two files needs a few lines — entry points, the exact change, the verification command — not every item below.
- **`standard`:** Entry points (`path:line`), verifiable acceptance criteria (the ticket's checklist is the lower bound, not the upper bound — rephrase vague items verifiably), decomposition into logical tasks (= one commit each), which tasks — if any — are delegated and why, with model + effort for those (default: none; see Section 4), named TDD seams (`grmlin:tdd`) or diagnosis loop (`grmlin:diagnose` for bugs/flakes/slowdowns), explicit manual/device check (or explicitly none), whether a targeted visual screenshot check applies (UI/rendering changes only), any blockers or conflicts with existing decisions, and — if the ticket also needs changes in other repositories — which part is this repository's and which parts belong where (each is done by its own `/grmlin:ticket <nr>` run in that repository).
- **`spike`:** Measurement question, throwaway variants/harness, exact counting basis / screenshot protocol, explicitly no PR to `<default-branch>`.
- **`decision`:** Decision question, options with evidence/measurements, target doc/ADR path.

→ profile `## Plan`

Then **stop and wait for approval** — unless `--go` was passed.

## 4. Delegation — the exception

Implement in this session by default: a subagent starts cold, reads the same files again and hands back a summary. Delegate a task to `grmlin:implementer` only when one of these holds, and say which in the plan:

- **`--delegate` was passed**, or the profile says to delegate: then every task is delegated.
- **Bulk work you do not need in your context:** fully pinned-down work with a lot of output and no judgment (mass renames, generated fixtures, entering many texts, a set of design boards).
- **Context is the limit:** the ticket is long enough that this session has already compacted or soon will; delegate the remaining tasks that stand on their own.

Model per delegated task: pass `model: sonnet` for fully pinned-down work with no judgment in it; otherwise leave the implementer's own model and pass effort `high` on core paths (contracts, formats, migrations, security), else `medium`. Where the profile's `## Models` lists what goes to which model in this repo, follow it. A task that seems too big for one assignment is sliced narrower, not given more effort.

→ profile `## Models` (its core paths also decide the review's effort in Section 5, delegated or not)

**Each assignment stands on its own** (the subagent does not see this conversation). Always include:
- `worktree_path` (absolute path where all file/git/test operations must happen)
- `main_repo_path` (so the subagent can still read `.claude/workflow.md` if it is untracked/excluded in `.git/info/exclude`)
- Ticket number, ticket type (`standard`/`spike`/`decision`/`design`), the one task, entry points as `path:line`, verifiable acceptance criteria, named TDD seams (`grmlin:tdd` / `grmlin:diagnose`), fixtures, and — only on UI/rendering tasks when the profile defines a screenshot command — the visual check with the screenshot command from profile `## Review` (saving 1–2 screenshots to `/tmp/grmlin-screenshots/<repo>-<nr>/`, **never** inside the worktree).

Do not copy `AGENTS.md`, profile `## Implementer` or the rules of `grmlin:implement` — the subagent reads them itself.

## 5. Implement and commit per task, review once at the end

Task commits are local checkpoints (the PR is squash-merged by default), not a sign-off. **Nothing is pushed and no PR is opened before the review says `ship`.**

1. **Implement and commit, one task after another.** For the tasks you implement yourself, load the skill `grmlin:implement` before the first one and follow it; profile `## Implementer` applies to you there. For each task:
   - Implement it inside `worktree_path` and close it with the skill's task notes block, all of it. The notes feed the PR body and the report, so write them even when nothing went wrong.
   - **Commit the task** inside `worktree_path` (one commit per logical task) when it is `STATUS: done`, its criteria are met and every command of the verification chain passed. `DEVIATIONS` do not block the commit: the final review covers them, and they are named in the PR body and the report.
   - **A task you cannot finish** (`blocked` or `partial`): do not commit it and do not move on. Say what is missing and ask the user.
   - If the code proves the plan wrong, correct the plan and say so; a corrected plan is not a deviation. A change to the scope, to an acceptance criterion or to a decision goes to the user first.
   - **A delegated task** (Section 4) goes to `grmlin:implementer` inside `worktree_path` instead; read its report and commit by the same rule. On `blocked` or `partial`, do not move on: finish the remainder yourself — or, when every task is delegated (`--delegate` or the profile), send it to a **new** `grmlin:implementer` — or escalate to the user if it needs a decision. One implementer at a time, and do not edit in the worktree yourself while it runs: diffs and build caches would collide.
2. **Review — one, always.** After the last task is committed, run `grmlin:change-reviewer` (`model: opus`, effort `high` if the diff touches core paths, else `medium`) with diff scope `origin/<default-branch>...HEAD` against the **whole issue's** acceptance criteria. Pass **only** `worktree_path`, `main_repo_path`, ticket type, diff scope and the acceptance criteria (for a design handoff also `boards_path`) — **never** your reasoning for the plan. The reviewer runs the verification chain itself. You implemented this, so you are the wrong one to judge it: no ticket skips this review, however small.
3. **Act on the verdict:**
   - **`ship`:** Go to Section 6. Do **not** trigger another round for `SHOULD_FIX` items — collect them verbatim (with `path:line`) for the PR body and final report so the user can decide.
   - **`fix-first`:** Fix the reviewer's exact `MUST_FIX` list (with `path:line`) plus any sensible `SHOULD_FIX` items — yourself, or through a **new** `grmlin:implementer` when every task is delegated (`--delegate` or the profile) — commit the fix as its own commit, then run the review again.
   - **Circuit breaker:** If the **same `MUST_FIX` returns a second time**, or after **3 review rounds** without `ship`, **stop and escalate to the user** — that usually signals an ambiguous criterion or wrong slice, not an implementation slip.
   - **`reject`:** Do not patch; return to **Section 3 (Worktree and plan)**, and say in the new plan what happens to the task commits already made (keep, revert or drop — nothing is pushed yet).

→ profile `## Review`

## 6. Push and PR (or spike findings)

- **`standard`, `decision`, `design`:**
  - Commit messages and PR titles default to **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`) unless profile `## Commit and PR` specifies otherwise.
  - Once the review says `ship`: push the branch and open a PR against `<default-branch>`. The PR body ends with `Closes #<nr>` (`Closes <issues_repo>#<nr>` with a central issue repository) — or, when the plan names parts in other repositories, `Refs` instead of `Closes`, and the body names those parts: the issue stays open, and the user closes it once every part is merged. It includes: concise summary, relevant measurements/counts (with basis), what was verified, any unaddressed `SHOULD_FIX` notes (with `path:line`), the **manual/device check as a checkbox list** (ticked on the PR before merge), and for visual/UI tickets a brief note of the verified views and local `/tmp/…` screenshot path (since `gh` cannot upload images directly).
  - If the issue is on a GitHub project, move it to the option that clearly means "in review", if the project has one (same lookup as in Section 1); otherwise leave it. When the plan names parts in other repositories, leave it at "in progress" and say in the report which parts are still open.
  - Check CI status after opening the PR (`gh pr checks <pr> --watch` if workflows exist, or check current status if none/long-running) and include the result in the final report; if a CI check fails, report the failure explicitly instead of claiming success.
  - **Never merge on your own.** Squash-merge only when the user explicitly says so in that moment **and** CI checks are green.
  - **Keep the ticket worktree until after merge** so the user can run device/manual checks or request follow-up fixes. When the user later asks to clean up, leave the worktree and run `"${CLAUDE_PLUGIN_ROOT}/scripts/ticket" rm <nr>` from `main_repo_path`. It removes worktree and branch once the PR is merged and nothing is uncommitted; if it refuses, relay why and pass `--force` only when the user says so.
- **`spike`:**
  - Commit the throwaway harness/results inside the spike worktree so there is a stable local SHA, and do **not** open a PR against `<default-branch>` (do not push unless asked).
  - Post a structured comment to issue `<nr>` (`gh issue comment <nr>`) with the findings, numbers (with counting basis), comparison notes and recommendation — do **not** put local filesystem paths or unpushed local SHAs into the GitHub comment (report those only in Section 7).
  - Keep the spike worktree until the user confirms they have reviewed the results or asks to discard it (`"${CLAUDE_PLUGIN_ROOT}/scripts/ticket" rm <nr> --spike --force` from `main_repo_path`; a spike has no PR, so the script needs `--force`).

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
