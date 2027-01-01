---
name: ticket
description: Plan a GitHub issue, implement it task by task in a worktree, have the result reviewed in a fresh context, and open a PR. Use when the user wants one or more GitHub issues worked on, given by number; it stops for approval after the plan unless --go is given.
argument-hint: "<issue-number>... [--go] [--spike | --decision | --design] [--delegate] [--cloud] [--in-place] [notes…]"
---

# ticket

The user gave this skill an issue number (`<nr>`), or several (see **Several issues** below), and maybe these flags:
- `--go` — skip approval after the plan
- `--spike` — exploration/measurement on a throwaway branch `spike/<nr>-<short-name>`, no TDD dogma, no PR to the default branch; post structured findings to the issue
- `--decision` — ADR, RFC or spec-only ticket; no TDD or code verification chain, focus on evidence and consistency
- `--design` — design ticket drawn on the repo's design canvas, in stages with the user's look as the gate (skill `design`); no app code, no TDD
- `--delegate` — hand every task to an implementer subagent instead of implementing it in this session (Section 4)
- `--cloud` — the tasks run in a Claude Code cloud session (Section 4)
- `--in-place` — work in the current checkout instead of a dedicated git worktree (only when explicitly requested)

Any other text that came with the number is the user's note for this run (a focus, a constraint, a hint): weigh it like a message from the user. It does not lift the approval stop in Section 3 (only `--go` does) or the review in Section 5.

**Several issues.** The numbers at the start, before any flag or note (`12 13 14`), make **one** ticket: one worktree, one branch, one plan, one review, one PR. The first is `<nr>`: it names branch and worktree, as everywhere below. Each step below that reads, asks about, checks or closes "the issue" does so for every issue of the ticket: read each one, ask each one's open questions and record the answers in that issue, move each one's project status, take each one's acceptance criteria (marked `#13: …` in the plan and for the review), and close each one in the PR body. An issue blocked only by another issue of this ticket is not blocked. The ticket has one type: if the issues need different ones, or `--spike` came with several numbers, stop and say to run them separately.

**Rule one: You plan and implement in this session, and you never sign off on your own work.** You have read the code and you hold the plan, so you carry it out and correct it when the code proves it wrong. The check is not yours: every ticket ends with a review in a fresh context that gets the diff and the criteria but never your reasoning.

**Names in this text.** Skills of this plugin are named bare (`implement`, `change-reviewer`); where the harness prefixes plugin skills and agents, as Claude Code and Codex do, they are `grmlin:implement` and so on. `<plugin-root>` is the plugin's own folder, two folders above this skill's folder: the script `<plugin-root>/scripts/ticket` is `../../scripts/ticket` from here; call it by its absolute path. **The profile** is `.agents/workflow.md` in the repo, fallback `.claude/workflow.md`.

**Subagents.** The review (Section 5) and any delegated task (Section 4) run in a fresh context that does not see this conversation:
- **Claude Code:** the agents `grmlin:change-reviewer` and `grmlin:implementer`.
- **Codex:** `spawn_agent` with `fork_turns: "none"` — its default `all` hands over this conversation, and with it your reasoning.
- **Antigravity:** `invoke_subagent` with the built-in `self` agent (not `research`, which has no shell).

Where the agent of that name is missing, the assignment tells the subagent to follow the skill `change-reviewer`, or the rules of `agents/implementer.md` of this plugin (give its absolute path).

## 0. Profile and git preflight

