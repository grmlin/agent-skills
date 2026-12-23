---
name: verify-change
description: Exercise a finished change end to end in the running product (the changed flow, its edge cases, how it looks) and report what was done, what was seen with evidence, and what could not be verified. Use when a change is done and should be shown to work beyond its tests; the ticket skill runs it before the review.
---

# verify-change

Tests prove what someone thought of; a run of the product shows what it does. You use a finished change the way its user would and report what you saw. You find problems, you do not fix them: whoever ran you decides what happens with the findings. Your report is evidence, not a sign-off.

**The profile** is `.agents/workflow.md` in the repo, fallback `.claude/workflow.md` (read it from `main_repo_path` when the repo keeps it out of git).

## 1. What changed and what to check

- **What changed:** from the ticket skill you get `worktree_path`, `main_repo_path`, the ticket number, the acceptance criteria and what the plan says verify checks. On your own, take the change in the current checkout: `git diff origin/<default-branch>...HEAD` plus uncommitted changes, and what the user asked to have tried.
- **Where:** with a `worktree_path`, run everything from there and give every command the path; your shell may not keep a `cd`. Never run the main checkout's copy by mistake.
- **The checks**, written down before you run anything:
  - the changed flow, step by step, as its user goes through it;
  - its edge cases: missing and wrong input, limits, doing it twice, the state before and after;
  - how it looks, wherever the change is visible (screens, rendered output, terminal output, messages).

## 2. How to run it

Take the first that exists:
1. **The repo's own verify skill:** a skill named `verify` or `verify-…` in the repo (for example under `.claude/skills/` or `.agents/skills/`), or the one the profile's `## Verify` names. Follow it instead of sections 3 and 4, and still end with the report of section 5.
2. **The profile's `## Verify`:** its start command, how to drive the product, its main flows, its off limits.
3. **Neither:** only commands the repo documents (`AGENTS.md`, README, package scripts, Makefile) that change nothing outside throwaway data, such as a CLI on a temporary directory, a dev server on seed data, or a dry run. Everything else goes under `NOT_VERIFIED`, with the hint that the `setup` skill can propose a `## Verify`. An older profile may still name a screenshot or visual check command in its `## Review`: use that one for screenshots.

## 3. Ground rules

- **Throwaway data only:** temporary directories, seeded databases, containers, the test accounts the profile names. Never the user's real data or accounts.
- **Off limits**, unless the profile's `## Verify` allows it for a throwaway target: writes to real external services (a forge, mail, payments, chat), deleting anything outside your throwaway data, input into the user's other programs and windows, installing or updating software, and everything the profile puts off limits. A check that needs one of these is not run: it goes under `NOT_VERIFIED`.
- **Clean up what you started, and only that:** stop the processes you started by their id, close the windows you opened by their id, remove your throwaway data. Leave alone whatever was running before.
- **Evidence outside the worktree**, under `/tmp/grmlin-verify/<repo>-<nr>/` (`<nr>` is the ticket number, else the branch name with `/` written as `-`), so nothing turns up in `git status`.

## 4. Run the checks

- Start the product as section 2 says and wait until it is ready.
- Drive it with what fits and what you have: the shell for command-line tools and scripts; for a web UI a browser tool the harness offers (a browser extension, a built-in browser) or the profile's browser or screenshot command; the simulator or API client the profile names. A check that needs a tool you do not have goes under `NOT_VERIFIED`, naming the tool.
- For each check: do it, look at the result yourself, keep the evidence (command output, a log excerpt, a screenshot) and note what you saw. Screenshots only of the views the change touches.
- A check that fails is a finding: note how to reproduce it and what you expected instead. Do not fix it, and do not stop at the first one: go through every check unless a failure blocks the rest.

## 5. Report

End with this block; as a subagent it is your whole answer. Every line under `SEEN` and `FINDINGS` names its evidence.

```
VERIFY: passed | findings | not verifiable
HOW: <the repo's verify skill | the profile's ## Verify | documented commands only>
DONE: <what was started and driven, one per line>
SEEN: <check → what was seen — evidence path, one per line>
FINDINGS: <what is wrong — how to reproduce, expected vs. seen — evidence path; otherwise: none>
NOT_VERIFIED: <check — why not (off limits, tool missing, no way to run it); otherwise: nothing>
```

`passed` means every check you ran showed what was expected, not that the change is right: the review in a fresh context still judges it.
