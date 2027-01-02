---
name: review-findings
description: What to do when a ticket's review does not say ship — have MUST_FIX findings on risk paths confirmed first, fix, review again, and what a reject means. Use when the review the ticket skill commissioned returned fix-first or reject, before changing anything.
---

# Acting on a review that does not say `ship`

You are in the `ticket` skill, Section 5, step 4. Its circuit breaker holds throughout: it says when to stop and escalate to the user.

## `fix-first`

1. **On a risk path, confirm first.** When the diff touches a risk path of the profile's `## Review` (`git diff --name-only origin/<default-branch>...HEAD` against that list), have the `MUST_FIX` list confirmed before you fix anything, in another fresh context: `change-reviewer` again, started as for the review, effort `high`, given only `worktree_path`, `main_repo_path`, the ticket type, the diff scope, the acceptance criteria and the `MUST_FIX` lines, to confirm or reject each.
   - Go on with the confirmed ones.
   - A rejected one goes to the PR body and the report as `SHOULD_FIX`, with both reasons. When all are rejected, the verdict counts as `ship`.
   - The confirmation is not a review round. A rejected `MUST_FIX` that a later review raises again goes to the user, like the circuit breaker.
2. **Fix** the reviewer's exact `MUST_FIX` list (on a risk path: the confirmed ones) plus any sensible `SHOULD_FIX` items — yourself, or through a **new** implementer when every task is delegated (skill `delegate`) — and commit the fix as its own commit.
3. **Verify again first** on a `standard` ticket whose fix changes behaviour (the `ticket` skill's Section 5, step 2, same limits); the PR body names the commit verify last ran on.
4. **Review again** (step 3 there).

## `reject`

Do not patch; return to the `ticket` skill's **Section 3**, and say in the new plan what happens to the task commits already made (keep, revert or drop — nothing is pushed yet). On a design ticket only the handoff is written again (skill `design`, stage 3).

→ profile `## Review`
