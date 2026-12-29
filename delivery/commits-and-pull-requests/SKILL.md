---
name: commits-and-pull-requests
description: "Turn finished work into small commits with clear messages and a pull request that is easy to review: checking the diff, splitting changes, writing messages in the repository's style, describing evidence, and answering review comments. Use when work is ready to commit, when a branch needs tidying before review, when opening a pull request, or when replying to review."
---

# Commits and pull requests

A commit explains one change to somebody who finds it later with `git blame`. A pull request helps somebody decide today whether to merge. They need different text.

The repository's own rules come first. Read its contributing guide and `git log --oneline -20` before anything else, because prefixes, sign-offs, trailers and branch names vary.

## Before you commit

1. See everything: `git status`, `git diff` and `git diff --staged`.
2. Sort the changes into units. One unit is one reason to change. Formatting and renames go in their own commit, so a reviewer can skim them.
3. Stage a unit by naming files, or with `git add -p` when one file holds two. Avoid `git add -A` until you have read `git status`: it also takes scratch files, screenshots and `.env`.
4. Check what is staged: `git diff --staged`, then `git diff --staged --check`, which exits with a non-zero status for conflict markers and trailing spaces.
5. Run the tests that cover the unit. A test belongs in the same commit as the code it proves.

If you are on the default branch, create a branch first.

**A secret in a commit.** Not pushed: rewrite the commit. Pushed: [revoke or replace the secret first](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository). Rewriting history does not reach clones, forks or cached pages.

## Write the message

- First line: what the commit does, as an instruction, about 50 characters, no full stop. [Git's documentation](https://git-scm.com/docs/git-commit#_discussion) suggests the length. The rest is common convention.
- Use a prefix such as `fix:` or `feat(search):` only if the log does. Where a release tool reads messages, the prefix decides the version, so choose it with care ([Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)).
- Add a body when the reason is not visible in the diff: the problem, why this solution, what you rejected. Leave out a list of files.
- Add only trailers the repository asks for.

| Poor | Why | Better |
|---|---|---|
| `fix bug` | which one? | `Stop charging twice when checkout is retried` |
| `update service and tests and config` | three reasons, or none stated | three commits |
| `changes from review` | means nothing after the merge | fold into the commit it corrects |
| `Refactor loan code (no behaviour change)` with a changed default | the message is wrong | separate the default into its own commit |

A body that helps:

~~~text
Stop charging twice when checkout is retried

The payment provider can answer after our 10 second limit. The customer
presses Pay again and we create a second charge.

Send the order id as the idempotency key, so the provider returns the
first charge. Raising the limit was not enough: the slowest answer last
month took 48 seconds.
~~~

## Tidy before review

Correct an earlier commit on a branch that only you use:

~~~bash
git commit --fixup=<commit>
git rebase -i --autosquash origin/main
~~~

Check that every commit works by itself, which keeps `git bisect` useful:

~~~bash
git rebase --exec 'make test' origin/main
~~~

The rebase stops at the first commit that fails. Once reviewers have started, add new commits instead of rewriting, unless the team prefers otherwise. A rewrite can detach their comments and hides what changed since they last looked.

## Push and open the pull request

Pushing, opening a pull request and merging affect other people. If the change belongs to someone else, or the team decides these steps together, stop after the commits and report what is ready. If the team reviews changes before they are pushed, do that now (`code-review` is one way).

1. `git fetch origin`, then list what will be reviewed: `git log --oneline origin/main..HEAD`. Use two dots. For `git log`, three dots also list commits that are only on `main`.
2. Read the same diff the reviewer gets: `git diff origin/main...HEAD`. Here three dots are right. They [compare with the point where the branch started](https://git-scm.com/docs/git-diff).
3. If commits from other work appear, move your commits to a clean branch or say in the description what this branch depends on. For planned dependent branches see `stacked-changes`.
4. Push. After a rewrite use `git push --force-with-lease --force-if-includes`, never plain `--force`, so a colleague's new commit is not overwritten.
5. Open it as a draft if you still expect to change the design.

**Title.** Same style as a commit subject. With squash merging it often becomes the commit on the default branch. On GitHub the default for a pull request with one commit is [that commit's message, not the title](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/configuring-commit-squashing-for-pull-requests), so check the box before merging.

**Description.** A few sentences: the problem, what changed, how you know it works, and where you want the reviewer to look hardest. Name what you did not test.

~~~markdown
Poor:
Updated the checkout service and added tests. Please review.

Good:
A slow payment answer let customers pay twice for one order. Checkout now
sends the order id as the idempotency key, so a retry returns the first charge.

Checked with the provider's test mode: two requests for order 1042, one charge.
`make test` passes. Not tested: refunds of charges made before this change.

Please look closely at `retry_policy.py`. The key must not change between tries.

Closes #318
~~~

GitHub acts on `Closes #318` [only when the pull request targets the default branch](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue).

**Size.** Smaller is reviewed faster and better. Google's guide calls [100 lines reasonable and 1000 usually too large](https://google.github.io/eng-practices/review/developer/small-cls.html). Generated files and pure renames count for less. Say which files those are.

## Answer review comments

Check each comment against the code before you change anything, whoever wrote it.

- **Right:** fix it, reply with the commit.
- **Wrong:** reply with the fact that shows it, for example the line or the test. Do not change correct code to end a discussion.
- **Right but separate:** open an issue, link it, and leave this change alone.
- **Matter of taste:** follow the repository's style. If there is none, the author decides.

## Check the result

- Every commit message is still true after the last edit.
- `git log origin/main..HEAD` holds only this work, and `git status` is clean or the leftovers are explained.
- The checks have finished, not only started, on the latest commit.

## Common failures

- A hook fails and `--no-verify` makes it go away. Fix the cause, or tell the reviewer that you skipped it and why.
- "Tests pass" was true before the last change. Run them again on the commit you push.
- The pull request grows during review. Move new work to a second one.
