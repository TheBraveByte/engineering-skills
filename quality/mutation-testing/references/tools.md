# Mutation testing tools

Checked against each project's documentation on 2026-12-29. Versions at that date: Gremlins 0.10.2, gooze 1.9.0, gomu 0.3.0, StrykerJS 10.3.0, cargo-mutants 27.1.0. The commands were read from the documentation, not run. Confirm with `--help` on your version.

## Gremlins (Go)

Source: [unleash](https://gremlins.dev/latest/usage/commands/unleash/), [configuration](https://gremlins.dev/latest/usage/configuration/).

```sh
gremlins unleash --diff origin/main --fail-on timed-out,errored \
  --threshold-efficacy 80 --threshold-mutant-coverage 70
```

| Topic | Detail |
|---|---|
| Diff | Runs from the merge base and includes untracked files. In continuous integration, fetch the full history |
| Efficacy | Killed / (killed + lived). Mutant coverage is a separate figure, so set both thresholds |
| Timeouts | In neither figure. Without `--fail-on`, a run can pass with mutants that were never judged |
| Time limit | Test time multiplied by `--timeout-coefficient`, default 5. `--timeout-min` and `--timeout-max` bound it. `--retry-timed-out` reruns those mutants alone |
| Workers | One per core. `--workers` changes it |
| Off by default | `invert-bitwise` and `invert-loopctrl` |
| Ignore code | `//nomutant:<type> reason`, or `--exclude-files` with a regular expression |
| Exit codes | 0 passed or nothing in scope, 1 could not run, 10 efficacy too low, 11 mutant coverage too low, 12 a `--fail-on` status occurred, 19 no mutant was judged, 20 the diff's Go files were outside the run |

Changes that affect older instructions:

- Before [0.7.0](https://github.com/go-gremlins/gremlins/releases/tag/v0.7.0), threshold flags given on the command line were ignored, so a check that relied on them never failed.
- `--threshold-mcover` is now `--threshold-mutant-coverage`. The old name is deprecated and works until 2.0.
- Clearing the Go test cache first is no longer needed. [Issue 267](https://github.com/go-gremlins/gremlins/issues/267), where a second run timed out on every covered mutant, is closed, and since 0.7.0 tests run with `-count=1`. On older versions, run `go clean -testcache` first.
- `invert-logical` and `invert-assignments` are on by default since [0.9.0](https://github.com/go-gremlins/gremlins/releases/tag/v0.9.0).

## gooze (Go)

Source: [gooze run](https://gooze.dev/docs/cli/run/), [quality gates](https://gooze.dev/docs/ci/quality-gates/), [exit codes](https://gooze.dev/docs/cli/).

```sh
gooze run --estimate --diff origin/main ./...
gooze run --diff origin/main --parallel 4 --mutation-timeout 30 \
  --threshold-diff-total 80 ./...
```

| Topic | Detail |
|---|---|
| Workers | Default 1. Set `--parallel` (`-p`) |
| Time limit | `--mutation-timeout`, whole seconds for each mutant, default 120. Choose several times the package's normal test time |
| Timeouts | Not kills. They lower the score |
| Thresholds | `--threshold-diff-total` scores all changed lines together, `--threshold-diff-average` is the mean of the file scores. `--threshold-max-survivors` caps the count. All are off by default |
| Test changes | With `--diff`, a changed `x_test.go` puts all of `x.go` in scope |
| Coverage | `--coverage-profile cover.out` skips lines no test runs. They still count against the score |
| Splitting a run | `--shard 0/3`, `1/3`, `2/3`, then `gooze report merge`. Thresholds are checked at the merge, not on a shard |
| Cache | Tracks the source file and its package's tests. It does not see changes in other files, test data or dependencies, so use `--no-cache` for scheduled full runs |
| Separate processes | If tests build or run your program as a separate process, use `--workspace deep-copy` |
| Ignore code | `//gooze:ignore <mutagen>`, or `--exclude` with a regular expression |
| Exit codes | 0 completed, 2 usage, 3 below a threshold, 4 cannot compare with git, 7 a package's tests fail without a mutation |

## gomu (Go)

Source: [README](https://github.com/sivchari/gomu).

```sh
gomu run --changed-lines --threshold 80
gomu survivors
gomu run --only <mutant-id>
```

| Topic | Detail |
|---|---|
| Scope | Changed files by default. `--changed-lines` narrows it to lines, `--incremental=false` runs all files |
| Test changes | With `--changed-lines`, a change to a test file alone selects nothing |
| Threshold | The default of 80 is enforced only with `--ci-mode`, or when you pass `--threshold` |
| Time limit | Ten times the package's test time, at least 2 seconds. `--timeout` (default 600 seconds) is an upper bound |
| Timeouts | Counted with kills in the score |
| Reports | `--output` takes `console`, `json`, `html` or `text` |
| Cache | Reuses earlier results. `--fresh` ignores them |
| Ignore code | `//gomu:ignore:<mutator> reason` |
| Exit codes | 0 passed, 1 below the threshold, 2 no trustworthy result |

## StrykerJS (JavaScript, TypeScript)

Source: [configuration](https://stryker-mutator.io/docs/stryker-js/configuration/), [incremental mode](https://stryker-mutator.io/docs/stryker-js/incremental/).

```sh
npx stryker run --incremental
npx stryker run --incremental --force --mutate src/fees.ts:10-24
```

| Topic | Detail |
|---|---|
| Incremental | Reuses `reports/stryker-incremental.json`, so keep that file between runs. It still reports on the whole project |
| What it misses | Changes outside the mutated files and tests: dependencies, environment, snapshots. How well it sees test changes depends on the test runner. Use `--force` on a schedule |
| Threshold | `thresholds.break` in the configuration file. The default is `null`, which never fails the build, and there is no command line flag |
| Time limit | Net test time x `timeoutFactor` (1.5) + `timeoutMS` (5000) + overhead |
| Timeouts | [Counted as detected](https://stryker-mutator.io/docs/mutation-testing-elements/mutant-states-and-metrics/) |
| Workers | `--concurrency`, by default one fewer than the cores on machines with more than four |
| Ignore code | `// Stryker disable next-line <mutator>: reason` |

## cargo-mutants (Rust)

Source: [the manual](https://mutants.rs/).

```sh
git diff "$(git merge-base origin/main HEAD)" > change.diff
cargo mutants --in-diff change.diff
```

| Topic | Detail |
|---|---|
| Diff | Must match the files on disk. Matched against source, not tests, so a change to tests alone runs nothing |
| Time limit | Five times the baseline test time, at least 20 seconds. `--timeout` or `--timeout-multiplier` changes it |
| Workers | Start with `-j2` or `-j3`. The manual warns against matching the number of cores |
| Splitting a run | `--shard 0/8` to `7/8`. With `--baseline=skip`, also set `--timeout`, and run the normal tests first |
| Ignore code | `#[mutants::skip]` |
| Exit codes | 0 all caught, 1 usage, 2 some missed, 3 some timed out, 4 tests already fail, 5 diff does not match the tree |
