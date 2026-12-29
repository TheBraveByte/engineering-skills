---
name: plan-first
description: "Investigate a significant request, compare realistic approaches, recommend one and get agreement before building anything. Use when a request is larger than a small fix, has more than one plausible approach, is hard to undo, or is still ambiguous."
---

# Plan first

A plan is worth writing when choosing the wrong approach costs more than comparing approaches. The result is a
recommendation someone can accept, reject or correct in a few minutes, backed by facts you checked.

## When to use it

Use it when any of these is true:

- Two competent people could choose different approaches.
- The change is hard to reverse: stored data, a public interface, a new dependency, money, security.
- It affects people or systems that are not part of the conversation.
- You cannot yet say in one sentence what will be different afterwards.

Skip it when the fix is small, the cause is known and undoing it is easy. Say what you will do and do it. If a small fix
grows while you work, stop and come back here.

If uncertainty can only be settled by trying something, plan a short experiment instead: the question, a time limit, and
what each result would lead you to do. Keep its code out of the main branch.

## Steps

### 1. Clarify the request

Restate it as a problem: who is affected, what happens today, what should happen instead. A request often names a solution.
Check that the solution would remove the problem before planning it.

Read the project's own documentation first. Ask only what you cannot find out and what would change the plan. Ask one
question at a time, with the answer you would assume otherwise.

### 2. Gather facts

- Read the affected code, tests, configuration and data, plus earlier decisions and open work in the same area.
- Observe the current behaviour yourself. Documentation may be out of date.
- For anything outside the project, read the current official documentation for the version in use.
- Note the source of each fact. Keep facts, assumptions and opinions in separate lists.

Stop when further reading no longer changes the options.

### 3. Frame two or three options

Include the smallest change that could work, and doing nothing if that is realistic. Options must differ in approach, not
in detail. For each one give:

- how it works, in a sentence or two
- cost to build and cost to run
- the main risk, and how you would notice it
- what would have to be true for it to be the wrong choice

Do not add a weak option to make another look good. If only one approach is realistic, say so and explain what ruled out the
others.

### 4. Recommend one

Name the choice and the one or two reasons that decided it. State what is given up. If the answer depends on something
unknown, say which value leads to which option, so that the reader can settle it.

### 5. Describe the effect

Cover what applies: behaviour that changes, data to migrate, interfaces others call, permissions and personal data, running
cost, how it is released, and how it is undone. Name the riskiest assumption and the earliest cheap way to test it.

### 6. Get agreement, then stop

Present the plan and wait. Do not create files, scaffolding or "just the first part" beforehand, because started work makes an
alternative harder to choose. Agreement covers what was presented. If the approach, scope or cost changes later, go back and
ask again.

If the request already gives clear permission to proceed after planning, share the plan and continue, but still stop before
anything irreversible that the plan did not mention.

## Output

A few paragraphs are enough for most plans:

1. Problem, in one or two sentences
2. Facts, with sources
3. Assumptions, with how to check them
4. Options, as a table
5. Recommendation and what it gives up
6. Effect, release and undo
7. Questions that need an answer now

Write a separate document when several people must review it or the decision will be questioned later. One to three pages
suit a typical feature. Put background research in an appendix or its own file.

## Example

Request: "Add a cache to the catalogue search. It is slow."

> **Problem.** Search takes about 4 seconds at busy times. Staff at the desk wait with a member in front of them.
>
> **Facts.** The slow log shows that 9 of the 10 slowest queries sort by title without an index (query plans attached). 70% of
> search terms occur once a day. The catalogue changes about 300 times a day.
>
> **Assumption.** Desk searches look like the logged ones. Check by timing ten real searches.
>
> | Option | Cost | Main risk | Wrong if |
> | --- | --- | --- | --- |
> | Add an index for the sort | Half a day | Slightly slower catalogue edits | The time is spent outside the database |
> | Cache results | 3 days, plus a cache to run | Shows titles that are out of date | Most searches are different, which the log suggests |
> | Dedicated search service | 3 weeks, plus a second copy of the data | The two copies drift apart | Members do not need spelling correction |
>
> **Recommendation.** Add the index. It addresses the measured cause and can be dropped again without affecting data. It does not
> give spelling correction.
>
> **Effect.** No visible change except speed. Build the index without blocking edits, then compare the same ten searches.
>
> **Question.** Is under 1 second at the desk good enough? If so, I will stop there.

The figures are invented. The plan works because it tested the requested solution against evidence and found that a cache would
rarely be used.

A poor version of the same plan: "We could use a cache, an index or a search engine. Each has pros and cons and it depends on
your needs. I have started on the cache." It has no facts, no recommendation, and work has begun.

## Check before presenting

- Could the reader decide from this without another meeting?
- Is every number measured, sourced or marked as an estimate?
- Does the recommendation follow from the facts, or was it chosen first?
- Is there a simpler option you have not mentioned?
- Does it reopen an earlier decision? If so, what new evidence justifies that?

## Common failures

| Failure | Correction |
| --- | --- |
| Options with no recommendation | Choose one and say what would change your mind |
| Planning the requested solution without testing it | Return to step 1 |
| A long plan for a small change | Reduce it to the decision that matters |
| Assumptions written as facts | Move them to the assumptions list with a check |
| Research that never ends | Name the fact that would change the choice, find it, then decide |

## Next steps

When the agreed work changes behaviour in a repository that uses OpenSpec, `openspec-change` carries it through specification,
tasks and review. `system-design` helps when the plan adds a service, data store or public interface.
