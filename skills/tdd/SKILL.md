---
name: tdd
description: Test-first discipline — red → green → tidy new code in vertical slices at named seams. Use when implementing or fixing behavior a test can pin down, or when a plan or assignment names TDD seams.
---

# Test-first

`AGENTS.md` (fallback `CLAUDE.md`) and the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`), section `## Implementer`, name the test framework, fixtures and system boundaries. Where they are more specific, they win.

## The loop

1. **Pick one seam** — the public interface where the behavior is observable. Use the seams the plan or assignment names. Without one, name the seam before writing the test.
2. **One test, one behavior.** Run it and watch it fail **for the expected reason**: the assertion, or the missing API you are about to add — not an unrelated error.
3. **The least code that turns it green.** Nothing for the next test, no speculative options.
4. **Tidy only the new code.** Once green, clean up duplication or awkwardness in the code you just wrote and re-run the test. Never refactor existing, unrelated code — report that under `LEFT_OUT` instead.
5. **Next behavior**, back to 1. Run affected tests every cycle, the full relevant suite once at the end.

## Rules

- **Vertical, not horizontal.** Never write all tests first and then all code — bulk tests verify imagined behavior. Each test answers to what the previous cycle taught you.
- **Only at named seams.** If a behavior has no seam you can reach from outside, report that instead of testing internals.
- **Through the interface, both ways.** Arrange and verify through the public interface, not through a side channel (reading storage directly, inspecting private state).
- **Independent expected values.** A literal, a worked example, the spec, a captured fixture — never a value recomputed the way the code computes it.
- **Mock only at system boundaries:** clock, randomness, file system, network, processes, OS APIs. Never your own types. Inject the boundary instead of reaching for globals.
- **Names say what, not how:** `finishedTurnNotifiesAfterThreshold`, not `callsNotifierOnce`.

## Red flags — fix the test, not the code

- It would still pass with the new behavior removed.
- It breaks on a refactor that keeps the behavior.
- It asserts call counts or call order of your own collaborators.
- Its expected value is computed, not written down.
- It needs a sleep to pass (inject the clock instead).
