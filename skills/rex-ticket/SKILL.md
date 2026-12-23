---
name: rex-ticket
description: "Start a ticket in a new Rex window with a coding agent in its worktree, the window the Rex action \"Ticket: Start…\" opens, without its palette dialog. Use when the user, in a Rex terminal, wants a ticket started in a window of its own instead of in this session."
argument-hint: "<issue-number>... [--spike] [--agent claude|codex|agy] [prompt…]"
---

# rex-ticket

Open a new window in this Rex session in which a coding agent runs the `ticket` skill in the ticket's worktree. It is the window the Rex action *Ticket: Start…* opens, started from here, so the user writes the prompt in this session instead of in the palette's dialog. That is all this skill does: do not read the issue, plan or work on the ticket in this session.

**Names in this text.** `<plugin-root>` is the plugin's own folder, two folders above this skill's folder: `../../rex/tickets.lua` and `../../scripts/ticket` from here. Call both by their absolute paths.

## 1. Read the arguments

- **Issues:** the numbers at the start (`12 13 14`, `#12`). Several make one ticket of several issues; the first one names it. No number: ask for it and do nothing until you have one.
- **`--spike`:** a spike, for one number only.
- **`--agent claude|codex|agy`:** the agent in the new window. Without it, the one this session runs in: Claude Code `claude`, Codex `codex`, Antigravity `agy`.
- **Prompt:** all other text, exactly as the user wrote it, flags of the `ticket` skill like `--go` included. It may be empty.

## 2. Check for Rex

Run `printenv REX_SERVER`. Empty: this session does not run in Rex, so stop and tell the user to start the ticket in a terminal instead, where the agent then runs: `ticket <numbers> [--prompt '<prompt>'] [<agent>]`.

## 3. Open the window

From this session's working directory, which is inside the repository:

```bash
rex do <plugin-root>/rex/tickets.lua --action ticket_start \
  nr='<numbers, separated by spaces>' agent=<agent> prompt='<prompt>' \
  dir="$PWD" ticket=<plugin-root>/scripts/ticket
```

- A spike: `--action ticket_spike`.
- No prompt: leave out `prompt=…`.
- Every value is one shell word: put it in single quotes and write each `'` inside it as `'\''`.
- This file form never shows a dialog. **Never** call the action by its registered name (`rex do ticket_start …`): that one shows refusals as a dialog in the Rex app and waits until the user closes it.

What comes back:
- **The new window** (JSON with `window_id`): the ticket runs there now.
- **`Error: …`**: the `ticket` script refused (a closed or unknown issue, a number that is part of another ticket, a spike with several numbers, …). Relay the message as it is. Do not retry with other arguments and do not build the worktree or the window by hand.
- **No connection to the Rex server**, as can happen in Codex's sandbox: ask to run the same command outside the sandbox.

## 4. Report

One line: the window's label (`#<first number> <repo>`), the agent and the prompt, if any.
