---
description: Audit, set up or migrate a repository to the current grmlin workflow standard (v2)
argument-hint: [--audit-only] [--in-place]
---

# /setup

Audit the current repository against the `grmlin` v2 workflow standard and either onboard it from scratch or migrate it cleanly on a branch + PR. Flags in **$ARGUMENTS**:
- `--audit-only` — report findings and stop without changing files
- `--in-place` — work in the current checkout instead of a dedicated worktree

Reference files bundled with this plugin (read them before writing `.claude/workflow.md` or `.github/ISSUE_TEMPLATE/ticket.md`):
- Profile format & example: `${CLAUDE_PLUGIN_ROOT}/docs/workflow-profile.md`
- Canonical issue template: `${CLAUDE_PLUGIN_ROOT}/docs/templates/ticket.md`

## 1. Audit the repository

Inspect the repo (read-only) against these checks:

1. **Repo baseline (auto-detect for team & solo repos):**
   - Default branch: `git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|^origin/||'` (fallback: `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`).
   - Existing commit convention: inspect `git log --format=%s -20` (Conventional Commits vs. plain sentences vs. ticket prefix) so `.claude/workflow.md` only sets an override when the repo differs from Conventional Commits.
   - Where the issues live: if this repository has issues turned off (`gh repo view --json hasIssuesEnabled`) or the team keeps them in one central repository, plan the local setting `git config grmlin.issues <owner/name>` (outside the PR; for a whole workspace the `includeIf` form in the plugin's README). The issue template (check 5) then belongs in that central repository, not here. If the issues sit on a GitHub project, check that `gh auth status` lists the `project` scope (else: `gh auth refresh -s project`).
   - Check whether `.claude/workflow.md` is tracked or ignored/excluded (`git check-ignore -v .claude/workflow.md`). If it is excluded in `.git/info/exclude`, flag this explicitly so the user decides whether to start tracking it or keep it local in the main checkout (untracked files are not copied into new worktrees).
2. **Single source of truth (`AGENTS.md` + `CLAUDE.md`):**
   - Does `AGENTS.md` exist and stay concise (target ≤ 100 lines: overview, architecture rules, conventions, verification commands)?
   - Does `CLAUDE.md` contain solely `@AGENTS.md`?
   - If both exist with divergent content (e.g. stale `AGENTS.md`, newer `CLAUDE.md`), flag the exact drift and plan to consolidate into `AGENTS.md` + `@AGENTS.md` in `CLAUDE.md`.
   - Flag sentences in `AGENTS.md`, `CLAUDE.md` or `.claude/README.md` that restate how the plugin works (who plans, who implements, who reviews — e.g. "the orchestrator writes no code" or "delegates to `grmlin:implementer`"): they drift with every plugin release and read as project rules. Plan to replace them with a pointer to `/grmlin:ticket`.
3. **Workflow profile (`.claude/workflow.md`):**
   - Read `${CLAUDE_PLUGIN_ROOT}/docs/workflow-profile.md` and check `.claude/workflow.md` for `<!-- profile_version: 2 -->` and the v2 headings (`Repo`, `Read first`, `Open questions`, `Plan`, `Branch and worktree`, `Models`, `Review`, `Design` (only for repos with design tickets), `Commit and PR`, `Report`, `Implementer`, `Reviewer` — omitting sections where the plugin default applies).
   - Flag any project rules duplicated from `AGENTS.md` inside `## Implementer` or `## Reviewer` so they can be stripped to deltas only.
   - Check whether `## Review` specifies an optional scoped visual/screenshot check (only if the repo has a UI/render target and an automated screenshot command; 1–2 screenshots saved to `/tmp/…`, UI/visual tickets only).
   - **Design tickets:** check whether the repo draws its designs on a design canvas — a canvas link in the docs (e.g. `docs/design/README.md`), issues labelled `design` (`gh issue list --label design --state all --limit 5`), or a rule such as "design comes from …" in `AGENTS.md` or the profile. If it does and `## Design` is missing, propose the section filled from what you found (the canvas link or the doc that holds it, the pages to take the style from, a board check command if one exists, where handoffs and the decisions they change live), and ask the user for what cannot be found instead of guessing. If it does not, leave the section out.
4. **Stale duplicate agent definitions:**
   - Flag local `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md`, or outdated `.codex/agents/*.toml` copies that drift from the plugin.
5. **GitHub issue template:**
   - Check `.github/ISSUE_TEMPLATE/ticket.md` against `${CLAUDE_PLUGIN_ROOT}/docs/templates/ticket.md` (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`).
6. **Context-budget & hygiene checks (advisory, never auto-deleted without approval):**
   - `tasks/todo.md`: if it mirrors GitHub issues or requires bookkeeping PRs, recommend retiring/archiving it in favor of GitHub Milestones + parent tracking issues + PR bodies.
   - `tasks/lessons.md`: if over ~30 lines, flag lessons already codified in tests/CI/CLI or covered by the `grmlin` v2 plugin (e.g. evidence before questions, counting basis, visual self-check) for pruning.
   - Monolithic design docs (e.g. `docs/design.md` > ~20 KB): suggest splitting into thematic files under `docs/design/` with a short index, keeping present state only (history lives in Git and ADRs).
   - Superseded contract specs (e.g. `docs/formats/` with many historical versions): suggest moving superseded versions to `docs/formats/archive/`.
   - **Orphaned or squash-merged worktrees:** inspect `git worktree list` (legacy in-repo `.claude/worktrees/` and `~/.worktrees/<repo>/`). Because `git branch --merged` does not detect squash merges, check each worktree's branch against GitHub via `gh pr list --head <branch> --state merged --json number,mergedAt` and report merged or stale worktrees for cleanup (`git worktree remove` + `git branch -D`).

## 2. Present the migration / setup plan

Present a concise checklist grouped into:
- **Core v2 setup** (files to create/update: `AGENTS.md`, `CLAUDE.md`, `.claude/workflow.md`, `.github/ISSUE_TEMPLATE/ticket.md`, removing stale plugin copies, detected default branch & commit convention)
- **Optional hygiene cleanups** (lessons pruning, retiring `tasks/todo.md`, archiving superseded specs, removing merged/stale worktrees)

If `--audit-only` was passed, stop here. Otherwise **wait for the user's confirmation** on which items to apply.

## 3. Apply on a branch and open a PR

1. **Use a worktree by default** (never commit directly to `<default-branch>`):
   - Resolve `main_repo_path=$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")` and detect linked worktree via `git rev-parse --path-format=absolute --git-dir` vs. `--git-common-dir`.
   - If already inside a linked worktree (e.g. Orca / Herdr), stay in it (stop if unrelated dirty changes exist) and switch to branch `chore/setup-grmlin-workflow`.
   - If in the main checkout (and `--in-place` was not passed): run `git fetch origin <default-branch>` and create `~/.worktrees/<repo>/chore-setup-grmlin-workflow` (using `git worktree add -b chore/setup-grmlin-workflow … origin/<default-branch>`, or without `-b` if the branch already exists locally without a worktree). Load the `EnterWorktree` tool (if deferred) and enter the new worktree.
   - Exception: if the user chose to keep `.claude/workflow.md` untracked in `.git/info/exclude`, write that untracked file in `$main_repo_path` rather than in a throwaway worktree.
2. Apply the approved changes cleanly:
   - Consolidate canonical rules/commands into `AGENTS.md` (preserving every real project rule and verification command).
   - Set `CLAUDE.md` to `@AGENTS.md`.
   - Write a lean `.claude/workflow.md` matching `${CLAUDE_PLUGIN_ROOT}/docs/workflow-profile.md` (starting with `<!-- profile_version: 2 -->`, deltas only — never copy rules from `AGENTS.md`).
   - Create `.github/ISSUE_TEMPLATE/ticket.md` from `${CLAUDE_PLUGIN_ROOT}/docs/templates/ticket.md` if approved.
   - Apply any approved optional cleanups (including removing confirmed merged/stale worktrees).
3. Run the repo's relevant checks (e.g. linters/CI checks if affected) and review `git diff` to make sure no project rule or command was accidentally lost during consolidation.
4. Commit matching the repo's commit convention (default Conventional Commits: `chore: migrate workflow setup to grmlin v2` or `chore: set up grmlin v2 workflow`), push, and open a PR against `<default-branch>` (respecting any explicit `no push / no PR` rule in the repo profile). Never merge on your own; keep the worktree until after merge.
