# Hard cases

## Intermittent failures

An intermittent failure depends on something you are not controlling: timing, order, shared state, random
values, the clock, the network, or data left by an earlier run.

1. **Measure the rate** before changing anything. `scripts/repeat.sh -n 200 -- <command>` reports it.
2. **Raise the rate.** Run in parallel, limit the processor, shuffle the order, add delay where you suspect a
   race. A change that raises the rate is evidence about the cause.
3. **Fix one source at a time:** the random seed, the clock, the order, the network. If the failure disappears,
   you have found the area.
4. **Compare one failing run with one passing run**, and find the first difference.

### How many clean runs prove a fix?

If a failure occurs with probability p in each run, n runs can all pass by luck with probability (1 − p)^n. For
that to be under 5%, roughly 3 / p runs are needed.

| Failure rate before the fix | Clean runs needed |
|---|---|
| 20% | 14 |
| 10% | 29 |
| 5% | 59 |
| 1% | 299 |

This assumes that runs are independent and conditions have not changed. An explanation of the cause, with a test
that forces the bad order, is stronger than any number of clean runs.

Adding a retry or a longer wait lowers the rate and leaves the defect.

## Only in production

- Compare versions, configuration, data and load, and write the list of differences. The cause is one of them,
  or a combination.
- Prefer reading to changing: logs, metrics, traces, a copy of the data with personal details removed.
- Before any test in production, write what could go wrong and how you will undo it. Tell the people on duty.
- Add an observation that would separate your hypotheses, release it, and wait for the next occurrence.

For an incident involving several people, keep one shared running document. Google's
[incident chapter](https://sre.google/sre-book/managing-incidents/) suggests declaring an incident if a second
team is needed, if customers can see it, or if it is unsolved after an hour of concentrated work.

## Observing changes it

If adding a log line or a debugger makes the failure go away, timing or memory layout is probably involved.
Record into memory and print at the end, sample instead of logging everything, or use a tool that watches from
outside.

## Slow, not wrong

Measure before forming hypotheses, because intuition about where time goes is often wrong.

1. Define slow: which operation, at which percentile, compared with what.
2. Find out whether time is spent working or waiting.
3. Follow the largest part. Improving a step that takes 5% of the time can gain at most 5%.
4. Change one thing, and measure again under the same conditions.

## Wrong data

- Find the first wrong record, not the most visible one. What ran just before it was written?
- Stop the writer before you repair the data, or the errors will return.
- Repair with a script that can be run twice, on a copy first, and count the rows before and after.
- Ask who has already used the wrong data.

## Defects in code you did not write

Reduce it to the smallest program that shows the problem without your code. Often this reveals a wrong
assumption in your own use. If not, you have what the maintainers need. Search their issue tracker for the exact
message first.
