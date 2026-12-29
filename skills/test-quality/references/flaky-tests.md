# Flaky tests

A flaky test gives different results for the same code. This page covers how to confirm one, find the cause, and show that it is fixed.

## Decide what you are looking at

1. Rerun the same commit. If the result changes, the test is flaky, or the code is.
2. Do not assume the test is at fault. A race in the product looks the same as a race in the test. [Google's account of its own suite](https://testing.googleblog.com/2016/05/flaky-tests-at-google-and-how-we.html) reports failures dismissed as flaky that later proved to be real defects.
3. Keep the evidence from the failing run: seed, test order, time, machine and full output. A passing rerun often overwrites it.

## Reproduce it

Try the cheap conditions first, and change one at a time:

| Try | Exposes |
|---|---|
| The test alone, many times | Randomness or timing inside the test |
| The whole file or suite in random order | State left behind by another test |
| In parallel, on a loaded machine | Races, short timeouts, shared ports |
| Another time zone, a date at the end of a month | Dependence on the clock |
| With the network off | Hidden external calls |

In Go, for example, `go test -run 'TestReserveSeat' -count=200 -race ./booking` repeats one test with the race detector, and `go test -shuffle=on ./booking` randomises the order and prints the seed so you can repeat it.

If 200 runs pass, you have not shown that the test is sound. A test that fails once in 200 runs still passes 200 in a row about 37% of the time.

## Common causes

In a [study of 201 fixes to flaky tests](https://mir.cs.illinois.edu/marinov/publications/LuoETAL14FlakyTestsAnalysis.pdf) in 51 open-source projects, the three largest groups were waiting for asynchronous work, concurrency, and dependence on test order.

| Cause | Sign | Fix |
|---|---|---|
| Fixed sleep before an assertion | Fails on slow machines | Wait for the condition itself, with a generous upper limit |
| Race between threads or requests | Fails under load | Synchronise, or remove the sharing. Check whether users can hit it |
| Depends on test order | Passes alone, fails in the suite, or the reverse | Each test creates and removes its own data |
| Real clock or time zone | Fails at midnight or at month end | Pass the time in |
| Unseeded randomness | Rare and unrepeatable | Fix the seed, and print it on failure |
| Unordered results compared in order | Items swapped | Sort, or compare as a set |
| Shared account, port or file | Fails when run in parallel | Unique names, a port chosen by the system, a temporary directory |
| Live external service | Fails with their outages | Replace it here, and test the integration separately |

Raising a sleep makes the failure rarer without removing it. In the same study, waiting for the condition often removed the flakiness completely.

## If you cannot fix it today

Quarantine beats both ignoring and deleting:

1. Move it out of the set that blocks merging, but keep running it.
2. Record an owner, a date to decide by, and what is unprotected meanwhile.
3. On that date, fix it, replace it with a smaller test, or delete it and accept the gap openly.

An automatic retry buys time in the same way and hides the same problem. If you use one, record every retry so the rate stays visible. [Google's experience](https://abseil.io/resources/swe-book/html/ch11.html) is that tests begin to lose their value as flakiness approaches 1%.

## Show that it is fixed

1. State the cause in one sentence. "Added a wait" is not a cause.
2. Reproduce the failure reliably, for example by adding a delay at the suspected point.
3. Apply the fix and run under the same conditions. It should now pass every time.
4. Remove the artificial delay. Confirm that the test still fails when the behaviour it protects is broken.

Example: "`TestReserveSeat` read the seat before the background worker had saved it. With a 200 ms delay added to the worker it failed 50 of 50 runs. It now waits for the reservation to appear, up to 5 seconds, and passed 50 of 50 with the delay in place."

## Prevent new ones

The same study found that 78% of the flaky tests were flaky when first written. Run a new test repeatedly and in random order before merging it, while you still remember how it works.
