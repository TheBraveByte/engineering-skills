---
name: draft-comms
description: "Draft messages to teammates, reviewers, leads, non-technical colleagues, customers or the public, ready to paste: replies in plain English, clear questions to senior people, status updates, review responses and short posts. Use for replying to a thread, explaining a problem without jargon, reporting progress, or announcing something in public."
---

# Drafting communications

The result is a message that can be pasted with little or no editing. Keep notes about the draft out of the draft itself. When you write for somebody else, leave the sending to them: they decide when and whether it goes out.

This covers messages, replies and short posts. A document that people will return to needs more planning than this.

## Before drafting

Read the whole thread, not only the last message. Then settle:

1. **Who will read it**, and what they already know from the thread.
2. **What should happen next**: they answer, decide, act, or simply know.
3. **Which facts you can support.** Check status, dates, numbers and causes against the source.

If a fact is missing, put a marked gap in the draft, such as "[date the fix goes out]", and point it out to the sender in one line. Never fill a gap with something plausible, and never commit the sender to a date, refund or piece of work they have not agreed to. If the missing fact changes the whole message, ask first.

## Match the reader

| Reader | Lead with | Include | Leave out |
| --- | --- | --- | --- |
| Non-technical colleague (support, operations, compliance) | What happened and what it means for their work | What was done, what to tell customers, when they will hear more | Internal names, code, unexplained terms |
| Engineering peer | The finding or request | File and line, error text, how to reproduce, what you ruled out | Background they already have |
| Senior colleague you need an answer from | The question | What you found, what you think, when you need it | The full history of the investigation |
| Reviewer of your work | Your response to each point | The change made, or the evidence for leaving it | Defensiveness, thanks on every line |
| Automated review comment | Whether the finding is right | The fix, or why it does not apply | Arguing, courtesy phrases |
| Customer | What it means for them and what to do | An apology if you were at fault, the next step | Internal causes, blame, guesses |
| Public post | The most interesting concrete fact | One example or number you can support | Hype, stacks of hashtags or emoji, buzzwords |

When a thread mixes readers, write for the one who has to act. Before including detail in a wide channel or public post, check that it holds no customer data, credentials, unreleased plans or security details.

## Asking a senior colleague

Write a real question. "The import seems slow" leaves them to work out what you want. Put the question on its own line, after the least context needed to answer it, and say what you would do if left to decide. They can then reply "yes" from a phone.

## Style

- Write as a person would in that channel. Chat is short and direct; email can carry a little more.
- Put the point in the first line, because a notification may show only that.
- Do not open with padding such as "I hope this finds you well".
- Keep the sender's own vocabulary, spelling and level of formality. If earlier messages are available, match them.
- Follow the requested form exactly. "In a sentence" means one sentence. "Sentences, not lists" means connected prose.
- Do not use em dashes. A full stop or comma does the same job.
- Match certainty to evidence: "the logs show", "we think", "we do not know yet".
- When you are at fault, say so once, say what you are doing, and stop.

## Examples

**To a support colleague.** An export was failing for some customers.

Poor:

> Hi! Just a quick heads up that we identified an issue with the async export worker OOMing on large payloads. A fix has been deployed. Please reach out with any questions!

Good:

> Exports with more than about 10,000 rows were failing between Tuesday and this morning. That is fixed. Anyone who hit the error can run the export again, and nothing was lost. If someone still sees it after 11:00 today, send me their account name.

The good version says who was affected, what to tell them and what to do if it continues. "Nothing was lost" is there only because the sender checked it.

**To a lead.**

Poor:

> I've been looking at the reminder emails and there are a few options and I'm not sure about the best approach, let me know your thoughts.

Good:

> About 300 people get their appointment reminder twice, because two scheduled jobs overlap. I can remove the old job today, or keep both and filter duplicates, which takes about two days.
>
> Are you happy for me to remove the old job today?
>
> I would do that. I found nothing else that depends on it.

**To a review comment that is wrong.**

> `parseDate` cannot receive an empty string here: `validateForm` rejects it at line 42, and `rejects empty date` in the form tests covers that case. Leaving this as it is.

**A public post.**

Poor:

> Thrilled to announce our game-changing new search experience! #innovation #search

Good:

> Our library catalogue search now ignores accents, so "Bronte" finds "Brontë". It was the most common complaint in last year's reader survey.

## Before handing it over

- The first line works on its own.
- The reader can tell what is wanted from them, including "nothing, for information".
- Each fact was checked, or is marked as a gap.
- It answers every question in the message it replies to.
- It would still be acceptable if it were forwarded to someone else.
- It is as short as it can be with those still true.
