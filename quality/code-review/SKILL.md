---
name: code-review
description: "Review a code change for meaningful defects: your own branch before you push it, or someone else's pull request, patch or commit range. Covers pinning the commit, sizing by risk, choosing which areas to check (correctness, security, data and migrations, money and concurrency, interface contracts, tests, operations, requirements), disproving weak findings, writing findings the author can act on, and re-reviewing after fixes. Use when asked to review a change, check a diff before pushing, or look at a new version of a change already reviewed."
---

# Code review

The purpose is to find defects that would hurt users or the system, and to say clearly when there are none. Formatting, naming taste and alternative designs that work equally well are not defects. A linter or a style guide settles those faster than a person can.

Use this for a bounded change: a branch, a pull request, a patch, a commit range. It is the wrong tool for judging a design before code exists (see `architecture-review`), for tidying code that already works (see `code-simplifier`), or for auditing a whole codebase.

## What you need

- The repository, the commit under review and the branch it will merge into.
- The stated purpose: a ticket, a specification or the change description.
- The project's own rules, such as a contributing guide. They override this document.
- For a second look, your earlier findings and the commit you reviewed.

Treat the description, the code comments and the author's replies as claims to check. "Covered by tests" and "no behaviour change" are both easy to verify and often wrong.

## 1. Pin the change

Review one exact commit and record its full hash. A branch can move while you read, and a finding against code that has changed wastes the author's time.

```bash
git fetch origin
head=$(git rev-parse --verify 'origin/renew-loans^{commit}')
base=$(git merge-base origin/main "$head")
git diff "$base" "$head"
```

Compare against the merge base, not the tip of the target branch. Otherwise work that landed on the target since the branch started appears as deletions.

- **Someone else's change.** Read it in a separate checkout so your own work stays untouched: `tmp=$(mktemp -d); git worktree add --detach "$tmp/review" "$head"`. Remove it afterwards with `git worktree remove "$tmp/review"`.
- **Your own change.** Commit first, then review the commit. Check `git status` for files you forgot to add and `git log "$base..$head"` for commits that belong to other work.
- **Already merged.** The merge base with the target is now the change itself, so the diff is empty. For a merge commit `M`, use `git diff M^1...M^2`. For a squashed commit, use `git show`.

[scripts/change-scope.sh](scripts/change-scope.sh) prints the resolved commits, the size without generated files, and the areas each file may need. It only reads the repository. From this skill's folder: `scripts/change-scope.sh -C <repository> origin/main <commit>`.

## 2. Work out what the change should do

Write one sentence: "After this change, X happens when Y." If the description and the code do not let you write it, ask before reading further. You cannot call behaviour wrong without knowing what was intended. If the whole approach is mistaken, say so now, before commenting on code that will be replaced.

## 3. Size the review by risk

Risk comes from what the code can damage, how many people it reaches and how hard it is to undo. Line count is only a hint: one changed line in a permission check outranks 500 lines of new help text.

| Level | Typical change | What to do |
|---|---|---|
| Light | Documentation, copy, test-only or a local change with an obvious effect | One careful read. No area references needed |
| Standard | New or changed behaviour that can be reverted by redeploying | Correctness, tests, requirements, and each area the change touches |
| High | Permissions, money, stored data, migrations, public interfaces, concurrency, or anything a redeploy cannot undo | As standard, one separate pass per area, and a second reviewer for any blocking finding |

If you cannot hold the change in your head, ask for it to be split. When it cannot be split, review it in parts, state which parts you covered, and take breaks between them. Leave generated files out of the size, but check that they match their source.

## 4. Choose the areas

Open only the references the change needs. Each gives the questions to ask, how to trace the answer, and what is not worth reporting.

| Area | Read it when the change touches |
|---|---|
| [Correctness](references/correctness.md) | Any executable code |
| [Security](references/security.md) | Who can call something, untrusted input, secrets, personal data, dependencies |
| [Data and migrations](references/data-and-migrations.md) | Schemas, queries, stored formats, background jobs that read or write a database |
| [Money and concurrency](references/money-and-concurrency.md) | Amounts, balances, stock, bookings, retries, locks, parallel work |
| [Interface contracts](references/interface-contracts.md) | Anything another program, team or older version depends on |
| [Tests](references/tests.md) | Changed behaviour, or changed tests |
| [Operations](references/operations.md) | Configuration, flags, deployment order, jobs, logging |
| [Requirements](references/requirements.md) | A ticket, specification or promise in the description |

