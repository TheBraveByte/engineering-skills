# Reviewing for correctness

Question: does the code do the wrong thing for an input or a state that can really occur?

In a [study at Microsoft](https://sback.it/publications/icse2013.pdf), 78 of 570 classified review comments concerned defects, and 65 of those were logic problems such as a wrong condition. Reviewers struggled most with understanding the change and its context. So spend the time on callers and intent before hunting for patterns.

## How to check

For each changed function:

1. Find every caller. Note what each one expects back, including on failure.
2. State what must be true before and after the function runs. Check that the new code keeps it true on every exit, including early returns and exceptions.
3. Walk through a normal case, an edge case and a failing dependency. Write the values down when there is arithmetic or an index.
4. Read the old version. Every condition that disappeared needs a reason.

## What to look for

- **Conditions.** Inverted tests, `<` in place of `<=`, `and` in place of `or`, a branch that can never run, a new case that no switch handles.
- **Absent values.** Missing, null, zero, empty string and empty list treated as the same thing when they mean different things.
- **Boundaries.** First and last item, exactly the limit, one over it, a single page of results, duplicates.
- **Units and types.** Seconds and milliseconds, cents and whole currency, bytes and characters, integer division, a [narrowing conversion](https://cwe.mitre.org/data/definitions/681.html).
- **Time.** Local time stored as if it were UTC, days that are not 24 hours long, month ends, comparing a date with a timestamp.
- **Errors.** Ignored, logged and then continued as success, or mapped to a result that tells the caller the wrong thing. Partial work left behind after a failure.
- **State.** A status that can move backwards, skip a step or leave a final state. A cached copy that is not refreshed after a write.
- **Resources.** Files, connections and subscriptions not released on the error path. Cancellation or a deadline that is not passed on to a slow call.
- **User interfaces.** Missing loading, empty and error states. A slow earlier response overwriting a newer one. Listeners or timers that outlive the view.
- **Callers.** A changed default, return value or side effect that one caller still relies on.

## What not to report

- A missing null check for a value that a type, constructor or earlier guard makes impossible.
- Error handling that a caller or framework layer already provides. Look before asking.
- "This could be simpler", unless the complexity hides an actual fault.
- An input no caller can produce, unless the function is a public interface.

## Example

A shop adds free delivery for orders of 50.00 or more:

```python
def delivery_fee(order):
    if order.total > FREE_DELIVERY_FROM:
        return 0
    return STANDARD_FEE
```

Finding: an order of exactly 50.00 is charged for delivery, though the ticket and the basket banner both say "50.00 or more". The correction is `>=`. A test at the boundary would have caught it.

A lead that was dropped: `order.total` might be `None` for an empty basket. The basket page prevents checkout, but that alone would not protect a direct request. The `Order` constructor computes the total as a sum starting from zero, so `None` cannot occur. No finding.
