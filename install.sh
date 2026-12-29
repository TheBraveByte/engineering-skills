#!/usr/bin/env bash
#
# Link or copy the skills in this repository into a folder you choose.
# Works with bash 3.2 and later. Never replaces anything that already exists.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: install.sh [options] --into DIRECTORY

Link every skill into DIRECTORY, which is created if it is missing. With --domain
or --only, link just the skills you name; the two add together.

Options:
  --into DIRECTORY  where to put the skills (required)
  --domain NAME     every skill in this folder, such as design; repeatable
  --only NAME       this skill; repeatable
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

unset CDPATH # otherwise cd can print a path or go elsewhere
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
[ -f "$root/docs/skill-index.md" ] || usage_error "run the install.sh inside the repository, not a link to it"
into='' copy=false uninstall=false dry_run=false
names=() domains=()

while [ "$#" -gt 0 ]; do
  case $1 in
    --into) [ "$#" -ge 2 ] || usage_error "--into needs a value"; into=$2; shift 2 ;;
    --only) [ "$#" -ge 2 ] || usage_error "--only needs a value"; names+=("$2"); shift 2 ;;
    --domain) [ "$#" -ge 2 ] || usage_error "--domain needs a value"; domains+=("$2"); shift 2 ;;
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
# Prints the folder of a skill, as domain/name, or fails.
find_skill() {
  local file
  for file in "$root"/*/"$1"/SKILL.md; do
    [ -f "$file" ] || return 1
    file=${file#"$root"/}
    printf '%s\n' "${file%/SKILL.md}"
    return 0
  done
}
# True when a link points into this repository, wherever the skill was then.
points_here() {
  [ -L "$1" ] || return 1
  case $(readlink -- "$1") in "$root"/*) return 0 ;; *) return 1 ;; esac
}

case $into in
  /*) ;;
  *) into=./$into ;; # a leading dash is then not read as an option
esac

if [ "$uninstall" = true ] && [ ! -d "$into" ]; then usage_error "no such directory: $into"; fi
if [ "${#domains[@]}" -gt 0 ]; then
  for domain in "${domains[@]}"; do
    case $domain in '' | .* | */*) usage_error "not a domain name: $domain" ;; esac
    found=false
    for file in "$root/$domain"/*/SKILL.md; do
      [ -f "$file" ] || continue
      names+=("$(basename -- "$(dirname -- "$file")")")
      found=true
    done
    [ "$found" = true ] || usage_error "no such domain: $domain"
  done
fi
if [ "${#names[@]}" -eq 0 ]; then
  if [ "$uninstall" = true ]; then
    # Look at the links themselves, so that one to a skill which has since been
    # renamed or removed is found too.
    for link in "$into"/*; do
      if points_here "$link"; then names+=("${link##*/}"); fi
    done
    if [ "${#names[@]}" -eq 0 ]; then
      log "no links to this repository in $into"
      exit 0
    fi
  else
    for file in "$root"/*/*/SKILL.md; do
      names+=("$(basename -- "$(dirname -- "$file")")")
    done
  fi
fi
for name in "${names[@]}"; do
  case $name in '' | .* | */*) usage_error "not a skill name: $name" ;; esac
  [ "$uninstall" = true ] || find_skill "$name" >/dev/null ||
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

done_count=0 skipped=0 seen=/
for name in "${names[@]}"; do
  case $seen in *"/$name/"*) continue ;; esac # named twice
  seen=$seen$name/
  target=$into/$name

  if [ "$uninstall" = true ]; then
    points_here "$target" || continue
    run rm -- "$target"
    done_count=$((done_count + 1))
    continue
  fi

  source=$root/$(find_skill "$name")
  if points_here "$target"; then
    if [ "$copy" = true ]; then
      log "skipped, already a link: $target (run --uninstall first)"
      skipped=$((skipped + 1))
      continue
    fi
    [ "$(readlink -- "$target")" != "$source" ] || continue
    # The skill has moved within this repository since it was linked.
    run rm -- "$target"
    run ln -s -- "$source" "$target"
  elif [ -e "$target" ] || [ -L "$target" ]; then
    log "skipped, already exists: $target"
    skipped=$((skipped + 1))
    continue
  elif [ "$copy" = true ]; then
    # Copy under another name first, so that a failure cannot leave half a skill.
    partial=$into/.$name.partial.$$
    if ! run cp -R -- "$source" "$partial" || ! run mv -- "$partial" "$target"; then
      rm -rf -- "$partial"
      log "error: could not copy $name"
      exit 1
    fi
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
