#!/usr/bin/env bash
# Checks every skill and script in the repository. Changes nothing.
# Set REQUIRE_SHELLCHECK=1 to fail when ShellCheck is missing.
set -uo pipefail

unset CDPATH
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1
failed=0
problem() { printf 'FAIL  %s\n' "$*"; failed=1; }

# Skills: required fields, name, length, and a place in the index.
skills=0
seen=' '
for dir in */*/; do
  case $dir in docs/* | scripts/*) continue ;; esac
  name=$(basename -- "$dir")
  file=${dir}SKILL.md
  case $seen in *" $name "*) problem "$dir: another skill has this name" ;; esac
  seen="$seen$name "
  skills=$((skills + 1))
  if [ ! -f "$file" ]; then problem "$dir has no SKILL.md"; continue; fi
  fields=$(awk 'NR == 1 { if ($0 != "---") exit; next } /^---$/ { exit } { print }' "$file")
  [ "$(printf '%s\n' "$fields" | cut -d: -f1 | tr '\n' ' ')" = "name description " ] ||
    problem "$file: the fields must be name, then description"
  [ "$(printf '%s\n' "$fields" | sed -n 's/^name: *//p')" = "$name" ] ||
    problem "$file: the name does not match its folder"
  if ! [[ $name =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || [ "${#name}" -gt 64 ]; then
    problem "$file: invalid name"
  fi
  description=$(printf '%s\n' "$fields" | sed -n 's/^description: *//p')
  if [ "${#description}" -le 2 ] || [ "${#description}" -gt 1026 ]; then
    problem "$file: the description must have 1 to 1024 characters"
  fi
  [ "$(wc -l <"$file")" -le 300 ] || problem "$file: more than 300 lines"
  grep -qF "(../$file)" docs/skill-index.md || problem "$file: missing from docs/skill-index.md"
done

# Relative links, outside code blocks. A target in "assets/" may be a placeholder.
while IFS= read -r -d '' file; do
  while IFS= read -r link; do
    [ -e "$(dirname -- "$file")/$link" ] || problem "$file: broken link $link"
  done < <(awk '/^(```|~~~)/ { code = !code; next } !code' "$file" |
    grep -oE '\]\([^) ]+\)' | sed -e 's/^](//' -e 's/)$//' -e 's/#.*//' |
    grep -vE '^$|^[a-z]+:')
done < <(find . -name '*.md' -not -path './.git/*' -not -path '*/assets/*' -print0)

# No em or en dashes.
dashes=$(LC_ALL=C grep -rlE $'\xe2\x80[\x93\x94]' --exclude-dir=.git . || true)
[ -z "$dashes" ] || problem "em or en dash in: $dashes"

# Scripts.
scripts=0
while IFS= read -r -d '' file; do
  scripts=$((scripts + 1))
  bash -n "$file" || problem "$file: syntax error"
  if command -v shellcheck >/dev/null 2>&1; then
    shellcheck "$file" || problem "$file: ShellCheck"
  fi
done < <(find . -name '*.sh' -not -path './.git/*' -print0)
if ! command -v shellcheck >/dev/null 2>&1; then
  if [ "${REQUIRE_SHELLCHECK:-0}" = 1 ]; then
    problem "ShellCheck is not installed"
  else
    printf 'note  ShellCheck is not installed, so only syntax was checked\n'
  fi
fi

for test in scripts/test-install.sh scripts/test-scripts.sh engineering/shell-scripting/scripts/test-replace-in-files.sh; do
  if output=$(bash "$test" 2>&1); then
    printf 'ok    %s\n' "$test"
  else
    problem "$test"
    printf '%s\n' "$output"
  fi
done

printf '%s skills, %s scripts checked\n' "$skills" "$scripts"
exit "$failed"
