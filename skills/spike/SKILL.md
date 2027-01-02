---
name: spike
description: How a spike ticket runs — a measurement or exploration on a throwaway branch, with its findings posted to the issue instead of a pull request. Use when the ticket skill runs a ticket of type spike.
---

# Spike tickets

A spike answers a question with measurements; its code is thrown away. It runs by the `ticket` skill on the branch `spike/<nr>-<slug>`, worktree, approval of the plan and review included; verify is skipped. What differs:

## Plan (ticket skill, Section 3)

The plan names the measurement question, the throwaway variants or harness, the exact counting basis or screenshot protocol, and that there is no PR to `<default-branch>`.

## Findings (in place of the ticket skill's Section 6)

- Commit the throwaway harness/results in the spike worktree for a stable local SHA; no PR against `<default-branch>`, no push unless asked.
- Post a structured comment to issue `<nr>` (`gh issue comment <nr>`, with `-R <issues_repo>` where the issues live in a central repository) with the findings, numbers (with counting basis), comparison notes and recommendation — no local paths or unpushed SHAs in it (those go in the report).
- Keep the spike worktree until the user has reviewed the results or asks to discard it (`<plugin-root>/scripts/ticket rm <nr> --spike --force` from `main_repo_path`; `<plugin-root>` is two folders above this skill's folder; a spike has no PR, so the script needs `--force`).

Then the ticket skill's Section 7.
