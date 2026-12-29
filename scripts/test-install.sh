#!/usr/bin/env bash
# Tests install.sh in a temporary folder. Changes nothing else.
set -uo pipefail

unset CDPATH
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

skills_in() { find "$1" -mindepth 2 -maxdepth 3 -name SKILL.md | wc -l | tr -d ' '; }
total=$(skills_in "$root")
to="$work/my skills"

check "a missing --into is wrong usage" status_is 2
check "an unknown skill is wrong usage" status_is 2 --only nothing --into "$to"
check "a path is not a skill name" status_is 2 --only ../docs --into "$to"
check "an unknown domain is wrong usage" status_is 2 --domain nothing --into "$to"
check "a folder without skills is not a domain" status_is 2 --domain docs --into "$to"
check "a dry run succeeds" status_is 0 --dry-run --into "$to"
check "a dry run creates nothing" absent "$to"
check "installing succeeds" status_is 0 --into "$to"
check "every skill is linked" [ "$(count "$to")" = "$total" ]
check "a linked skill can be read" [ -f "$to/debugging/SKILL.md" ]
check "a second run succeeds" status_is 0 --into "$to"

rm -- "$to/prove"
ln -s -- "$root/old-place/prove" "$to/prove"
check "a link from an older layout is updated" status_is 0 --into "$to"
check "the updated link works" [ -f "$to/prove/SKILL.md" ]
ln -s -- /elsewhere "$to/other-link"

mkdir "$to/own-skill"
rm -- "$to/debugging"
mkdir "$to/debugging"
printf 'mine\n' >"$to/debugging/notes"
check "an existing folder is reported" status_is 1 --into "$to"
check "an existing folder is not changed" grep -q mine "$to/debugging/notes"

ln -s -- "$root/design/removed-skill" "$to/removed-skill"
check "uninstalling succeeds" status_is 0 --uninstall --into "$to"
check "uninstalling keeps your own folders and links" [ "$(count "$to")" = 3 ]
check "the repository is untouched" [ "$(skills_in "$root")" = "$total" ]

check "installing one domain succeeds" status_is 0 --domain design --into "$work/design"
check "only that domain is linked" [ "$(count "$work/design")" = "$(count "$root/design")" ]

check "copying one skill succeeds" status_is 0 --copy --only prove --into "$work/copies"
check "the copy is a real folder" [ ! -L "$work/copies/prove" ]
check "uninstalling leaves copies alone" status_is 0 --uninstall --into "$work/copies"
check "the copy is still there" [ -f "$work/copies/prove/SKILL.md" ]

check "uninstalling from a missing folder is wrong usage" status_is 2 --uninstall --into "$work/nowhere"

check "a skill named twice is installed once" status_is 0 --copy --domain quality --only prove --into "$work/twice"
check "every skill in that domain is there" [ "$(count "$work/twice")" = "$(count "$root/quality")" ]
export CDPATH=/tmp:.
check "CDPATH does not confuse it" status_is 0 --only prove --into "$work/cdpath"
unset CDPATH

# A copy that fails halfway: cp is replaced by one that stops early.
mkdir "$work/bin"
cat >"$work/bin/cp" <<'EOF'
#!/bin/sh
for last; do :; done
mkdir -p "$last"
exit 1
EOF
chmod +x "$work/bin/cp"
old_path=$PATH
PATH=$work/bin:$PATH
check "a failed copy is reported" status_is 1 --copy --only prove --into "$work/partial"
PATH=$old_path
check "a failed copy leaves nothing behind" [ "$(count "$work/partial")" = 0 ]
check "and the next run repairs it" status_is 0 --copy --only prove --into "$work/partial"

exit "$failed"
