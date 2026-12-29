# Worked explanations

Three subjects, three forms. All details are invented for illustration.

## A system problem, explained with a sequence

**Reader:** a support lead for an appointment booking service who uses the booking screen every day.
**Outcome:** can tell a customer how two people were given the same slot, and what to do.

> Two people can be given the same slot if they confirm at almost the same moment. The service checks that the slot is free and then saves the booking, as two separate steps. If a second person's check falls between the first person's check and save, both see a free slot.

```mermaid
sequenceDiagram
    participant A as Customer A
    participant S as Booking service
    participant B as Customer B
    A->>S: Is 10:00 free?
    S-->>A: Yes
    B->>S: Is 10:00 free?
    S-->>B: Yes
    A->>S: Book 10:00
    S-->>A: Confirmed
    B->>S: Book 10:00
    S-->>B: Confirmed
```

> Customer B's question arrives before customer A's booking is saved, so both are told yes. Until this is fixed, keep the earlier confirmation, move the later one, and tell that customer that the fault was ours.

**Why this form:** the cause is the order of events between two people. A paragraph can say so, but a reader has to rebuild the overlap in their head. The text still states the conclusion, so nothing depends on seeing the picture. For an engineer, the short version would be "check and insert are not atomic; add a unique constraint on slot".

## An incident, explained with a timeline

**Reader:** the operations manager of an online shop.
**Outcome:** can decide whether to contact affected customers.

> **What happened.** On 14 May, from 09:12 to 09:50 UTC, card payments failed for about 1 in 5 shoppers. 212 orders were not completed. No one was charged for a failed order; we compared all 212 with the payment provider's records.
>
> **Cause.** A certificate used to connect to the payment provider had expired on two of our ten servers. Its renewal is automatic, but those two servers were added in March without the renewal job.
>
> **Trigger.** The old certificate expired at 09:12.
>
> **What ended it.** At 09:50 we took the two servers out of use.
>
> **What we do not know.** How many of the 212 shoppers came back and ordered later. The analytics team can answer that by Thursday.
>
> **What will change.** New servers will not receive traffic until the renewal job has run once (owner: platform team, due 28 May).

| Time (UTC) | Event |
| --- | --- |
| 09:12 | Certificate expires, failures begin |
| 09:24 | Alert on payment errors reaches the engineer on call |
| 09:41 | Failures traced to two servers |
| 09:50 | Both servers removed, errors stop |

**Why this form:** the manager is making a decision about customers, so impact and the "no one was charged" evidence come before the cause. The trigger and the cause are separate because fixing only the trigger, by renewing one certificate, would leave the same gap for the next new server.

**Poor version of the cause:** "An engineer forgot to set up certificate renewal." It names a person, stops the enquiry there, and suggests no change that would prevent a repeat.

## A concept, explained with an example and a near miss

**Reader:** a new developer who has written web forms but not handled retries.
**Outcome:** can say whether a given operation is safe to repeat.

> When a request times out, you cannot tell whether it was lost on the way there or on the way back. If you send it again, the work may happen twice. An operation is **idempotent** if doing it twice leaves things in the same state as doing it once.
>
> - "Set the delivery address to 4 Mill Lane" is idempotent. Repeating it changes nothing.
> - "Add 10.00 credit to the account" is not. Repeating it adds 20.00.
> - "Delete order 812" is idempotent even though the second attempt may return "not found". The definition concerns the state left behind, not the reply. This is the case people most often get wrong.
>
> To make the credit safe to repeat, send a unique reference with it and have the server ignore a reference it has already processed.

**Check:** "Is 'mark all messages as read' idempotent?" Yes, if no new messages arrive in between. A reader who raises that condition without help has understood it.
