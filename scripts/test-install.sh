#!/usr/bin/env bash
# Tests install.sh in a temporary folder. Changes nothing else.
set -uo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
work=$(mktemp -d "${TMPDIR:-/tmp}/test-install.XXXXXX") || exit 1
trap 'rm -rf -- "$work"' EXIT
failed=0

check() { # description, then a command that must succeed
  local text=$1
  shift
  if "$@"; then printf 'ok    %s\n' "$text"; else printf 'FAIL  %s\n' "$text"; failed=1; fi
}
# Called through check, by name.
# shellcheck disable=SC2329
status_is() { # expected status, then arguments for install.sh
  local want=$1 got
  shift
  "${TEST_SHELL:-bash}" "$root/install.sh" "$@" >/dev/null 2>&1
  got=$?
  [ "$got" -eq "$want" ]
}
count() { find "$1" -mindepth 1 -maxdepth 1 | wc -l | tr -d ' '; }
# shellcheck disable=SC2329
absent() { [ ! -e "$1" ] && [ ! -L "$1" ]; }

total=$(count "$root/skills")
to="$work/my skills"

check "a missing --into is wrong usage" status_is 2
check "an unknown skill is wrong usage" status_is 2 --only nothing --into "$to"
check "a path is not a skill name" status_is 2 --only ../docs --into "$to"
check "a dry run succeeds" status_is 0 --dry-run --into "$to"
check "a dry run creates nothing" absent "$to"
check "installing succeeds" status_is 0 --into "$to"
check "every skill is linked" [ "$(count "$to")" = "$total" ]
check "a linked skill can be read" [ -f "$to/debugging/SKILL.md" ]
check "a second run succeeds" status_is 0 --into "$to"

mkdir "$to/own-skill"
rm -- "$to/debugging"
mkdir "$to/debugging"
printf 'mine\n' >"$to/debugging/notes"
check "an existing folder is reported" status_is 1 --into "$to"
check "an existing folder is not changed" grep -q mine "$to/debugging/notes"

ln -s -- "$root/skills/removed-skill" "$to/removed-skill"
check "uninstalling succeeds" status_is 0 --uninstall --into "$to"
check "uninstalling keeps your own folders" [ "$(count "$to")" = 2 ]
check "the repository is untouched" [ "$(count "$root/skills")" = "$total" ]

check "copying one skill succeeds" status_is 0 --copy --only prove --into "$work/copies"
check "the copy is a real folder" [ ! -L "$work/copies/prove" ]
check "uninstalling leaves copies alone" status_is 0 --uninstall --into "$work/copies"
check "the copy is still there" [ -f "$work/copies/prove/SKILL.md" ]

exit "$failed"
