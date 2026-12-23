---
name: issue
description: Draft and create a well-structured GitHub issue grounded in code or data evidence. Use when the user wants a bug, feature or task written up as a GitHub issue; it shows the draft before creating it.
argument-hint: "[short idea or problem description]"
---

# issue

Turn what the user gave this skill (or the topic of the current conversation) into a clean, verifiable GitHub issue, grounded in the actual repo.

## 1. Read context and gather evidence

1. Read the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`, if present) and `AGENTS.md` (fallback `CLAUDE.md`) for repo conventions, language rules and GitHub repo (`owner/name`). If the team keeps its issues in one central repository (`echo "${GRMLIN_ISSUES:-$(git config --get grmlin.issues)}"` prints `owner/name`), every `gh issue` command below takes `-R <that repo>`, and the draft names in `## Context / Evidence` which repositories the change touches.
2. Check existing open issues briefly (`gh issue list --limit 30 --json number,title,milestone,labels`) to avoid duplicates and see active milestones or parent tracking issues.
3. **Inspect before drafting:** Grep/read the affected code, data or docs so `## Context / Evidence` cites real `path:line`, object IDs, commands or counts (with counting basis).
4. If the problem depends on concrete examples (e.g. a specific UI spot, bug repro, or map object) that are not yet known, **ask the user for concrete cases first** before drafting.

## 2. Draft the issue

Use the standard five-section structure (omit empty `Open questions` or `Depends on` sections rather than leaving placeholders):

```markdown
## Goal
<2–4 sentences: what changes for the user, developer or system.>

## Context / Evidence
<Concrete examples, affected path:line, repro command, counts with basis, or links to ADRs/design docs.>

## Acceptance criteria
- [ ] <Verifiable, observable criterion>

## Open questions
- [ ] <Genuine decision for the user — with a brief hint of options if helpful>

## Depends on
- Blocked by #<nr>
```

For a **design issue** (its result is drawings on the design canvas): name the one core question the first sketch must settle and the hardest real case to draw it on; keep the list of things to draw to one theme and propose follow-up design issues for the rest; and put look, layout or structure questions under `## Open questions` marked `(decide on the sketch)` — they are answered on drawings, not in text.

Also propose:
- **Title** (matching repo language rules — English on GitHub unless the profile says otherwise)
- **Suggested ticket type** (`standard` | `spike` | `decision` | `design`) — informational only; do not invent new labels in team repos unless they already exist
- **Milestone** (if an active milestone fits) and optional **parent tracking issue** to link to

## 3. Confirm and create

Show the full draft to the user and wait for a quick go-ahead (or edits).

Once confirmed:
1. Create the issue via `gh issue create --title … --body-file …` (adding `--milestone` / existing `--label` only if confirmed).
2. If the user wants it linked to a parent tracking issue, append `- [ ] #<new-nr>` to that parent issue via `gh issue edit`.
3. If the issues usually sit on a GitHub project, ask whether to add this one (`gh project item-add <project-nr> --owner <owner> --url <issue-url>`) — never guess the project or its status.
4. Return the issue number and URL.
