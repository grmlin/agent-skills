# agent-skills

The `grmlin` plugin: a GitHub-issue-driven workflow (`/grmlin:ticket`, `/grmlin:issue`, `/grmlin:setup`, `/grmlin:review-pr`), its subagents and skills, the `ticket` script and its Rex actions. Users install it from GitHub, so a change reaches them only after the version bump, the push and `claude plugin update` (README, "Update after a change").

## Layout

- `commands/` — the slash commands.
- `agents/` — the `implementer` and `change-reviewer` subagents.
- `skills/` — `implement`, `design`, `tdd`, `diagnose`; listed in `.claude-plugin/plugin.json`.
- `scripts/ticket` — worktree per issue in plain `git`, `gh` and `sh`; `/grmlin:ticket` calls it too.
- `rex/tickets.lua` — Rex palette actions around `scripts/ticket`.
- `docs/` — the profile format and the issue template that `/grmlin:setup` installs in other repos.
- `tests/ticket.test.sh` — tests for `scripts/ticket`.

## Conventions

- English everywhere: code, texts, commits, issues.
- Bump `version` in `.claude-plugin/plugin.json` with every change that ships.
- Keep the plugin `description` the same in `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.
- Keep the README table and sections in step with the commands, agents, skills and the script.
- `scripts/ticket` stays POSIX `sh`: it runs in any terminal and from Rex with the bare system `PATH`.

## Verification

```sh
sh tests/ticket.test.sh
shellcheck -S warning scripts/ticket tests/ticket.test.sh
luac -p rex/tickets.lua
```
