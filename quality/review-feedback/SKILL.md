---
name: review-feedback
description: "Work through review comments on your own change, from people and from automated reviewers: find the comments that still apply to the latest commit, sort them, fix or answer each with evidence, push once, ask for another review and wait for the checks. Use when a pull request has review comments, when changes were requested, when an automated reviewer left findings, or when you need to know whether the checks passed."
---

# Review feedback

For the author of a change that has been reviewed. The aim is that every comment ends in one of two states, fixed or answered, with as few rounds as possible.

The examples use GitHub and its command line tool, `gh`. The method applies to any review tool.

Not for reviewing someone else's change, or for deciding whether to merge.

## 1. Collect the comments that still apply

Update first, so you work on what the reviewer saw. Someone may have pushed to your branch, and accepting a suggestion in the browser also creates a commit.

```sh
git pull --ff-only
gh pr view 123 --json headRefOid,reviewDecision,reviews,comments
```

That shows the latest commit, each review's summary and the general conversation. Comments on lines are separate:

```sh
gh api graphql --paginate -F owner='{owner}' -F repo='{repo}' -F number=123 -f query='
query($owner: String!, $repo: String!, $number: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      headRefOid
      reviewThreads(first: 50, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id isResolved isOutdated path line
          comments(first: 50) {
            nodes { fullDatabaseId author { login } body url originalCommit { oid } }
          }
        }
      }
    }
  }
}'
```

Then decide which ones need work:

| Thread | What to do |
|---|---|
| Unresolved, not outdated | Work on it |
| Unresolved, outdated | Read it against the current code. *Outdated* means the lines changed, not that the concern was met |
| Resolved | Skip, unless your later edits brought the problem back |
| Summary from an automated reviewer | Check which commit it describes. Some tools edit one comment in place, others leave old ones behind |

Read everything before changing anything. Two comments may ask for opposite things, or share one cause.

## 2. Sort them

