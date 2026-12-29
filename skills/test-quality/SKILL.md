---
name: test-quality
description: "Decide what a test should protect, choose its level and boundary, show that it fails for the right reason, and spot tests that cannot fail or fail at random. Use when writing tests for a feature or a bug fix, when a suite is green but bugs still get through, when a test is flaky, when reviewing someone else's tests, or when reporting test evidence for a change."
---

# Test quality

A test is useful if it goes red when something that matters breaks, and stays green otherwise. Everything below serves those two properties. A passing run shows neither of them, so a new test is not finished when it passes.

## When to use it

- You are adding tests to a feature, a bug fix or untested code.
- The suite passes but defects still reach users.
- A test fails now and then without a related change.
- You are reviewing tests, or reporting that a change is tested.

Skip it for throwaway code, and for changes that cannot alter behaviour, such as a comment.

## 1. Name what the test protects

Before writing code, finish this sentence for each test:

> If someone changes ____, then ____ will go wrong for ____, and this test will fail.

If you cannot fill it in, you do not yet know what to test. Look for candidates in this order:

1. The behaviour the change promises, and the bug it fixes.
2. Limits and edges: zero, one, many, exactly at the limit, just past it, empty, missing.
3. What happens when a dependency is slow, fails or answers twice.
4. Rules that must always hold: totals add up, a seat is booked once, a user sees only their own records.
5. Contracts others rely on: response shape, error codes, stored formats.

Test behaviours, not methods. One method may need five tests, and three methods may need one.

Usually not worth a test: the language or framework itself, generated code, a constant repeated in an assertion, log wording, and private helpers already exercised through the public entry point. A test of these fails when code is tidied, not when it breaks.

## 2. Choose the level and the boundary

Use the smallest test that can contain the failure you named. Small tests are faster, more repeatable and point closer to the cause. A failure that lives between two parts cannot appear in a test that replaces one of them.

| The failure would be in | Test at this level |
|---|---|
| A calculation, a rule, parsing | In one process, no network or disk |
| A query, a constraint, a transaction | Against the real database engine, not an in-memory stand-in |
| The agreement between two services | A contract test, or both sides running |
| Wiring, configuration, permissions, routing | The assembled application |
| A journey a user must be able to finish | A few end-to-end tests |

Then choose where the test touches the code and what it replaces:

- **Enter where callers enter.** Tests that use the public interface survive refactoring. If a pure refactoring forces you to edit a test, the test was tied to the implementation.
- **Prefer the real dependency** when it is fast and repeatable. Next best is a maintained fake, then a stub. Replace what is slow, random, costly or outside your control: the clock, randomness, payment providers, email.
- **Assert on the result, not the route to it.** Check the returned value or the stored state. Check that a call was made only when the call is itself the effect, such as sending an email or charging a card.
- **Remember that a stub holds your assumption.** If you wrote both the code and the stubbed reply, the test cannot tell you that the real reply differs. Cover that somewhere with a larger test.

