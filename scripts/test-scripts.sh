#!/usr/bin/env bash
# Tests the smaller scripts that ship with skills. Works in a temporary folder
# and never contacts a network: gh is replaced by a stand-in.
set -uo pipefail

unset CDPATH
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
shell=${TEST_SHELL:-bash}
work=$(mktemp -d "${TMPDIR:-/tmp}/test-scripts.XXXXXX") || exit 1
trap 'rm -rf -- "$work"' EXIT
failed=0

check() { # description, expected, actual
  if [ "$2" = "$3" ]; then
    printf 'ok    %s\n' "$1"
  else
    printf 'FAIL  %s: expected %s, got %s\n' "$1" "$2" "$3"
    failed=1
  fi
}
run() { # sets status and output
  output=$("$shell" "$@" 2>&1 </dev/null)
  status=$?
}

printf '%s\n' '-- starter.sh'
starter=$root/engineering/shell-scripting/assets/starter.sh
mkdir "$work/into"
printf 'hello\n' >"$work/a file"
run "$starter" --dry-run --into "$work/into" "$work/a file"
check 'dry run succeeds' 0 "$status"
check 'dry run copies nothing' '' "$(ls -A "$work/into")"
run "$starter" --into "$work/into" "$work/a file"
check 'copy succeeds' 0 "$status"
check 'content is copied' hello "$(cat "$work/into/a file")"
run "$starter" --into "$work/into" "$work/a file"
check 'second run succeeds' 0 "$status"
mkdir "$work/blocked" "$work/blocked/a file"
run "$starter" --into "$work/blocked" "$work/a file"
check 'a directory with that name is an error' 1 "$status"
check 'and nothing is left inside it' '' "$(ls -A "$work/blocked/a file")"
mkdir "$work/x" "$work/y" "$work/same"
printf '1\n' >"$work/x/f"
printf '2\n' >"$work/y/f"
run "$starter" --into "$work/same" "$work/x/f" "$work/y/f"
check 'two files with one name are refused' 2 "$status"
check 'and neither is copied' '' "$(ls -A "$work/same")"
run "$starter" --into "$work/missing" "$work/a file"
check 'missing target is wrong usage' 2 "$status"

printf '%s\n' '-- repeat.sh'
repeat=$root/engineering/debugging/scripts/repeat.sh
run "$repeat" --help
check 'help succeeds' 0 "$status"
run "$repeat" -n 3 -- true
check 'all passing' 0 "$status"
run "$repeat" -n 3 -x -o "$work/first" -- sh -c 'echo broken; exit 7'
check 'a failure is reported' 1 "$status"
check 'the first output is saved' broken "$(cat "$work/first")"
run "$repeat" -n 0 -- true
check 'zero runs is wrong usage' 2 "$status"

printf '%s\n' '-- change-scope.sh'
scope=$root/quality/code-review/scripts/change-scope.sh
repo=$work/repo
git init -q "$repo"
git -C "$repo" config user.name Test
git -C "$repo" config user.email test@example.invalid
git -C "$repo" config commit.gpgsign false
printf 'a\n' >"$repo/one.txt"
git -C "$repo" add -A
git -C "$repo" commit -qm base
base=$(git -C "$repo" rev-parse HEAD)
printf 'package x\n' >"$repo/auth handler.go"
git -C "$repo" add -A
git -C "$repo" commit -qm change
run "$scope" -C "$repo" "$base"
check 'succeeds' 0 "$status"
check 'counts one file' 1 "$(printf '%s\n' "$output" | grep -c '^total: 1 files, +1 -0$')"
check 'suggests security' 1 "$(printf '%s\n' "$output" | grep -c 'security.*auth handler.go')"
check 'changes nothing' '' "$(git -C "$repo" status --porcelain)"
run "$scope" -C "$repo" no-such-commit
check 'unknown commit fails' 1 "$status"
blob=$(git -C "$repo" rev-parse 'HEAD:auth handler.go')
rm -f -- "$repo/.git/objects/${blob:0:2}/${blob:2}"
run "$scope" -C "$repo" "$base"
check 'a damaged repository is not an empty change' 1 "$status"

printf '%s\n' '-- wait-for-checks.sh'
wait_for=$root/quality/review-feedback/scripts/wait-for-checks.sh
mkdir "$work/bin"
with_gh() { # body of the stand-in, then arguments
  printf '#!/bin/sh\n%s\n' "$1" >"$work/bin/gh"
  chmod +x "$work/bin/gh"
  shift
  output=$(PATH="$work/bin:$PATH" "$shell" "$wait_for" --interval 1 "$@" 7 2>&1 </dev/null)
  status=$?
}
with_gh "printf 'pass\\tunit\\tlink\\n'" --timeout 120
check 'passing checks' 0 "$status"
with_gh "printf 'fail\\tunit\\tlink\\n'" --timeout 120
check 'a failed check' 1 "$status"
with_gh "echo 'not signed in' >&2; exit 4" --timeout 120
check 'gh does not work' 2 "$status"
with_gh "printf 'pending\\tunit\\tlink\\n'" --timeout 3
check 'unfinished checks time out' 3 "$status"
with_gh "echo 'no checks reported' >&2; exit 1" --timeout 120 --grace 0
check 'no checks' 4 "$status"

exit "$failed"
