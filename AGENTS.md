# agent-skills

The `grmlin` plugin for Claude Code, Codex and Antigravity: a GitHub-issue-driven workflow (the skills `ticket`, `issue`, `setup`, `review-pr`, and `rex-ticket` to start a ticket in a Rex window), its other skills (among them `verify-change`, which tries a finished change in the running product, `ticket-notes`, which puts the plan and questions on the issue, and `cloud-handoff`, which has a ticket implemented in a Claude Code cloud session) and subagents, the `ticket` script and its Rex actions. Users install it from GitHub, so a change reaches them only after the version bump, the push and each harness's update (README).

## Layout

- `skills/` — every skill, listed in `.claude-plugin/plugin.json` (Codex reads it too; Antigravity finds them itself). The model may invoke every skill but `setup`, which carries `disable-model-invocation: true` (Codex: `allow_implicit_invocation: false` in its `agents/openai.yaml`); so a skill's `description` says when to use it.
- `agents/` — the Claude Code subagents `implementer` and `change-reviewer`, each loading its skill; hidden in Antigravity.
- `.claude-plugin/`, `.antigravity-plugin/` — the manifests.
- `scripts/ticket` — worktree per issue in plain `git`, `gh` and `sh`; `/grmlin:ticket` calls it too.
- `rex/tickets.lua` — Rex palette actions around `scripts/ticket`.
- `docs/` — the profile format and the issue template that `/grmlin:setup` installs in other repos.
- `tests/` — `ticket.test.sh` for `scripts/ticket`, `plugin.test.sh` for what the three harnesses load.

## Conventions

- English everywhere: code, texts, commits, issues.
- Bump `version` in `.claude-plugin/plugin.json` and `.antigravity-plugin/plugin.json` with every change that ships.
- Keep the plugin `description` the same in both manifests and `.claude-plugin/marketplace.json`.
- Skill and agent texts work in all three harnesses: no `$ARGUMENTS`, `${CLAUDE_PLUGIN_ROOT}` or Claude-only tools without a fallback; plugin files are named relative to the skill.
- Keep the README table and sections in step with the skills, agents and the script.
- A skill's body stays under 24000 bytes, which is all Antigravity loads. What only some runs of `ticket` need goes into a skill of its own, with a pointer where it applies (`cloud-handoff`, `spike`, `delegate`, `review-findings`).
- `scripts/ticket` stays POSIX `sh`: it runs in any terminal and from Rex with the bare system `PATH`.

## Verification

```sh
sh tests/ticket.test.sh
sh tests/plugin.test.sh   # runs agy plugin validate when agy is installed
shellcheck -S warning scripts/ticket tests/ticket.test.sh tests/plugin.test.sh
luac -p rex/tickets.lua
```
