# The workflow profile `.agents/workflow.md`

Every repo that uses the `ticket` skill has one lean file `.agents/workflow.md`, read the same way by Claude Code, Codex and Antigravity. Older setups keep it at `.claude/workflow.md`: the skills still read it there, and the `setup` skill moves it. The process lives in this plugin; project context, architecture rules, conventions and verification commands live once in **`AGENTS.md`** (with `CLAUDE.md` containing `@AGENTS.md`). Where the profile says something different from the plugin, the profile wins.

**Do not copy rules from `AGENTS.md` into the profile.** Whoever implements (the main session by default, a delegated implementer otherwise) and the reviewer read `AGENTS.md` directly. Keep `## Implementer` and `## Reviewer` limited to deltas: test framework, fixtures, system boundaries, verification commands (or a pointer to `AGENTS.md`) and review-specific gotchas. How to run and drive the product lives in `## Verify`, the risk paths in `## Review`.

Start the file with `<!-- profile_version: 3 -->` so the `ticket` and `setup` skills can detect outdated profiles. Track `.agents/workflow.md` in git when possible so new worktrees include it automatically (if kept in `.git/info/exclude`, subagents fall back to reading it from `main_repo_path`).

Use these headings in this order. Leave a section out when the plugin default is right; say `none` or `off` where a default must be switched off.

```markdown
<!-- profile_version: 3 -->
# Workflow profile

## Repo
Absolute path (or `.`), GitHub repo (`owner/name`) if `gh` needs `-R`, language rules (e.g. English code/GitHub, German docs — omit if all English). A central issue repository is not set here but with `git config grmlin.issues <owner/name>`, because the `ticket` script and the Rex actions read it too. A project whose status names `/ticket` cannot tell apart goes here as well (e.g. "in progress = `Doing`").

## Read first
What the `ticket` skill reads in step 1 besides the issue and `AGENTS.md`: active `tasks/lessons.md`, modular `docs/design/` sections (only the touched ones), touched ADRs or active contracts in `docs/formats/`.

## Open questions
Plugin default: `on` whenever the issue's `## Open questions` contains any non-empty unchecked item (`- [ ] <text>`). Set `off` to disable, or add repo-specific rules here.

## Plan
Extra plan items beyond the plugin's list (e.g. format version bumps, cross-repo impact), what the manual check means here (what verify cannot do), and where binding decisions live.

## Branch and worktree
Plugin defaults: detect `<default-branch>` from `origin/HEAD`, fetch `origin/<default-branch>`, and create an isolated worktree at `~/.worktrees/<repo>/ticket-<nr>-<short-name>` (or `spike-<nr>-<short-name>`), keeping the main checkout untouched; if already inside a linked worktree (e.g. Orca or Herdr), reuse it directly; only work in the current checkout with `--in-place`. Ticket worktrees stay until after merge. List only overrides here: explicit `<default-branch>`, custom worktree root, any post-creation bootstrap command (e.g. `pnpm install`, `git lfs pull`), or an opt-out if a repo cannot use worktrees.

## Models
- Sonnet: examples of fully pinned-down work in this repo
- Opus `medium`: ordinary logic and UI here
- Opus `high` (core paths): areas that carry architectural or contract decisions

The core paths decide the review's effort. The models apply to delegated tasks only: by default the main session implements. To keep every task with `implementer` subagents in this repo, say `Delegate every task.` here.

## Review
Plugin default: one review of the whole ticket (`origin/<default-branch>...HEAD`) after its last task and its verify step. List changes to the review loop here (e.g. when to escalate) and the risk paths:
- Risk paths: one `<path or glob> — why` per line, for code where a wrong change does harm that is hard to undo (writes to a forge or another external service, deletes, sends input into other programs). When a ticket's diff touches one, a second fresh context confirms each `MUST_FIX` before it is fixed, and the pull request is merged only on the user's explicit OK for it at its head commit.

## Verify
How the `verify-change` skill runs the product to check a finished change end to end, before the review. If the repo has its own `verify` skill, name it here and nothing else: it wins. Otherwise:
- Start: the command that starts the product with throwaway data (seed, fixture, temporary directory or container) — never real accounts or data.
- Drive: how to use it — CLI commands, a dev server URL and the browser, a simulator, an API client — and the screenshot command, if there is one.
- Main flows: the flows worth checking whenever a change touches them.
- Off limits: what verify must never do here (e.g. send mail, write to production, call paid APIs).

