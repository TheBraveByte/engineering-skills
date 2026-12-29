---
name: stacked-changes
description: "Split a large change into a chain of small pull requests that depend on each other, using plain Git: deciding whether to stack, choosing the layers, opening the pull requests, and keeping the chain correct after review changes, a squash merge, a rebase merge or a conflict. Use for stacked pull requests, dependent branches, 'this pull request is too big', or a branch that shows already merged commits after its base was squashed."
---

# Stacked changes

A stack is a row of branches in which each one starts from the one before. Each has its own pull request, and that pull request targets the branch below it, so a reviewer sees one step.

~~~text
main <- isbn-field <- isbn-lookup <- isbn-search
        PR 1           PR 2           PR 3
        base: main     base:          base:
                       isbn-field     isbn-lookup
~~~

## Decide whether to stack

| Situation | Do |
|---|---|
| Parts do not need each other | separate branches from `main`, merged in any order. Always prefer this |
| The next part needs code that is still in review | stack |
| The change is large but can be read in dependent steps | stack, usually two to four layers |
| Under a few hundred lines with one purpose | one pull request |
| Only the whole makes sense, no step can be merged alone | one pull request, with commits in reading order |
| Contributors work from forks | avoid. The base branch must be in the same repository for a pull request to target it |

Stacking costs something. Every change to a lower layer must be carried up, and every rewrite asks reviewers to look again. If the first review often takes days, fix that first: a deep stack behind a slow review is a queue, not progress.

## Choose the layers

- A layer may use only code in its own branch or below.
- After each layer is merged, `main` must build, pass its tests and be safe to release. Hide unfinished behaviour behind a setting, or merge the entry point last.
- Put renames and refactoring at the bottom, since they are quick to approve and everything else moves on top of them.
- Keep a test in the same layer as the code it tests.

Good, for a library catalogue: 1. store the ISBN; 2. look up a book by ISBN; 3. show the ISBN in search. Each can be merged and left alone.

Poor: 1. all models; 2. all services; 3. all tests. Layer 1 cannot be judged without layer 2, and layers 1 and 2 are merged untested.

## Build it

~~~bash
git fetch origin
git switch -c isbn-field origin/main      # commit layer 1
git switch -c isbn-lookup                 # commit layer 2, on top
git switch -c isbn-search                 # commit layer 3
git push -u origin isbn-field isbn-lookup isbn-search
~~~

Open each pull request with the branch below as its base:

~~~bash
gh pr create --head isbn-lookup --base isbn-field --title "Look up books by ISBN" --body-file pr2.md
~~~

