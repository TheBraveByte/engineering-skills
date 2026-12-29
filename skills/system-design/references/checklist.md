# Design review checklist

Use this to find omissions after the design exists. It is not an outline, and most designs will answer some
items with "does not apply, because ...".

## Problem and numbers

- [ ] The problem is stated without naming a solution
- [ ] Scope and non-goals are written down
- [ ] Peak load, latency percentile, availability, data size and growth each have a value
- [ ] Each value is marked measured, given or assumed
- [ ] The arithmetic is shown, and the assumption that matters most has been checked

## Alternatives

- [ ] Doing nothing was considered
- [ ] The simplest viable option was considered
- [ ] Another option has a different shape
- [ ] Each rejected option has a condition under which it would be right
- [ ] The deciding differences are named

## Data

- [ ] Each fact has one owner
- [ ] Rules that must always hold are enforced where the data is stored, if possible
- [ ] It is clear what is in one transaction and what follows later
- [ ] Readers of delayed data can tolerate the delay
- [ ] Retention, deletion, backup and a tested restore are covered

## Interfaces

- [ ] Existing callers keep working, or have a dated plan
- [ ] Writes that may be retried are safe to repeat
- [ ] Lists have a limit
- [ ] Errors tell the caller whether trying again could help

## Failure and operation

- [ ] Slow, unavailable, wrong and repeated are answered for each dependency
- [ ] Deadlines and retry limits are set, with retries in one layer
- [ ] It is known who is alerted, for what, and what they do
- [ ] The people who will run it have agreed

## Where the design uses them

- [ ] Caches: how entries expire, and whether the source survives an empty cache
- [ ] Queues: items that always fail, order, and how to replay
- [ ] Scheduled work: what happens if a run is missed, or two overlap
- [ ] Records with a lifecycle: allowed states, and what clears one that is stuck

## Security and privacy

- [ ] Entry points and valuable data are identified
- [ ] Each access is authorised where the data is served
- [ ] Personal data is minimised, and its location is known
- [ ] Secrets can be replaced without a rebuild

## Change and cost

- [ ] The path from today's system has steps that can each be undone or stopped
- [ ] Old and new versions can run together during the change
- [ ] Monthly cost is estimated, with its largest part named

## Decision

- [ ] Triggers for reconsidering are observable, and someone measures them
- [ ] Outside claims have sources
- [ ] Open questions have an owner
