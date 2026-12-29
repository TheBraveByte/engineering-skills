---
name: release
description: "Publish a version the way the repository's tooling expects: release-please, semantic-release, changesets, goreleaser, or a hand-kept changelog. Covers which commits cause which version bump, why a release did not appear, fixing a wrong commit type, and recovering from a bad release. Use when preparing a release, when an expected release did not appear, when choosing a commit type, or when writing a changelog."
---

# Releases

Most release mistakes come from doing by hand what a tool also does, or from assuming that all tools read commits the same way. Find out who owns the version before you change anything.

Merging a release pull request, pushing a tag and publishing a package are visible to other people and hard to undo. Get the agreement of whoever is responsible for releases first.

## 1. Find the owner of the version

| File in the repository | Tool | What releases |
|---|---|---|
| `release-please-config.json`, `.release-please-manifest.json` | release-please | merging its release pull request |
| `.releaserc*`, `release.config.*`, or a `release` key in `package.json` | semantic-release | every qualifying push to a release branch |
| `.changeset/` | changesets | merging the version pull request, then `changeset publish` |
| `.goreleaser.yaml` or `.yml`, also in `.config/` without the dot | GoReleaser | a version tag, often made by one of the tools above |
| none of these | you | section 5 |

Read the CI workflow too. It shows the branch, the extra steps and whether publishing is separate.

If a tool owns the version, do not edit the changelog, the version field or lines marked `x-release-please-version` by hand. The next run overwrites the edit or calculates from a wrong starting point.

## 2. Know what causes a bump

[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/) defines `fix` as patch, `feat` as minor, and a breaking change as major. It leaves other types to the tool, and the tools differ:

| Commit | release-please | semantic-release, default setup | changesets |
|---|---|---|---|
| `fix:` | patch | patch | commits are not read. The bump is the one written in the `.changeset/*.md` file, and the highest wins |
| `feat:` | minor | minor | |
| `perf:` | patch | patch | |
| `docs:`, `chore:`, `test:` | no release, except where the language setup adds a type, such as `docs` for Java and Python | no release | |
| `deps:` | patch for Java and Python. Other language setups leave it out by default, although the project's README lists it | no release | |
| Breaking, as a `BREAKING CHANGE:` footer | major | major | |
| Breaking, as `feat!:` | major | **not recognised**, see below | |

