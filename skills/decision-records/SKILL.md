---
name: decision-records
description: "Record a significant technical or product decision as a short, numbered file that states the forces, the real alternatives, the choice, its costs and what would reopen it. Use when a decision has been made or needs approval, when someone asks why something was chosen, when an old decision is being questioned or replaced, or when undocumented past decisions need to be reconstructed."
---

# Decision records

A decision record lets someone who was not in the room judge whether a decision still applies. That reader needs
the reasons and the conditions more than the conclusion, because the conclusion is usually visible in the code.

The practice comes from Michael Nygard's 2011 article
[Documenting architecture decisions](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions).

## When to write one

Write a record when at least one of these is true:

- The choice affects structure, quality attributes such as availability or security, dependencies, interfaces or
  construction techniques. This is Nygard's test for significance.
- Reversing it later would cost much more than making it now.
- People disagreed, or a reasonable newcomer would ask why it was not done another way.
- You rejected an option that will be suggested again.

Skip it for choices that are cheap to reverse, already fixed by a standard you follow, or visible and
self-explanatory in the code. A log full of trivial entries hides the ones that matter.

If the options are not understood yet, you are not ready to record a decision. Work out the design first
(`system-design` covers that), then come back.

## Before you write

Collect these. If one is missing, find it or write that it is unknown.

1. The question, in one sentence, phrased so that more than one answer is possible.
2. The forces: requirements, constraints, deadlines, existing commitments. Use numbers where you have them.
3. The options that were seriously considered, including doing nothing.
4. Who has the authority to accept the decision.
5. Earlier records on the same subject. Search the index for them.

## Steps

1. **Find the folder.** Use the one the project already has. If there is none, create `docs/decisions/` and copy
   [assets/index.md](assets/index.md) to `README.md` inside it. The location is a preference: published guides
   use several. What matters is that the records sit beside the work they govern and are easy to find.
2. **Take the next number.** Name the file `NNNN-short-title.md`. Never reuse a number, because old links would
   then point at the wrong decision.
3. **Copy [assets/decision-record.md](assets/decision-record.md)** and fill it in, with status `Proposed`.
4. **Write the context as facts, not as an argument for the winner.** Name forces that pull in different
   directions. If nothing pulls against the choice, there may have been no decision to make.
5. **Describe each option fairly.** For every rejected option, state the condition under which it would have
   been the right choice. If you cannot, it was included for show, so remove it or examine it properly.
6. **State the decision** in full sentences and the active voice: "We will ...".
7. **List consequences of every kind**, including the ones you dislike. A record with only benefits is hiding
   something.
8. **State your confidence and the reopening condition.** Low confidence is normal. Hiding it is the problem.
   The condition should be observable: a measured load, a price, a licence change, an incident.
9. **Say how anyone can tell the decision is being followed**, such as a test, a lint rule or a review check.
   Leave this out if there is no honest way to check.
10. **Get it accepted** by the person or group with the authority. Change the status and date, add the index
    row, and link the record from the change that implements it.

## Status

| Status | Meaning | Next |
|---|---|---|
| Proposed | Open for discussion; the text may change freely | Accepted or Rejected |
| Accepted | In force | Superseded or Deprecated |
| Rejected | Considered and declined; kept so the reason is not lost | None |
| Superseded by NNNN | Replaced by a later record | None |
| Deprecated | No longer applies, and nothing replaced it | None |

## Changing a decision

Do not rewrite the reasoning of an accepted record. Write a new one that says `Supersedes NNNN`, and change the
old one's status to point at it. The old text shows what was known at the time, and people need that to judge
whether the change of mind was sound.
[AWS](https://docs.aws.amazon.com/prescriptive-guidance/latest/architectural-decision-records/adr-process.html)
and
[Microsoft](https://learn.microsoft.com/en-us/azure/well-architected/architect-role/architecture-decision-record)
guidance both treat accepted records this way.

Fixing a typo or a dead link does not change the reasoning, so allow it. If a later fact is worth attaching, add
a dated note at the end and leave the body alone.

Reopen an accepted decision when its reopening condition is met, when a fact in its context turns out to be
false, or when the goals have changed. "I would have chosen differently" is not enough on its own.

| Situation | Do this |
|---|---|
| Wording is unclear but the meaning is the same | Correct the wording |
| The scope grows or an exception is added | New record that amends or supersedes the old one |
| The code no longer follows the record | Decide which is wrong. Fix the code or supersede the record |
| A decision from years ago was never recorded | Write one now, marked as reconstructed, and separate evidence from guesses |
| One choice has a short-term and a long-term phase | One record for each phase |

## Example

An online shop needs to send an order confirmation after checkout. The figures are invented.

**Poor**

> We decided to use a message broker because it is scalable and industry standard. Alternatives such as sending email
> by hand were rejected. This will make the system more robust.

The reasons would fit any project. The rejected option was never real, no cost is stated, and nobody could tell
when to reconsider.

**Good**

> **Context.** Checkout calls the email provider directly. In October the provider was unreachable for 40 minutes and
> 212 orders failed, although payment had succeeded. We send about 3,000 confirmations a day. Two people maintain the
> shop, and neither has operated a message broker.
>
> **Options.** (1) Keep the direct call and ignore errors: no new parts, but confirmations are lost without notice.
> Right if a lost email did not matter. (2) Store the email as a row in the order's database transaction and send it
> from a worker: adds a worker and a table to watch. (3) Add a message broker: handles far more volume and many
> consumers, but adds a service to run. Right if several systems needed order events.
>
> **Decision.** We will use option 2.
>
> **Consequences.** Checkout no longer depends on the provider. Confirmations may arrive late or, after a worker
> crash, twice. We must alert when the oldest unsent row is more than 10 minutes old.
>
> **Confidence.** High for current volume. **Reopen if** a third system needs order events, or the unsent backlog
> stays above 10 minutes during normal trading.

## Check the result

- Someone who was absent can say why the main alternative lost.
- Each option was one you would have been willing to implement.
- At least one consequence is a cost.
- The reopening condition can be observed.
- It contains one decision. If you can reverse half of it independently, split it.
- It is one or two pages. Longer analysis belongs in a separate document that the record links to.

## Common failures

- **Written to justify.** The context mentions only facts that favour the choice. Ask the strongest opponent to
  read it.
- **Scores standing in for judgement.** Weighted totals look precise, but the weights are opinions. Show the few
  differences that decided it. Olaf Zimmermann lists this and other traps in
  [How to create architectural decision records, and how not to](https://www.ozimmer.ch/practices/2023/04/03/ADRCreation.html).
- **A design document in disguise.** Implementation detail goes out of date and buries the reasoning.
- **Accepted by nobody.** A record its author marked as accepted, without agreement, will be ignored.

## What is preference here

Folder name, file name pattern, heading order and the index table are conventions. Follow the project's own.
Nygard's original has no section for options. This version adds one because
[later guidance](https://martinfowler.com/bliki/ArchitectureDecisionRecord.html) recommends listing serious
alternatives, and because nobody can judge a choice without knowing what it beat.