Write down which areas you skipped and why. A deliberate pass with one question in mind works better than a long list held in memory: in an [experiment with 150 participants](https://arxiv.org/abs/2202.04586), asking reviewers to focus on security made them about eight times more likely to find a planted vulnerability, and adding a checklist brought no significant further gain.

## 5. Read in context

1. Start with the file that carries the main decision, not the first in the alphabet. In [one experiment](https://arxiv.org/abs/2208.04259), one of two planted defects was much less likely to be found when its file came last.
2. Open the whole function, then its callers and what it calls. A diff hides the guard ten lines above and the caller that ignores the new return value.
3. Trace three cases through the new code: a normal input, an edge input, and a dependency that fails or times out.
4. Look at what was removed. A deleted check, test or retry leaves no trace in the new version.
5. Compare with a sibling that does the same job. If every other endpoint checks ownership and this one does not, you have a lead.
6. Run the narrowest check that would settle a doubt, such as one test or one query against a local database. Read unfamiliar code before you execute it.

Note leads as you go. They are not findings yet.

## 6. Try to disprove each finding

For everything you would call blocking or important, argue the author's side:

- Is the case already handled by a caller, middleware, type, database constraint, lock or feature flag?
- Can the input or ordering actually occur? Who sends it, and how often?
- Is every step from the changed line to the bad result a real call, or did you assume one?
- Did this change cause it, or make it worse? An older problem belongs in a separate ticket unless this change exposes it.
- Does the line still say what you quote at the pinned commit?

Drop what fails. Lower the claim where one link depends on something you cannot see, and name that link. Two people suspecting the same thing is not evidence. For a high-risk change, give a second reviewer the claim and the location without your reasoning, and ask them to break it.

## 7. Classify and rank

Say what kind of statement each one is:

- **Confirmed defect.** You traced or reproduced the failure.
- **Assumption.** It fails if something you could not check is true. Write it as a question and say what would settle it.
- **Suggestion.** The code works and could be better. Optional, few, and kept apart from defects.

Rank confirmed defects by consequence, reach and likelihood together:

| Rank | Meaning |
|---|---|
| Blocking | Realistic use leads to exposure of data, loss or corruption, wrong amounts, an outage, a broken consumer, or a missing core requirement |
| Should fix | A real failure with limited reach or an easy recovery |
| Minor | Real, rare and harmless enough to leave to the author |

Rank the effect, not the category. An unescaped value in a tool only its author runs is not the same as one on a public form. An assumption can block a merge only when the possible damage is severe, and then the request is for the missing fact.

## 8. Check your own correction

Before suggesting a fix, follow it as if it were a change you were reviewing. Adding a retry can duplicate a write. Adding a lock can cause a deadlock or a queue. Making a field required can reject existing clients. Catching an exception can hide it. If the correction has a cost, state it. If you are unsure of the best one, describe the result needed and leave the method to the author, who usually knows the code better.

## 9. Report

[references/writing-findings.md](references/writing-findings.md) has the format, with useful and unhelpful examples. The report contains:

```text
Reviewed: <full commit hash> against <merge base>
Purpose:  <your one-sentence understanding>
Verdict:  approve | approve with comments | changes needed | cannot decide yet
Findings: ranked, blocking first ("None" is a complete answer)
Questions: assumptions that need an answer
Suggestions: optional, at most a few
Covered:  areas checked, what you ran, areas skipped and why
Not checked: what you could not verify
```

Decide the verdict from the findings. Any blocking defect means changes are needed. "Should fix" items usually do not hold back a change that is otherwise an improvement, if the author agrees to handle them. Google's guidance is similar: [favour approval once a change clearly improves the codebase](https://google.github.io/eng-practices/review/reviewer/standard.html), even if it is not perfect.

Zero findings is a normal result. In [Cisco's data](https://static1.smartbear.co/support/media/resources/cc/book/code-review-cisco-case-study.pdf), 61% of reviews found nothing. Do not promote a suggestion to fill the space. "Covered" is what separates a clean review from a careless one.

For your own change, fix the confirmed defects, rerun the affected checks, and review the fix before you push. Send the report or post comments on someone else's change only if that is what you were asked to do.

## 10. Re-review

1. Pin the new commit. If history was only added to, read `git diff <reviewed> <new>`. After a rebase, use `git range-diff <old-base>..<reviewed> <new-base>..<new>`, which compares the two versions of the series.
2. Check each earlier finding against the code, not against the reply. Mark it fixed, still present, or withdrawn.
3. Review the fixes as new code, plus whatever they touch. Do not raise fresh minor points on lines you already passed.
4. When the author disagrees, consider first that they are right. Withdraw with a reason, or answer with evidence they have not seen. Once a risk is knowingly accepted by someone entitled to accept it, record that and stop.

## Worked example

A library service adds "renew loan". The diff has 60 lines: a route, a service method, one test.

- **Purpose:** a member extends their own loan by 14 days, at most twice, unless another member has reserved the book.
- **Level:** high, because it adds a permission decision and a limit that parallel requests could pass.
- **Areas:** correctness, security, concurrency, tests, requirements. Skipped: migrations and operations, since no schema or configuration changed.

| Lead | Attempt to disprove it | Result |
|---|---|---|
| Route loads the loan by id without checking the member | No middleware or query filters by member. `GET /loans/{id}` does | Confirmed, blocking |
| Two parallel requests could exceed two renewals | The update has `WHERE renewals < 2`, and the code checks the affected row count | Dropped |
| A reserved book can still be renewed | The ticket requires the check. No code reads reservations | Confirmed, blocking |
| Due date may be wrong across a clock change | Due dates are stored as dates with no time | Dropped |
| Nothing tests the renewal limit | Changing `< 2` to `< 3` leaves every test passing | Confirmed, should fix |

The report has three findings. The two dropped leads appear under "Covered", in one line, so the author knows they were checked.

## Common failures

- Reviewing the visible lines only, then reporting something a caller already prevents.
- Listing style points because nothing serious turned up.
- Writing "might" and "consider" where a failing case should be.
- Approving a large change after a quick scroll. Say it was not reviewed instead.
- Trusting green checks without reading what the tests assert.

## How much weight the size numbers carry

Smaller changes are easier to review. A [controlled experiment with 50 participants](https://sback.it/publications/emse2019a.pdf) found reviewers more effective on small changes. The well-known hourly rates are weaker evidence than they sound:

- "200 lines per hour" was tested by [Kemerer and Paulk](https://sites.pitt.edu/~ckemerer/PSP_Data.pdf) on developers reviewing their own small course programs. Slower reviews removed about 56% of code defects and faster ones about 46%. Going below 100 lines per hour showed no further gain.
- "200 to 400 lines at a time" comes from a review tool vendor's study at Cisco. It counted any requested improvement as a defect, and it found fewer defects per line in larger reviews while defects per hour stayed roughly constant.

Take from this that rushing costs defects. Do not use either number as a quota.
