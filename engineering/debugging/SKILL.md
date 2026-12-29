---
name: debugging
description: "Find and fix the cause of a defect by experiment: reproduce it, observe, form competing hypotheses, run the test that separates them, bisect, explain the full chain from defect to failure, fix, prove the fix and prevent a repeat. Use for a failing test, wrong output, crash, regression, slow or intermittent behaviour, a fix that did not hold, or when deciding whether to stop investigating."
---

# Debugging

Debugging is finding out why something happens, then changing the cause. A common way for it to go wrong is to
accept a plausible story before anything has tested it.

Three words are used here in the sense Andreas Zeller gives them in
[The Debugging Book](https://www.debuggingbook.org/html/Intro_Debugging.html):

- A **defect** is the error in the code.
- A **fault** is the wrong state it causes while running.
- A **failure** is what somebody sees.

The failure may appear far from the defect. Debugging means working back along the chain.

## Before you start

**If users are being harmed, reduce the harm first.** Undo the release, divert traffic or switch the feature
off. Save logs and state before they disappear. Google's
[chapter on troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) puts this ahead of finding
the cause. Then investigate without the pressure.

If the cause is visible, such as a misspelt name in the error message, fix it and go to step 8. The full process
is for when your first explanation is a guess.

Copy [assets/investigation-log.md](assets/investigation-log.md) when the work will last more than a few minutes.
It saves you from repeating tests and lets someone else continue.

## Steps

### 1. State the failure

Write what you did, what you expected, what happened, and why you expected it. Include exact messages, versions,
time and data.

Check the expectation. Sometimes the program is right and the specification or the test is wrong.

### 2. Reproduce it

Get one command or a short list of steps that shows the failure. Then make it smaller: remove data, settings and
steps while the failure remains. What cannot be removed is a clue.

If it will not reproduce, compare environments: version, configuration, data, time, load, order of events. For
intermittent failures, measure how often it fails before changing anything.
[scripts/repeat.sh](scripts/repeat.sh) runs a command many times and counts. Run it
from your project, using its full path. See
[references/hard-cases.md](references/hard-cases.md).

### 3. Observe before explaining

Read the whole message, starting with the first error, not the last. Look at the actual values. Ask what changed
recently. Find the boundary: the last point at which the state is right, and the first at which it is wrong.

Keep facts and guesses apart in your notes. "The total is 40 too high" is a fact. "It counts twice" is a guess.

### 4. Write competing hypotheses

Write at least two, preferably three, that would each explain **all** the facts. A single hypothesis is easy to
become attached to. John Platt, following T. C. Chamberlin, gives this as the reason for keeping several, in
[Strong inference](https://hahana.soest.hawaii.edu/cmoreserver/summercourse/2008/documents/1964_Science_Platt.pdf).

Each must say how the cause produces the failure, and must be able to be wrong. "Something is off with the
cache" cannot be tested. "The cache returns the entry of the previous user because the key leaves out the user"
can.

Your list will be incomplete. Add a line for "none of these", and take it seriously if results do not fit.

### 5. Design the test that separates them

For each candidate test, write what each hypothesis predicts. **Choose a test for which the predictions
differ.** If all predict the same result, the test cannot teach you anything, however easy it is.

Among tests that do separate them, prefer the cheap, safe and likely to settle it. Change one thing at a time,
and undo it afterwards.

### 6. Run it and update

Write down the result, including results that ruled something out. Remove what is excluded, refine what is left,
and repeat from step 4.

If a result surprises you, check the test: is this the code you think is running, the right environment, the
right data? An exclusion is only as good as those assumptions.

**Bisect when there is an order to search.** If it worked in an old version and fails now, `git bisect` finds
the commit in about log2(n) tests. The same halving works on input, configuration and the stages of a pipeline.
See [references/bisecting.md](references/bisecting.md).

### 7. Confirm the cause, not a symptom

You are ready to fix it when you can answer both of Zeller's questions:

- **Causality:** how does this defect produce this failure, step by step?
- **Incorrectness:** why is this code wrong, by which rule or specification?

Then test the explanation in both directions. Removing the suspected cause should remove the failure, and
putting it back should bring the failure back.

Signs that you have only a symptom:

- The fix checks for the one bad value, and nobody knows where the value comes from.
- It works after a restart, a longer wait or a retry, for unknown reasons.
- Part of the evidence is unexplained.

Ask "why was that possible?" until the answer is something you can change. There may be several contributing
causes, so do not force a single one.

### 8. Fix

Fix it where the state first becomes wrong. Make the smallest change that corrects the defect, and keep clean-up
separate. Remove temporary logging and earlier attempts that did not help.

Sometimes a temporary measure at the symptom is right. Label it, and record the remaining work.

### 9. Prove it

1. A test that reproduces the failure **fails without the fix, for the expected reason**.
2. The same test passes with it.
3. The original steps now work, in the original environment if possible.
4. The other tests still pass.

For an intermittent failure, a few clean runs prove little. The number needed is in
[references/hard-cases.md](references/hard-cases.md).

### 10. Prevent a repeat

- Search for the same mistake elsewhere.
- Keep the regression test.
- Ask what would have caught it sooner: a constraint, a type, an assertion, an alert. Add one if its cost is
  reasonable.
- Record the cause and the evidence in the commit message or ticket.

Prefer a change to the system over "be more careful". Google's
[workbook on postmortems](https://sre.google/workbook/postmortem-culture/) gives the reason: changing human
behaviour is less reliable than changing the system.

## Worked example

An online shop's daily report says 1,204 orders. The finance team counts 1,187.

**Facts.** The report is 17 too high. It was right last month. The query joins orders to payments.

**Poor approach.** Suspect the time zone, change it, see 1,204 again, add `DISTINCT`, see 1,187, and finish. The
number matches, but nobody knows why there were duplicates. The revenue column, which is summed over the same
rows, is still wrong.

**Good approach.**

| Hypothesis | Prediction: the 17 extra rows ... |
|---|---|
| H1. The day starts at midnight UTC, not local time | are different orders, created near midnight |
| H2. The join repeats orders that have several payments | have an order number that is already in the report |
| H3. Cancelled orders are counted | are different orders, with status cancelled |
| None of these | show some other pattern |

One query, listing the extra rows, separates all of them. Changing the time zone would have tested only H1.

**Result.** All 17 are repeated order numbers. H1 and H3 cannot explain that.

**Causality.** Those orders each have a failed payment and a successful one. The join returns a row for each
payment, and the count counts rows. **Incorrectness.** The report is defined as one row per order. **Why now?**
Since this month customers can retry a declined card.

**Fix.** Select the successful payment for each order before joining. This corrects both the count and the
revenue.

**Proof.** A test with an order that was declined once and then paid gives 2 before the fix and 1 after. The
report for that day now says 1,187.

**Prevention.** Two other reports use the same join, and one has the same defect.

## When to stop

Stop looking for the cause when one of these is true, and say which:

| Situation | What to do |
|---|---|
| The cause is confirmed as in step 7 | Fix and prove it |
| Harm is contained, and finding out would cost more than the failure does | Record the evidence, add detection, set a condition for reopening |
| It cannot be reproduced, and the evidence has run out | Add the logging that would settle it next time, then wait for it |
| The defect belongs to someone else | Send them the smallest reproduction; note your workaround |
| You are repeating yourself, or several hypotheses in a row have failed | Do not stop, but change method: recheck the facts, explain it to someone, or bisect |

In production, a definite proof is not always possible. "Probable cause, not confirmed, because ..." is an
honest result. "Fixed", when the failure merely stopped, is not.

Do not stop because the failure went away by itself. It is now an intermittent failure.

## Common failures

- **Changing several things at once.** It works, and you do not know why.
- **Trusting coincidence.** Two things that move together may share a cause.
- **Assuming the last cause again.** Similar symptoms can have different origins.
- **Blaming the library, compiler or hardware first.** Possible, but test your own code before.
- **Ignoring what does not fit.** The odd fact is often the most useful one.

## How far the method can be trusted

Platt's claim that this approach explains why some sciences advance faster has been
[criticised for lack of historical evidence](https://cornerstone.lib.mnsu.edu/psyc_fac_pubs/37/), and the same
critics point out that nobody can list every possible hypothesis. The recommendation here is narrower: writing
rival predictions shows, before you spend the time, whether a test can tell you anything.
