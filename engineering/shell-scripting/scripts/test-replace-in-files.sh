#!/usr/bin/env bash
#
# Tests for replace-in-files.sh. Needs only bash 3.2 and standard tools.

set -uo pipefail # no -e: a failing check must be counted, not end the run

usage() {
  cat <<'EOF'
Usage: test-replace-in-files.sh [-h]

Run replace-in-files.sh against files in a new temporary directory and check
the results. Set TEST_SHELL to choose the bash that runs it (default: bash).
Exit status: 0 all checks passed, 1 at least one failed.
EOF
}
case ${1-} in
  -h | --help) usage; exit 0 ;;
  ?*) usage >&2; exit 2 ;;
esac

here=$(cd -- "$(dirname -- "$0")" && pwd -P) || exit 1
script=$here/replace-in-files.sh
shell=${TEST_SHELL:-bash}
work=$(mktemp -d "${TMPDIR:-/tmp}/test-replace.XXXXXX") || exit 1
trap 'chmod -R u+rwX "$work"; rm -rf -- "${work:?}"' EXIT

passed=0
failures=0
check() { # check DESCRIPTION EXPECTED ACTUAL
  if [ "$2" = "$3" ]; then
    passed=$((passed + 1))
    printf 'ok    %s\n' "$1"
  else
    failures=$((failures + 1))
    printf 'FAIL  %s\n      expected: %s\n      actual:   %s\n' "$1" "$2" "$3"
  fi
}

run() { # run ARGS...: sets status; output goes to $work/out and $work/err
  "$shell" "$script" "$@" >"$work/out" 2>"$work/err" </dev/null
  status=$?
}
replace() { run --from old.example --to new.example "$@"; }
# One line that changes if any name, size or content under the directory does.
fingerprint() { find "$1" -type f -exec cksum {} + | LC_ALL=C sort | cksum; }
leftovers() { find "$1" -name '.replace-in-files.*' | wc -l | tr -d ' '; }
fixture() { # fixture NAME: sets dir to a new directory with three files
  dir=$work/$1
  mkdir -p "$dir/sub"
  printf 'host=old.example\nport=80\n' >"$dir/a.conf"
  printf 'one old.example two old.example' >"$dir/sub/b.conf" # no final newline
  printf 'nothing here\n' >"$dir/c.conf"
}

printf '%s\n' '-- normal use'
fixture normal
before=$(fingerprint "$dir")
replace "$dir"
check 'dry run succeeds' 0 "$status"
check 'dry run lists two files' 2 "$(grep -c '^would change' "$work/out")"
check 'dry run changes nothing' "$before" "$(fingerprint "$dir")"
chmod 640 "$dir/a.conf"
replace --apply --yes "$dir"
check 'apply succeeds' 0 "$status"
check 'text is replaced' "$(printf 'host=new.example\nport=80')" "$(cat "$dir/a.conf")"
printf 'one new.example two new.example' >"$work/expected"
cmp -s "$work/expected" "$dir/sub/b.conf"
check 'every match replaced, missing final newline kept' 0 "$?"
# The options of stat differ between systems; the first ls column does not.
# shellcheck disable=SC2012
check 'file mode is kept' '-rw-r-----' "$(ls -l "$dir/a.conf" | cut -c1-10)"
check 'no temporary files left' 0 "$(leftovers "$dir")"

printf '%s\n' '-- repeated runs'
before=$(fingerprint "$dir")
replace --apply --yes "$dir"
check 'second run succeeds' 0 "$status"
check 'second run changes nothing' "$before" "$(fingerprint "$dir")"
check 'second run says so' 1 "$(grep -c 'nothing to change' "$work/err")"

