---
name: e2e-test
description: "Test a running system from the outside: list every endpoint, screen or user journey, choose what to cover, run it with controlled data, and report evidence for each item. Use to test an application or API end to end, to check all modules before a release, to verify a deployment, or to decide which journeys deserve an automated end-to-end test."
---

# End-to-end testing

End-to-end tests drive the assembled system the way its users do. They find what smaller tests cannot: wrong configuration, missing permissions, services that disagree, steps that work alone but not in sequence.

They are also slow, prone to random failure and vague about causes. If a smaller test can catch a problem, put it there, and use this level for what appears only when the parts run together.

There are two uses. A **sweep** covers the whole surface once, for example before a release. An **automated suite** runs on every change and should stay small.

## 1. Confirm the target

Before sending any request, write down:

- the environment, its address and the version deployed there
- whether its data is real, and who else is using it
- what it is connected to: does it send real email, or charge real cards?

Run anything that writes against a local or test environment. In production, stay with reads unless the owner has agreed to the exact steps.

## 2. List the surface

Build the list from the system, not from memory: the route table, the API description, the navigation menu, the scheduled jobs, the queue consumers. Compare at least two sources. An endpoint missing from the documentation is often the one nobody tests.

For each item, note who may use it and what it changes. Agree on the list before you start, so that gaps are chosen rather than discovered.

## 3. Decide the depth

Not every item needs every case. Go by the damage a failure would do:

| Risk | Cover |
|---|---|
| High: money, access, data loss, the main journey | Success, invalid input, no permission, another user's record, repeated request, dependency down |
| Medium | Success, invalid input, no permission |
| Low: static or rarely used | It responds correctly once |

Test journeys as well as single items. "Book, reschedule, cancel" can fail although each step passes alone.

## 4. Prepare the data

- Create what each test needs, with names that cannot collide, such as a run identifier in the email address.
- Never depend on records another test left behind, or on running order.
- Decide on cleanup now. Removing data by run identifier is safer than emptying tables.

Use real dependencies where you can. Where you cannot, use the provider's test mode or a stand-in, and say so in the report: the connection to the real one remains untested.

## 5. Run it

1. Start with a smoke check: does it start, can you sign in, does one read work? If not, stop there.
2. Go through the list. Check the effect, not only the response: after a cancellation, is the slot free again?
3. Wait for conditions, not for a fixed time.
4. When something fails, save the request, response, time and logs. Then continue with items that do not depend on it.

You can split a large sweep between people or processes. Give each one separate areas, accounts and data, or they will cause failures in each other's results.

## 6. Handle failures

Repeat the failure once to see whether it is stable. Then decide which it is:

| Cause | Action |
|---|---|
| Defect in the system | Fix it if it is within your task, otherwise report it with steps to reproduce |
| Wrong expectation in the test | Confirm the intended behaviour with its owner, then correct the test |
| Environment or data | Repair it and rerun. Do not count it as a pass |
| Fails only sometimes | Treat it as a defect until you know why |

After a fix, rerun the failed item and whatever shares its code. Where possible, add a smaller test for the cause, so the next failure is quicker to find.

## 7. Report

One row for each item on the list, including the ones you did not run:

| Item | Case | Expected | Observed | Result |
|---|---|---|---|---|

Use three results: passed, failed, not tested with the reason. Put environment, version and date above the table, and failures first.

## Worked example

> **Appointment booking service**, test environment, build 2.14.0. The email provider runs in test mode.
> 14 items listed: 11 passed, 1 failed, 2 not tested. Extract:
>
> | Item | Case | Expected | Observed | Result |
> |---|---|---|---|---|
> | Cancel then rebook | Same slot, second customer | 201 | 409 `slot_taken` | **Failed** |
> | `POST /bookings` | Free slot | 201, slot taken | 201, slot gone from `GET /slots` | Passed |
> | `POST /bookings` | Same request sent twice | One booking | One booking, same id returned | Passed |
> | `GET /bookings/{id}` | Another customer's booking | 404 | 404 | Passed |
> | Reminder email | Sent the day before | Email delivered | | Not tested: needs a real mailbox |
>
> **Failure:** `DELETE /bookings/{id}` returns 204 and marks the booking as cancelled, but the slot stays reserved. Repeated 3 times. Steps and logs attached.

Checking only status codes would have passed the cancellation, since 204 is the expected reply. The journey exposed the defect.

A poor report of the same sweep: "Tested all endpoints, everything works except cancel."

## Choosing what to automate

Automate a journey when it is critical, stable and not already protected by smaller tests. Give each one an owner. [*Software Engineering at Google*](https://abseil.io/resources/swe-book/html/ch14.html) warns that larger tests cross team boundaries, and that without clear ownership they decay.

Remove a journey from the suite when it keeps failing for reasons unrelated to defects and nobody will repair it. A suite that people have learned to ignore protects nothing.

## Before you finish

- Every listed item has a result or a stated reason for having none.
- Each pass names what was observed, not only that it passed.
- Test data and accounts are removed, or listed for whoever will remove them.
- The report says which dependencies were not real.
