<!-- profile_version: 2 -->
# Workflow profile

## Repo
`grmlin/agent-skills` — English everywhere.

## Plan
- Plan the version bump in `.claude-plugin/plugin.json` (see `AGENTS.md`).
- A ticket here runs on the installed plugin (the cache copy), not on the texts it changes: a changed command, agent or skill takes effect only after release.
- Manual check:
  - Changed command, agent or skill texts: invoke them in a fresh session that loads the plugin from the worktree (`claude --plugin-dir <worktree_path>`).
  - Changed Rex actions: run them with `rex do …`; it has the shell's `PATH`, the palette only the bare system one, so a passing `rex do` does not prove the palette works.

## Models
- Sonnet: README sync, manifest descriptions, test fixtures.
- Opus `medium`: the other skills and command texts.
- Opus `high` (core paths): `commands/ticket.md`, `agents/*`, `skills/implement`, `scripts/ticket` (its `rm` deletes worktrees and branches).

## Implementer
- Verification chain: see `AGENTS.md`.
- `tests/ticket.test.sh` uses real git in throwaway repositories and fakes only `gh` and the agent; keep it that way.

## Reviewer
- Verification chain: see `AGENTS.md`.
- Check that README, both manifests and the version are consistent with the change.
