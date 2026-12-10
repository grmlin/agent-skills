---
name: diagnose
description: Diagnosis loop for bugs, flaky tests, visual defects and performance regressions — build a red feedback loop first, then hypothesize, then fix test-first. Use when something is broken, failing, flaky or slow and the cause is not obvious.
---

# Diagnose

`AGENTS.md` (fallback `CLAUDE.md`) and the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`), section `## Implementer`, name the concrete feedback loops available in this repo. Where they are more specific, they win. Skip a phase only with a stated reason.

## 1. Build a feedback loop — this is the skill

Everything after this is mechanical. Spend disproportionate effort here. Roughly in this order:

1. A **failing test** at a seam that reaches the bug.
2. **Replay a captured input** — event log, payload, fixture — through the code path in isolation.
3. A **CLI or script run** with a fixture input, diffed against a known-good output.
4. A **visual / UI snapshot loop** — one command that reproducibly captures 1–2 targeted screenshots or DOM/render dumps of the affected view (saved outside the worktree, e.g. `/tmp/…`) so you can inspect the visible defect directly, and turn it into an automated assertion if possible.
5. A **throwaway harness** that drives only the affected part with one call.
6. A **differential loop**: the same input through the old and the new version, or two configurations.
7. A **bisect script** when the bug appeared between two known states (`git bisect run`).
8. A **stress loop** for flaky bugs: repeat, parallelize, narrow timing windows until the failure rate is high enough to debug.
9. **Human in the loop**, last resort: exact steps for the person, exactly what they report back.

**Done when** there is **one command** you have already run, that:

- drives the real code path and reproduces **the reported symptom**, not a nearby one (automated red exit code for loops 1–3 and 5–8; reproducible snapshot showing the defect for loop 4),
- gives the same verdict every run (flaky: a stable, high failure rate),
- runs in seconds,
- runs without a human (except loop 9; loop 4 needs visual inspection by the agent).

If you catch yourself building a theory from reading code before this command exists, stop. If no loop can be built, stop and say what you tried and what is missing: a capture, access to an environment, permission for temporary instrumentation.

## 2. Reproduce and minimize

Run the loop and see it fail. Then cut inputs, steps and configuration one at a time, re-running after each cut, until every remaining part is needed for the failure.

## 3. Hypothesize

Write down **3–5 ranked, falsifiable hypotheses** before testing any: "If X is the cause, then changing Y makes the bug disappear." A hypothesis without a prediction is a guess — sharpen it or drop it. If someone is around, show the list; they may re-rank it instantly.

## 4. Instrument

Every probe tests one prediction; change one variable at a time. Prefer a debugger, then targeted logs at the boundaries that tell hypotheses apart — never "log everything". Tag every debug log with one unique prefix (`[DEBUG-a4f2]`) so a single grep removes them.

Performance: measure a baseline first, then bisect. No fix before a number.

## 5. Fix, test first

Turn the minimized repro into a failing test **at a seam that exercises the real bug pattern**, watch it fail, fix, watch it pass, then re-run the original loop from phase 1. If no such seam exists, that is a finding: report it instead of writing a shallow test that gives false confidence.

## 6. Clean up and report

- The original loop is green.
- The regression test passes, or the missing seam is reported.
- No `[DEBUG-…]` left (`grep` the prefix), throwaway harnesses deleted.
- The report states the confirmed cause and what would have prevented the bug — as a suggestion, not as a change.