These preferences follow [Unit Testing](https://abseil.io/resources/swe-book/html/ch12.html) and [Test Doubles](https://abseil.io/resources/swe-book/html/ch13.html) in *Software Engineering at Google*.

## 3. Write it so a failure explains itself

- Name the behaviour and the outcome: "a book returned early costs nothing", not "test fee 2".
- Keep every input that matters to the result visible in the test. Some repetition is better than a helper that hides it.
- Write expected values as literals. A value computed the way the code computes it repeats the code's mistakes.
- Avoid loops, conditions and string building in the test body. Nobody tests the test.

## 4. See it fail for the right reason

Do this for every new test. It is the only direct evidence that the test can fail.

- **Bug fix:** run the new test against the code without the fix. With the fix committed, `git checkout <base> -- <source file>`, run, then `git checkout HEAD -- <source file>`.
- **New behaviour:** write the test first, or remove the behaviour for a moment.
- **Existing code:** break the line you claim to protect. Drop a limit, flip a comparison, return early, skip the save.

Then read the failure, not only its colour:

| What you see | What it means |
|---|---|
| Expected 500, got 1500 | Right reason: the assertion noticed the behaviour |
| Import, compile or setup error | The test never reached the behaviour. Proves nothing |
| Timeout or connection refused | The environment failed, not the behaviour |
| A different test fails, yours passes | Yours does not protect this |
| Still green | The test cannot see this break. Fix the test, or your belief about the code |

Undo the break and confirm with `git diff` that nothing is left behind. To do this systematically on important code, use a mutation testing tool (see `mutation-testing`).

## 5. Recognise tests that cannot fail

| Pattern | Why it stays green | Repair |
|---|---|---|
| Asserts only "not null", "no error" or "greater than zero" | Wrong values pass too | Assert the exact value |
| Asserts on what the stub was told to return | Tests the stub | Assert on what your code did with it |
| Expected value comes from the function under test, or a copy of it | Both sides move together | Use a literal worked out by hand |
| Assertion inside a callback, `if` or `catch` that may not run | No assertion runs | Assert unconditionally, or assert that the branch ran |
| Asynchronous assertion that is not awaited | The test ends first | Await or return it |
| Expects "an error" of any kind | A typo also throws | Match the type and the message or code |
| Snapshot refreshed whenever it differs | Accepts any output | Review the difference, or assert the few fields that matter |
| Skipped, filtered out or never collected | Never runs | Check that the reported number of tests went up |

Line coverage does not reveal any of these, because it records that a line ran, not that anything checked the result. A [study of 31,000 generated suites](https://www.cs.ubc.ca/~rtholmes/papers/icse_2014_inozemtseva.pdf) for five Java systems found only a low to moderate correlation between coverage and fault detection once suite size was controlled for. Its authors advise using coverage to find under-tested code, not as a quality target. Follow that: read the uncovered lines, and do not argue from the percentage.

## 6. Deal with a flaky test

A flaky test passes and fails on the same code. Do not add a retry and move on: people stop believing a suite that fails at random, and then ignore real failures. Work through [references/flaky-tests.md](references/flaky-tests.md), which covers reproducing, common causes, quarantine and checking the fix.

## 7. Review someone else's tests

Read the tests before the implementation, and answer in this order:

1. Which behaviours did the change add or alter? List them from the description and the diff.
2. For each one, which test fails if it breaks? A gap here matters more than any style remark.
3. Would each new test really fail? Look for the patterns in section 5. If in doubt, break the code locally and run it.
4. Were existing assertions loosened, deleted or skipped? That is a change of contract and needs a stated reason.
5. Will the tests survive a refactoring, and will a failure tell the next person what broke?

Write a comment as a break the tests miss, since the author can check that:

- Poor: "Needs more tests."
- Good: "If I delete the 500 cent cap in `overdueFee`, all tests still pass. Could you add a case for a return long past the cap?"

## 8. Report the evidence

State what you ran, what you saw, and what is not covered.

- Poor: "Added tests, all green, 100% coverage."
- Good: "Three tests added for `overdueFee`. With the cap removed, the cap test fails (expected 500, got 1500). With the early-return guard removed, the early-return test fails (expected 0, got -50). Full suite: 212 passed, 0 skipped. Not covered: returns across a daylight saving change."

## Worked example

A library charges 25 cents for each full day a book is overdue, up to 500 cents.

```js
const DAY = 86_400_000;

export function overdueFee(due, returned, perDay = 25, cap = 500) {
  const days = Math.floor((returned - due) / DAY);
  if (days <= 0) return 0;
  return Math.min(days * perDay, cap);
}
```

Poor. This reaches 100% line coverage:

```js
test("calculates the fee", () => {
  assert.ok(overdueFee(new Date("2026-03-01"), new Date("2026-04-30")) > 0);
});
```

Better. Each test names a rule and pins a value:

```js
const due = new Date("2026-03-01");

test("a book returned 3 days late costs 75 cents", () => {
  assert.equal(overdueFee(due, new Date("2026-03-04")), 75);
});
test("the fee stops at 500 cents however late the book is", () => {
  assert.equal(overdueFee(due, new Date("2026-04-30")), 500);
});
test("a book returned early costs nothing", () => {
  assert.equal(overdueFee(due, new Date("2026-02-27")), 0);
});
```

Breaking the function by hand, one change at a time, gave this:

| Break | Poor test | Better tests |
|---|---|---|
| Remove the cap | passes | fails: expected 500, got 1500 |
| Remove the early-return guard | passes | fails: expected 0, got -50 |
| Multiply becomes add | passes | fails: expected 75, got 28 |
| `Math.floor` becomes `Math.ceil` | passes | **passes** |
| `days <= 0` becomes `days < 0` | passes | passes, correctly: zero days still costs 0 |

The fourth row is a real gap: no test returns a book part-way through a day. Adding one for 3 days and 5 hours, expecting 75, closes it, and with `ceil` it fails with 100. The fifth row changes nothing a caller can observe, so it needs no test.

## Check your work

- Each new test has been seen to fail on the behaviour it names, and the break is undone.
- The number of tests run went up by the number you added, with none skipped by accident.
- The new tests pass repeatedly and in a different order.
- The report says what remains uncovered.

## Further reading

- [Testing Overview](https://abseil.io/resources/swe-book/html/ch11.html): test size and scope, and the limits of coverage.
- [Does mutation testing improve testing practices?](https://arxiv.org/abs/2103.07189): for 70% of the high-priority bugs studied, breaking the code on purpose at review time would have exposed the missing test, although existing tests already covered the changed lines.
