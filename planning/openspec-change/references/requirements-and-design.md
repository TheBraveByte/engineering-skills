# Requirements and design

How to write requirements that can be tested, and designs that stay small. Each rule says why it exists so
you can tell when it does not apply.

## Requirement, scenario, design or task?

| Statement | Belongs in | Why |
| --- | --- | --- |
| "The system SHALL expire a hold not collected by its pickup deadline" | Requirement | Someone outside the code can observe it |
| "Given a hold due at the end of 10 March, when it is still uncollected at 01:00 on 11 March, then it is expired" | Scenario | One concrete case with one checkable result |
| "A sweep runs every 15 minutes" | Design | It could be replaced without anyone noticing |
| "Add the sweep and test that an overdue hold expires" | Task | Work with a check |

A specification is a contract that lets each side change independently: callers rely on what it says, and
implementers may change anything it does not say
([MIT 6.031, Specifications](https://web.mit.edu/6.031/www/sp22/classes/06-specifications/)). Detail that leaks
into it takes away freedom without giving anyone a guarantee they need. Say what must be true of the result,
not the steps that produce it
([MIT 6.031, Designing specifications](https://web.mit.edu/6.031/www/sp22/classes/07-designing-specs/)).

The exception is a real external constraint. "Exports SHALL be valid CSV as defined by RFC 4180" names a
technology because other systems depend on it.

## Sentence patterns

EARS (Easy Approach to Requirements Syntax) gives a small set of sentence shapes with the clauses always in
the same order ([Mavin](https://alistairmavin.com/ears/)). They prevent the most common omission, which is
leaving out the condition.

| Situation | Pattern | Example |
| --- | --- | --- |
| Always true | The system SHALL ... | The system SHALL show times in the branch's time zone. |
| Something happens | When (trigger), the system SHALL ... | When a hold becomes ready, the system SHALL notify the member. |
| During a state | While (state), the system SHALL ... | While a branch is closed, the system SHALL refuse new pickup bookings. |
| Something goes wrong | If (condition), then the system SHALL ... | If payment is declined, then the system SHALL keep the basket unchanged. |
| Only where a feature exists | Where (feature), the system SHALL ... | Where a branch has lockers, the system SHALL offer locker pickup. |
| Combination | While (state), when (trigger), the system SHALL ... | While a member is suspended, when they request a hold, the system SHALL refuse it and give the reason. |

In OpenSpec the sentence is the requirement text. Scenarios then give instances of it: GIVEN carries the state,
WHEN the trigger, THEN the response. Do not repeat the sentence as a scenario. Put real values in.

## Strength

RFC 2119 defines the keywords: MUST and SHALL are absolute, SHOULD allows an exception that has been understood
and weighed, and MAY is optional. It also advises using them sparingly, where they are needed for
interoperation or to prevent harm, and not to impose a method
([RFC 2119](https://www.rfc-editor.org/rfc/rfc2119)). RFC 8174 adds that only the uppercase forms carry these
meanings ([RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)).

In practice:

- Use SHALL or MUST for a requirement, once. OpenSpec's strict validation expects one of them.
- Treat SHOULD as a warning sign. Either you can name the exception, in which case write it as a condition, or
  nobody can tell whether the system complies.
- MAY tells the reader that both behaviours are acceptable. Use it only when callers must cope with both.

## Good and poor requirements

| Poor | Problem | Better |
| --- | --- | --- |
| Search SHALL be fast. | No measure, no condition | When a member searches a catalogue of up to 500,000 titles, the system SHALL show the first results within 1 second for 95% of searches. |
| The system SHALL validate, save and email the booking. | Three behaviours; partial failure is undefined | Three requirements, one of which says what happens when the email fails |
| The system SHALL use a queue to send receipts. | Design, not behaviour | When an order is paid, the system SHALL send a receipt within 5 minutes. |
| Users SHOULD NOT normally see other users' orders. | A security rule with an escape hatch | The system SHALL refuse a request for an order that does not belong to the requester, without revealing whether it exists. |
| The import SHALL handle bad rows. | "Handle" hides the decision | If a row fails validation, then the system SHALL skip it, import the rest and report its line number and reason. |

Numbers need an owner. If you invented "1 second", mark it as an assumption until someone who can decide has
agreed. The MIT 16.355J notes make the same contrast between "easy to use" and a stated training time and error
rate, and ask that a requirements document also say what the system must not do and how it responds to
undesired events
([lecture 3](https://ocw.mit.edu/courses/16-355j-software-engineering-concepts-fall-2005/resources/cnotes3/)).

## Good and poor scenarios

Poor, because it restates the requirement and could never fail in a specific way:

```markdown
#### Scenario: Import works
- **WHEN** a file is imported
- **THEN** it is imported correctly
```

Better, because it fixes the input and lists everything that must be true:

```markdown
#### Scenario: One invalid row among valid rows
- **GIVEN** a file with 3 rows whose second row has no title
- **WHEN** the file is imported
- **THEN** rows 1 and 3 are in the catalogue
- **AND** the report lists line 2 with the reason "title missing"
```

### Finding the cases nobody mentioned

Go through this list for each requirement and keep only the cases that could really happen:

- **Boundary**: exactly at the limit, one either side, empty, the maximum.
- **Repeat**: the same request twice, a retry after a timeout.
- **Simultaneous**: two people act on the same thing.
- **Order**: events arrive late or out of order.
- **Partial**: the second of three steps fails.
- **Permission**: someone who should not do this tries.
- **Existing data**: records created before the rule.
- **Time**: midnight, time zones, clock changes, month ends.

## Designing

### Split by decisions, not by steps

Parnas compared two ways to divide the same program. Splitting it by processing step spread knowledge of the
storage format through every module, so changing the format meant changing them all. Splitting it so that each
module hid one decision kept that change inside one module. His advice is to begin with the decisions that are
difficult or likely to change, and to give each one a module that hides it
([Parnas, 1972](https://doi.org/10.1145/361598.361623)).

Before drawing boxes, list what might change: the pickup period, the message channel, the supplier. If one of
them would touch four components in your design, move that knowledge into one place. Do not do this for changes
nobody expects, because each boundary also has a cost.

### Watch complexity

Ousterhout's Stanford course describes complexity as whatever in a system's structure makes it hard to understand
and modify, and notes that it accumulates in small steps
([CS 190 introduction](https://web.stanford.edu/~ouster/cs190-winter24/lectures/intro/)). An earlier version
names two forms: dependencies, where understanding one part requires understanding others, and obscurity, where
it is not clear how or why something works
([CS 190, 2016](https://web.stanford.edu/~ouster/cgi-bin/cs190-spring16/lecture.php?topic=intro)).

Use them as review questions:

- How many places must change if this decision changes?
- What must the next person know that the code will not tell them?
- Does each new component hide more than its interface exposes? If not, merge it.
- Which part could be removed with every scenario still passing? Remove it.

### Record a decision

```markdown
### Decision: <what we will do>
- **Because**: the constraint or requirement that forces the choice
- **Instead of**: the strongest alternative, and why it lost
- **Accepting**: the cost
- **Reopen if**: the observable condition that would change the answer
```

Poor: "Use a message queue because it is scalable and industry standard." It names no requirement, no alternative
and no cost, so nobody can later tell whether it still holds.

Record decisions that are costly to reverse or that a newcomer would question. Naming a variable needs no entry.
