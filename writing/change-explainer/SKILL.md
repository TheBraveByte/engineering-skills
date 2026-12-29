---
name: change-explainer
description: "Produce a short page that lets a non-specialist decide whether a software change should ship: the problem, who is affected, before and after, evidence, risk, rollback and what the change does not do. Includes an accessible, self-contained HTML template. Use when a manager, product owner, support lead or client has to approve or understand a change, release or fix without reading the code."
---

# Change explainer

The page serves one decision: ship this change, hold it, or ship it with conditions. The reader is accountable for the outcome and does not read code. Everything on the page should help them decide, and nothing should require them to trust you without being shown why.

Do not use it as a replacement for technical review, as release notes for customers, or for a change with no visible effect and no meaningful risk. For the last, two sentences in a message are enough.

## What you need first

- The change itself, and what it was meant to achieve.
- Who asked for the page, what they decide, and by when.
- Results of tests, trials or measurements, with where they can be seen.
- The release and rollback method, from whoever will carry it out.

Read the change and the test results yourself. A description written before the work was finished may no longer match it. If a fact is missing, ask. If nobody knows, write "Not known" in its place: a visible gap is part of what the reader is deciding on.

## Steps

1. **Write the decision** as a question with a date: "Should we turn this on for all branches on Monday 9 June?"
2. **Fill in the sections below** in plain sentences, in the reader's vocabulary. Say "the page where customers pick a time", not the component's name.
3. **Test each claim.** For every sentence, ask "how do we know?" The answer goes in the evidence section, or the sentence is reworded as an expectation.
4. **Make a recommendation** and give its main reason. Say what would change your mind. If you are not in a position to recommend, say who is.
5. **Cut to about one printed page, two at most.** Link technical detail for those who want it.
6. **Build the page** from the template, then run the checks at the end.

## Sections and how to judge them

| Section | It must answer | It is not good enough if |
| --- | --- | --- |
| Decision | What is being asked, by when, what you recommend | The reader has to scroll to learn what you want |
| Problem | What goes wrong today, how often, at what cost | It describes missing code, not an effect on someone |
| Who is affected | Which people, how many, who is not affected | It says "users" |
| Before and after | What a person sees or does differently | It lists technical changes |
| Evidence | What was checked, how, the result, and what was not checked | It says "fully tested" |
| Risk | What could go wrong, for whom, how you would notice | It says "low risk" with no reason |
| Rollback | Who does what, how long it takes, what cannot be undone | It says "we can revert" |
| What this does not do | Nearby problems that remain | It is missing |
| What we do not know yet | Open questions, who will answer, by when | It is empty with no reason given |

**Evidence.** Label each item as tested, observed in use, or expected. Report failures and gaps with the same prominence as successes. "Not tested on older tablets" may be the line that decides it.

**Risk.** Give counts with a base and a period: "14 of 9,200 bookings in November". A percentage without its base hides scale, and "halved" is true of both 2 in 10 and 2 in a million. If you have no basis for a likelihood, say so and describe the consequence. Do not invent a score.

**Rollback.** Reversing the software and reversing its effects are different things. Sent emails, charged cards and deleted or converted records stay as they are after the old version returns. State this even when the answer is "nothing". Say whether the rollback has been rehearsed.

**Release in stages.** If the change can go to a small group first, offer that as an option, because a fault then [reaches fewer people](https://sre.google/workbook/canarying-releases/) while you find it. Say what you will watch, for how long, and what result would stop the release.

## Worked example

An appointment booking service sometimes gives two people the same slot. The figures are invented.

**Poor**

> This release refactors the booking handler to use a transactional insert with a unique constraint, eliminating the race condition. It has been fully tested and is low risk. We can revert if needed.

The reader cannot tell who is affected, what was tested, or what "revert" would leave behind.

**Good**

> **Decision.** Should we turn on the double-booking fix at all 12 clinics on Monday 9 June? We recommend one clinic first, for a week, because the fix has not yet run under real morning load.
>
> **Problem.** When two people confirm the same time at almost the same moment, both receive a confirmation. This happened to 14 of 9,200 bookings in November. In each case reception had to move someone on the day.
>
> **Who is affected.** Patients who book online, and reception staff. Bookings made by phone do not go through this step.
>
> **Before and after.** Today both people see "Confirmed". After the change, the second person sees "This time has just been taken" and the three nearest free times.
>
> **Evidence.** Tested: 500 pairs of simultaneous bookings on the test system gave 500 single bookings and no doubles. Tested: the message can be read and used with a screen reader. Not tested: a full Monday morning load.
>
> **Risk.** A fault in the check could refuse a time that is really free, and that patient may give up. We will be alerted if more than 2 in 100 confirmations are refused in an hour.
>
> **Rollback.** The engineer on call switches the fix off, which takes about 5 minutes and was rehearsed on 2 June. Bookings already made stay valid. Double bookings become possible again.
>
> **What this does not do.** It does not find or repair double bookings already in the diary, and it does not cover bookings that reception enters by hand.

## Using the template

Copy [assets/change-explainer.html](assets/change-explainer.html) and replace every `{{...}}` marker. The file has no scripts and loads nothing from the network, so it can be emailed, attached or printed. It follows the reader's light or dark setting.

- Keep the heading order and do not skip levels. Screen reader users [move through a page by its headings](https://www.w3.org/WAI/tutorials/page-structure/headings/).
- Keep the captions, and `scope` on table headers, so that a cell can be [matched to its row and column](https://www.w3.org/WAI/tutorials/tables/two-headers/). When you add a row, copy an existing one with its `role` and `data-label` attributes: the narrow layout depends on them.
- Keep the words "Tested", "Observed", "Expected" and "Not tested". [Colour alone](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html) does not reach everyone.
- If you change colours, keep text contrast at [4.5:1 or more](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), in both light and dark.
- If you add a screenshot, give it alternative text that states what it shows, and embed it so that the file stays self-contained. Remove personal data from it first.
- Delete a row you do not need. Do not delete a section: write "None that we know of, because ..." so the reader knows it was considered.

## Check the result

1. `grep -n '{{' page.html` prints nothing.
2. Every number matches its source, and every link opens for the reader and not only for you.
3. The page can be read at 320 CSS pixels wide, or at 400% zoom in a 1280 pixel window, without scrolling sideways.
4. You can reach every link with the Tab key and see where the focus is.
5. Someone who does not know the change reads it and tells you what is being decided, the worst likely outcome, and how it would be undone. If they cannot, rewrite that section.
6. The person who would perform the rollback agrees with the rollback section.

## Common failures

- **Selling.** The page argues for the change and leaves the gaps for someone to find later. State them yourself.
- **The decision is hidden** beneath the background.
- **Test counts as evidence.** "1,240 tests pass" does not tell the reader whether the problem is fixed. Say what was tried and what happened.
- **Out of date.** The change moved on after the page was written. Put the version and date on the page and check both on the day of the decision.
