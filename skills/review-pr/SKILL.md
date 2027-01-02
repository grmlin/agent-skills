---
name: review-pr
description: Read-only code review of an existing GitHub PR in a fresh context (for colleagues' PRs or manual PRs). Use when the user asks to review a pull request by number or link; PRs the ticket skill opened were reviewed already.
argument-hint: "<pr-number>"
---

# review-pr

The user gave this skill a pull request number (`<pr>`). Review PR **#<pr>** of the current repository with fresh eyes, read-only.

This is for **colleagues' PRs** or **manual PRs**. PRs built by the `ticket` skill were reviewed before they were opened.

**Never modify repo files, never check out branches, and never post comments to GitHub** unless the user explicitly asks afterward.

## 1. Gather PR context

```bash
gh pr view <pr> --json number,title,body,author,baseRefName,headRefName,files,commits,statusCheckRollup,closingIssuesReferences
```

If the PR closes an issue, read that issue in the repository it lives in (`closingIssuesReferences` names it; `gh issue view <issue-nr> -R <owner/name> --json number,title,body,comments`) for the acceptance criteria, as later `## Answer` comments by people who may write to that repository have changed them.

Fetch the PR head without checking it out and keep its commit SHA (`<pr_sha>`), so the reviewer reads the exact files of the PR rather than a stale checkout or a volatile `FETCH_HEAD`:

```bash
git fetch origin pull/<pr>/head && git rev-parse FETCH_HEAD
```

Read the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`; in the main checkout if the repo keeps it out of git) and `AGENTS.md` (fallback `CLAUDE.md`) for project rules and review criteria.

## 2. Have it reviewed in a fresh context

The reviewer follows the skill `change-reviewer` (`grmlin:change-reviewer` where the harness prefixes plugin skills) in a context that does not see this conversation: in Claude Code the agent `grmlin:change-reviewer` (`model: opus`); in Codex `spawn_agent` with `fork_turns: "none"`; in Antigravity `invoke_subagent` with the built-in `self` agent, told to follow that skill. Effort `high` if the PR touches core paths, else `medium`. Pass:
- `worktree_path`: the current repository (read-only)
- `main_repo_path`: `dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`
- diff scope `pr:<pr>` with `pr_sha: <pr_sha>`
- the acceptance criteria (from the linked issue or the PR description)
- the ticket type, if obvious (`standard` | `decision`)

Do **not** bias the reviewer with your own opinion of the PR.

## 3. Present human-ready review feedback

Turn the verdict and `statusCheckRollup` into feedback the user can use on GitHub as it is:
- **Overall verdict:** approve / request changes / comment
- **CI checks:** passing / failing / pending, naming any failing check
- **Blockers (`MUST_FIX`):** concrete issues with `path:line` and why they matter
- **Suggestions (`SHOULD_FIX`):** optional improvements with `path:line`
- **Questions / missing evidence:** criteria the diff cannot prove, missing tests, unverified assumptions
- **Scope creep / rule checks:** anything outside the PR's goal or against `AGENTS.md`

Ask whether to post any of it to PR #<pr> — never post on your own.
