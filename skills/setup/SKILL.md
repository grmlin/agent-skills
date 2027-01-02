---
name: setup
description: Audit, set up or migrate a repository to the current grmlin workflow standard (v3)
argument-hint: "[--audit-only] [--in-place]"
disable-model-invocation: true
---

# setup

Audit the current repository against the `grmlin` v3 workflow standard and either onboard it from scratch or migrate it cleanly on a branch + PR. Flags the user may give this skill:
- `--audit-only` — report findings and stop without changing files
- `--in-place` — work in the current checkout instead of a dedicated worktree

**The profile** is `.agents/workflow.md`; `.claude/workflow.md` is where older setups put it. Reference files of this plugin, two folders above this skill's folder (read them before writing the profile or the issue template):
- Profile format & example: `../../docs/workflow-profile.md`
- Canonical issue template: `../../docs/templates/ticket.md`

Skills of this plugin are named bare here (`ticket`); where the harness prefixes plugin skills, as Claude Code and Codex do, it is `grmlin:ticket`.

## 1. Audit the repository

Inspect the repo (read-only) against these checks:

1. **Repo baseline (team and solo repos):**
   - Default branch: `origin/HEAD` (fallback: `gh repo view --json defaultBranchRef`).
   - Existing commit convention, from the last ~20 subjects (Conventional Commits vs. plain sentences vs. ticket prefix), so the profile only sets an override when the repo differs from Conventional Commits.
   - Where the issues live: if this repository has issues turned off (`gh repo view --json hasIssuesEnabled`) or the team keeps them in one central repository, plan the local setting `git config grmlin.issues <owner/name>` (outside the PR; for a whole workspace the `includeIf` form in the plugin's README). The issue template (check 5) then belongs in that central repository, not here. If the issues sit on a GitHub project, check that `gh auth status` lists the `project` scope (else: `gh auth refresh -s project`).
   - Where the profile is and whether git tracks it (`git check-ignore -v <path>`). A profile at `.claude/workflow.md` moves to `.agents/workflow.md` (`git mv` when tracked). A profile kept out of git (`.git/info/exclude`) is flagged explicitly so the user decides whether to start tracking it or keep it local in the main checkout (untracked files are not in new worktrees; the `ticket` script copies an ignored profile into them).
2. **Single source of truth (`AGENTS.md` + `CLAUDE.md`):**
   - Does `AGENTS.md` exist and stay concise (target ≤ 100 lines, not counting an Agent Reporting section, see check 3: overview, architecture rules, conventions, verification commands)?
   - Does `CLAUDE.md` contain solely `@AGENTS.md`?
   - If both exist with divergent content (e.g. stale `AGENTS.md`, newer `CLAUDE.md`), flag the exact drift and plan to consolidate into `AGENTS.md` + `@AGENTS.md` in `CLAUDE.md`.
   - Flag sentences in `AGENTS.md`, `CLAUDE.md` or `.claude/README.md` that restate how the plugin works (who plans, who implements, who reviews — e.g. "the orchestrator writes no code" or "delegates to the implementer"): they drift with every plugin release and read as project rules. Plan to replace them with a pointer to the `ticket` skill. The ticket notes line and an Agent Reporting section (both in check 3) are the exception: they are there for sessions without the plugin.
3. **Workflow profile:**
   - Check the profile against `../../docs/workflow-profile.md`: `<!-- profile_version: 3 -->` and the v3 headings (`Repo`, `Read first`, `Open questions`, `Plan`, `Branch and worktree`, `Models`, `Review`, `Verify`, `Design` (only for repos with design tickets), `Commit and PR`, `Cloud` (optional), `Ticket notes` (optional), `Report`, `Implementer`, `Reviewer` — omitting sections where the plugin default applies).
   - Flag any project rules duplicated from `AGENTS.md` inside `## Implementer` or `## Reviewer` so they can be stripped to deltas only.
   - **`## Verify`** (how the skill `verify-change` runs the product before the review): if the repo has its own `verify` skill, the section only names it. Otherwise propose it from what the repo shows: how the product starts (package scripts, Makefile, compose files, README), seed data or fixtures for throwaway data, how it is driven (CLI, dev server and browser, simulator, API client), a screenshot command, the main flows. Ask the user for what cannot be found, above all what is off limits; never guess that. A visual or screenshot check in an older profile's `## Review` moves into `## Verify`.
   - **Risk paths** (a list in `## Review`): propose the paths whose code writes to a forge or another external service, deletes, or sends input into other programs, found by searching the code for such calls, each with why. The user confirms the list; a repo without such code has none.
   - **`## Cloud`** (the skill `cloud-handoff`: `ticket --cloud` implements in a Claude Code cloud session): optional, and `--cloud` is refused without it. Ask whether tickets here should run in the cloud; if so, propose which may go (not those needing a device, simulator, local data or measurements) and which tools of the verification chain the cloud environment's setup script must install, and ask for the rest.
   - **`## Ticket notes`** (the skill `ticket-notes`: plan, questions and answers on the ticket, for sessions that run unattended): optional and off without the section. Propose it as a question, never switched on without the user's yes: do sessions here run unattended (at night, in the cloud), and should the plan and questions then go on the ticket? When it is on, `AGENTS.md` needs the line that `../../docs/workflow-profile.md` gives under `## Ticket notes`; plan it if it is missing. The Agent Reporting rule is a section of `AGENTS.md` (fallback `CLAUDE.md`) from the line `<!-- agent-reporting <version> -->`, whatever the version, to the line `<!-- /agent-reporting -->`. It is kept up elsewhere: leave it as it is and add no line beside it; ticket notes follow it then, even without `## Ticket notes`. One of the two markers alone, or a section between the older `ticket-notes` markers, is not the rule: flag it, and propose replacing it with the current `rule.md` of https://github.com/we-are-the-borg/agent-reporting; never repair it on your own.
   - **Design tickets:** check whether the repo draws its designs on a design canvas — a canvas link in the docs (e.g. `docs/design/README.md`), issues labelled `design` (`gh issue list --label design --state all --limit 5`), or a rule such as "design comes from …" in `AGENTS.md` or the profile. If it does and `## Design` is missing, propose the section filled from what you found (the canvas link or the doc that holds it, the pages to take the style from, a board check command if one exists, where handoffs and the decisions they change live), and ask the user for what cannot be found instead of guessing. If it does not, leave the section out.
4. **Stale duplicate agent definitions:**
   - Flag local `.claude/commands/ticket.md`, `.claude/agents/implementer.md`, `.claude/agents/change-reviewer.md`, or outdated `.codex/agents/*.toml` copies that drift from the plugin.
5. **GitHub issue template:**
   - Check `.github/ISSUE_TEMPLATE/ticket.md` against `../../docs/templates/ticket.md` (`Goal`, `Context / Evidence`, `Acceptance criteria`, `Open questions`, `Depends on`).
6. **Context-budget & hygiene checks (advisory, never auto-deleted without approval):**
   - `tasks/todo.md`: if it mirrors GitHub issues or requires bookkeeping PRs, recommend retiring/archiving it in favor of GitHub Milestones + parent tracking issues + PR bodies.
   - `tasks/lessons.md`: if over ~30 lines, flag lessons already codified in tests/CI/CLI or covered by this plugin (e.g. evidence before questions, counting basis, visual self-check) for pruning.
   - Monolithic design docs (e.g. `docs/design.md` > ~20 KB): suggest splitting into thematic files under `docs/design/` with a short index, keeping present state only (history lives in Git and ADRs).
   - Superseded contract specs (e.g. `docs/formats/` with many historical versions): suggest moving superseded versions to `docs/formats/archive/`.
   - **Orphaned or squash-merged worktrees** (`git worktree list`: legacy in-repo `.claude/worktrees/` and `~/.worktrees/<repo>/`). `git branch --merged` misses squash merges, so check each worktree's branch on GitHub (`gh pr list --head <branch> --state merged`) and report merged or stale ones for cleanup (`git worktree remove` + `git branch -D`).

## 2. Present the migration / setup plan

Present a concise checklist grouped into:
- **Core v3 setup** (files to create/update: `AGENTS.md`, `CLAUDE.md`, the profile at `.agents/workflow.md` (moved from `.claude/workflow.md` if it is there), `.github/ISSUE_TEMPLATE/ticket.md`, removing stale plugin copies, detected default branch & commit convention)
- **Optional hygiene cleanups** (lessons pruning, retiring `tasks/todo.md`, archiving superseded specs, removing merged/stale worktrees)

If `--audit-only` was passed, stop here. Otherwise **wait for the user's confirmation** on which items to apply.

## 3. Apply on a branch and open a PR

1. **Work on branch `chore/setup-grmlin-workflow`, never on `<default-branch>`:**
   - Inside a linked worktree (e.g. Orca / Herdr): stay in it (stop if it has unrelated dirty changes) and switch to the branch.
   - In the main checkout (and without `--in-place`): fetch `origin <default-branch>` and create `~/.worktrees/<repo>/chore-setup-grmlin-workflow` on the branch from `origin/<default-branch>` (or on the existing branch). Move the session there: with the harness's worktree tool where it has one (Claude Code: `EnterWorktree`), otherwise with absolute paths inside it for every file and command.
   - Exception: if the user chose to keep the profile out of git, write that untracked file in the main checkout rather than in a throwaway worktree.
2. Apply the approved changes cleanly:
   - Consolidate canonical rules/commands into `AGENTS.md` (preserving every real project rule and verification command).
   - Set `CLAUDE.md` to `@AGENTS.md`.
   - Write a lean `.agents/workflow.md` matching `../../docs/workflow-profile.md` (starting with `<!-- profile_version: 3 -->`, deltas only — never copy rules from `AGENTS.md`); move an existing `.claude/workflow.md` there first, so its history follows.
   - With `## Ticket notes` on, add its line to `AGENTS.md`, word for word from `../../docs/workflow-profile.md`, unless `AGENTS.md` has the Agent Reporting rule (check 3).
   - Create `.github/ISSUE_TEMPLATE/ticket.md` from `../../docs/templates/ticket.md` if approved.
   - Apply any approved optional cleanups (including removing confirmed merged/stale worktrees).
3. Run the repo's relevant checks (e.g. linters/CI checks if affected) and review `git diff` to make sure no project rule or command was lost during consolidation.
4. Commit matching the repo's commit convention (default Conventional Commits: `chore: migrate workflow setup to grmlin v3` or `chore: set up grmlin v3 workflow`), push, and open a PR against `<default-branch>` (respecting any explicit `no push / no PR` rule in the profile). Never merge on your own; keep the worktree until after merge.
