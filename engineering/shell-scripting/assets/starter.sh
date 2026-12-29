#!/usr/bin/env bash
#
# One sentence: what this script does and to what.
#
# Starter for bash 3.2 and later (the version macOS ships) on macOS and Linux.
# As written it copies each FILE into a directory, so you can run it before you
# change it. Replace the parts marked CHANGE. Delete what you do not need.

# -u stops on a misspelled variable. pipefail reports a failure anywhere in a
# pipeline. -e stops on many failures but not all: it is off inside a function
# called from "if", "&&" or "||", and it does not see a failure hidden by
# "local x=$(cmd)". Keep writing "|| die ..." where a failure matters.
set -euo pipefail

# Fixed name rather than $0, so messages are the same however it is started.
prog=starter # CHANGE
readonly prog

usage() {
  # Quoting 'EOF' stops the shell expanding $ and backticks in the text.
  cat <<'EOF'
Usage: starter.sh [options] --into DIRECTORY FILE...

Copy each FILE into DIRECTORY, skipping copies that are already up to date.

Options:
  --into DIRECTORY  where to put the copies (required, must exist)
  -n, --dry-run     show what would happen and change nothing
  -h, --help        show this text

Exit status: 0 success, 1 something failed, 2 wrong usage.
EOF
}

# Messages go to standard error so that "script | next" and "x=$(script)"
# receive only results.
log() { printf '%s: %s\n' "$prog" "$*" >&2; }
die() { log "error: $*"; exit 1; }
usage_error() { log "error: $*"; log "run with --help for usage"; exit 2; }

require() {
  command -v "$1" >/dev/null 2>&1 || die "$1 is needed but was not found"
}

# Run a command, or only show it in a dry run. Every command that changes
# something goes through here. A redirection does not: in "run cmd >file" the
# shell opens the file before run starts, dry run or not.
run() {
  if [ "$dry_run" = true ]; then
    printf 'would run:' >&2
    printf ' %q' "$@" >&2 # %q quotes each argument so its limits are visible
    printf '\n' >&2
  else
    "$@"
  fi
}

# Everything cleanup reads must be set before the traps are.
dry_run=false
work_dir=
staged_file=

# Runs once on every way out except SIGKILL. Must work when nothing was created.
cleanup() {
  if [ -n "$staged_file" ]; then
    rm -f -- "$staged_file"
  fi
  if [ -n "$work_dir" ]; then
    rm -rf -- "$work_dir"
  fi
}

# Clean up, restore the default action, then stop from the same signal. The
# caller then sees "interrupted" and not an ordinary exit status.
on_signal() {
  trap - EXIT "$1"
  cleanup
  log "stopped by SIG$1"
  kill -s "$1" "$$"
}

# Single quotes: expand when the trap runs, not now.
trap cleanup EXIT
trap 'on_signal HUP' HUP
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM

# CHANGE: the work for one item. It is called from "if" below, which turns
# set -e off in here, so each step says what to do when it fails.
process_item() {
  local file=$1 into=$2 target

  [ -f "$file" ] || { log "not a file: $file"; return 1; }
  target=$into/${file##*/}
  # mv would put the copy inside a directory of that name and report success.
  [ ! -d "$target" ] || { log "is a directory: $target"; return 1; }

  # Check first and do nothing when it is already done. This is what makes a
  # second run safe.
  if [ -f "$target" ] && cmp -s -- "$file" "$target"; then
    log "up to date: $target"
    return 0
  fi

  # Copy under another name, then rename, so no reader sees half a file. The
  # rename is only atomic when both names are on one file system. The name is
  # recorded before the file exists, so cleanup can always find it.
  staged_file=$into/.$prog.$$.tmp
  run cp -p -- "$file" "$staged_file" || return 1
  run mv -f -- "$staged_file" "$target" || return 1
  staged_file=
}

main() {
  local into='' file failed=0 seen=/

  while [ "$#" -gt 0 ]; do
    case $1 in
      --into) [ "$#" -ge 2 ] || usage_error "--into needs a value"; into=$2; shift 2 ;;
      -n | --dry-run) dry_run=true; shift ;;
      -h | --help) usage; exit 0 ;;
      --) shift; break ;; # everything after -- is a file name
      -*) usage_error "unknown option: $1" ;;
      *) break ;;
    esac
  done

  # Check everything you can before changing anything.
  [ -n "$into" ] || usage_error "--into is required"
  [ -d "$into" ] || usage_error "not a directory: $into"
  [ "$#" -gt 0 ] || usage_error "at least one FILE is needed"
  require cmp # CHANGE: list tools that may be missing

  # Private scratch space, mode 700. Remove these two lines if you need none.
  # A secret for another command belongs in a file here or on its standard
  # input, never in its arguments, which other users can read with ps.
  work_dir=$(mktemp -d "${TMPDIR:-/tmp}/$prog.XXXXXX") || die "cannot create a temporary directory"

  # "$@" keeps each argument whole, spaces, line breaks and all.
  # Two files with one name would overwrite each other. Find out before copying.
  for file in "$@"; do
    case $seen in *"/${file##*/}/"*) usage_error "two files are called ${file##*/}" ;; esac
    seen=$seen${file##*/}/
  done
  for file in "$@"; do
    if ! process_item "$file" "$into"; then
      failed=$((failed + 1)) # not ((failed++)): that returns 1 when it starts at 0
    fi
  done

  [ "$failed" -eq 0 ] || die "$failed of $# item(s) failed"
  if [ "$dry_run" = true ]; then
    log "dry run: nothing was changed"
  else
    log "done"
  fi
}

# Last line on purpose: bash reads a script as it runs, and this way nothing
# starts until the whole file has been read.
main "$@"