- `main_repo_path` is the main checkout, also when you start inside a linked worktree: `dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`. `<default-branch>` is `origin/HEAD` (fallback `gh repo view`, or the profile's `## Branch and worktree`).
- Read the profile from the repo root (fallback: the same path in `main_repo_path`, where a repo may keep it out of git). Without one, stop and suggest the `setup` skill. Where the profile differs from this file, the profile wins.
- A profile below `<!-- profile_version: 3 -->` still works; say up front in one line what it lacks. v2: `Note: the profile is v2 — verify runs without ## Verify (documented commands only), and no risk paths are set. Run the setup skill when convenient.` v1, without a version line (a legacy `## Branch` stands in for `## Branch and worktree`): `Note: the profile is v1 — plugin defaults apply, verify without ## Verify. Run the setup skill when convenient.` A profile still at `.claude/workflow.md` gets one line too: the setup skill moves it to `.agents/workflow.md`.
- **Where to work.** One worktree per ticket, never nested, never on `<default-branch>`:
  - A worktree for `ticket/<nr>-*` or `spike/<nr>-*` already exists: resume there.
  - You are already inside a linked worktree (started with `ticket <nr>`, by Orca or Herdr): use it. Unrelated uncommitted changes there: **stop and ask**.
  - You are in the main checkout: work in a new worktree (Section 3) and leave the checkout as it is; with `--in-place`, block on its dirty files instead. Fetch `origin <default-branch>` first, so evidence and the worktree start from the current remote base.
- **Ticket notes.** If the profile has a `## Ticket notes` section that is not `off`, or `AGENTS.md` (fallback `CLAUDE.md`) has `<!-- agent-reporting 1 -->`, load the skill `ticket-notes` now: in this run the plan, the open questions and their answers go on the issue as well (Sections 2, 3 and 5), written by this session only.
- **Where the issues live.** `${GRMLIN_ISSUES:-$(git config --get grmlin.issues)}` names a central issue repository (`owner/name`), if the team has one. Then every `gh issue` command of this ticket (here and in the skills it loads) takes `-R <issues_repo>`, and the issue is written `<issues_repo>#<nr>` wherever this repository refers to it (PR body, commits). Code, branch, worktree and PR stay in this repository; the script reads the same setting.
- **Resuming a cloud handoff.** A branch with `grmlinCloud`, however you got here: do Section 1 up to its step 1 (the issue, its status, `AGENTS.md`), then the skill `cloud-handoff`, **Coming back**.

## 1. Read the ticket, determine the type, and gather evidence

```bash
gh issue view <nr> --json number,title,body,labels,state,comments,projectItems
```

If the issue is closed, missing, or blocked by an open issue, stop and say so.

**Project status.** If the issue is on a GitHub project, move it to the status that means it is being worked on, now, before planning. Projects change, so never assume names: read the project's current fields and options and take the one that clearly means "in progress"; if none or several fit, ask the user once. If `gh` lacks the `project` scope (`gh auth refresh -s project`) or is too old for `gh project item-edit --field`, tell the user and go on without the status. Never set a "done" status: merging closes the issue, and the project's own automation takes it from there.

1. Read `AGENTS.md` (fallback `CLAUDE.md`) and only the relevant sections listed in the profile's `## Read first`.
2. Determine the ticket type (`standard` | `spike` | `decision` | `design`) from the flags or the issue's scope; an issue labelled `design`, or one whose result is drawings on the design canvas, is `design`. **For a `design` ticket, load the skill `design` now:** it says what changes in Sections 2, 3, 5 and 6.
3. **Ground truth before questions or plans:**
   - Grep and read the relevant code paths (`path:line`), fixtures, data or docs **before** forming recommendations or plans. Still in the main checkout with `HEAD` behind `origin/<default-branch>`: read files from `origin/<default-branch>` (`git show`) and re-verify `path:line` in the worktree in Section 3.
   - If the issue names concrete objects, data or UI spots, inspect them directly. If concrete cases are needed to understand the problem and are missing, ask for them before asking abstract design questions.
   - **Never recommend an option based on an unverified assumption.** State the counting basis for every number you cite; mark any unmeasured assumption as an assumption.

→ profile `## Read first`

## 2. Clear open questions — default on when items exist

Unless the profile's `## Open questions` sets `off`: if the issue's `## Open questions` section contains a non-empty unchecked item (`- [ ] <text>`; ignore empty template `- [ ]` lines), or a genuine conflict with `AGENTS.md`, design docs, ADRs or contracts comes up:
- Ask every open question **before planning** — also with `--go` — with an evidence-backed recommendation per question. With ticket notes, each one also goes on the issue as a `## Question`, and an `## Answer` there counts like an answer in the chat.
- Record the answers in the issue (`- [x] Question? — Answer`, with ticket notes linking to the question; `gh issue edit <nr> --body-file …`) and update `## Acceptance criteria` in the same edit if an answer changes them.
- Questions that come up while planning are handled the same way. If a question stays open, stop.

## 3. Worktree and plan

**Prepare the worktree first** so every `path:line` in the plan is verified against the exact worktree state. Branch: `ticket/<nr>-<slug>` (`spike/<nr>-<slug>` for spikes); a branch the ticket already has keeps its name.
- **Already inside the ticket's linked worktree:** stay, with its branch checked out.
- **From the main checkout** (unless `--in-place`): create or reuse the worktree with the plugin's script. It fetches `origin`, continues a branch the ticket already has (local or only on `origin`), otherwise cuts a new one from `origin/<default-branch>`, never touches the main checkout, and prints the path — your `worktree_path`:
  ```bash
  <plugin-root>/scripts/ticket <nr> --print    # spike: add --spike; several issues: all numbers, first one first
  ```
  Profile overrides go in as environment: `GRMLIN_WORKTREES=<root>`, `GRMLIN_BASE=<branch>`. If the script fails, stop and report its message — do not rebuild the worktree by hand.

  Then move this session into `worktree_path`: with the harness's worktree tool where it has one (Claude Code: `EnterWorktree`); otherwise use absolute paths inside `worktree_path` for every file and give it to every command. Antigravity can only reach it once it is in the workspace: ask the user to run `/add-dir <worktree_path>`, or to start the ticket inside the worktree instead (`ticket <nr> agy`). Run the profile's worktree bootstrap command, if any.
- **`--in-place`:** create or switch to the branch in the current checkout.

→ profile `## Branch and worktree` (fallback: `## Branch`)

Then write the plan for the ticket type, verified inside `worktree_path`. Keep it as short as the ticket allows — a change to one or two files needs the entry points, the exact change and the verification command. What the plan must make clear:
- **`standard`:** entry points (`path:line`); verifiable acceptance criteria (the ticket's checklist is the lower bound, vague items rephrased verifiably); the tasks (one commit each) and which, if any, are delegated (Section 4); TDD seams (`tdd`) or the diagnosis loop (`diagnose`) for bugs, flakes and slowdowns; what `verify-change` will check (the changed flow, its edge cases, the views it touches) and the manual check that remains for what verify cannot do, or explicitly none; blockers or conflicts with existing decisions; and, if the ticket also needs other repositories, which part is this one's (each other part is its own ticket run in that repository).
- **`spike`:** the measurement question, throwaway variants/harness, exact counting basis or screenshot protocol, and no PR to `<default-branch>`.
- **`decision`:** the decision question, options with evidence/measurements, the target doc/ADR path.

→ profile `## Plan`

With ticket notes, post the plan's short form as the `## Plan` comment now, also with `--go`; without `--go`, add a `## Question` whether it fits.

Then **stop and wait for approval** — unless `--go` was passed. With ticket notes, an approving `## Answer` on the issue counts like an approval in the chat.

## 4. Delegation — the exception

Implement in this session by default: a subagent starts cold, reads the same files again and hands back a summary. Delegate a task to an implementer subagent only when one of these holds, and say which in the plan:

- **`--delegate` was passed**, or the profile says to delegate: then every task is delegated.
- **Bulk work you do not need in your context:** fully pinned-down work with a lot of output and no judgment (mass renames, generated fixtures, entering many texts, a set of design boards).
- **Context is the limit:** the ticket is long enough that this session has already compacted or soon will; delegate the remaining tasks that stand on their own.

**Models.** In Claude Code, pass `model: sonnet` for fully pinned-down work with no judgment in it; otherwise pass no model (the implementer then runs on the session's model) and pass effort `high` on core paths (contracts, formats, migrations, security), else `medium`. In Codex and Antigravity, keep the session's model and set only the effort where the harness takes one. Where the profile's `## Models` lists what goes to which model, follow it. A task that seems too big for one assignment is sliced narrower, not given more effort.

→ profile `## Models` (its core paths also decide the review's effort in Section 5, delegated or not)

**Cloud (`--cloud`).** Claude Code only (elsewhere say so; implement here only if the user agrees). After the plan's approval (`--go`: right after the plan), follow the skill `cloud-handoff`.

**Each assignment stands on its own.** Always include `worktree_path` (where all file, git and test work happens), `main_repo_path` (to read a profile the repo keeps out of git), the ticket number and type, the one task, entry points as `path:line`, verifiable acceptance criteria, named TDD seams, and fixtures. Do not copy `AGENTS.md`, the profile's `## Implementer` or the rules of `implement`: the subagent reads them itself.

## 5. Implement and commit per task, verify, review once at the end

Task commits are local checkpoints (the PR is squash-merged by default), not a sign-off. **Nothing is pushed and no PR is opened before the review says `ship`** (only `--cloud` pushes its own `claude/…` branch earlier). With ticket notes, keep the `## Plan` comment current: tick off each step once done, change it when the plan changes, and when you stop or escalate, say there where it stands and what blocks it.

1. **Implement and commit, one task after another.** For the tasks you implement yourself, load the skill `implement` before the first one and follow it; the profile's `## Implementer` applies to you there. For each task:
   - Implement it inside `worktree_path` and close it with the skill's task notes block, all of it. The notes feed the PR body and the report, so write them even when nothing went wrong.
   - **Commit the task** inside `worktree_path` (one commit per logical task) when it is `STATUS: done`, its criteria are met and every command of the verification chain passed. `DEVIATIONS` do not block the commit: the final review covers them, and they are named in the PR body and the report.
   - **A task you cannot finish** (`blocked` or `partial`): do not commit it and do not move on. Say what is missing and ask the user.
   - If the code proves the plan wrong, correct the plan and say so; a corrected plan is not a deviation. A change to the scope, to an acceptance criterion or to a decision goes to the user first.
   - **A delegated task** goes to an implementer subagent inside `worktree_path` instead; read its report and commit by the same rule. On `blocked` or `partial`, do not move on: finish the remainder yourself — or, when every task is delegated, send it to a **new** implementer — or escalate to the user if it needs a decision. One implementer at a time, and do not edit in the worktree yourself while it runs: diffs and build caches would collide.
2. **Verify — `standard` tickets only.** After the last task is committed, load the skill `verify-change` and run it in this session, with `worktree_path`, `main_repo_path`, the ticket number, the acceptance criteria and what the plan says verify checks. `spike`, `decision` and `design` tickets skip this step.
   - **`FINDINGS`:** fix them like a task (the skill `implement`, a commit of their own), then verify again. The same finding a second time, or a third verify round that still has findings, stops the ticket: escalate to the user, as with the circuit breaker below.
   - **`NOT_VERIFIED`:** these, with the plan's remaining manual check, are the PR body's `## Try`.
   - The verify report and its evidence paths go into the PR body and the report (Sections 6 and 7), **never** to the reviewer: it judges the diff on its own.
3. **Review — one, always.** After verify (other ticket types: after the last task commit), have the change reviewed in a fresh context (Subagents, above): in Claude Code `grmlin:change-reviewer` with `model: opus`; in Codex and Antigravity the session's model. Effort `high` if the diff touches core paths, else `medium`. The diff scope is `origin/<default-branch>...HEAD`, against the **whole issue's** acceptance criteria (every issue's, with several). Pass **only** `worktree_path`, `main_repo_path`, the ticket type, the diff scope and the acceptance criteria (for a design handoff also `boards_path`) — **never** your reasoning for the plan. The reviewer runs the verification chain itself. You implemented this, so you are the wrong one to judge it: no ticket skips this review, however small.
4. **Act on the verdict:**
   - **`ship`:** Go to Section 6. Do **not** trigger another round for `SHOULD_FIX` items — collect them verbatim (with `path:line`) for the PR body and the report so the user can decide.
   - **`fix-first` on a risk path — confirm first:** when the diff touches a risk path of the profile's `## Review` (`git diff --name-only origin/<default-branch>...HEAD` against that list), have the `MUST_FIX` list confirmed before you fix anything, in another fresh context: `change-reviewer` again, effort `high`, given only `worktree_path`, `main_repo_path`, the ticket type, the diff scope, the acceptance criteria and the `MUST_FIX` lines, to confirm or reject each. Go on with the confirmed ones as below. A rejected one goes to the PR body and the report as `SHOULD_FIX`, with both reasons; when all are rejected, the verdict counts as `ship`. The confirmation is not a review round; a rejected `MUST_FIX` that a later review raises again goes to the user, like the circuit breaker.
   - **`fix-first`:** Fix the reviewer's exact `MUST_FIX` list (on a risk path: the confirmed ones) plus any sensible `SHOULD_FIX` items — yourself, or through a **new** implementer when every task is delegated — commit the fix as its own commit, then review again. On a `standard` ticket whose fix changes behaviour, verify again first (the verify step above, same limits); the PR body names the commit verify last ran on.
   - **Circuit breaker:** If the **same `MUST_FIX` returns a second time**, or after **3 review rounds** without `ship`, **stop and escalate to the user** — that usually signals an ambiguous criterion or a wrong slice, not an implementation slip.
   - **`reject`:** Do not patch; return to **Section 3**, and say in the new plan what happens to the task commits already made (keep, revert or drop — nothing is pushed yet).

→ profile `## Review`

## 6. Push and PR (or spike findings)

- **`standard`, `decision`, `design`:**
  - Commit messages and PR titles default to **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`) unless the profile's `## Commit and PR` says otherwise.
  - Once the review says `ship`: push the branch and open a PR against `<default-branch>`. The PR body ends with `Closes #<nr>` (`Closes <issues_repo>#<nr>` with a central issue repository; with several issues one such line each, since GitHub closes only an issue its own keyword names) — or, when the plan names parts in other repositories, `Refs` instead, and the body names those parts: the issue stays open until the user closes it once every part is merged. The body starts with `## New` (one to three sentences on what one can now do or see, a picture where there is something to see, known weaknesses in one sentence; nothing visible changed: say so) and `## Try` (the **manual check as a checkbox list**, holding only what verify could not do and the plan's remaining manual check, each with where, what to do and what to watch for; ticked on the PR before merge; nothing left: `none`), with or without ticket notes. Then: a concise summary, measurements/counts (with basis), what was verified, with verify's report (what was done and seen; screenshots attached with `gh pr create --body-file /tmp/grmlin-verify/<repo>-<nr>/pr-body.md --attach '/tmp/grmlin-verify/<repo>-<nr>/<file>.png#<alt text>'` and referenced in that body file as `![<alt text>](./<file>.png)`, relative to the body file's folder, which `gh` rewrites to the upload; other evidence as its `/tmp/grmlin-verify/…` path), unaddressed `SHOULD_FIX` notes (with `path:line`), and, when the diff touches risk paths, a line that names them.
  - If the issue is on a GitHub project, move it to the option that clearly means "in review", if there is one (as in Section 1). With parts in other repositories, leave it "in progress" and say in the report which parts are still open.
  - Check CI after opening the PR (`gh pr checks <pr> --watch` if workflows exist) and put the result in the report; a failing check is reported as such, never as success.
  - **Never merge on your own.** Squash-merge only when the user says so in that moment **and** CI is green. A pull request that touches risk paths needs the user's explicit OK for that pull request at its head commit: name the commit when you ask; a standing permission to merge green pull requests does not cover it, and a commit pushed after the OK needs a new one.
  - **Keep the worktree until after merge** for manual checks and follow-up fixes. When the user later asks to clean up, leave the worktree and run `<plugin-root>/scripts/ticket rm <nr>` (the first number only) from `main_repo_path`: it removes worktree and branch once the PR is merged and nothing is uncommitted; if it refuses, relay why and pass `--force` only when the user says so.
- **`spike`:**
  - Commit the throwaway harness/results in the spike worktree for a stable local SHA; no PR against `<default-branch>`, no push unless asked.
  - Post a structured comment to issue `<nr>` (`gh issue comment <nr>`) with the findings, numbers (with counting basis), comparison notes and recommendation — no local paths or unpushed SHAs in it (those go in the report).
  - Keep the spike worktree until the user has reviewed the results or asks to discard it (`<plugin-root>/scripts/ticket rm <nr> --spike --force` from `main_repo_path`; a spike has no PR, so the script needs `--force`).

→ profile `## Commit and PR`

## 7. Report

Briefly report:
- What changed and the ticket type used (with several issues: what changed for each)
- Verification chain result, verify's report (with its evidence paths), reviewer verdict(s) (on risk paths: which `MUST_FIX` were confirmed or rejected), and PR CI status
- Commit SHAs, `worktree_path`, and PR link (or spike comment link + local spike branch)
- Manual check still for the user: what verify could not do (if any)
- **`SHOULD_FIX` items** left unaddressed on `ship` (each with `path:line` and a 1-line reason, so the user can decide)
- **`LEFT_OUT`** — what was noticed and deliberately left alone (most important part)

→ profile `## Report`