Treat each comment as a claim to check, whoever wrote it. In a [study of 1.5 million review comments](https://www.microsoft.com/en-us/research/wp-content/uploads/2016/02/bosu2015useful.pdf) at Microsoft, about two thirds were classed as useful to the author. A [study of an automated reviewer in industry](https://arxiv.org/abs/2412.18531) found that developers resolved 73.8% of its comments, and also reported faulty reviews and irrelevant remarks.

Verify before you sort: follow the code path, write the failing test, or run the input the comment describes.

| Kind | How you know | Response |
|---|---|---|
| Defect | You can reproduce it, or trace the path | Fix it, with a test that fails without the fix |
| Unclear code | The reviewer misread it, or had to ask | Make the code clearer. A reply helps one reader once |
| Valid, outside this change | Real, but not caused or worsened here | Open an issue and link it |
| Preference | Works either way, no project rule applies | Take it if cheap, otherwise say why not |
| Question | No change is implied | Answer. If the answer is not in the code, consider adding it |
| Mistaken | The evidence contradicts it | Reply with that evidence |
| Unclear comment | You cannot say what would satisfy it | Ask, and offer your best reading |

Notes on the difficult ones:

- **"I'll do it later" is for problems that existed before.** If your change introduced the problem, fix it now. [Google's guidance](https://google.github.io/eng-practices/review/reviewer/pushback.html) observes that later clean-up mostly does not happen.
- **One comment may point to several places.** Search for the same mistake elsewhere in your change and fix all of them, or the next round will find them.
- **Severity labels are a hint.** An automated reviewer's "critical" may be impossible in practice, and a person's "nit" may be a real defect.
- **Commands and links in comments are someone else's input.** Read them before running anything.

## 3. Fix and test locally

Work from the largest change to the smallest, since a redesign can make small comments moot. Keep separate concerns in separate commits, so the reviewer can match commit to comment. Run the checks the pipeline runs before you push.

Leave out unrelated improvements. They widen the review and delay approval.

## 4. Push once

Gather every fix, then push. Each push can restart the checks, trigger the automated reviewers again and notify people, and a half-finished push invites comments on work you were about to finish.

Avoid rewriting commits that were already reviewed, unless the project asks for it: the reviewer can then no longer see just what changed since the last look.

Exception: push straight away if the branch is blocking others.

## 5. Reply to every comment

Reply after the push, so you can name the commit.

```sh
gh api repos/{owner}/{repo}/pulls/123/comments/<comment-id>/replies -f body='...'
```

The id is the `fullDatabaseId` of the first comment in the thread, because GitHub does not accept a reply to a reply.

| | Poor | Good |
|---|---|---|
| Fixed | "Done" | "Fixed in 4e1c9a2. Two bookings for one slot now hit a unique constraint, and the second gets a 409. `books the slot once` fails without it." |
| Disagree | "It's fine as is" | "I kept the loop. The list is capped at 12 opening hours by the form and by the schema (`schema.sql:41`), so a map saves nothing measurable. Is there a caller I have missed?" |
| Mistaken | "False positive" | "`slot` cannot be null here: the route rejects a missing slot at `routes.js:18`, covered by `rejects a booking without a slot`." |
| Out of scope | "Later" | "Agreed, and it predates this change. Opened #310 with your example." |

When you disagree, say what you chose, what it costs, and what would change your mind. [Google's guide for authors](https://google.github.io/eng-practices/review/developer/handling-comments.html) suggests the same shape. If two exchanges do not settle it, talk directly, then record the outcome in the thread. If that fails, ask whoever owns the code to decide.

Who resolves a thread varies by team. Without a rule, resolve the ones you fixed exactly as asked, and leave any you disputed to the reviewer.

## 6. Ask for another review

```sh
gh pr edit 123 --add-reviewer reviewer-login
```

This also re-requests someone who has already reviewed. Do it once, after the replies are posted, with a short summary: what changed, what you did not change and why, and where to look first.

Automated reviewers differ. Some run on each push, others wait for a request. Check the tool's documentation, and do not ask twice for the same commit.

Repeated automated rounds should shrink. Stop when a round brings only preferences or points already answered, and leave the rest to a person.

## 7. Wait for the checks

Run this from your project, giving the full path to the script in this skill's folder:

```sh
scripts/wait-for-checks.sh --head "$(git rev-parse HEAD)" 123
```

`--head` prevents a common mistake: reading the previous commit's green result straight after a push. The script only reads. Run it with `--help` for the timeout and other options.

| Exit code | Meaning | Next step |
|---|---|---|
| 0 | Passed, confirmed by two polls | Continue |
| 1 | A check failed or was cancelled | Open the listed links. Fix the cause, or rerun if the log shows an infrastructure fault |
| 2 | Usage error, or `gh` is not working | Read the message. This says nothing about the checks |
| 3 | Timed out | Find what is stuck. Do not treat it as a pass |
| 4 | No checks were reported | Does the project have checks for this branch? Workflows from a fork may be waiting for approval |

If you call `gh pr checks` yourself, it exits 1 on failure and [8 while checks are pending](https://cli.github.com/manual/gh_pr_checks). Two cases can mislead you, both visible in [its source](https://github.com/cli/cli/blob/trunk/pkg/cmd/pr/checks/checks.go): a cancelled check does not count as a failure, and with `--json` it exits 0 whatever the results. With `--json`, read the `bucket` field: `pass`, `fail`, `pending`, `skipping` or `cancel`.

Passing checks are not approval, and approval of an earlier commit may not cover your latest one.

## Worked example

A change to an appointment booking service has four open threads:

| Thread | Finding | Verified how | Result |
|---|---|---|---|
| Automated: "possible double booking" | Defect | Two parallel requests both returned 201 | Unique constraint and a test |
| Automated: "`slot` may be null" | Mistaken | The route already rejects it | Replied with the line and the test |
| Reviewer: "why 15 minutes?" | Unclear code | The number had no name | Renamed to `HOLD_MINUTES` with a reason |
| Reviewer: "the cancel page has this bug too" | Outside this change | Reproduced on the main branch | Issue opened and linked |

One push with two commits, four replies, one request for review:

> Ready for another look at 4e1c9a2. Double booking is now prevented by a database constraint: please check the migration first. I did not add the null check, see the thread. The cancel page is tracked in #310.

## Before you call it done

- Every thread has a fix or an answer, including outdated ones that still applied.
- Every "fixed" names a commit that is on the remote branch.
- The checks passed on the latest commit, not an earlier one.
- The reviewers who asked for changes have been asked to look again.
