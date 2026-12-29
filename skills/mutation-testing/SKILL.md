---
name: mutation-testing
description: "Run mutation testing and act on the result: choose a tool for Go, JavaScript, TypeScript or Rust, limit the run to changed code, set timeouts and workers, then sort every surviving mutant into a missing test, an equivalent change or code to delete. Use to check that new tests detect broken behaviour, to set up or repair a mutation check in continuous integration, or to audit the tests of a critical module."
---

# Mutation testing

A mutation tool makes a small change to your code, such as `<` to `<=`, and runs the tests. If a test fails, the mutant is killed. If all pass, it survives: you have found a change in the code that no test notices.

The list of survivors is the useful output. The score is only a summary of it.

## When to use it

Use it on code where a wrong result is costly and tests are fast: pricing, permissions, date rules, parsers, state changes. Start with the lines you just changed.

Leave it out where tests are slow or random, or where most code is wiring. A flaky test corrupts the result, because a random failure counts as a kill. For one small function, breaking it by hand is quicker.

There is evidence that it pays off. A [study of 357 real faults](https://homes.cs.washington.edu/~mernst/pubs/mutation-effectiveness-fse2014.pdf) found that killing mutants correlates with detecting real faults, independently of coverage. The same study found that 17% of the faults were not coupled to any mutant, so a perfect score does not mean the code is correct.

## 1. Prepare

1. Run the normal tests. They must pass, repeatedly, or the result means nothing.
2. Note how long they take. The cost is roughly the number of mutants times the time to run the tests that cover each one.
3. Check whether the project already has a mutation task and configuration, and use those.

## 2. Choose the tool and the scope

| Language | Tool | Changed code |
|---|---|---|
| Go | Gremlins | `gremlins unleash --diff origin/main` |
| Go | gooze | `gooze run --diff origin/main ./...` |
| Go | gomu | `gomu run --changed-lines` |
| JavaScript, TypeScript | StrykerJS | `npx stryker run --incremental` |
| Rust | cargo-mutants | `cargo mutants --in-diff change.diff` |

Flags, defaults, timeouts, thresholds, exit codes and ways to ignore code are in [references/tools.md](references/tools.md), with the versions they were checked against. These tools change quickly: compare with `--help` on the version you have.

For Go, prefer the tool the project already uses. When starting fresh, try two on one package and keep the one whose survivors you find worth reading.

Scope by situation:

- **On a change:** changed lines only. Google's system works this way, and [its authors report](https://arxiv.org/abs/2102.11378) that filtering the mutants, and limiting how many are shown in a review, made them more useful to developers.
- **On the main branch, on a schedule:** everything, without cached results. A run limited to changed source lines can miss a weakened test, since deleting a test changes no source line.
- **On one critical module:** a full run, before a risky refactoring.

## 3. Check the run before reading the score

- **Mutants were tested.** No mutants, or all timed out, is not a pass, though some tools exit 0.
- **Timeouts are few and stable.** Many timeouts mean the limit is too short or the machine is overloaded. Rerun with fewer workers, then with a longer limit.
- **You know how timeouts are counted.** gooze lowers the score for them, Gremlins leaves them out of its score, and gomu and StrykerJS count them as detected. The same run can look better or worse for that reason alone, so do not compare scores between tools.
- **Workers do not collide.** Tests that share a port, a file or a database need one worker, or separate resources.
- **Generated code is excluded.** Survivors there are noise.

## 4. Sort every survivor

Read the change and ask what a user would notice.

| Verdict | How to tell | Action |
|---|---|---|
| Missing test | You can name an input that gives a different, wrong result | Write that test. See it fail on the mutant and pass on the original |
| Equivalent | No input can show a difference | Record why. Ignore that one line, with the reason |
| Not worth a test | The result differs, but nobody relies on it: log text, a buffer size | Ignore it narrowly |
| Dead code | Nothing depends on the changed line | Delete the line |
| Tested elsewhere | A larger suite covers it | Run that suite against the mutant once to confirm |

"Not covered" is a separate case: no test runs the line at all. Decide first whether the code deserves a test.

The third verdict matters. At Google, developers first judged [85% of reported mutants](https://arxiv.org/abs/2102.11378) unproductive, meaning that a test for them would not improve the suite. A test written only to satisfy the tool pins the implementation and breaks on the next refactoring.

To confirm a mutant by hand, make the change, run the tests that cover the line, and undo it.

## 5. Set a threshold with care

- Begin by reporting without blocking. Learn what your survivors look like first.
- Then block on changed code, not on the whole repository, so nobody has to repair old code to merge a small fix.
- A small change may have two or three mutants, where one survivor means 50% or 67%. Require a minimum number of mutants, or cap the survivors instead.
- When the check fails, add a test or record an ignored mutant with its reason. Lowering the number hides the next real gap.

## 6. Report

| Location | Mutation | Verdict | Action |
|---|---|---|---|

Add the command, tool version, scope, exit code, counts for each status, and the score before and after.

- Poor: "Mutation score 92%."
- Good: "14 mutants on the changed lines: 12 killed, 2 survived, 0 timed out. One was a missing test, now added and seen to fail on the mutant. One is equivalent, explained below."

## Worked example

A library charges for each full day a book is overdue:

```js
const days = Math.floor((returned - due) / DAY);
if (days <= 0) return 0;
return Math.min(days * perDay, cap);
```

The tests cover 3 days late, very late and early. Five changes made by hand gave three kills and two survivors:

| Mutation | Verdict | Action |
|---|---|---|
| `Math.floor` to `Math.ceil` | Missing test. A book 3 days and 5 hours late would cost 100 instead of 75 | Added "part of a day is not charged". On the mutant it fails: expected 75, got 100 |
| `days <= 0` to `days < 0` | Equivalent. At zero days the next line gives 0 anyway | Recorded, no test |

Writing a test for the second would be wasted effort, because none can fail. The first is a billing error the suite would have let through.

## Common failures

| Symptom | Likely cause |
|---|---|
| Everything is killed | Tests fail without any mutation, or a flaky test is failing |
| Nearly everything times out | Limit too short, too many workers, or an outdated tool version |
| A mutant survives although a test clearly covers it | The test runs a separately built program or reads the source files, so it never sees the mutant |
| A score stays the same after tests changed | Cached results |
| The run takes hours | Scope too wide, or slow tests included |
