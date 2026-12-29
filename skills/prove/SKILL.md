---
name: prove
description: "Show that a change works before calling it done: run the project's own checks, then exercise the changed path for real, and report each command with its result and what could not be checked. Use before reporting a task as finished, before a commit or pull request, or when someone asks how you know it works."
---

# Prove it works

"It works" is a claim. This skill turns it into something another person can check: a command, its result, and the behaviour it demonstrates.

Scale the effort to the risk. A wording change needs a look at the rendered page. A change to payments, permissions or stored data needs every step below.

## 1. List the claims

Write down what must now be true, including what must not have changed. For example:

1. A discount code reduces the order total.
2. An expired code is refused with a clear message.
3. Orders without a code cost what they did before.

Each claim needs at least one piece of evidence. A claim with none goes in the report as unproven.

## 2. Find the project's own commands

Look in the contributing guide, the task runner (`Makefile`, `Taskfile.yml`, `package.json` scripts), the commit hooks and the pipeline definition. Run what the pipeline runs, through the project's wrapper. A command you guessed can pass while the pipeline's fails, because versions, flags or build tags differ.

If the project defines nothing, these are reasonable starting points:

| Stack | Static checks | Tests |
|---|---|---|
| Go | `gofmt -l .`, `go vet ./...`, `golangci-lint run`, `govulncheck ./...` | `go test -race ./...` |
| TypeScript | `tsc --noEmit`, the configured linter, `npm audit` | The configured runner |
| Python | `ruff check`, `ruff format --check`, the configured type checker | `pytest` |
| Rust | `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings` | `cargo test` |
| Protocol Buffers | `buf lint`, `buf breaking --against '.git#branch=main'` | |

`gofmt -l` prints badly formatted files but still exits 0, so read its output. For generated code, regenerate it and confirm with `git diff --exit-code` that nothing changed.

A linter limited to changed lines, such as `golangci-lint run --new-from-merge-base=main`, is good for quick feedback. Do the full run once before asking for review.

## 3. Run the right tests

Run every suite that owns something you touched, not only the test you added. A change to a shared query, a middleware or a public type can break code far from the edit.

Confirm that the new tests ran and can fail. A filter that matches nothing often reports success. See `test-quality` for how to check this.

## 4. Exercise the changed path

Tests check what you thought of, in an environment you arranged. Run the real thing once:

| You changed | Do this | Record |
|---|---|---|
| An API | Start the service, send a good request and a bad one | Status, the relevant part of the body, the stored result |
| A page | Open it and complete the task, also at a narrow width and with the keyboard | Screenshot, console errors |
| A generated file | Open it with its real consumer or official validator | The validator's output |
| A migration | Apply, roll back and reapply on a throwaway database with realistic rows | Row counts, duration |
| A scheduled job | Trigger it once, then again | Effects of each run |
| Performance | Measure before and after, same data and machine, several runs | Both sets of numbers |
| A bug fix | Follow the reported steps before and after | Both results |

Use a local or test environment. Do not try unproven changes against live data, and say which environment you used.

## 5. Handle a failure

Read the first error, not the last. Fix it if it belongs to your change, then rerun everything that the fix could affect. Earlier results no longer count once the code has changed.

If the failure was there before you, show it: run the same command on the base commit and report both results. "Unrelated" without that is a guess.

## 6. Report

For each claim, give the command, the result and the conclusion. Keep three states apart: passed, failed, and not checked.

- Poor: "Everything tested and working."
- Good: the example below.

Leave secrets and personal data out of pasted output. If the project keeps evidence in a set place, use it. Otherwise put it in the pull request description.

## Worked example

> **Change:** discount codes at checkout, commit 7d20b1e. Local environment, seeded database.
>
> | Claim | Evidence | Result |
> |---|---|---|
> | A code reduces the total | `POST /orders` with `SPRING10` on a 40.00 basket: 201, `total: 36.00`. The stored row matches | Passed |
> | An expired code is refused | `POST /orders` with `WINTER24`: 422, `code_expired`. No row written | Passed |
> | Orders without a code are unchanged | Existing order suite: 48 passed, 0 skipped | Passed |
> | Code follows project rules | `make lint`: exit 0 | Passed |
> | Two uses of a single-use code at once | No test, and not tried by hand | **Not checked** |
>
> The last one is a real risk, because the limit is checked before the order is saved. I suggest settling it before release.

The unproven claim is the most useful line in the report. It tells the reader where to look.

## Before you say it is done

- Every claim has evidence or is marked as not checked.
- All results come from the final commit.
- The changed path ran for real at least once.
- Someone else could repeat each check from the report alone.