Begin every description with the position: "Part 2 of 3. Needs #101. Next: #103." Issue keywords such as `Closes #90` [do nothing until the pull request targets the default branch](https://docs.github.com/en/issues/tracking-your-work-with-issues/using-issues/linking-a-pull-request-to-an-issue).

**Splitting a branch you already finished.** Keep the original as the reference and rebuild in layers:

~~~bash
git switch -c layer-1 origin/main
git restore --source=big-branch -- src/models tests/models   # then git add, commit
git switch -c layer-2
git restore --source=big-branch -- .                         # the rest, add, commit
git diff --quiet big-branch layer-2 && echo "nothing lost"
~~~

This is exact only if `big-branch` is up to date with `main`. `git restore` also removes tracked files that `big-branch` deleted, so stage with `git add -A`. The last line shows whether anything is missing.

## Before you rewrite: mark the old tips

Every repair below moves branches. Tags give you the way back, and the old tip of a lower layer is often the argument you need.

~~~bash
for b in isbn-field isbn-lookup isbn-search; do git tag "restack/$b" "$b"; done
~~~

Use tags, not backup branches. `--update-refs` moves every local branch that points into the rewritten commits, so it moves the backups too. Delete the tags when you are done, and do not push them.

## After a review change in a lower layer

**You added a commit to `isbn-field`.** From the top of the stack:

~~~bash
git rebase --update-refs isbn-field isbn-search
~~~

This replays layers 2 and 3 on the new layer 1, and [`--update-refs`](https://git-scm.com/docs/git-rebase) moves `isbn-lookup` as well. It needs Git 2.38 or later. A branch that is checked out in another worktree is not moved.

**You amended or reworded commits in `isbn-field`.** Say where the old layer ended, or its old commits are replayed too:

~~~bash
git rebase --update-refs --onto isbn-field restack/isbn-field isbn-search
~~~

Read `--onto NEW OLD BRANCH` as: take the commits of BRANCH that are not in OLD, and put them on NEW. No tag? `git reflog isbn-field` lists earlier tips.

**You are at the top and want to correct a commit further down:**

~~~bash
git commit --fixup=<commit in the lower layer>
git rebase -i --autosquash --update-refs origin/main
~~~

Then push all layers together:

~~~bash
git push --atomic --force-with-lease --force-if-includes origin isbn-field isbn-lookup isbn-search
~~~

`--atomic` updates all or none, so reviewers never see half a stack. `--force-with-lease` alone is not enough: after any `git fetch`, including one your editor makes, it will [overwrite a colleague's new commit](https://git-scm.com/docs/git-push). `--force-if-includes` refuses in that case.

## After the bottom layer is merged

What to do depends on how it was merged. Always `git fetch origin` first.

| Merge method | What Git sees | Do |
|---|---|---|
| Merge commit | `main` contains the original commits | nothing, only change the base |
| Rebase merge | copies with new ids but the same content | `git rebase --update-refs origin/main isbn-search`; copies are skipped |
| Squash merge | one new commit, unrelated to the originals | `--onto`, as below |

### Squash merge

The old commits of layer 1 are still in layers 2 and 3. Pull request 2 now shows layer 1 again, and a plain `git rebase origin/main` tries to apply layer 1 a second time and usually conflicts. Do not work through those conflicts. Leave layer 1 out instead:

~~~bash
git fetch origin
git rebase --update-refs --onto origin/main isbn-field isbn-search
git push --atomic --force-with-lease --force-if-includes origin isbn-lookup isbn-search
gh pr edit 102 --base main
~~~

`isbn-field` here is the local branch as it was before the merge. If it is gone, use the last commit that belongs to layer 1 from `git log --oneline origin/main..isbn-lookup`.

On GitHub, deleting the merged branch [changes the base of pull requests that targeted it](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/creating-and-deleting-branches-within-your-repository) to `main`. It does not remove the old commits from them. Other hosts may behave differently, so change the base before you delete.

**When force pushing is not allowed**, record the squash with merges:

~~~bash
squash=<the squash commit on main>
git switch isbn-lookup
git merge isbn-field          # 1. get every commit that was squashed
git merge "$squash^"          # 2. get main as it was just before
git merge -s ours "$squash"   # 3. mark the squash as already included
~~~

Do not skip step 1. Step 3 keeps your files as they are, so a late fix in layer 1 that you never merged would be silently removed. Repeat upwards by merging `isbn-lookup` into `isbn-search`.

## Check the stack

~~~bash
# While the bottom layer is still open
git merge-base --is-ancestor isbn-field isbn-lookup && echo linked
git log --oneline isbn-field..isbn-lookup             # only layer 2
git range-diff restack/isbn-field..restack/isbn-search isbn-field..isbn-search

# After the bottom layer was merged and you rebased
git merge-base --is-ancestor isbn-lookup isbn-search && echo linked
git log --oneline origin/main..isbn-lookup            # only layer 2
git range-diff restack/isbn-field..restack/isbn-search origin/main..isbn-search
~~~

[`git range-diff`](https://git-scm.com/docs/git-range-diff) pairs old and new commits. `=` means the change is the same. `!` means it differs, so read it. Then run the tests on each layer, not only the top: `git rebase --keep-base --exec 'make test' origin/main isbn-search`. Keep `--keep-base`: without it, and if `main` has moved, this rewrites only the top branch and breaks the stack.

If it went wrong: `git rebase --abort` during a rebase. Afterwards, `git switch isbn-search && git reset --hard restack/isbn-search`, and `git branch -f isbn-lookup restack/isbn-lookup` for the others. `reset --hard` drops uncommitted changes, so check `git status` first.

## Worked example: squash in the middle of review

Layer 1 had two commits, "Add ISBN field" and "Use 13-digit ISBN". It was squashed into `main` as #101. Layer 2 edits the line below them.

~~~text
$ git rebase origin/main isbn-search
CONFLICT (content): Merge conflict in book.txt
error: could not apply d9c7f76... Add ISBN field

$ git rebase --abort
$ git rebase --update-refs --onto origin/main isbn-field isbn-search
Successfully rebased and updated refs/heads/isbn-search.
Updated the following refs with --update-refs:
        refs/heads/isbn-lookup

$ git log --format=%s origin/main..isbn-search
Show ISBN in search
Look up books by ISBN
~~~

The conflict named a commit from layer 1. That is the sign to stop and use `--onto`: you are being asked to merge work that is already in `main`.

## Common failures

- **Merging out of order.** Merging pull request 2 first puts it into `isbn-field`, not `main`. Check the base every time, and merge from the bottom.
- **Rebasing one layer only.** The ones above still sit on the old commits. Rebase from the top with `--update-refs`.
- **A colleague works on a layer.** Agree before you rewrite it.

## Tooling

You need none for two or three layers. For more, [gh-stack](https://github.com/github/gh-stack) is GitHub's MIT-licensed extension for its command line tool. It creates, rebases and pushes the branches and links the pull requests. Check its README for what your repository needs first. GitHub [rebases the remaining branches when the bottom one is merged](https://docs.github.com/en/pull-requests/get-started/about-stacked-prs), so fetch before you repair anything by hand.
