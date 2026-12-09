# The workflow profile `.agents/workflow.md`

Every repo that uses the `ticket` skill has one lean file `.agents/workflow.md`, read the same way by Claude Code, Codex and Antigravity. Older setups keep it at `.claude/workflow.md`: the skills still read it there, and the `setup` skill moves it. The process lives in this plugin; project context, architecture rules, conventions and verification commands live once in **`AGENTS.md`** (with `CLAUDE.md` containing `@AGENTS.md`). Where the profile says something different from the plugin, the profile wins.

**Do not copy rules from `AGENTS.md` into the profile.** Whoever implements (the main session by default, a delegated implementer otherwise) and the reviewer read `AGENTS.md` directly. Keep `## Implementer` and `## Reviewer` limited to deltas: test framework, fixtures, system boundaries, verification commands (or a pointer to `AGENTS.md`) and review-specific gotchas. The visual check command lives in `## Review`.

Start the file with `<!-- profile_version: 2 -->` so the `ticket` and `setup` skills can detect outdated profiles. Track `.agents/workflow.md` in git when possible so new worktrees include it automatically (if kept in `.git/info/exclude`, subagents fall back to reading it from `main_repo_path`).

Use these headings in this order. Leave a section out when the plugin default is right; say `none` or `off` where a default must be switched off.

```markdown
<!-- profile_version: 2 -->
# Workflow profile

## Repo
Absolute path (or `.`), GitHub repo (`owner/name`) if `gh` needs `-R`, language rules (e.g. English code/GitHub, German docs — omit if all English). A central issue repository is not set here but with `git config grmlin.issues <owner/name>`, because the `ticket` script and the Rex actions read it too. A project whose status names `/ticket` cannot tell apart goes here as well (e.g. "in progress = `Doing`").

## Read first
What the `ticket` skill reads in step 1 besides the issue and `AGENTS.md`: active `tasks/lessons.md`, modular `docs/design/` sections (only the touched ones), touched ADRs or active contracts in `docs/formats/`.

## Open questions
Plugin default: `on` whenever the issue's `## Open questions` contains any non-empty unchecked item (`- [ ] <text>`). Set `off` to disable, or add repo-specific rules here.

## Plan
Extra plan items beyond the plugin's list (e.g. format version bumps, cross-repo impact), what the manual/device check means here, and where binding decisions live.

## Branch and worktree
Plugin defaults: detect `<default-branch>` from `origin/HEAD`, fetch `origin/<default-branch>`, and create an isolated worktree at `~/.worktrees/<repo>/ticket-<nr>-<short-name>` (or `spike-<nr>-<short-name>`), keeping the main checkout untouched; if already inside a linked worktree (e.g. Orca or Herdr), reuse it directly; only work in the current checkout with `--in-place`. Ticket worktrees stay until after merge. List only overrides here: explicit `<default-branch>`, custom worktree root, any post-creation bootstrap command (e.g. `pnpm install`, `git lfs pull`), or an opt-out if a repo cannot use worktrees.

## Models
- Sonnet: examples of fully pinned-down work in this repo
- Opus `medium`: ordinary logic and UI here
- Opus `high` (core paths): areas that carry architectural or contract decisions

The core paths decide the review's effort. The models apply to delegated tasks only: by default the main session implements. To keep every task with `implementer` subagents in this repo, say `Delegate every task.` here.

## Review
Plugin default: one review of the whole ticket (`origin/<default-branch>...HEAD`) after its last task. List changes to the review loop here (e.g. when to escalate) and the optional scoped visual check:
- Visual check command (if available), run **only** on tickets that change visible UI or rendering, limited to 1–2 targeted screenshots saved outside the worktree (e.g. `/tmp/grmlin-screenshots/…`) so they never pollute `git status`. Note the verified views and local path in the PR body.

## Design
Only for repos with design tickets (`--design`): where the design canvas is (or which doc links it), the board format and the pages to take the style from, a board check command if there is one, where handoffs live (e.g. `docs/design/`) and where the decisions they change are recorded. Plugin default: sketch of the core model → the user picks → details for the chosen model → handoff; no reviewer on boards.

## Commit and PR
Plugin defaults: **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`), branch → PR against `<default-branch>` → **squash merge** (only on explicit user instruction and green CI), manual/device checks as checkboxes in the PR test plan, `SHOULD_FIX` notes listed in the PR body. List only what differs (e.g. plain-English commit messages, draft PRs, team reviewers, no push/PR).

## Report
Extra items for the final report.

## Implementer
For whoever implements — the main session, or a delegated `implementer`. Test framework and single-test command, fixtures/captures, system boundaries a test may fake, feedback loops for `diagnose`, pointer to the verification chain in `AGENTS.md`, what goes under `MANUAL_CHECK`, and any implementer-only gotchas. Do not duplicate rules from `AGENTS.md`.

## Reviewer
Pointer to the verification chain in `AGENTS.md`, what tests must be backed by, and any reviewer-only checks. Do not duplicate rules from `AGENTS.md`.
```

## Minimal example (typical team / work repo)

```markdown
<!-- profile_version: 2 -->
# Workflow profile

## Repo
`acme/web-app` — English everywhere.

## Read first
- `tasks/lessons.md` (if present)
- Relevant files under `docs/adr/`

## Plan
- Manual check: verify the affected flow in the local dev server (or explicitly none).

## Branch and worktree
- Bootstrap after creating a worktree: `pnpm install --frozen-lockfile`.

## Models
- Sonnet: copy changes, config tweaks, tests for specified behavior, docs.
- Opus `medium`: UI components, standard endpoints, CRUD logic.
- Opus `high`: auth, billing, migrations, shared contracts, state machines.

## Review
- Visual check (UI changes only): capture 1–2 targeted Playwright screenshots of the affected view to `/tmp/grmlin-screenshots/` at desktop width, inspect them, and note the verified views in the PR description.

## Commit and PR
- Open PRs as draft when a colleague's review is needed before merge.

## Implementer
- Verification chain: see `AGENTS.md` (`pnpm check`).
- Single test: `pnpm test <file>`.
- Fake only HTTP clients, clock and filesystem; never internal modules.

## Reviewer
- Verification chain: see `AGENTS.md` (`pnpm check`).
- Reject tests that mock internal services or assert implementation details.
```
