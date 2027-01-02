---
name: design
description: The staged flow for a design ticket drawn on a design canvas — a rough sketch of the core model, the user's pick, details only for the chosen model, then the handoff into the repo. Use when the ticket skill runs a ticket of type design, or when building boards or a handoff for one.
---

# Design tickets

A design ticket fails when everything is drawn in full detail on a model the user has not seen yet. So it runs in three stages, and the user's look — not `change-reviewer` — is the gate for the first two. Boards are files: they are built in a `boards_path` **outside the worktree** — a stable one such as `~/.cache/grmlin-design/<repo>-<nr>/`, not `/tmp`, because days can pass between the stages — and you publish them to the canvas. The canvas is the source of truth: if `boards_path` is gone or stale when you come back, export the published boards from the canvas again before going on. Of the ticket skill's Section 5, implementing and committing, the review and acting on its verdict apply only to stage 3; verify does not apply to design tickets.

Days can pass between the stages, so the issue is the record: at every stop, note there which stage was reached and what the user picked. When you come back to the ticket, read that first and continue at that stage instead of planning and sketching again.

## Open questions (ticket skill, Section 2)

Ask in text only what does not depend on seeing it (scope, constraints, binding decisions). A question about look, layout or structure is **not** answered in text — it becomes an alternative on the sketch (stage 1), and its answer is recorded after the user picked, where the ticket skill's Section 2 says. An answer given before anything was drawn is the one most likely to be revised.

## Plan (ticket skill, Section 3)

The plan names: the one core question the sketch must settle (usually the model: what is on screen and how it is arranged), the 2–3 alternatives to draw, the hardest real case from the issue to draw them on, which look/structure questions ride along as alternatives, the detail boards that follow **only after** the pick, the handoff path, and — if the issue's list of things to draw spans more than one theme — which themes this ticket covers and which become follow-up design issues.

## The stages (in place of the ticket skill's Section 5)

- **Stage 1 — sketch.** Build one or two boards (yourself, or delegated as one assignment, ticket skill Section 4) that show **only the core model**, in the 2–3 alternatives from the plan, each on the hardest real case the issue names. Look/structure questions appear as alternatives or on a questions board with your recommendation. Rough is right: no states, keyboard, narrow windows or edge cases yet. Run the profile's board check if there is one, look at the published page yourself, then **stop** — also with `--go` — and give the user the page, what each alternative is, and your recommendation.
- **Stage 2 — details, only for the chosen model.** Draw the remaining boards of this ticket's themes (yourself or delegated, as in stage 1); run the profile's board check if there is one, publish, look at the page yourself, then **stop** for the user's look again. At most **two correction rounds** on the chosen model; after that, stop and escalate instead of drawing a third.
- **Premise change.** If the user rejects the model, or a decision from outside changes a premise mid-ticket, go back to stage 1 with **one** new sketch. Never bolt a board onto the old model, and never redraw the detail boards before the new model is picked. Record the revision in the same place as the pick.
- **Cold read (optional, cheap).** Before a stop, give a fresh subagent (one that does not see this conversation, as for the ticket's review; in Claude Code a general-purpose one with `model: sonnet`; never the change reviewer) only the board files and the issue's goal, and ask what the board shows, how the thing works, and what is unclear, duplicated or contradictory. Fix what it could not explain. It gives no verdict and judges no taste.
- **Stage 3 — handoff.** Once the user accepted the detail boards: make sure the chosen boards, as published, are in `boards_path`; write the handoff and the decision updates in the repo from them; commit; then run the review and act on its verdict (ticket skill, Section 5: the review and acting on its verdict) — the reviewer also gets `boards_path`. A `reject` sends the handoff back to be rewritten, not the ticket back to the sketch. On `ship`, the ticket skill's Section 6.
- **No `change-reviewer` on boards**, and none before the user's first look: it can compare a board with a spec, not tell whether the model is understandable.

## Building boards and writing the handoff

These rules hold for whoever builds — this session, or an `implementer` whose assignment then names `boards_path`, the boards to build or to write the handoff from, and the reference boards to take the style from.

- **Boards:** Build only the boards the plan names, as files in its `boards_path` (outside the worktree), in the canvas's own format and the style of the reference boards it names; follow the `## Design` section of the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`); run its board check if there is one. A sketch-stage board is deliberately rough: show the model on the named case, not every state.
- **Handoff:** Write the handoff and decision updates inside the worktree from the boards in `boards_path` — every state, text and key in the handoff must be on a board; what the boards leave open goes under `LEFT_OUT`, never invented.

## The PR (ticket skill, Section 6)

The PR holds the handoff and decision updates; its body links the canvas page and names the chosen alternative and any follow-up design issues.

→ profile `## Design`
