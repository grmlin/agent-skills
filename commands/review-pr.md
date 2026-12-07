---
description: Read-only code review of an existing GitHub PR using change-reviewer (for colleagues' PRs or manual PRs)
argument-hint: <pr-number>
---

# /review-pr

Parse **$ARGUMENTS**: the numeric token is the GitHub PR number (`<pr>`).

Perform a fresh-eyes, read-only review of GitHub PR **#<pr>** in the current repo.

This command is for **colleagues' PRs** or **manual PRs**. It is **not** needed for PRs already built with `/grmlin:ticket` (those were already reviewed before the PR was opened).

**Never modify repo files, never check out branches, and never post comments to GitHub** unless the user explicitly asks afterward.

## 1. Gather PR context

```bash
gh pr view <pr> --json number,title,body,author,baseRefName,headRefName,files,commits,statusCheckRollup,closingIssuesReferences
```

If the PR links to a closing issue, read that issue as well, in the repository it lives in (`gh issue view <issue-nr> -R <owner/name> --json number,title,body,comments`; `closingIssuesReferences` names the repository) to extract the acceptance criteria.

Fetch the PR head ref without checking it out and capture its immutable commit SHA (`<pr_sha>`) so the reviewer reads exact surrounding file contents at the PR's commit (not a stale local checkout or volatile `FETCH_HEAD`):

```bash
git fetch origin pull/<pr>/head
git rev-parse FETCH_HEAD
```

Read `.claude/workflow.md` (if present, falling back to `$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")/.claude/workflow.md`) and `AGENTS.md` (fallback `CLAUDE.md`) for project rules and review criteria.

## 2. Delegate to `grmlin:change-reviewer`

Invoke `grmlin:change-reviewer` (`model: opus`, effort `high` if the PR touches core paths, else `medium`) with:
- `worktree_path` (the current repo path, read-only)
- `main_repo_path` (`dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`)
- Diff scope: `pr:<pr>` and `pr_sha: <pr_sha>` (inspects `gh pr diff <pr>` and reads surrounding files via `git show <pr_sha>:<path>`)
- The acceptance criteria (from the linked issue or PR description)
- Ticket type (if obvious: `standard` | `decision`)

Do **not** bias the reviewer with your own opinion of the PR.

## 3. Present human-ready review feedback

Translate the reviewer's verdict and `statusCheckRollup` into concise, constructive feedback the user can directly use on GitHub:
- **Overall verdict:** approve / request changes / comment
- **CI checks:** passing / failing / pending (from `statusCheckRollup`, naming any failing check)
- **Blockers (`MUST_FIX`):** concrete issues with `path:line` and why they matter
- **Suggestions (`SHOULD_FIX`):** optional improvements with `path:line`
- **Questions / Missing evidence:** criteria that could not be verified from the diff, missing tests, or unverified assumptions
- **Scope creep / Rule checks:** anything outside the PR's stated goal or violating `AGENTS.md`

Ask if the user wants any of the comments posted to PR #<pr> — never post automatically.
