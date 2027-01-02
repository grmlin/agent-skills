<!-- profile_version: 3 -->
# Workflow profile

## Repo
`grmlin/agent-skills` — English everywhere.

## Plan
- Plan the version bump in both manifests (see `AGENTS.md`).
- A ticket here runs on the installed plugin (the cache copy), not on the texts it changes: a changed skill or agent takes effect only after release.
- Manual check: what verify cannot do here, typically a changed skill's first real run after release, and the Rex palette itself (it runs with the bare system `PATH`).

## Models
- Sonnet: README sync, manifest descriptions, test fixtures.
- Opus `medium`: the other skills.
- Opus `high` (core paths): `skills/ticket` and its parts `skills/spike`, `skills/delegate`, `skills/review-findings`, `skills/change-reviewer`, `skills/implement`, `agents/*`, the manifests, `scripts/ticket` (its `rm` deletes worktrees and branches).

## Review
- Risk paths:
  - `scripts/ticket` — `rm` deletes worktrees and branches.
  - `rex/tickets.lua` — opens and closes windows in the user's Rex app.
  - `skills/ticket/` — pushes branches, opens pull requests, merges.
  - `skills/spike/`, `skills/delegate/`, `skills/review-findings/` — parts of it: a spike's forced removal, who commits, the confirmation on risk paths.
  - `skills/setup/` — pushes a branch and opens a pull request in other repositories.
  - `skills/rex-ticket/` — opens windows in the user's Rex app.

## Verify
- Start: throwaway repositories as `tests/ticket.test.sh` builds them (a bare `origin` and a clone in a temporary directory). A local branch with `git config branch.<branch>.grmlinIssues` stands in for a ticket without asking GitHub.
- Drive:
  - The worktree's `scripts/ticket` in those repositories.
  - Rex actions in file form, on the worktree's script: `rex do <worktree_path>/rex/tickets.lua --action <name> … dir=<throwaway repository> ticket=<worktree_path>/scripts/ticket dry=true`; without `dir=` they work on the focused terminal's repository, without `ticket=` they run the installed `ticket`. A real window only with the agent `sh`, closed afterwards by its full window ID. The actions take the `PATH` of the login shell either way, so this does not reproduce the palette, which stays a manual check.
  - Skill and agent texts: `claude -p --plugin-dir <worktree_path>` in a throwaway directory, asked which grmlin skills and agents it sees and how a changed one describes itself; never let it run a skill.
- Main flows: start, resume and remove a ticket; a ticket of several issues; the Rex start action.
- Off limits: GitHub writes on real repositories (issues, comments, pushes, pull requests); registered Rex actions (`rex do <name>` shows dialogs in the user's app and waits); `rex window close` with a bare number, which is a tab position; `ticket rm` outside throwaway repositories; installing or updating the plugin.

## Implementer
- Verification chain: see `AGENTS.md`.
- `tests/ticket.test.sh` uses real git in throwaway repositories and fakes only `gh` and the agent; keep it that way.

## Reviewer
- Verification chain: see `AGENTS.md`.
- Check that README, both manifests and the version are consistent with the change.
