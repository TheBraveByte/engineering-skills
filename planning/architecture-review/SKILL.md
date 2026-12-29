---
name: architecture-review
description: "Review a design, proposal, plan or structural change before it becomes expensive to reverse. Checks the design against stated requirements and the project's own rules, walks through failure, growth, security, data consistency and rollout, and separates violations from open decisions. Use before building or approving work that affects system boundaries, stored data, money, permissions, concurrency, infrastructure or public interfaces."
---

# Architecture review

The purpose is to find the decisions that would hurt later and are cheap to change now. A design you would have done differently is not a problem if it meets the requirements.

Use this for a written design, a proposal, an implementation plan or a change that moves boundaries. For line-by-line review of finished code, `code-review` fits better. A small change inside one module that follows an existing pattern needs neither a document nor this review.

## What you need

- The design, and the problem it solves.
- Requirements with numbers where they matter: load, data volume, acceptable delay, acceptable data loss, deadlines, legal limits.
- The project's architecture rules and earlier decision records. They take priority over the checks below.
- How the affected parts work today. Read the code, since diagrams go out of date.

If a requirement that decides the outcome is missing, ask for it. If you must assume one, write the assumption in the report.

## 1. Restate the design

In a few sentences, write what changes, which components are involved, who owns each piece of data, and what happens on the main path. Confirm it with the author if you can. Many disagreements end here.

Then list the decisions the design makes, including the unstated ones, and mark each as easy or hard to reverse. Stored data formats, public interfaces, data ownership and choice of vendor are usually hard. Internal module structure is usually easy. Spend your time on the hard ones.

## 2. Turn qualities into scenarios

"Scalable" and "secure" cannot be checked. Write three to six concrete cases:

- The payment provider is unavailable for 20 minutes at the busiest hour. What does a customer see, and what is left to repair?
- The catalogue grows from 50,000 to 5 million titles. Which query fails first?
- A staff member leaves. How soon do they lose access?
- A new type of booking is added. Which components change?

Follow each case through the design step by step. Improving one quality often costs another, which is the central idea of the [Architecture Tradeoff Analysis Method](https://www.sei.cmu.edu/library/the-architecture-tradeoff-analysis-method/). So record what each choice gives up, not only what it gains.

## 3. Check the areas that apply

Skip what the design does not touch, and say so.

**Fit and structure**
- Each requirement has a part of the design that meets it, and each new part has a requirement that needs it.
- One clear owner for each piece of data. Other components go through that owner and do not read its tables.
- Dependencies point in the direction the project has chosen, without cycles. Business rules stay out of transport and storage code.
- Existing components are reused where they fit. A new service, queue or store has a reason that a simpler option fails to meet.

**Data and consistency**
- Which changes must succeed together, and does one transaction cover them? If they span systems, how is a half-finished operation found and repaired?
- Every step that can be retried is safe to repeat.
- Limited quantities, such as seats or single-use codes, are protected by a constraint or an atomic conditional update.
- Schema changes work with the old and the new code running together. Applied migrations are never edited.
- Retention, deletion, backup and restore are covered for new data.

**Money, where it applies**
- Exact types: whole numbers of the smallest unit, or decimals. Never binary floating point.
- An append-only record explains every balance. Corrections are new entries.
- Money is credited only on verified evidence, such as a signed notification or a confirmed transaction.

**Security and privacy**
- Each entry point states who may call it, and access to individual records is checked where the data is served.
- Personal data is collected only where needed, kept out of logs, and sent to outside parties knowingly.
- Secrets come from a managed store. Codes, sign-in and costly operations have limits on attempts.

**Failure and load**
- Each remote call has a timeout, limited retries, and a defined result when it still fails.
- Queues, parallel work, page sizes and caches have upper bounds.
- One slow dependency cannot stop unrelated features.

**Delivery and operation**
- The work can be released in steps, each safe on its own, with a way back or a clear statement that there is none.
- Someone will know when it fails: a signal for the main path and for every background job.
- The team can run it. New technology has an owner, a cost estimate and a reason.

## 4. Compare with a simpler option

Describe the simplest design that might meet the requirements, even if the author did not. If it does meet them, the extra complexity needs a stated reason, and "we may need it later" is a weak one. Fowler's note on [building for presumed needs](https://martinfowler.com/bliki/Yagni.html) describes the costs: work spent, other features delayed, and more code to carry. The argument is weaker for decisions that are hard to reverse, so keep room for those.

## 5. Judge each point

| Verdict | Meaning |
|---|---|
| Pass | Checked, with evidence |
| Violation | Breaks a requirement, a project rule or a scenario. Name it, and where |
| Needs a decision | Several answers are valid. Give the options, the cost of each, your recommendation and who decides |
| Unknown | Could not be checked. Say what would settle it: a measurement, a prototype, an answer |

Before reporting a violation, try to disprove it. Reread the design for a sentence that covers it, and check whether an existing component already handles it. Then check that your correction does not break another scenario.

## 6. Report

Start with the conclusion: ready to build, ready after the listed changes, or not ready. Then list violations by consequence, open decisions, unknowns, and the areas you skipped. Keep passes to a line each. Suggest recording the hard-to-reverse decisions with their reasons.

## Worked example

Proposal: a clinic's booking service will send appointment reminders. When a booking is saved, the web request calls the text message provider, then commits. It also adds a message broker for future notifications.

| Point | Verdict | Evidence |
|---|---|---|
| Provider is down for 20 minutes | Violation | The call is inside the booking transaction, so patients cannot book while the provider is down. Requirement 2 says booking must not depend on messaging |
| Commit fails after the message is sent | Violation | The patient is told about a booking that does not exist |
| Reminders at the right time | Unknown | The design does not say which time zone applies to clinics abroad |
| How far ahead to remind | Needs a decision | 24 hours or 48. The clinic manager decides. The design supports both |
| Phone numbers in logs | Pass | The provider client masks them (`sms/client.py:40`) |
| New message broker | Violation | No requirement needs it. At about 300 messages a day, the existing database and scheduled job runner can handle that |

Conclusion: ready after changes. Save the reminder as a row in the same transaction as the booking, and let the existing job runner send due rows. This settles the first two violations and removes the need for a broker. Its cost: a stop between sending and marking a row as sent causes a repeat, so pass the row's id to the provider as an idempotency key if it accepts one, or accept a rare duplicate.

Compare a poor version: "The design is tightly coupled and won't scale. Use an event-driven architecture." It names no scenario, no requirement and no cost, and it would add the broker this system does not need.

## Common failures

- Reviewing the diagram and never asking what happens when an arrow fails.
- Demanding capacity for load nobody expects.
- Reporting every checklist line, so the two that matter are lost.
- Treating an open choice as an error, or an error as a matter of taste.
- Approving with "to be decided" next to a decision that is hard to reverse.
