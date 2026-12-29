# Reviewing tests

Question: if this behaviour broke next month, would a test fail?

Coverage shows which lines ran. It does not show that anything was checked. Judge a test by the defect it would catch.

## How to check

1. List the behaviours the change adds or alters, including the refusals and failures.
2. For each one, find the test that protects it.
3. Think of the smallest wrong version of the code: flip the comparison, remove the guard, return early, skip the write. Which test fails? If you can run the code, make that edit in a throwaway checkout and see.
4. For a bug fix, confirm that the new test fails without the fix. A regression test that passes on the old code protects nothing.

If you cannot name both the test and the mistake it would catch, that behaviour is unprotected. Report it when a break would matter, and attach it to the defect if you already have one there.

## What to look for

- **Tests that cannot fail.** No assertion, an assertion on a value the test just set, an exception swallowed by the test, an asynchronous check that is never awaited.
- **Testing the stand-in.** Only checking that a mock was called, when the outcome matters. A fake that accepts what the real service would reject.
- **Copied logic.** The expected value is computed with the same formula as the code, so both are wrong together.
- **Only the happy path.** No case for refused access, invalid input, a duplicate request or a failing dependency, on a change where those are the risk.
- **Boundaries missing.** Tests at 10 and 100 for a limit of 50.
- **Weakened checks.** Deleted or skipped tests, loosened assertions, a snapshot updated without explanation, a lower threshold.
- **Unreliable tests.** Fixed sleeps, real time, reliance on test order or on the order of an unordered collection, shared state, live network calls. A [study of 201 fixes](https://mir.cs.illinois.edu/marinov/publications/LuoETAL14FlakyTestsAnalysis.pdf) found waiting for asynchronous work, concurrency and test order to be the top three causes, and most of the flaky tests studied had been flaky since they were written. Review is therefore a good moment to catch them.
- **Wrong level.** A query, constraint or migration tested only against a mock.

## What not to report

- A coverage percentage on its own.
- Test names, file layout, or table-driven versus separate cases.
- Missing tests for generated code or simple accessors.
- A missing end-to-end test when a smaller one already proves the behaviour.

## Example

The change refuses to cancel an appointment less than 24 hours ahead.

```python
def test_cancel(service, repo):
    repo.get.return_value = Appointment(starts_at=NOW + timedelta(days=3))
    service.cancel("a1", now=NOW)
    repo.save.assert_called_once()
```

Finding (should fix): no test covers the new rule. Deleting the 24-hour check leaves this test passing, because the only case is three days ahead and the assertion is that something was saved. Add one case at exactly 24 hours, which the ticket allows, and one just under, which must be refused with the appointment still active.

Weaker version of the same comment: "Please improve test coverage for cancel." The author could satisfy that without testing the rule.
