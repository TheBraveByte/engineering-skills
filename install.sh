#!/usr/bin/env bash
#
# Link or copy the skills in this repository into a folder you choose.
# Works with bash 3.2 and later. Never replaces anything that already exists.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: install.sh [options] --into DIRECTORY

Link every skill into DIRECTORY, which is created if it is missing.

Options:
  --into DIRECTORY  where to put the skills (required)
  --only NAME       this skill only; can be given more than once
  --copy            copy the folders instead of linking them
  --uninstall       remove the links that point to this repository; do this
                    before you move or delete the repository
  -n, --dry-run     show what would happen and change nothing
  -h, --help        show this text

An entry that already exists and is not a link to this repository is left alone
and reported.

Exit status: 0 success, 1 something was skipped or failed, 2 wrong usage.
EOF
}

log() { printf 'install: %s\n' "$*" >&2; }
usage_error() { log "error: $*"; log "run with --help for usage"; exit 2; }

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
into='' copy=false uninstall=false dry_run=false
names=()

while [ "$#" -gt 0 ]; do
  case $1 in
    --into) [ "$#" -ge 2 ] || usage_error "--into needs a value"; into=$2; shift 2 ;;
    --only) [ "$#" -ge 2 ] || usage_error "--only needs a value"; names+=("$2"); shift 2 ;;
    --copy) copy=true; shift ;;
    --uninstall) uninstall=true; shift ;;
    -n | --dry-run) dry_run=true; shift ;;
    -h | --help) usage; exit 0 ;;
    *) usage_error "unknown argument: $1" ;;
  esac
done

[ -n "$into" ] || usage_error "--into is required"
if [ "$copy" = true ] && [ "$uninstall" = true ]; then
  usage_error "--copy and --uninstall cannot be combined"
fi
case $into in
  /*) ;;
  *) into=./$into ;; # a leading dash is then not read as an option
esac

if [ "${#names[@]}" -eq 0 ]; then
  if [ "$uninstall" = true ]; then
    # Look at the links themselves, so that one to a skill which has since been
    # renamed or removed is found too.
    for link in "$into"/*; do
      if [ -L "$link" ]; then
        case $(readlink -- "$link") in "$root"/skills/*) names+=("${link##*/}") ;; esac
      fi
    done
    if [ "${#names[@]}" -eq 0 ]; then
      log "no links to this repository in $into"
      exit 0
    fi
  else
    for dir in "$root"/skills/*/; do names+=("$(basename -- "$dir")"); done
  fi
fi
for name in "${names[@]}"; do
  case $name in '' | .* | */*) usage_error "not a skill name: $name" ;; esac
  [ "$uninstall" = true ] || [ -f "$root/skills/$name/SKILL.md" ] ||
    usage_error "no such skill: $name"
done

run() {
  if [ "$dry_run" = true ]; then
    printf 'would run:'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

if [ "$uninstall" = false ] && [ ! -d "$into" ]; then
  run mkdir -p -- "$into"
fi

done_count=0 skipped=0
for name in "${names[@]}"; do
  source=$root/skills/$name
  target=$into/$name
  ours=false
  if [ -L "$target" ] && [ "$(readlink -- "$target")" = "$source" ]; then ours=true; fi

  if [ "$uninstall" = true ]; then
    [ "$ours" = true ] || continue
    run rm -- "$target"
  elif [ "$ours" = true ]; then
    if [ "$copy" = true ]; then
      log "skipped, already a link: $target (run --uninstall first)"
      skipped=$((skipped + 1))
    fi
    continue
  elif [ -e "$target" ] || [ -L "$target" ]; then
    log "skipped, already exists: $target"
    skipped=$((skipped + 1))
    continue
  elif [ "$copy" = true ]; then
    run cp -R -- "$source" "$target"
  else
    run ln -s -- "$source" "$target"
  fi
  done_count=$((done_count + 1))
done

if [ "$uninstall" = true ]; then action=removed; else action=installed; fi
if [ "$dry_run" = true ]; then
  log "dry run: $done_count would be $action, $skipped skipped"
else
  log "$done_count $action, $skipped skipped"
fi
[ "$skipped" -eq 0 ]
