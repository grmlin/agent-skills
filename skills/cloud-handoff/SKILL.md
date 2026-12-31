---
name: cloud-handoff
description: Hand the tasks of an approved ticket plan to a Claude Code cloud session and take its commits back for verify, review and the PR. Use when the ticket skill runs with --cloud, or resumes a ticket whose branch has branch.<branch>.grmlinCloud set; Claude Code only.
---

# cloud-handoff

The tasks are implemented in a Claude Code cloud session, which runs while this machine sleeps; the plan, verify, the review and the PR stay in this session. Its `claude/…` branch is only transport: this ticket branch takes over its commits.
- **Only** for `standard` tickets, and only when the profile's `## Cloud` lets this ticket go there. Without that section, refuse and point to the `setup` skill. The ticket branch must not have commits of its own yet: the cloud starts from its last commit that is on GitHub.
- **The task text** stands on its own, because the cloud session has neither this plugin nor `~/.claude` nor a working `gh`. It holds: the repository; the issue's goal and acceptance criteria verbatim; the plan's tasks, one commit each; the rules from `AGENTS.md` and the profile's `## Implementer` that the work needs; the verification chain; the profile's `## Verify` with the report block of the skill `verify-change`; what the profile's `## Cloud` says about the environment. It also holds these rules:
  - Every commit message carries the trailer `Grmlin-Ticket: <nr>`.
  - No pull request, no `gh`, no GitHub API that writes, no other branch.
  - Push the branch once the chain passes.
  - End with a report: `BRANCH`, `COMMITS`, `CHAIN`, `DEVIATIONS`, `LEFT_OUT`, the verify report, `PROBLEMS`.

  Save the task text as `/tmp/grmlin-cloud/<repo>-<nr>/task.md`.
- **Start it** from `worktree_path` with `claude -n "<repo>#<nr>" --cloud "$(cat <task file>)"`, the description right after `--cloud`. It needs a terminal; from a tool without one, run it under `script` with a time limit (macOS and BSD: `script -q <log> claude …`, util-linux: `script -q -c '<command>' <log>`). It prints the session's URL and returns. Then:
  1. Keep the session id with the branch: `git config branch.<branch>.grmlinCloud <session id>`.
  2. With ticket notes, say in the `## Plan` comment that the work runs in the cloud.
  3. Give the user the URL and stop.
- **Coming back** (the ticket resumed, and its branch has `grmlinCloud`):
  1. Run `git fetch origin`.
  2. Find the cloud's branch: the one under `refs/remotes/origin/claude/` whose commits since `origin/<default-branch>` carry `Grmlin-Ticket: <nr>` (`git log --grep`). None yet: say so, with the session's URL, and stop.
  3. Take it over in `worktree_path` with `git merge --ff-only origin/<that branch>`. If that fails, stop and ask.
  4. Read the cloud's report where the harness can read the session (Claude Code's remote session tools), else go by its commits.
  5. Drop `grmlinCloud` with `git config --unset`.
  6. Go on with the `ticket` skill's Section 5 from step 2. Verify runs here as usual, the review follows, then Section 6, with this ticket branch as the PR's head. The PR body also carries the cloud's report, and the final report names the `claude/…` branch so the user can delete it.

The profile's `## Cloud` (`.agents/workflow.md`, fallback `.claude/workflow.md`) says which tickets may go to the cloud and what the cloud environment lacks or installs; it wins over this file.
