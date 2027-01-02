---
name: ticket-notes
description: Put the plan, questions for the user, their answers and what to try on the ticket and its pull request, not only in the chat, so they are found after an unattended run. Use when the profile has a `## Ticket notes` section that is not off, or AGENTS.md carries the Agent Reporting rule, and you start work on a ticket, have a question for the user, get an answer in the chat, or open a pull request.
---

# ticket-notes

Sessions may run while nobody reads the chat, at night or in the cloud. Afterwards the user, or a tool that collects what is open, reads the ticket and its pull request. So the plan, questions, answers and what to try go there. This skill says when and by whom; what the blocks look like comes from the Agent Reporting rule where the repository has it, else from the last section.

**When it applies.** When the profile (`.agents/workflow.md`, fallback `.claude/workflow.md`) has a `## Ticket notes` section that does not say `off` (the section may add rules of its own), or when the repository has the Agent Reporting rule, also where the profile says `off`. With or without the `ticket` skill.

**The Agent Reporting rule** is the section of `AGENTS.md` (fallback `CLAUDE.md`) from the line `<!-- agent-reporting <version> -->`, whatever the version, to the line `<!-- /agent-reporting -->`. What counts is the repository you work in, also when its tickets live in a central one. One of the two markers alone, or the older `ticket-notes` markers, is not the rule: tell the user in one line, change nothing there, and go by the profile.

With the rule, that section decides the form: headings, fields, how many plans and answers there are, and what may be changed. Follow it as it stands there, also where the `ticket` or `cloud-handoff` skill names the blocks, and skip "The form without the rule" below. Its "add, never destroy" also covers the ticket's description: answers and changed criteria go on the ticket as `## Answer`, never into the description.

## The way of working, with or without the rule

**Only the session that talks to the user writes to the ticket.** A subagent never does: it puts its questions in its report.

- **Plan:** it goes on the ticket as soon as the work begins, also when nobody approves it, and is kept current. It is information, not a stop: where it needs the user's approval, add a `## Question` that asks whether it fits. Several tickets in one piece of work: the plan sits on the first, the others get one line that links to it.
- **Question:** one comment each. If the answer depends on how something looks, add a picture that marks A and B. Ask in the chat too, if someone is there. Then go on with work that does not depend on the answer, and do nothing that takes the answer for granted. If nothing is left, say in the plan what is blocked, and stop; before there is a plan, the open `## Question` is that note.
- **Answer:** what the user answers in the chat goes on the ticket as well, and so does a decision in the chat that changes the work though no question was asked. Keep the plan in step with it.
- Look for answers before each new step and before you end. An answer counts only if it comes from someone who may write to the repository (on GitHub: `gh api repos/<owner>/<repo>/collaborators/<login>/permission --jq .permission` gives `admin` or `write`, checked against the repository the answer stands in: for one on the ticket the ticket's, also when that is a central issue repository; for one on the pull request the code repository). Never write an answer of your own; the one exception is withdrawing a question that no longer matters, where the rule has a form for it.
- An answer on the ticket can approve a plan or settle a question. It never stands in for the user's yes in the chat before you delete, install, spend money, publish, or merge a pull request that touches the profile's risk paths: agents may write under the user's own account, so an answer on the ticket could come from an agent.

**On GitHub:** a new comment with `gh issue comment <nr> --body-file <file>`. Reading the comments, and editing one, with `gh api --paginate repos/<owner>/<repo>/issues/<nr>/comments` (without `--paginate` only the first 30) and `gh api -X PATCH repos/<owner>/<repo>/issues/comments/<id> -F body=@<file>`; `gh api` also works where `gh issue` is not allowed. With a central issue repository (`${GRMLIN_ISSUES:-$(git config --get grmlin.issues)}`), the ticket lives there: `gh issue comment` then takes `-R <issues_repo>`, and `gh api` names that repository. Other trackers: the same blocks as comments on the ticket, and in the description of the merge request.

**Pictures:** on GitHub, `--attach './<file>.png#<alt text>'` on `gh issue comment`, `gh pr create` or `gh pr edit`, with `![<alt text>](./<file>.png)` where it belongs in the body. Where nothing can be uploaded, describe the picture in the text and say that it is missing. Never give a local path instead: nobody can open it from elsewhere.

## The form without the rule

Only for a repository without the Agent Reporting rule. The headings stay English in every repository, so a tool can find them; the text under them follows the project's language.

### Plan

One comment on the ticket:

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

### Question

One comment on the ticket per question:

    ## Question
    <understandable without the chat; at most three sentences before the options>

    - **A** (recommended): <option and what follows from it>
    - **B**: <…>

Put the details in a separate comment.

### Answer

    ## Answer
    A. To: <link to the question>

- Feedback on a pull request's `## Try` (works, does not work, with text) takes the same form, with a link to the pull request.
- An answer given in the chat takes the same form, adding "Given in the chat".
- An answer an agent wrote under the user's account looks like the user's own, so do not try to tell them apart: that it never stands in for a yes in the chat is the safeguard.
- A decision nobody had asked for: one sentence on what it is about, and "Given in the chat".

### New and Try

At the top of the pull request's description:

    ## New
    <one to three sentences: what one can now do or see; a picture where there is something to see; known weaknesses in one sentence. Nothing visible changed: say so.>

    ## Try
    - [ ] <where (version, command, screen), what to do, what to watch for>

One item per thing to try, only what the user has to judge themselves. Nothing to try: write `none`. The description ends with the link to your session, if there is one and it is not there already.
