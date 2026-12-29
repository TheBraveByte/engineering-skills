# Investigation: <the failure in one line>

Started: YYYY-MM-DD HH:MM. Owner: <name>. State: open | contained | cause confirmed | fixed | stopped

## Failure

- Did: <steps or command>
- Expected: <result, and why>
- Got: <exact result>
- Where: <version, environment, data, time>
- Reproduces: <always, or n out of m runs>
- Harm, and what has been done to reduce it: <...>

## Facts

- <Observed, with where it was seen>

## Hypotheses

| # | How the cause would produce the failure | State |
|---|---|---|
| H1 | | open / excluded by T1 / supported by T2 |
| H2 | | |
| - | None of these | |

## Tests

| # | Test | H1 predicts | H2 predicts | Result | Conclusion |
|---|---|---|---|---|---|
| T1 | | | | | |

## Cause

- Causality: <defect, then wrong state, then failure>
- Incorrectness: <the rule the code breaks>
- Not explained: <anything left over>
- Confidence: confirmed | probable, because <...>

## Fix and proof

- Change: <link>
- Test that failed before and passes now: <name>
- Temporary changes removed: yes | no

## Prevention

- Same mistake elsewhere: <where you looked, what you found>
- Would have caught it sooner: <...>

## If stopped without a cause

- Reason: <...>
- Reopen when: <...>
- Evidence kept at: <...>
