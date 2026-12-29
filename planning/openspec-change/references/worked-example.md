# Worked example: uncollected holds

One change from a vague request to archive. The library, its data and its figures are invented. The files follow
OpenSpec 2.5.0 conventions and were compared by hand with its documentation, schema and validator source. They have
not been run through the command line tool.

1. [Request and investigation](#1-request-and-investigation)
2. [Current spec](#2-current-spec)
3. [Proposal](#3-proposal)
4. [Spec delta](#4-spec-delta)
5. [Design](#5-design)
6. [Tasks](#6-tasks)
7. [Good and poor versions](#7-good-and-poor-versions)
8. [What changed during implementation](#8-what-changed-during-implementation)
9. [Review and archive](#9-review-and-archive)

## 1. Request and investigation

The request: "Popular books sit on the hold shelf for weeks. Can we send people a reminder email?"

| Question | How it was checked | Finding |
| --- | --- | --- |
| What happens to a hold nobody collects? | Read the holds service and its tests | Nothing. It stays ready until staff cancel it |
| How often does it happen? | Counted ready holds in the database | 412 ready holds, 131 of them older than 14 days |
| Would a reminder fix it? | Looked for an earlier attempt | A reminder on day 3 has existed for a year. The 131 members had all received it |
| Who is harmed? | Joined old ready holds to waiting ones | 88 of the 131 copies had another member waiting |
| Can the branch time zone be missing? | Checked the column definition | No, it is required |

The problem without a solution in it: **a copy that is never collected stays out of reach of the next member, with
no limit.** The requested reminder already exists and has not solved it. This was shown to the requester, who agreed
to expire uncollected holds instead.

## 2. Current spec

From `openspec/specs/holds/spec.md`. The delta below is written against it.

```markdown
# Holds Specification

## Purpose
Lets members reserve titles that are on loan and collect them from a branch when a copy becomes free.

## Requirements

### Requirement: Assignment of returned copies
When a copy is returned and at least one hold is waiting for its title, the system SHALL assign the copy to the
oldest waiting hold and mark that hold ready for pickup.

#### Scenario: Copy returned with holds waiting
- **GIVEN** two members are waiting for the same title
- **WHEN** a copy is returned
- **THEN** the hold placed first is ready for pickup
- **AND** the other hold is still waiting

### Requirement: Ready for pickup notice
When a hold becomes ready for pickup, the system SHALL send the member a notice naming the title and the pickup
branch.

#### Scenario: Member has an email address
- **GIVEN** a member with an email address and a waiting hold
- **WHEN** the hold becomes ready
- **THEN** the member is sent one email naming the title and the branch

#### Scenario: Member has no email address
- **GIVEN** a member with no email address and a waiting hold
- **WHEN** the hold becomes ready
- **THEN** the hold appears on the branch's telephone list with the title
```

## 3. Proposal

`openspec new change expire-uncollected-holds`, then `proposal.md`:

```markdown
# Proposal

## Why

A hold that is never collected stays ready until staff cancel it, so the copy is out of reach of the next member. At
the last count 131 ready holds were older than 14 days and 88 of those copies had someone waiting. The existing day 3
reminder has not prevented this.

## What Changes

- A ready hold gets a pickup deadline seven days after it becomes ready.
- The ready notice states the deadline.
- A hold not collected by its deadline expires, and its copy goes to the next waiting member.

Out of scope:

- Different periods per branch or per title. Nobody has asked for them.
- Letting members extend a deadline. Revisit if the desk reports demand.
- Changing the day 3 reminder.
- Penalties for not collecting.

Assumptions:

- Seven days is acceptable to members. Agreed with the head of circulation; not tested with members.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `holds`: adds a pickup deadline, expiry and reassignment, and changes what the ready notice says.

## Impact

- Holds service, holds table, ready notice template, staff help page.
- Members with a hold that is ready today receive a deadline when this is switched on.
```

## 4. Spec delta

`openspec/changes/expire-uncollected-holds/specs/holds/spec.md`. The capability exists, so there is no Purpose
section. The MODIFIED block repeats the whole requirement with both of its scenario names.

```markdown
# Spec Delta

## ADDED Requirements

### Requirement: Pickup deadline
When a hold becomes ready for pickup, the system SHALL set its pickup deadline to the end of the seventh calendar day
after that day, in the pickup branch's time zone.

#### Scenario: Deadline is seven days after the hold becomes ready
- **GIVEN** a waiting hold for pickup at a branch in Lisbon
- **WHEN** the hold becomes ready at 10:00 on 3 March 2026 Lisbon time
- **THEN** its pickup deadline is the end of 10 March 2026 Lisbon time

#### Scenario: Clocks change before the deadline
- **GIVEN** a branch in Lisbon, where clocks go forward on 29 March 2026
- **WHEN** a hold becomes ready at 10:00 on 25 March 2026 Lisbon time
- **THEN** its pickup deadline is the end of 1 April 2026 Lisbon time

### Requirement: Expiry of uncollected holds
If a ready hold is not collected by its pickup deadline, then the system SHALL expire the hold within one hour of the
deadline.

#### Scenario: Deadline passes without collection
- **GIVEN** a ready hold whose pickup deadline is the end of 10 March
- **WHEN** it is still uncollected at 01:00 on 11 March
- **THEN** the hold is expired
- **AND** the member can no longer collect the copy against that hold

#### Scenario: Hold collected on the last day
- **GIVEN** a ready hold whose pickup deadline is the end of 10 March
- **WHEN** the member collects the copy at 19:55 on 10 March
- **THEN** the hold is collected
- **AND** it is not expired afterwards

#### Scenario: Collection just after the deadline
- **GIVEN** a ready hold whose deadline has passed but which has not been expired yet
- **WHEN** staff check the copy out to that member
- **THEN** the checkout succeeds and the hold is collected
- **AND** the copy is not assigned to anyone else

### Requirement: Reassignment after expiry
When a hold expires, the system SHALL assign its copy to the oldest waiting hold for the title, or make the copy available
for loan if no hold is waiting.

#### Scenario: Another member is waiting
- **GIVEN** a ready hold and two members waiting for the same title
- **WHEN** the ready hold expires
- **THEN** the hold placed first among those waiting is ready for pickup with its own deadline
- **AND** that member receives one ready notice

#### Scenario: Nobody is waiting
- **GIVEN** a ready hold and no waiting holds for the title
- **WHEN** the ready hold expires
- **THEN** the copy is available for loan

#### Scenario: Expiry is processed twice
- **GIVEN** a ready hold past its deadline and one member waiting
- **WHEN** expiry is processed for that hold twice at the same time
- **THEN** the copy is assigned to the waiting member once
- **AND** that member receives one ready notice

## MODIFIED Requirements

### Requirement: Ready for pickup notice
When a hold becomes ready for pickup, the system SHALL send the member a notice naming the title, the pickup branch and
the last day for pickup.

#### Scenario: Member has an email address
- **GIVEN** a member with an email address and a waiting hold
- **WHEN** the hold becomes ready on 3 March 2026
- **THEN** the member is sent one email naming the title, the branch and 10 March 2026 as the last day

#### Scenario: Member has no email address
- **GIVEN** a member with no email address and a waiting hold
- **WHEN** the hold becomes ready on 3 March 2026
- **THEN** the hold appears on the branch's telephone list with the title and 10 March 2026 as the last day
```

"Collection just after the deadline" came from asking what happens when two things occur together. It is a policy
choice, so the head of circulation made it: a member standing at the desk should not be turned away because of a few
minutes.

## 5. Design

````markdown
# Design

## Context

See proposal.md for the problem. Holds live in one PostgreSQL table with a status column. Returning a copy already runs
an "assign copy" operation: it locks the title row, picks the oldest waiting hold, marks it ready and records the notice
in an outbox table, all in one transaction. The service runs as two instances, and each runs every scheduled job.

## Goals / Non-Goals

**Goals:**
- Expiry stays correct when both instances run it and when it races with the desk.
- A stopped job is noticed within hours.

**Non-Goals:**
- A general scheduling component.

## Decisions

### Decision: A sweep every 15 minutes finds overdue holds
- **Because**: the spec allows one hour, and a sweep that misses a run catches up on the next one.
- **Instead of**: a delayed message per hold. It is more punctual, but it must be cancelled on collection, and a lost
  message would leave a hold ready for ever, which is the problem being fixed.
- **Accepting**: a query every 15 minutes that usually finds nothing.
- **Reopen if**: the required delay falls below a few minutes.

### Decision: Store the deadline on the hold
- **Because**: the notice promises a date. A later change of period must not move a date already promised.
- **Instead of**: calculating it from the time the hold became ready, which needs no new column.
- **Accepting**: a new column, and a one-off fill for holds that are ready now.
- **Reopen if**: deadlines stop being communicated to members.

### Decision: Expire with a conditional update, reusing "assign copy"
- **Because**: two sweeps and the desk can act on one hold at once. Each transaction changes the hold only if its status
  is still "ready". The one that changes no row stops without side effects.
- **Instead of**: a lock that lets only one instance sweep. That handles the two sweeps but not the desk.
- **Accepting**: lock order matters. Expiry locks the title row before the hold, as returning a copy does, so the two
  cannot deadlock.
- **Reopen if**: holds move to a store without transactions.

## States

```mermaid
stateDiagram-v2
    [*] --> Waiting
    Waiting --> Ready: copy assigned, deadline set
    Waiting --> Cancelled
    Ready --> Collected: checked out
    Ready --> Expired: sweep finds deadline passed
    Ready --> Cancelled
    Collected --> [*]
    Expired --> [*]
    Cancelled --> [*]
```

An overdue hold that has not been swept is still Ready, which is why late collection succeeds.

## Risks / Trade-offs

- [The sweep stops and nobody notices] → Alert when any ready hold is more than two hours past its deadline.
- [Sending a notice fails] → The outbox already retries. The hold is ready either way, as it is today.
- [One hold fails and blocks the rest] → One transaction per hold; log the failure and continue.
- [Many holds expire at once at switch-on] → Existing ready holds get a full seven days first.

## Migration Plan

1. Add the column, empty, and deploy code that sets it on newly ready holds.
2. Deploy the sweep switched off.
3. Give every ready hold that has no deadline one that is seven days from that day, and send a notice stating it.
4. Switch the sweep on.

To undo, switch the sweep off. Holds stay ready, as before. Expired holds are not restored.
````

The migration rule for existing holds is in the design and not the spec, because it happens once. A spec describes
lasting behaviour.

## 6. Tasks

```markdown
# Tasks

## 1. Pickup deadline

- [ ] 1.1 Add an empty pickup deadline column to holds; verify the migration applies and reverts on a copy of the schema
- [ ] 1.2 Set the deadline when a hold becomes ready; verify with tests for both "Pickup deadline" scenarios
- [ ] 1.3 Show the last day in the email and telephone list; verify with tests for both "Ready for pickup notice" scenarios

## 2. Expiry, switched off

- [ ] 2.1 Expire one overdue hold and reassign its copy in one transaction; verify with tests for "Deadline passes without
      collection", "Hold collected on the last day", "Another member is waiting" and "Nobody is waiting"
- [ ] 2.2 Make expiry safe under concurrency; verify with two database connections for "Collection just after the deadline"
      and "Expiry is processed twice", and confirm both tests fail when the status condition is removed
- [ ] 2.3 Run the sweep every 15 minutes behind a setting that is off by default; verify that an overdue hold stays ready
      when off and expires on the next run when on
- [ ] 2.4 Alert when a ready hold is more than two hours overdue; verify in the test environment by leaving the sweep off
- [ ] 2.5 Update the staff help page with the deadline and the late collection rule; verify with a member of desk staff

## 3. Rollout check

- [ ] 3.1 Write the one-off fill for existing ready holds; verify on a copy of production data that no ready hold lacks a
      deadline afterwards and that a second run changes nothing
- [ ] 3.2 Rehearse the migration plan in the test environment; verify one hold from becoming ready to being reassigned
- [ ] 3.3 Switch the sweep on in production after release approval; verify that an overdue hold expires within one hour

## Workflow follow-up

- Archive the change once expiry has run in production.
```

Task 2.2 is the riskiest part and comes as early as its dependencies allow. Nothing expires until the setting is
switched on, so every group can be released on its own.

## 7. Good and poor versions

### Requirements

| Poor | Why it fails | Used instead |
| --- | --- | --- |
| The system SHALL send reminder emails for uncollected holds. | Specifies the requested solution, which investigation showed does not work | Pickup deadline and expiry |
| Old holds SHALL be cleaned up regularly. | "Old", "cleaned up" and "regularly" each allow several readings | "...SHALL expire the hold within one hour of the deadline" |
| The system SHALL run a job every 15 minutes that sets status to EXPIRED. | Design in the spec. Changing the interval would mean changing the contract | The one hour limit, which members and staff can observe |
| The system SHALL expire the hold, reassign the copy and notify the next member. | Three behaviours that can fail separately | Expiry and reassignment apart; the notice requirement already exists |

### Acceptance criteria

Poor. It has no starting state, and "correctly" passes the decision to the tester:

```markdown
#### Scenario: Expiry works
- **WHEN** a hold expires
- **THEN** the system handles it correctly
```

Good: "Expiry is processed twice" above. It gives the state, the event and two results that can be counted. A naive
implementation would fail it.

### Decisions

Poor: "Use a sweep because it is simple and best practice." Nobody can tell later whether it still applies.

Good: the sweep decision above. It names the limit that makes 15 minutes enough, the alternative, the failure that ruled
the alternative out, and the condition that would reopen it.

### Tasks

| Poor | Why it fails | Used instead |
| --- | --- | --- |
| Implement expiry | Hides the concurrency decision and has no check | 2.1 to 2.4 |
| Write tests | Arrives after the design can still be changed cheaply | Tests named inside each task |
| Make the hold period configurable per branch | Traces to no requirement; the proposal excludes it | Deleted |
| Verify everything works | No observable result | 3.2, which names the path to follow |

### Over-complicated design

An early draft had a "hold lifecycle engine" with configurable rules per branch. Every scenario passed without it, so it
was removed. It would have added a rules format, an editing screen and a way to version rules, for a need nobody had
stated.

## 8. What changed during implementation

| Discovery | What was wrong | What was edited |
| --- | --- | --- |
| In task 2.2, the desk checkout updated the hold without looking at its status | Design: it assumed the condition was already there | `design.md` records it, and new task 2.6 adds the condition to checkout. Specs unchanged |
| Desk staff asked for members to be able to extend a deadline | Nothing. It is new scope | Nothing here. Recorded as a possible later change |
| A test expected the deadline to be exactly 168 hours later | The code. The scenario for the clock change was right | Code only |

## 9. Review and archive

Evidence was collected by scenario, not by file:

| Scenario | Evidence |
| --- | --- |
| Clocks change before the deadline | Test passes; it fails if the code adds 168 hours |
| Collection just after the deadline | Two-connection test passes; it fails without the status condition |
| Expiry is processed twice | Two-connection test passes; one notice in the outbox |
| Member has no email address | Checked by hand on the telephone list. **No automated test** |

The full table has one row for each of the ten scenarios in the delta. The missing automated test was reported and
accepted by the owner.

After the sweep had run in production:

```sh
openspec validate expire-uncollected-holds --strict
openspec archive expire-uncollected-holds
openspec validate --specs
git diff openspec/
```

Expected result: `openspec/specs/holds/spec.md` has five requirements (the unchanged assignment requirement, the notice in its
new form, and three added), and the folder is under `openspec/changes/archive/` with the date in front of its name.
