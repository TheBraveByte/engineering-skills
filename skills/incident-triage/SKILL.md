---
name: incident-triage
description: "Investigate an alarm, outage or regression without changing the system: state who is affected and how badly, build a timeline in one time zone, find what changed, narrow the cause by testing hypotheses against evidence, recommend the safest way to stabilise, hand over cleanly, and write the incident up without blame. Use when an alert fires, users report errors or slowness, a metric moves after a release, or you need to hand over or document an incident."
---

# Incident triage

Triage answers three questions in this order: how bad is it, what will stop the harm, and why did it happen. People tend to start with the third because it is the most interesting. Users are helped by the second.

**You investigate read-only.** You look, record and recommend. Changes such as a rollback, restart, scaling, flag switch or data fix are made by whoever is authorised, one at a time, and written down. If you hold both roles, still say which one you are acting in, because an unrecorded change damages the evidence and misleads everyone else.

**Not for:** a bug with no live impact, which can go through normal debugging. If you suspect an intrusion, stop and involve the security owner before going further, because ordinary troubleshooting can destroy evidence and alert the attacker.

## Inputs

- The alert or report, word for word, with its time and time zone.
- Read access to metrics, logs, traces, deployment history and configuration history.
- Who can approve changes, and where the incident is being discussed.

## 1. State the impact

Write this within the first few minutes, with unknowns marked:

> **Since** 09:42 UTC, **about 30% of** attempts to book an appointment **fail with** a 503 error. **Affected:** web and mobile, all clinics. **Not affected:** viewing and cancelling. **Trend:** steady. **Unknown:** whether any booking was saved but not confirmed.

- Measure at the user's side: failed or slow requests, not processor load. High load with happy users is not an incident.
- Give a rate and its denominator. "500 errors" means little without the number of requests.
- Check that the alarm is telling the truth. A broken probe, a gap in metrics or a change to the alert rule can look the same. Compare with a second, independent signal.
- Ask about data early. Wrong or lost data keeps getting worse while you investigate, and rolling back code does not repair it.

