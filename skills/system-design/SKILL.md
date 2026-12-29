---
name: system-design
description: "Design a system or a significant change to one: establish the problem and the numbers first, compare real alternatives including the simplest viable one, analyse failure, choose, and state what would change the decision. Use when adding a service, data store, queue or external dependency, when asked how something should be built or how it will scale, or when reviewing a proposed architecture."
---

# System design

A design is a set of choices made under stated conditions. If the conditions are missing, nobody can tell
whether the choices are good. This is why the problem and the numbers come before any architecture.

## When to use it

Use it when a choice is expensive to reverse, crosses a team or system boundary, holds data that must not be
lost, or has more than one reasonable answer.

Skip it when the solution is obvious and cheap to undo. Malte Ubl's account of
[design documents at Google](https://www.industrialempathy.com/posts/design-docs-at-google/) makes the same
point: a document with no trade-offs in it is an implementation manual, and writing the code may be a better use
of the time.

| Situation | Output |
|---|---|
| Reversible, one component | No document, or a paragraph in the change description |
| Some ambiguity, one team | [assets/design-note.md](assets/design-note.md), one to three pages |
| New service or store, several teams, critical data | [assets/system-design.md](assets/system-design.md) |

## Steps

### 1. State the problem without a solution in it

"We need a cache" is a solution. "Searching for a free appointment takes 4 seconds at 09:00 on Mondays" is a
problem.

Write who is affected, what happens today, what it costs, why now, and what is outside the scope. Read existing
decisions and the running system before relying on anyone's description of them.

**Gate:** if you cannot say what would be observably better afterwards, stop and find out.

### 2. Turn requirements into numbers

For each quality that matters, record a target, how it will be measured, and where the number came from.

| Quality | Ask |
|---|---|
| Load | Average and peak rates, and what drives the peak |
| Latency | At which percentile, for which operation, seen by whom |
| Availability | Which operations, over what period, and what a failure costs |
| Data | Size, growth, retention, and how much loss is tolerable |
| Consistency | Which facts must never be seen as wrong, even briefly |
| Security and privacy | What an attacker would want, and which law applies |
| Cost and people | Budget, who will operate it, and what they already know |

Mark each number **measured**, **given** (by whom) or **assumed**. Assumed is allowed. Unmarked is not.

Two frequent mistakes, both covered in Google's
[chapter on service level objectives](https://sre.google/sre-book/service-level-objectives/):

- Averages hide the slow requests. Use percentiles.
- A target of 100% is unrealistic, and pursuing it slows every change. Ask what users would notice.

### 3. Estimate before drawing

Calculate peak rate, storage growth, requests in progress and combined availability. Show the arithmetic, and
round freely, since the aim is the order of magnitude. Methods are in
[references/estimation.md](references/estimation.md).

Then ask which assumption, if wrong by a factor of ten, would change the design. Check that one first.

**Gate:** do not choose an architecture until steps 1 to 3 are written down, even if roughly.

### 4. Develop real alternatives

Include:

- **Doing nothing**, or changing a process, with its cost.
- **The simplest viable option**: the fewest new parts that meet every hard requirement at the expected load.
- **At least one design with a different shape**. A different vendor for the same shape does not count.

Stanford's
[CS 190 notes](https://web.stanford.edu/~ouster/cgi-bin/cs190-winter18/lecture.php?topic=modularDesign) ask
students to make two designs and compare them. The second is useful even when it loses, because it shows what
the first one assumed.

For each option, write the sentence "This would be the right choice if ...". If you cannot finish it, the option
is there for show.

### 5. Compare and choose

1. Remove options that miss a hard requirement. Say which one.
2. Compare the rest on the three to five qualities that differ. Leave out rows where all options are equal.
3. Prefer the simplest survivor. Each extra part must be paid for by a named requirement or a calculated limit.
4. If two remain close, choose the one that is easier to reverse, or build a small test of the riskiest
   assumption.

Avoid weighted scores. The weights are opinions, and the total hides them. Show the differences and say which
ones decided it.

### 6. Work out the chosen design

Go only as deep as the risk requires. Usually this means components and who owns each piece of data, the main
interfaces, the data and its constraints, what happens in one transaction and what happens later, and how to
move from today's system without a stop.

For each guarantee, ask where it can be fully checked. Saltzer, Reed and Clark's
[end-to-end argument](https://web.mit.edu/Saltzer/www/publications/endtoend/endtoend.txt) is that some functions
can only be done completely with the knowledge of the application at the ends. Lower layers may still help
performance. For example, a queue that confirms delivery has not shown that the email was sent. The authors call
this a guideline, and warn that you must identify the ends with care.

### 7. Analyse failure

For each component and each connection, ask what happens when it is slow, unavailable, wrong, or run twice. Slow
deserves the most attention, because it ties up everything that waits for it.

Record the effect on the user, how you will notice, what the system does, and how it recovers. Method and table:
[references/failure-analysis.md](references/failure-analysis.md).

If a failure has no acceptable answer, return to step 4.

### 8. State what would change the decision

List observable triggers, each with the action it starts: "If search exceeds 500 ms at the 95th percentile for a
week after indexing, add a read replica." Do not build for the later stage now. Do note anything that would
block it.

### 9. Check and record

Go through [references/checklist.md](references/checklist.md) for omissions. Have someone argue for the best
rejected option. List open questions with the person who can answer each.

Google's [non-abstract design chapter](https://sre.google/workbook/non-abstract-design/) uses a similar loop: is
it possible, can we do better, is it feasible, is it resilient. Expect to go round more than once.

## Worked example

An appointment booking service for clinics.

**Poor opening:** "We will use microservices with an event stream and a distributed cache so that it scales."

**Good opening:**

> Reception staff at 300 clinics book by phone. Double bookings happen about 15 times a week (measured, support log).
> Patients cannot book out of hours. Goal: online booking with no double bookings.

**Numbers**

- 300 clinics × 40 bookings = 12,000 bookings a day (given by operations).
- 10 searches for each booking = 120,000 searches a day (assumed).
- 20% in the busiest hour: 24,000 / 3,600 ≈ 7 searches a second. With bursts at 5 times that, about 35
  (assumed).
- 12,000 × 365 × 1 KB ≈ 4.4 GB a year.

Even if searches are ten times higher, that is about 350 a second at peak. The load does not call for
distribution. The hard requirement is correctness: one practitioner, one patient, one time.

| Option | Prevents double booking | New parts to operate | Right if |
|---|---|---|---|
| A. Keep phone booking and add a shared calendar | No, people can still collide | None | Volume were tiny |
| B. One application and one relational database | Yes, by a database constraint | One application, one database | Load fits one database |
| C. Separate search service fed by events, with a cache | Only at the booking step; search may be stale | Four or more | Search load were far higher, or teams had to release separately |

**Choice: B.** A misses the hard requirement. C adds parts that no number asks for. In PostgreSQL an
[exclusion constraint](https://www.postgresql.org/docs/current/rangetypes.html) can reject overlapping bookings
for the same practitioner, so the rule holds whichever code path writes the row.

**Failure examples.** The patient's connection drops after confirming: the browser retries with the same request
identifier, and the server returns the original booking. The reminder provider is down: bookings continue,
reminders wait in a table, and an alert fires when the oldest is an hour late.

**Would change the decision:** a sustained peak above what a load test shows one database can serve, or a legal
requirement to keep data in separate countries.

## Common starting points, and when they are wrong

These are preferences based on experience, not findings. Use them to save time, then test them against your
numbers.

| Starting point | Why it often fits | When it is wrong |
|---|---|---|
| One deployable application with clear internal modules | Boundaries are easier to move while you are learning them | Separate teams must release independently, or one part has very different load or isolation needs |
| One relational database | Transactions and constraints keep facts correct | Access is mainly large blobs, streams or analysis over very large data |
| The database your team already runs | Operating skill is a real cost | It lacks something you must have |
| Managed services for a small team | Saves operating work | Cost at volume, data location rules, or limits you cannot change |
| Growth in stages with triggers | Avoids paying early for load that may not come | The later change cannot be made without rebuilding |

Martin Fowler's [Monolith first](https://martinfowler.com/bliki/MonolithFirst.html) supports the first row, and
says plainly that the evidence for it is sparse.

Two patterns are conditional, though they are often presented as defaults:

- **Safe repeats for writes.** Needed wherever a caller may retry, which includes nearly every network call. An
  operation that is naturally repeatable needs no extra key.
- **[Transactional outbox](https://microservices.io/patterns/data/transactional-outbox.html).** Needed when a
  database change and a message must not get out of step. Messages may be sent more than once, so consumers must
  cope. If nothing leaves the database, you do not need it.

## Common failures

- **Architecture first, requirements fitted afterwards.** Sign: every requirement matches a feature of the
  chosen tool.
- **Copying a large company.** Their numbers are not yours.
- **Only the working path is drawn.**
- **Unowned data.** Two components write the same fact, and nobody can say which is right.
- **Triggers nobody measures.**

## Check the result

- A reader can trace each component to a requirement or a calculated limit.
- Every number is marked measured, given or assumed.
- The simplest viable option was considered, and its rejection, if any, names what it fails.
- The design says what happens when each dependency is slow.
- Someone could tell, a year from now, whether the decision should be reopened.

`decision-records` is a natural next step for recording the choice.
