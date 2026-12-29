---
name: repository-sync
description: "Bring one or several local Git repositories up to date without losing work, report which open pull requests can be merged, and clear out finished branches. Use when returning to a project after a break, before starting a change across several repositories, when deciding what to merge next, or when old branches have piled up."
---

# Repository sync

Two jobs that often go together: update local copies, and say what is ready to merge. Both are mostly reading. Agree on merging, deleting and force pushing separately with the owner.

## Inputs

The list of repositories, and whether you may delete branches. If the list is unclear, settle it first, and name the repositories in the report.

## 1. Look before you update

In each repository:

~~~bash
git status --short --branch
git stash list
git worktree list
git fetch --all --prune
git log --branches --not --remotes --oneline   # commits that exist only here
git symbolic-ref --short refs/remotes/origin/HEAD   # the default branch
~~~

If the last command fails, run `git remote set-head origin --auto` once. Do not assume `main`.

`--prune` removes only your copies of remote branches that no longer exist. It does not delete local branches.

Uncommitted changes and unpushed commits belong to somebody. Leave them where they are and report them. Do not stash to make an update easier: a forgotten stash is work lost slowly.

## 2. Update the default branch

| Situation | Do |
|---|---|
| `git log --oneline origin/main..main` prints anything | stop. Local `main` has commits the remote does not. Show them and ask |
| The default branch is checked out | `git merge --ff-only origin/main` |
| Another branch is checked out | `git fetch origin main:main`, which leaves your files alone |
| Either is refused as not a fast-forward | stop, show both sides and ask |
| Uncommitted changes block the merge | leave it, report it |

Run the log first: `git merge --ff-only` reports success when `main` is only ahead, so it does not warn you. Both update commands only move forward, so they cannot create a merge commit or drop one. Do not use `git reset --hard origin/main` to end a disagreement.

Leave feature branches alone. Rebasing somebody's branch is a separate decision.

## 3. Find finished branches

A branch whose remote is gone shows `[gone]`:

~~~bash
git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads
~~~

`[gone]` does not mean merged. Somebody may have closed the pull request or deleted the branch by mistake. `git branch -d` does not settle it either: after a squash merge it refuses, because the original commits are not in `main`. Test the content instead:

~~~bash
# Would merging this branch change main at all?
result=$(git merge-tree --write-tree origin/main "$branch") &&
  [ "$result" = "$(git rev-parse 'origin/main^{tree}')" ] &&
  echo "$branch adds nothing to main"
~~~

- **Adds nothing:** can be offered for deletion. A branch that was only just created, or whose work was reverted, also passes this test, so ask its owner. `-D` is needed after a squash merge, so list the names and tips first.
- **Anything else:** keep it and look at the pull request. The test also says "keep" when `main` has since changed the same lines, which is the safe mistake.

Delete only branches whose owner has agreed, and give the old tip (`git rev-parse --short`) in the report. `git branch <name> <tip>` brings one back.

## 4. Report which pull requests can be merged

On GitHub:

~~~bash
gh pr list --limit 200 --json number,title,headRefName,baseRefName,isDraft,mergeable,mergeStateStatus,reviewDecision,statusCheckRollup
~~~

The default limit is 30. Read the fields like this ([value definitions](https://docs.github.com/en/graphql/reference/pulls)):

| Value | Meaning | Next |
|---|---|---|
| `mergeable: UNKNOWN` | still being worked out | ask again shortly. Do not report it as a conflict |
| `mergeable: CONFLICTING` | conflicts with the base | name the files, see below |
| `mergeStateStatus: BEHIND` | base has moved on | update the branch, wait for checks |
| `BLOCKED` | a rule is not met | usually a review or a required check |
| `UNSTABLE` | can merge, but a check is not passing | find out which one |
| `CLEAN` | no obstacle known to the host | still do the checks below |

The host cannot tell you these:

1. **Only its own commits?** `git log --oneline <base>..<branch>`. Two dots: three would also list commits that are only on the base.
2. **Right base?** A pull request that targets another feature branch must wait for that one, or be merged with it. See `stacked-changes`.
3. **Already done?** Look for a merged or open pull request that makes the same change.
4. **Order?** If two touch the same files, or one repository needs the other's release first, say which goes first.
5. **Checks on the latest commit?** Green from before the last push does not count.

List conflicting files without touching your working copy:

~~~bash
git merge-tree --write-tree --name-only origin/main origin/feature
~~~

Exit status 0 means clean and 1 means conflicts. Any other value means the command itself failed ([git-merge-tree](https://git-scm.com/docs/git-merge-tree)).

## Output

~~~text
Repository   Result
catalogue    main updated, 14 commits
booking      main updated. 2 files with uncommitted changes left alone (feature/reminders)
shop-api     NOT updated: main has 1 local commit, a41c09e "Try new cache"

PR           State      Verdict
catalogue 88 clean      Ready. Approved, checks passed on the latest commit
catalogue 91 conflict   Fix conflict in search/index.py, then review again
booking 40   clean      Close: same change as 37, merged on Monday
shop-api 12  behind     Wait. Needs catalogue 88 released first

Branches that add nothing to main: catalogue/isbn-field (9d3e1f2), booking/fix-typo (77ab010)
Decisions for you: merge catalogue 88? delete the two branches? what is a41c09e?
~~~

A verdict is one of: ready, fix conflicts, needs review, wait for another change, or close as already done. Give the reason in the same line.

## When asked to act

- **Resolve a conflict:** find out why each side changed, keep both intentions, change nothing else, run the tests. If the two intentions contradict each other, ask.
- **Revert:** `git revert <commit>` in a new pull request with the reason. For a merge commit add `-m 1`. Git then treats that work as already merged, so merging the same branch again does not bring it back ([git-revert](https://git-scm.com/docs/git-revert)).
- **A branch full of unrelated commits:** cherry-pick the wanted ones to a new branch and link the old pull request. It is quicker to review than a repaired history.
- **One change across several repositories:** use the same branch name in each, link the pull requests to each other, and state the merge order.

## Common failures

- Reporting "all synced" when one repository was skipped. List every repository, including failures.
- Treating `[gone]` as merged and deleting the only copy of unfinished work.
- Running `git pull` where `pull.rebase` or merging is configured, which rewrites or merges instead of only updating.
- Calling a pull request ready because it has no conflicts. No conflict means the text fits together, not that the code does.