Sources: [release-please](https://github.com/googleapis/release-please) and its [default types](https://github.com/googleapis/release-please/blob/main/src/util/filter-commits.ts), [semantic-release rules](https://github.com/semantic-release/commit-analyzer/blob/master/lib/default-release-rules.js), [changesets](https://github.com/changesets/changesets/blob/maintenance/v2/docs/detailed-explanation.md).

**The `!` trap.** semantic-release uses the `angular` preset by default, and that preset's [header pattern](https://github.com/conventional-changelog/conventional-changelog/blob/master/packages/conventional-changelog-angular/src/parser.js) has no place for `!`. A commit `feat!: drop v1 API` with no footer does not match, so it is not counted as breaking or even as a feature. Write the `BREAKING CHANGE:` footer in all cases. Both tools accept it.

**Before 1.0.0.** Semantic Versioning allows [anything to change in 0.y.z](https://semver.org/#spec-item-4). The tools do different things:

- release-please moves a breaking change on 0.x to 1.0.0, unless `bump-minor-pre-major` is set. `bump-patch-for-minor-pre-major` makes `feat` a patch. [Both are off by default](https://github.com/googleapis/release-please/blob/main/docs/manifest-releaser.md).
- semantic-release [does not support starting at 0.0.1](https://semantic-release.org/support/faq/) and suggests pre-releases for unstable work.

**Squash merges.** One commit reaches the default branch, so only its message counts. Check it in the merge box. On GitHub a pull request with a single commit offers that commit's message, not the title.

## 3. Follow the tool's flow

**release-please**

1. Merges to the default branch create or update one release pull request.
2. Review its version and changelog. Merging it makes the tag and the GitHub release.
3. It does not publish packages. Look for a later job that does.

If that job never starts: events made with the default `GITHUB_TOKEN` [do not start other workflows](https://docs.github.com/en/actions/concepts/security/github_token), apart from a few exceptions. Publish in the same workflow, or give the action its own credential.

**semantic-release**

Runs in CI after the tests. It finds the last release from Git tags, reads the commits since, tags and publishes. Nobody reviews the version first. To see what it would do, use `--dry-run`, which [prints the next version and notes](https://semantic-release.org/usage/configuration/) and is already the default outside CI. The default plugins do not write a `CHANGELOG.md`.

**changesets**

1. Each pull request that needs a release adds a file with `npx changeset`. A change that needs none adds none, or an empty one with `--empty` if CI insists.
2. `changeset version` uses up the files, sets versions and writes changelogs. The GitHub action does this in a "Version Packages" pull request.
3. After that is merged, `changeset publish` publishes and creates tags. Commit nothing else between the two steps. Then run `git push --follow-tags`, because [the tags are only local](https://github.com/changesets/changesets/blob/maintenance/v2/docs/command-line-options.md).

**GoReleaser**

Needs a valid semantic version tag and a clean working tree. `goreleaser check` tests the configuration. `goreleaser release --snapshot --clean` builds everything without publishing.

## 4. When something is wrong

**No release appeared.** Check in this order:

1. The commit on the default branch, not the one on your branch: `git log -5 --format='%h %s%n%b' origin/main`.
2. Its type, against the table above. semantic-release also ignores commits that contain `[skip release]`.
3. Whether the release job ran, and on this branch.
4. release-please: an old pull request that still has the `autorelease: pending` label blocks a new one.
5. changesets: whether `.changeset/` contains a file other than its settings and readme.

**The merged commit has the wrong type.** Do not rewrite the default branch.

- release-please: put the corrected message between `BEGIN_COMMIT_OVERRIDE` and `END_COMMIT_OVERRIDE` in the body of the merged pull request, then run it again. This works for squash merges, not for plain merges. To choose a version, add a commit whose body has `Release-As: 2.4.0`.
- semantic-release: merge a small follow-up change with the right type, such as a missing test or a comment that belongs to the feature. Its message is what the next run reads, so describe the original change there.
- changesets: edit or add the file in `.changeset/`. No commit message matters.

**A bad version is public.** Never replace it. [A released version must not change](https://semver.org/#spec-item-3), and people who already have it would not notice.

1. Fix or revert, and release a new version.
2. Mark the bad one: deprecate it in the package registry, and add `[YANKED]` to its changelog heading.
3. If it contained an accidental breaking change, release a version that restores compatibility, then make the change properly in a major version.
4. Keep the tag. semantic-release [may try to publish the same version again](https://semantic-release.org/support/faq/) if you delete it. Git's documentation also advises [a new name over moving a tag](https://git-scm.com/docs/git-tag#_on_re_tagging) that others have fetched.

## 5. Without a tool

Use the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format: newest first, an `Unreleased` section on top, dates as YYYY-MM-DD, and the groups Added, Changed, Deprecated, Removed, Fixed and Security.

Write for the person who upgrades, not from the commit log:

~~~markdown
Poor:
### Changed
- refactor loan service (#212)
- fix npe

Good:
### Removed
- The `/v1/loans` address. Use `/v2/loans`, which returns dates with a time zone.
### Fixed
- Reminders are no longer sent for books that were returned the same day.
~~~

To release:

1. Choose the number from the Unreleased section: anything removed or incompatible is major, anything added is minor, otherwise patch.
2. Rename `Unreleased` to `[2.4.0] - 2026-03-18` and add an empty `Unreleased` above it.
3. Set the same version in the package file. Commit, and get it merged.
4. Tag that commit on the default branch: `git tag -a v2.4.0 -m "2.4.0"`, then `git push origin v2.4.0`. An annotated tag records who and when. Pushing one named tag avoids publishing old local ones.

## 6. Check

Before:

- Tests pass on the exact commit to be released.
- Generated clients and documentation match the code.
- Database changes also work with the version now running, because both run during a rollout.
- A breaking change says what the reader must do.

After:

- The tag points to the intended commit: `git show --no-patch v2.4.0`.
- The registry shows the new version, and a fresh install of it starts.
- The changelog, tag and package agree on the number.

## Worked example

"We merged a feature yesterday. Why is there no release?" The repository has `.releaserc.json`. The commit on `main` is `Add loan reminders (#207)`, although the branch had `feat: add loan reminders`. The pull request had two commits, so the squash used its title, which had no type. semantic-release found nothing to release and ended successfully.

Repair: open a pull request titled `feat: add loan reminders` with the help text that was still missing, and squash it. The next run publishes a minor version that contains both changes. Prevention: check pull request titles in CI.