Declare an incident as soon as a second team is needed, users are visibly affected, or [an hour of work has not explained it](https://sre.google/sre-book/managing-incidents/). Google's experience is that [managed incidents are resolved faster](https://sre.google/workbook/incident-response/), and closing one that turned out small costs little.

## 2. Look without disturbing

- Prefer dashboards and logs that already exist to new queries on a struggling system.
- Give every database query a timeout and a row limit, and use a replica if its delay is acceptable.
- Avoid commands that look like reading but are not: opening a shell in a running container, attaching a debugger, raising the log level, or clearing a cache "to see if it helps".
- Keep credentials and personal data out of notes and screenshots.
- Save evidence that expires, such as logs of restarted processes, current sessions and queue depth. Copy it with a timestamp.

[references/read-only-checks.md](references/read-only-checks.md) has safe commands for HTTP, Kubernetes, PostgreSQL and git, and lists commands that are easily mistaken for safe.

## 3. Build the timeline

Use one table, in UTC, with a source for every row:

| Time (UTC) | Event | Source | Kind |
|---|---|---|---|
| 09:31 | Release 212 starts rolling out | Deployment history | Observed |
| 09:40 | Release 212 on all instances | Deployment history | Observed |
| 09:42 | Booking errors rise from 0.1% to 30% | Request metrics | Observed |
| 09:42 | Connection pool fills | Pool metric, 1 minute resolution | Observed |
| 09:47 | Alert fires | Alert history | Observed |

- **Find the start, not the alert.** Alerts fire after a delay. Zoom out until you see normal behaviour, then find the first departure from it.
- **Mark inferences** as inferred. Once an unmarked guess is in the timeline, people treat it as fact.
- Note each source's resolution. Five-minute averages cannot order two events one minute apart.

## 4. List what changed

Working systems tend to stay working until [something acts on them](https://sre.google/sre-book/effective-troubleshooting/), so recent change is the best place to look first. Check all of these, not only deployments:

- Application releases, including those of services you call.
- Configuration, feature flags, secrets and certificate expiry.
- Infrastructure: scaling, node replacement, network rules.
- Database: migrations, a new query plan, a long transaction, table growth past a threshold.
- Traffic: volume, mix, one large customer, a crawler, a client retrying.
- Time: a scheduled job, month end, a clock change, a quota resetting.
- External providers. Their status page may lag, so check your own error rate towards them.

Look at a window that starts well before the symptoms. A change can lie dormant until traffic rises or a cache expires.

## 5. Narrow by evidence

Being close in time makes a change a suspect and nothing more. For each candidate, write what you would see if it were true **and** what would rule it out. Then run the check that eliminates the most candidates for the least risk.

| Hypothesis | Predicts | Check | Result |
|---|---|---|---|
| Release 212 holds connections longer | Pool is full, database is mostly idle | Pool metric and sessions by state | Fits: 100 of 100 in use, 92 `idle in transaction` |
| Database is overloaded | High processor or disk load, slow queries | Database metrics | Ruled out: load is normal |
| Payment provider is slow | Slow calls only where payment is used | Traces by route | Ruled out as the only cause: free bookings fail too |

Useful cuts:

- **Compare a failing group with a healthy one:** region, version, instance, customer, route, device. The difference between them is the best clue you will get.
- **Bisect the request path.** Pick the midpoint, ask whether the request is correct there, and discard half.
- **Ask why it is not worse.** If 30% fails, what is special about the other 70%?

Record what you ruled out and how, so that nobody repeats it. If two rounds of checks have not narrowed the field, return to the impact statement and question an assumption, usually the start time or the affected group.

## 6. Stabilise before explaining

You do not need the cause to stop the harm. As soon as a safe option exists, recommend it, and continue the analysis afterwards from saved evidence.

| Option | Suits | Check first |
|---|---|---|
| Turn off a feature flag | The fault is behind one | That the off state still works |
| Roll back the release | Start matches the rollout | Migrations or data formats that the old version cannot read |
| Move traffic away | One zone or version is bad | That the rest has spare capacity |
| Shed or limit load | Overload, retry storms | Which requests must keep working |
| Add capacity | Real growth in demand | That the bottleneck is not a shared database, which more instances make worse |
| Restart | A stuck process | Capture evidence first. Expect it to return |

Write the recommendation so that it can be approved in one reading:

> **Recommend:** roll back release 212 to 211. **Why:** errors began two minutes after it reached all instances, and connections are held by its new code path. **Risk:** 212 included no migration, so 211 can read current data. **Expect:** errors under 1% within 5 minutes of completion. **If not:** the hypothesis is wrong, and we next limit booking traffic.

Change one thing at a time where the harm allows it, so that you learn from the result. If the impact is severe, act on several at once and accept that you will know less.

"Stable" means the user-facing measure from step 1 is back to normal and has stayed there through a period of real load. Also check for leftovers: queued work, half-finished records, and temporary changes that must be reversed.

## 7. Hand over

Hand over when your shift ends, when you are tired, or when another team is better placed. Do it live, and [have the next person say explicitly that they have it](https://sre.google/sre-book/managing-incidents/).

```text
Status:      mitigated, not resolved. Updated 11:20 UTC
Impact:      booking errors 30% from 09:42 to 10:18, now 0.1%
Known:       release 212 held a connection during the reminder call (pool metric, traces)
Suspected:   the reminder service slowed at 09:40 (one trace only, not confirmed)
Ruled out:   database load, payment provider
Changes:     10:12 rollback to 211 (by the release owner). Release pipeline paused
To reverse:  pipeline pause
Next:        1) count bookings saved without confirmation  2) confirm the slowdown
Owner:       platform on-call, from 11:30 UTC. Next update 12:00 UTC
```

"Known" and "Suspected" must stay separate. Merging them is the most damaging handover mistake.

## 8. Write it up without blame

Incidents in complex systems have [several contributing conditions, none sufficient alone](https://how.complexsystems.fail/), and knowing the outcome makes the warning signs look more obvious than they were. So describe what people could see at the time and why their action made sense then.

| Poor | Better |
|---|---|
| "An engineer carelessly deployed a bad query." | "Release 212 kept a transaction open during a network call. Review did not catch it, and the load test uses a stub that answers instantly." |
| "Root cause: human error." | "Contributing: no limit on transaction time. No timeout on the reminder call. The pool alert fires only at 100%." |
| "Be more careful with transactions." | "Set a 5 second limit on idle transactions for the booking role. Owner: booking team. Done when a test proves that the limit applies." |

Include: a summary for someone outside the team, impact in numbers, the timeline, contributing conditions, what helped, what was luck, and actions. Keep [how to fix it separate from what happened](https://docs.pagerduty.com/ops-guides/incident-response-guide/effective-postmortems). Give each action [one owner and an end state that can be checked](https://sre.google/workbook/postmortem-culture/). A few actions that get done beat twenty that do not. Leave out names, and say so plainly when part of the explanation is still unknown.

## Check your work

- Could someone who joins now understand the state from the notes alone?
- Does every "known" have a source? Does the proposed cause explain both the start time and the unaffected users?
- Did the measure recover because of the change, or was it already recovering?
- Is every temporary change listed with an owner who will reverse it?

## Common failures

- Settling on the first plausible cause and collecting only evidence that agrees with it.
- Reading the average. A 95th percentile, or a split by customer, often shows what the average hides.
- Rolling back past a migration and turning an error into data loss.
- Closing the incident when the graph recovers, before checking for damaged data.
