#!/usr/bin/env bash
#
# Replace one literal string with another in the text files under a directory.
# Works with bash 3.2 and later. Shows a plan by default and changes nothing
# until --apply is given.

set -euo pipefail

prog=replace-in-files
readonly prog

usage() {
  cat <<'EOF'
Usage: replace-in-files.sh --from TEXT --to TEXT [options] DIRECTORY

Replace every occurrence of TEXT (a literal string, not a pattern) in the text
files under DIRECTORY. Without --apply, only list the files that would change.

Options:
  --from TEXT    text to look for (one line, not empty)
  --to TEXT      replacement (one line, may be empty, must not contain --from)
  --name GLOB    only look at files whose name matches GLOB, for example '*.conf'
  --apply        change the files; asks first when run from a terminal
  --yes          do not ask; needed with --apply when there is no terminal
  -h, --help     show this text

Symbolic links, .git directories and files containing NUL bytes are left alone.
Each changed file is replaced by a new one, so a hard link to the old file keeps
the old text.
Paths go to standard output, one per line, quoted by the shell's %q format.
Messages go to standard error.

Exit status: 0 done or nothing to do, 1 something failed or you answered no,
2 wrong usage. A run stopped by a signal ends with that signal.
EOF
}

log() { printf '%s: %s\n' "$prog" "$*" >&2; }
die() { log "error: $*"; exit 1; }
usage_error() { log "error: $*"; log "run with --help for usage"; exit 2; }

# State that cleanup and the signal handler need. Set before any trap can run.
list_file=
tmp_file=
changed=0
total=0

cleanup() {
  [ -z "$tmp_file" ] || rm -f -- "$tmp_file"
  [ -z "$list_file" ] || rm -f -- "$list_file"
}

# Clean up, then die from the same signal so the caller sees an interruption
# and not an ordinary failure.
on_signal() {
  trap - EXIT "$1"
  cleanup
  log "stopped by SIG$1 after $changed of $total file(s); run again to finish"
  kill -s "$1" "$$"
}

trap cleanup EXIT
trap 'on_signal HUP' HUP
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM

# Succeeds when the file has no NUL byte. sed is only safe on text.
is_text() {
  # Nothing here writes to the file: cmp only reads both sides.
  # shellcheck disable=SC2094
  LC_ALL=C tr -d '\000' <"$1" | cmp -s - "$1"
}

# Called as an "if" condition, which switches set -e off for the whole body.
# Every step that can fail therefore has its own "|| return 1".
replace_in_file() {
  local file=$1

  # mv would replace a read-only file without complaint. Read-only is usually
  # a decision somebody made, so report it instead.
  if [ ! -w "$file" ]; then
    log "not writable: $file"
    return 1
  fi

  # The temporary file sits beside the target so that mv is a rename within
  # one file system: a reader sees the old file or the new one, never half.
  tmp_file=$(mktemp "${file%/*}/.$prog.XXXXXX") || return 1
  cp -p -- "$file" "$tmp_file" || return 1 # copies the mode; content comes next
  LC_ALL=C sed "s/$from_pattern/$to_text/g" <"$file" >"$tmp_file" || return 1

  # Removing text can join its neighbours into a new match. Writing that file
  # would make a second run change it again.
  if LC_ALL=C grep -qF -e "$from" -- "$tmp_file"; then
    log "replacing would create a new match: $file"
    return 1
  fi

  mv -f -- "$tmp_file" "$file" || return 1
  tmp_file=
}

from='' to='' name='*' directory=''
to_given=false apply=false yes=false

while [ "$#" -gt 0 ]; do
  case $1 in
    --from | --to | --name)
      [ "$#" -ge 2 ] || usage_error "$1 needs a value"
      case $1 in
        --from) from=$2 ;;
        --to) to=$2 to_given=true ;;
        --name) name=$2 ;;
      esac
      shift 2
      ;;
    --apply) apply=true; shift ;;
    --yes) yes=true; shift ;;
    -h | --help) usage; exit 0 ;;
    --) shift; break ;;
    -*) usage_error "unknown option: $1" ;;
    *) break ;;
  esac
done

[ "$#" -eq 1 ] || usage_error "expected one DIRECTORY after the options, got $#"
directory=$1

newline='
'
[ -n "$from" ] || usage_error "--from is required and must not be empty"
[ "$to_given" = true ] || usage_error "--to is required (use --to '' to delete the text)"
case $from$to in
  *"$newline"*) usage_error "--from and --to must each be a single line" ;;
esac
case $to in
  *"$from"*) usage_error "--to contains --from, so every run would change the files again" ;;
esac

[ -d "$directory" ] || usage_error "not a directory: $directory"
if [ "$directory" -ef / ] || [ "$directory" -ef "${HOME:-/}" ]; then
  usage_error "refusing to work on the whole of $directory"
fi
# A leading ./ stops a directory called "-delete" from being read as an option.
case $directory in
  . | .. | /* | ./* | ../*) ;;
  *) directory=./$directory ;;
esac

# sed has no literal mode, so escape what is special on each side.
from_pattern=$(printf '%s\n' "$from" | LC_ALL=C sed 's/[]\/$*.^[]/\\&/g')
to_text=$(printf '%s\n' "$to" | LC_ALL=C sed 's/[\/&]/\\&/g')

# Plan. find writes to a file because the exit status of <(find ...) is lost,
# and an incomplete listing must stop the run before anything changes.
list_file=$(mktemp "${TMPDIR:-/tmp}/$prog.XXXXXX") || die "cannot create a temporary file"
find "$directory" -name .git -prune -o \
  -type f -name "$name" ! -name ".$prog.??????" -print0 >"$list_file" ||
  die "could not list everything under $directory; nothing was changed"

failed=0
files=()
while IFS= read -r -d '' file; do
  # grep: 0 is a match, 1 is no match, anything higher is an error.
  if LC_ALL=C grep -qF -e "$from" -- "$file"; then
    if is_text "$file"; then
      files+=("$file")
    else
      log "skipped, contains NUL bytes: $file"
    fi
  elif [ "$?" -gt 1 ]; then
    log "cannot read: $file"
    failed=$((failed + 1))
  fi
done <"$list_file"
total=${#files[@]}

if [ "$failed" -gt 0 ]; then
  die "$failed file(s) could not be read; nothing was changed"
fi
if [ "$total" -eq 0 ]; then
  log "nothing to change"
  exit 0
fi

if [ "$apply" = false ]; then
  printf 'would change %q\n' "${files[@]}"
  log "dry run: $total file(s) would change; add --apply to change them"
  exit 0
fi

# Confirm.
if [ "$yes" = false ]; then
  [ -t 0 ] || usage_error "--apply without a terminal needs --yes"
  printf 'would change %q\n' "${files[@]}" >&2
  printf 'Change %s file(s)? Type yes to continue: ' "$total" >&2
  IFS= read -r answer || answer=
  [ "$answer" = yes ] || die "not confirmed; nothing was changed"
fi

# Apply. One bad file does not stop the others, but it does decide the exit
# status.
for file in "${files[@]}"; do
  if replace_in_file "$file"; then
    changed=$((changed + 1))
    printf 'changed %q\n' "$file"
  else
    failed=$((failed + 1))
    log "left unchanged: $file"
    [ -z "$tmp_file" ] || rm -f -- "$tmp_file"
    tmp_file=
  fi
done

log "$changed of $total file(s) changed, $failed failed"
[ "$failed" -eq 0 ] || exit 1