printf '%s\n' '-- odd file names and content'
dir=$work/-odd
mkdir "$dir"
count=0
for name in 'two words' '-rf' '*' 'back\slash' 'quote"s'\''' $'line\nbreak' $'end\n' ' lead' 'caf\303\251'; do
  printf 'old.example\n' >"$dir/$name"
  count=$((count + 1))
done
printf 'oldXexample\n' >"$dir/not-a-pattern"
printf 'old.example\000' >"$dir/binary"
printf 'old.example\n' >"$work/outside"
ln -s "$work/outside" "$dir/link"
(cd "$work" && "$shell" "$script" --from old.example --to new.example --apply --yes -- -odd >out 2>err)
check 'directory name starting with a dash' 0 "$?"
check 'one output line per file' "$count" "$(grep -c '^changed' "$work/out")"
found=$(find "$dir" -type f -exec grep -l new.example {} \; | grep -c .)
enough=no
if [ "$found" -ge "$count" ]; then enough=yes; fi
check 'all odd names changed' yes "$enough"
check 'dot is literal' oldXexample "$(cat "$dir/not-a-pattern")"
check 'binary file skipped' 1 "$(grep -c 'NUL bytes' "$work/err")"
check 'symbolic link target untouched' old.example "$(cat "$work/outside")"
mkdir "$work/special"
printf '%s\n' 'a/b&c\d[1]*^$.' >"$work/special/f"
run --from '/b&c\d[1]*^$.' --to '&\1/x' --apply --yes "$work/special"
check 'special characters are literal on both sides' 'a&\1/x' "$(cat "$work/special/f")"

printf '%s\n' '-- failure'
run --from a "$work"; check 'missing --to is a usage error' 2 "$status"
run --from a --to ba "$work"; check '--to containing --from is refused' 2 "$status"
run --from a --to b /; check 'root directory is refused' 2 "$status"
run --from a --to b "$work/absent"; check 'missing directory is a usage error' 2 "$status"
fixture noconfirm
before=$(fingerprint "$dir")
replace --apply "$dir"
check 'apply without a terminal needs --yes' 2 "$status"
check 'and changes nothing' "$before" "$(fingerprint "$dir")"
mkdir "$work/join"
printf 'aabb\n' >"$work/join/f"
run --from ab --to '' --apply --yes "$work/join"
check 'a replacement that creates a new match fails' '1 aabb' "$status $(cat "$work/join/f")"
if [ "$(id -u)" -eq 0 ]; then
  printf 'skip  permission checks do not apply to root\n'
else
  fixture denied
  chmod 555 "$dir/sub"
  replace --apply --yes "$dir"
  check 'one unwritable directory gives status 1' 1 "$status"
  check 'the other file is still changed' 1 "$(grep -c new.example "$dir/a.conf")"
  check 'the failed file is intact' 2 "$(grep -o old.example "$dir/sub/b.conf" | grep -c .)"
  chmod 755 "$dir/sub"
  fixture unreadable
  chmod 000 "$dir/a.conf"
  replace --apply --yes "$dir"
  check 'an unreadable file stops the run' 1 "$status"
  check 'before anything changes' 0 "$(grep -c new.example "$dir/sub/b.conf")"
fi

printf '%s\n' '-- interruption'
# A stand-in for sed, found first on PATH. While the second file is being
# written it signals the script, writes half a file and stops.
mkdir "$work/bin"
cat >"$work/bin/sed" <<'EOF'
#!/bin/sh
case $1 in
  's/old'*)
    echo x >>"$COUNT_FILE"
    if [ "$(grep -c x "$COUNT_FILE")" -eq 2 ]; then
      kill -s "$SEND" "$PPID"
      printf 'half'
      exit 0
    fi
    ;;
esac
PATH=$REAL_PATH exec sed "$@"
EOF
chmod +x "$work/bin/sed"
for pair in TERM:143 INT:130 HUP:129; do
  signal=${pair%:*}
  # A signal ignored when a shell starts cannot be trapped, for example SIGINT
  # in a job started with "&". Skip rather than report a false failure.
  if (sh -c "kill -s $signal \$\$"; exit "$?") 2>/dev/null; then
    printf 'skip  SIG%s is ignored here\n' "$signal"
    continue
  fi
  fixture "stop-$signal"
  # The subshell keeps the shell's own "Terminated" notice out of the results.
  (
    export COUNT_FILE=$work/count-$signal SEND=$signal REAL_PATH=$PATH PATH=$work/bin:$PATH
    "$shell" "$script" --from old.example --to new.example --apply --yes "$dir" >"$work/out"
    exit "$?"
  ) 2>"$work/err"
  check "SIG$signal is reported to the caller" "${pair#*:}" "$?"
  check "SIG$signal leaves no temporary file" 0 "$(leftovers "$dir")"
  whole=0
  for file in "$dir/a.conf" "$dir/sub/b.conf"; do
    grep -q half "$file" || whole=$((whole + 1))
  done
  check "SIG$signal leaves no half-written file" 2 "$whole"
  check "SIG$signal stopped after one file" 1 "$(grep -c '^changed' "$work/out")"
  replace --apply --yes "$dir"
  check "running again after SIG$signal finishes the job" 0 "$(grep -l old.example "$dir/a.conf" "$dir/sub/b.conf" | wc -l | tr -d ' ')"
done

# shellcheck disable=SC2016 # expanded by the shell under test, not this one
version=$("$shell" -c 'echo "$BASH_VERSION"')
printf '\n%s passed, %s failed (%s, bash %s)\n' "$passed" "$failures" "$shell" "$version"
[ "$failures" -eq 0 ]
