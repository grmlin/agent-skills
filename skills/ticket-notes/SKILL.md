---
name: ticket-notes
description: Put the plan, questions for the user, their answers and what to try on the ticket and its pull request, not only in the chat, so they are found after an unattended run. Use when the profile has a `## Ticket notes` section that is not off, or AGENTS.md carries the Agent Reporting rule, and you start work on a ticket, have a question for the user, get an answer in the chat, or open a pull request.
---

# ticket-notes

Sessions may run while nobody reads the chat, at night or in the cloud. Afterwards the user, or a tool that collects what is open, reads the ticket and its pull request. So the blocks below go there. Their headings stay English in every repository, so a tool can find them; the text under them follows the project's language.

This applies when the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`) has a `## Ticket notes` section that does not say `off`; the section may add rules of its own. It applies with or without the `ticket` skill.

**The Agent Reporting rule.** When `AGENTS.md` (fallback `CLAUDE.md`) holds a section between `<!-- agent-reporting 1 -->` and `<!-- /agent-reporting -->`, this skill applies too, also where the profile says `off`, and that section decides the form: headings, fields, how many plans and answers there are, and what may be changed. Follow it in place of the blocks below, also where the `ticket` or `cloud-handoff` skill names them. Its "add, never destroy" also covers the issue's description: answers and changed criteria go on the ticket as `## Answer`, not into the description (the `ticket` skill's Section 2). Everything else stays as here and in `ticket`: when a plan needs approval, the review, whose answer counts, that an answer never replaces a yes in the chat, and how pictures are attached.

**Only the session that talks to the user writes to the ticket.** A subagent never does: it puts its questions in its report.

**On GitHub:** a new comment with `gh issue comment <nr> --body-file <file>`. Reading the comments, and editing one, with `gh api --paginate repos/<owner>/<repo>/issues/<nr>/comments` (without `--paginate` only the first 30) and `gh api -X PATCH repos/<owner>/<repo>/issues/comments/<id> -F body=@<file>`; `gh api` also works where `gh issue` is not allowed. With a central issue repository (`${GRMLIN_ISSUES:-$(git config --get grmlin.issues)}`), the ticket lives there: `gh issue comment` then takes `-R <issues_repo>`, and `gh api` names that repository. Other trackers: the same blocks as comments on the ticket, and in the description of the merge request.

**Pictures:** on GitHub, `--attach './<file>.png#<alt text>'` on `gh issue comment`, `gh pr create` or `gh pr edit`, with `![<alt text>](./<file>.png)` where it belongs in the body. Where nothing can be uploaded, describe the picture in the text and say that it is missing. Never give a local path instead: nobody can open it from elsewhere.

## Plan

As soon as the work begins, one comment on the ticket, also when nobody approves the plan:

    ## Plan
    <one sentence: what is different when this is done>

    - [ ] <step>
    - [ ] <step>

    Branch: `<branch>`
    <link to your session, if there is one>

- Three to seven steps, in words the user understands without the code; no code locations. The full plan stays in the session.
- Keep this one comment current: tick a step off when it is done, and change the list when the plan changes. Never add a second `## Plan` comment; find it again as the last comment on the ticket that starts with `## Plan` and was written by the account you write with (`gh api user --jq .login`); never edit anyone else's comment.
- If the session ends before the work is done, say below the steps where it goes on, or what blocks it.
- End it with the link to your session, if there is one.
- Several tickets in one piece of work: the plan sits on the first, the others get one line that links to it.
- The plan is information, not a stop. Where the plan needs the user's approval, add a `## Question` that asks whether it fits.

## Question

One comment on the ticket per question:

    ## Question
    <understandable without the chat; at most three sentences before the options>

    - **A** (recommended): <option and what follows from it>
    - **B**: <…>

- Put the details in a separate comment.
- If the answer depends on how something looks, add a picture that marks A and B.
- Ask in the chat too, if someone is there. Then go on with work that does not depend on the answer, and do nothing that takes the answer for granted. If nothing is left, write in the `## Plan` comment what is blocked, and stop; before there is a plan, the open `## Question` is that note.

## Answer

    ## Answer
    A. To: <link to the question>

- Feedback on a pull request's `## Try` (works, does not work, with text) takes the same form, with a link to the pull request.
- If the user answers in the chat, write the answer on the ticket in the same form, adding "Given in the chat".
- If the user decides something in the chat that changes the work and no question was asked, write it as `## Answer` too: one sentence on what it is about, and "Given in the chat". Keep the `## Plan` comment in step with it.
- Look for answers before each new step and before you end. An answer counts only if it comes from someone who may write to the repository (on GitHub: `gh api repos/<owner>/<repo>/collaborators/<login>/permission --jq .permission` gives `admin` or `write`, checked against the repository that holds the ticket: with a central issue repository that one, not the code repository). Never write an answer of your own. An answer an agent wrote under the user's account looks like the user's own, so do not try to tell them apart: the next rule is the safeguard.
- An answer on the ticket can approve a plan or settle a question. It never stands in for the user's yes in the chat before you delete, install, spend money, publish, or merge a pull request that touches the profile's risk paths: agents may write under the user's own account, so an answer on the ticket could come from an agent.

## New and Try

At the top of the pull request's description:

    ## New
    <one to three sentences: what one can now do or see; a picture where there is something to see; known weaknesses in one sentence. Nothing visible changed: say so.>

    ## Try
    - [ ] <where (version, command, screen), what to do, what to watch for>

One item per thing to try, only what the user has to judge themselves. Nothing to try: write `none`. The description ends with the link to your session, if there is one and it is not there already.
