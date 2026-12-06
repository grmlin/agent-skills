---
description: Audit, set up or migrate a repository to the current grmlin workflow standard (v2)
argument-hint: [--audit-only]
---

# /setup

Audit the current repository against the `grmlin` v2 workflow standard and either onboard it from scratch or migrate it cleanly on a branch + PR. With `--audit-only`, report findings and stop without changing files.

## 1. Audit the repository

Inspect the repo (read-only) against these checks:

1. **Single source of truth (`AGENTS.md` + `CLAUDE.md`):**
   - Does `AGENTS.md` exist and stay concise (target ≤ 100 lines: overview, architecture rules, conventions, verification commands)?
   - Does `CLAUDE.md` contain solely `@AGENTS.md`?
   - If both exist with divergent content (e.g. stale `AGENTS.md`, newer `CLAUDE.md`), flag the exact drift and plan to consolidate into `AGENTS.md` + `@AGENTS.md` in `CLAUDE.md`.
2. **Workflow profile (`.claude/workflow.md`):**
   - Does `.claude/workflow.md` exist with `<!-- profile_version: 2 -->`?
   - Does it use the v2 headings (`Repo`, `Read first`, `Open questions`, `Plan`, `Branch and worktree`, `Models`, `Review`, `Commit and PR`, `Report`, `Implementer`, `Reviewer` — omitting sections where the plugin default applies)?
   - Flag any project rules duplicated from `AGENTS.md` inside `## Implementer` or `## Reviewer` so they can be stripped to deltas only.
   - Check whether `## Review` specifies an optional scoped visual/screenshot check (only if the repo has a UI/render target and an automated screenshot command; 1–2 screenshots on UI/visual tickets only).
3. **Stale duplicate agent definitions:**
   - Flag local `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md`, or outdated `.codex/agents/*.toml` copies that drift from the plugin.
4. **GitHub issue template:**
   - Check `.github/ISSUE_TEMPLATE/ticket.md` for the five standard sections (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`).
5. **Context-budget & hygiene checks (advisory, never auto-deleted without approval):**
   - `tasks/todo.md`: if it mirrors GitHub issues or requires bookkeeping PRs, recommend retiring/archiving it in favor of GitHub Milestones + parent tracking issues + PR bodies.
   - `tasks/lessons.md`: if over ~30 lines, flag lessons already codified in tests/CI/CLI or covered by the `grmlin` v2 plugin (e.g. evidence before questions, counting basis, visual self-check) for pruning.
   - Monolithic design docs (e.g. `docs/design.md` > ~20 KB): suggest splitting into thematic files under `docs/design/` with a short index, keeping present state only (history lives in Git and ADRs).
   - Superseded contract specs (e.g. `docs/formats/` with many historical versions): suggest moving superseded versions to `docs/formats/archive/`.
   - Orphaned or merged worktrees (`git worktree list`, legacy in-repo `.claude/worktrees/`, or stale worktrees under `~/.worktrees/<repo>/`): report any merged or stale worktrees for cleanup.

## 2. Present the migration / setup plan

Present a concise checklist grouped into:
- **Core v2 setup** (files to create/update: `AGENTS.md`, `CLAUDE.md`, `.claude/workflow.md`, `.github/ISSUE_TEMPLATE/ticket.md`, removing stale plugin copies)
- **Optional hygiene cleanups** (lessons pruning, retiring `tasks/todo.md`, archiving superseded specs, pruning stale worktrees)

If `--audit-only` was passed, stop here. Otherwise **wait for the user's confirmation** on which items to apply.

## 3. Apply on a branch and open a PR

1. **Use a worktree by default** (never commit directly to `main`):
   - If already inside a linked worktree (e.g. Orca / Herdr), stay in it (check `git status --porcelain`; stop if unrelated dirty changes exist) and switch to branch `chore/setup-grmlin-workflow`.
   - If in the main checkout, create a worktree at `~/.worktrees/<repo>/chore-setup-grmlin-workflow` on branch `chore/setup-grmlin-workflow`, leaving the main checkout untouched.
2. Apply the approved changes cleanly:
   - Consolidate canonical rules/commands into `AGENTS.md` (preserving every real project rule and verification command).
   - Set `CLAUDE.md` to `@AGENTS.md`.
   - Write a lean `.claude/workflow.md` starting with `<!-- profile_version: 2 -->` (only process/model/test/PR deltas — never copy rules from `AGENTS.md`).
   - Create `.github/ISSUE_TEMPLATE/ticket.md` using the template below if approved.
   - Apply any approved optional cleanups.
3. Run the repo's relevant checks (e.g. linters/CI checks if affected) and review `git diff` to make sure no project rule or command was accidentally lost during consolidation.
4. Commit with Conventional Commits (`chore: migrate workflow setup to grmlin v2` or `chore: set up grmlin v2 workflow`), push, and open a PR for the user to review and squash-merge. Never merge on your own; keep the worktree until after merge.

## Reference templates

### `.github/ISSUE_TEMPLATE/ticket.md`

```markdown
---
name: Ticket
about: Structured issue for /grmlin:ticket (feature, bug, spike or decision)
title: ""
labels: ""
assignees: ""
---

## Goal
<!-- What changes for the user, developer or system? 2–4 sentences. -->

## Context / Evidence
<!-- Concrete examples, affected path:line, repro command, counts with basis, or links to ADRs/design docs. -->

## Acceptance criteria
- [ ] <!-- Verifiable, observable criterion -->

## Open questions
<!-- Genuine decisions for the user. Remove this section if nothing is open. -->
- [ ]

## Depends on
<!-- e.g. Blocked by #123 — remove this section if none. -->
```