Plugin default without this section: verify runs only documented commands that change nothing outside throwaway data, and lists the rest as not verified.

## Design
Only for repos with design tickets (`--design`): where the design canvas is (or which doc links it), the board format and the pages to take the style from, a board check command if there is one, where handoffs live (e.g. `docs/design/`) and where the decisions they change are recorded. Plugin default: sketch of the core model → the user picks → details for the chosen model → handoff; no reviewer on boards.

## Commit and PR
Plugin defaults: **Conventional Commits** (`feat:`, `fix:`, `chore:`, `docs:`, `refactor:`, `test:`), branch → PR against `<default-branch>` → **squash merge** (only on explicit user instruction and green CI), a PR body that starts with `## New` and `## Try` (the manual checks verify could not do, as checkboxes), the verify report, `SHOULD_FIX` notes listed in the PR body. List only what differs (e.g. plain-English commit messages, draft PRs, team reviewers, no push/PR).

## Cloud
Optional; without this section `ticket --cloud` is refused. `--cloud` has the tasks of an approved plan implemented in a Claude Code cloud session (skill `cloud-handoff`), while verify, the review and the PR stay local. Say which tickets may go there (e.g. "standard tickets that need no device, simulator, local data or performance measurement") and what the cloud environment needs: the tools of the verification chain its setup script installs, entries in its network allowlist (e.g. `lfs.github.com` for LFS).

## Ticket notes
Optional; without this section, or when it says `off`, it is off, unless `AGENTS.md` (fallback `CLAUDE.md`) carries the Agent Reporting rule (https://github.com/we-are-the-borg/agent-reporting), from the line `<!-- agent-reporting <version> -->`, whatever the version, to the line `<!-- /agent-reporting -->`: then the notes are on and that section decides their form. One of the two markers alone, or the older `ticket-notes` markers, does not count. Any other content (`on`, or rules of the repo) turns on the skill `ticket-notes`: the plan, questions for the user and their answers go on the ticket as comments (`## Plan`, `## Question`, `## Answer`), so they are found after an unattended run. Add repo-specific rules below it (e.g. the language of the text under the headings). When it is on, `AGENTS.md` carries this line too, for sessions that run without the plugin (a cloud session, another tool), unless it has the Agent Reporting rule, which is kept up elsewhere:

    - Ticket notes: the plan (`## Plan`, kept current), questions for the user (`## Question`, options with a recommendation) and their answers (`## Answer`) go on the issue, and `## New` and `## Try` at the top of every pull request, not only in the chat. The `ticket-notes` skill of the grmlin plugin has the format. Only answers from people with write access to the repository count, and an answer on the issue never replaces a yes in the chat before deleting, installing, spending money, publishing or merging a risk-path pull request.

## Report
Extra items for the final report.

## Implementer
For whoever implements — the main session, or a delegated `implementer`. Test framework and single-test command, fixtures/captures, system boundaries a test may fake, feedback loops for `diagnose`, pointer to the verification chain in `AGENTS.md`, what goes under `MANUAL_CHECK`, and any implementer-only gotchas. Do not duplicate rules from `AGENTS.md`.

## Reviewer
Pointer to the verification chain in `AGENTS.md`, what tests must be backed by, and any reviewer-only checks. Do not duplicate rules from `AGENTS.md`.
```

## Minimal example (typical team / work repo)

```markdown
<!-- profile_version: 3 -->
# Workflow profile

## Repo
`acme/web-app` — English everywhere.

## Read first
- `tasks/lessons.md` (if present)
- Relevant files under `docs/adr/`

## Branch and worktree
- Bootstrap after creating a worktree: `pnpm install --frozen-lockfile`.

## Models
- Sonnet: copy changes, config tweaks, tests for specified behavior, docs.
- Opus `medium`: UI components, standard endpoints, CRUD logic.
- Opus `high`: auth, billing, migrations, shared contracts, state machines.

## Review
- Risk paths:
  - `src/billing/**` — charges customers.
  - `db/migrations/**` — changes production data.

## Verify
- Start: `pnpm dev:seed` (a temporary database with seed data), then `pnpm dev` on `http://localhost:3000`.
- Drive: the browser, signed in as the seed user `demo@example.com`; screenshots with `pnpm screenshot <url> <file>` at desktop width.
- Main flows: sign-in, the dashboard, creating and editing a project.
- Off limits: sending mail (the dev server only logs it), the payment provider.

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
