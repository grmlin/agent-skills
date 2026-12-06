---
description: Read-only code review of an existing GitHub PR using change-reviewer (for colleagues' PRs or manual PRs)
argument-hint: <pr-number>
---

# /review-pr

Perform a fresh-eyes, read-only review of GitHub PR **#$1** in the current repo.

This command is for **colleagues' PRs** or **manual PRs**. It is **not** needed for PRs already built with `/grmlin:ticket` (those were reviewed task-by-task before committing).

**Never modify repo files, never check out branches, and never post comments to GitHub** unless the user explicitly asks afterward.

## 1. Gather PR context

```bash
gh pr view $1 --json number,title,body,author,baseRefName,headRefName,files,commits,statusCheckRollup,closingIssuesReferences
```

If the PR links to a closing issue, read that issue as well (`gh issue view <issue-nr> --json number,title,body,comments`) to extract the acceptance criteria.

Read `.claude/workflow.md` (if present) and `AGENTS.md` (fallback `CLAUDE.md`) for project rules and review criteria.

## 2. Delegate to `grmlin:change-reviewer`

Invoke `grmlin:change-reviewer` (`model: opus`, effort `high` if the PR touches core paths, else `medium`) with:
- Repo path
- Diff scope: `pr:$1` (the reviewer fetches `gh pr diff $1` and reads surrounding files as needed; it does **not** run local tests unless the PR branch is already checked out cleanly)
- The acceptance criteria (from the linked issue or PR description)
- Ticket type (if obvious: `standard` | `small` | `decision`)

Do **not** bias the reviewer with your own opinion of the PR.

## 3. Present human-ready review feedback

Translate the reviewer's verdict into concise, constructive feedback the user can directly use on GitHub:
- **Overall verdict:** approve / request changes / comment
- **Blockers (`MUST_FIX`):** concrete issues with `path:line` and why they matter
- **Suggestions (`SHOULD_FIX`):** optional improvements with `path:line`
- **Questions / Missing evidence:** criteria that could not be verified from the diff, missing tests, or unverified assumptions
- **Scope creep / Rule checks:** anything outside the PR's stated goal or violating `AGENTS.md`

Ask if the user wants any of the comments posted to PR #$1 — never post automatically.
