# Failure analysis

Do this on paper, before building. Take the diagram and visit each box and each arrow.

## Questions for each part

| Failure | Ask |
|---|---|
| Slow | How long do callers wait? What do they hold while waiting? |
| Unavailable | What can users still do? |
| Wrong | Would anyone notice bad data? How far would it spread first? |
| Repeated | What if this runs twice, or arrives twice? |
| Out of order | What if the update arrives before the thing it updates? |
| Partial | What if it stops halfway? Who finishes or undoes it? |
| Overloaded | Which work is refused first? |
| Misconfigured | How quickly can the last change be undone? |

Add the shared causes: one network, one credential, one certificate, one deployment, one person who knows how.

## Record

| Part | Failure | Effect on the user | How we notice | What the system does | Recovery |
|---|---|---|---|---|---|
| Booking database | Unavailable | Cannot book; can read opening hours | Failed booking rate | Shows the phone number | Automatic failover; no booking is confirmed without a stored row |
| Reminder provider | Slow | None at once | Age of oldest unsent reminder | Times out after 5 seconds, retries later | Backlog drains; reminders for past appointments are dropped |
| Booking request | Repeated | None | Count of repeated identifiers | Returns the first result | None needed |

Rank by harm and likelihood. Handle the worst few properly, and write down which ones you accept.

## Open or closed

When a check cannot be performed, the system either allows the action (fails open) or refuses it (fails closed).
Decide this for each check. Refuse when the harm of a wrong yes is worse than an interruption, as with
permission to read medical notes. Allow when the check is a convenience, as with a recommendation list.

## Keep a small failure small

These points draw on Google's chapter on
[cascading failures](https://sre.google/sre-book/addressing-cascading-failures/):

- **Set a deadline on every remote call**, and pass on the time that remains. Without one, work continues for a
  caller who has gone.
- **Retry in one layer only.** If three layers each make up to four attempts, one user action can become 4 × 4 ×
  4 = 64 calls to the last one, at the moment it is struggling.
- **Limit retries, add a growing random delay, and do not retry permanent errors.**
- **Refuse excess work early.** A quick refusal costs less than a slow failure.
- **Exercise the degraded mode.** A path that runs only in an emergency is untested code.

A retry is safe only if repeating the action is safe. Decide that first.

## Check the ends

A layer that reports success describes only itself. For each guarantee you make to the user, name the final
check:

| Promise | Not enough | Final check |
|---|---|---|
| "Your booking is confirmed" | The request was accepted | The row is committed |
| "The file arrived intact" | The network reported no errors | Checksum of the stored copy matches the original |
| "Backups work" | The backup job succeeded | A restore was performed and compared |

## Before you finish

- Each dependency has a deadline and a stated behaviour when it is slow.
- Each alert corresponds to harm a user would feel, or will feel soon.
- Data can be repaired. Say how you would find the bad rows.
- The last release can be undone, including any data change.
- Accepted risks have an owner.
