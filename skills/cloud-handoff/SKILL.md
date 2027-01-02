---
name: cloud-handoff
description: Hand the tasks of an approved ticket plan to a Claude Code cloud session and take its commits back for verify, review and the PR. Use when the ticket skill runs with --cloud, or resumes a ticket whose branch has a grmlinCloud git config entry; Claude Code only.
---

# cloud-handoff

The tasks are implemented in a Claude Code cloud session, which runs while this machine sleeps; the plan, verify, the review and the PR stay in this session. Its `claude/…` branch is only transport: this ticket branch takes over its commits.
- **Only** for `standard` tickets, and only when the profile's `## Cloud` lets this ticket go there. Without that section, refuse and point to the `setup` skill. The ticket branch must not have commits of its own yet: the cloud starts from its last commit that is on GitHub.
- **The task text** stands on its own, because the cloud session has neither this plugin nor `~/.claude` nor a working `gh`. It holds: the repository; the issue's goal and acceptance criteria verbatim, with what its answers changed (the `ticket` skill's Section 2); the plan's tasks, one commit each; the rules from `AGENTS.md` and the profile's `## Implementer` that the work needs; the verification chain; the profile's `## Verify` with the report block of the skill `verify-change`; the task notes block of the skill `implement`, copied in full; what the profile's `## Cloud` says about the environment. It also holds these rules:
  - Close each task with the task notes block. Commit a task only on `STATUS: done` with the whole chain passing; on `blocked` or `partial`, stop there.
  - Every commit message carries the trailer `Grmlin-Ticket: <nr>` (several issues: the first number).
  - No pull request, no `gh`, no GitHub API that writes (also where `AGENTS.md` asks for issue comments), no other branch. A question for the user makes the task `STATUS: blocked`, with the question in its notes.
  - Push the branch at the end, also when a task stopped.
  - End with the task notes of every task, then `BRANCH`, `COMMITS`, `CHAIN`, the verify report and `PROBLEMS`.

  Save the task text as `task.md` in `<git-dir>/grmlin-cloud/`, where `<git-dir>` is `git rev-parse --absolute-git-dir` in `worktree_path`: it outlasts a reboot and goes with the worktree.
- **Start it** from `worktree_path`. Write the command into `<git-dir>/grmlin-cloud/start.sh`: `claude -n "<repo>#<nr>" --cloud "$(cat "<git-dir>/grmlin-cloud/task.md")"`, the description right after `--cloud`. It needs a terminal; from a tool without one, run it under `script` (macOS and BSD: `script -q <log> sh <start.sh>`; util-linux: `script -q -c 'sh <start.sh>' <log>`), within the tool's own time limit (macOS has no `timeout`). It prints the session's URL and returns within a minute. Then:
  1. Keep the session id with the branch: `git config branch.<branch>.grmlinCloud <session id>`, the `session_…` part of the URL it printed.
  2. With ticket notes, say in the `## Plan` comment that the work runs in the cloud.
  3. Give the user the URL and stop.
- **Coming back** (the ticket resumed, and its branch has `grmlinCloud`; the `ticket` skill has run its Section 0 and read the issue):
  1. Get the plan from `<git-dir>/grmlin-cloud/task.md`, else from the `## Plan` comment on the issue; the acceptance criteria come from the issue, again with what its answers changed. Neither plan found: ask the user. Then run `git fetch origin`.
  2. Where the harness can read the session (Claude Code's remote session tools): if it is still working, say so with its URL and stop; take nothing over before it has ended.
  3. Find the cloud's branch: the one under `refs/remotes/origin/claude/` whose commits since `origin/<default-branch>` carry the trailer (`git log --grep='^Grmlin-Ticket: <nr>$'`, anchored, so that #2 does not match #23). Several: take the newest and name the others in the report. None, and the session has ended: relay its report (a task that stopped before its first commit pushes nothing), then, with the user's yes, drop `grmlinCloud` and hand off again or implement here (the `ticket` skill's Section 5, step 1). Otherwise stop.
  4. Take it over in `worktree_path` with `git merge --ff-only origin/<that branch>`. If that fails, stop and ask.
  5. Read the cloud's report where the harness can read the session (Claude Code's remote session tools), else go by its commits. Its task notes count like your own (the `ticket` skill's Section 5, step 1): a task that is not `done` is not committed; say what is missing and ask the user before you go on.
  6. Drop `grmlinCloud` with `git config --unset`.
  7. Go on with the `ticket` skill's Section 5 from step 2. Verify runs here as usual, the review follows, then Section 6, with this ticket branch as the PR's head. The PR body also carries the cloud's report, and the final report names the `claude/…` branch so the user can delete it.

The profile's `## Cloud` (`.agents/workflow.md`, fallback `.claude/workflow.md`) says which tickets may go to the cloud and what the cloud environment lacks or installs; it wins over this file.
