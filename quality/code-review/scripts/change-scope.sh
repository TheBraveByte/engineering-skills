#!/bin/bash
# Show what a change contains before you review it: the pinned commits, the size
# without generated files, and which review areas each file may need.
# Reads git objects only. It fetches nothing and writes no files.
# Tested with bash 3.2 and git 2.50.

set -uo pipefail
export LC_ALL=C

usage() {
  cat <<'EOF'
Usage: change-scope.sh [-C <repository>] <base> [<head>]

  <base>  branch, tag or commit the change will merge into, e.g. origin/main
  <head>  branch, tag or commit under review (default: HEAD)
  -C      run in this repository instead of the current directory
  -h      show this help

Prints the resolved commits, the diff command to use, and one line per file:
lines added, lines deleted, suggested areas, path. Generated and lock files are
listed separately and left out of the totals.

The areas are guesses from file names and changed lines. Treat them as a
reminder of what to consider. A missing hint does not mean an area is safe.

Exit status: 0 on success, 1 if git cannot answer, 2 for wrong usage.
EOF
}

die() { printf 'change-scope: %s\n' "$1" >&2; exit "$2"; }

repo=.
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -C) [ $# -ge 2 ] || die "-C needs a directory" 2; repo=$2; shift 2 ;;
    -*) usage >&2; exit 2 ;;
    *) break ;;
  esac
done
if [ $# -lt 1 ] || [ $# -gt 2 ]; then usage >&2; exit 2; fi
base=$1
head=${2:-HEAD}
case "$head" in -*) usage >&2; exit 2 ;; esac

# --literal-pathspecs: a file called "*.sql" or ":(top)x" is a name, not a pattern.
g() { git -C "$repo" --literal-pathspecs --no-pager "$@"; }

top=$(g rev-parse --show-toplevel 2>/dev/null) || die "not a git work tree: $repo" 1
repo=$top
base_sha=$(g rev-parse --verify --quiet "$base^{commit}") || die "no such commit: $base" 1
head_sha=$(g rev-parse --verify --quiet "$head^{commit}") || die "no such commit: $head" 1
merge_base=$(g merge-base "$base_sha" "$head_sha") ||
  die "no common ancestor for $base and $head (a shallow clone can cause this)" 1

# Ignore any personal diff settings, so every reviewer sees the same thing.
d() { g diff --no-ext-diff --no-textconv --no-color --find-renames "$@"; }

# The listings below read from <(...), which hides a failure of git. Find out now.
d --numstat "$merge_base" "$head_sha" >/dev/null || die "git could not read the whole change" 1

# Print a path. Names with control characters are quoted, so a strange name can
# neither break the listing nor send escape codes to the terminal.
show() {
  case "$1" in
    *[[:cntrl:]]*) printf '%q' "$1" ;;
    *) printf '%s' "$1" ;;
  esac
}

part='(^|[/_.-])'
p_migration='(^|/)(migrations?|migrate|alembic|changelog)/'
p_test='(^|/)(tests?|__tests__|spec|specs|e2e)/|[_.-](test|tests|spec)\.[a-z]+$|(^|/)test_[^/]*$'
p_security="$part"'(auth([^o]|oriz)|oauth|oidc|saml|sso|login|session|passw|token|jwt|crypto|secret|permission|polic|role|acl|admin|middleware|webhook|upload)'
p_data="$part"'(migrat|schema|repositor|dao|quer|database|db|models?|cache|cron|jobs?|worker|consumer)|\.sql$'
p_money="$part"'(payment|payout|refund|invoice|billing|ledger|balance|price|pricing|checkout|orders?|wallet|voucher|coupon|discount|tax(es)?[^o]|booking|reservation|inventory|stock)'
p_contract="$part"'(api|openapi|swagger|graphql|proto|route|controller|handler|endpoint|dto|events?|webhook|client|sdk)|\.(proto|graphql|gql|avsc)$'
p_ops="$part"'(config|deploy|docker|compose|helm|k8s|kubernetes|terraform|infra|ci[/_.-]|flags?|metrics?|telemetry)|(^|/)(dockerfile|makefile|procfile|\.env[^/]*|\.gitlab-ci\.yml)$|(^|/)\.github/|\.tf$'
p_deps='(^|/)(go\.mod|package\.json|pyproject\.toml|requirements[^/]*\.txt|cargo\.toml|gemfile|pom\.xml|build\.gradle(\.kts)?|composer\.json)$'
p_lock='(^|/)(go\.sum|package-lock\.json|npm-shrinkwrap\.json|yarn\.lock|pnpm-lock\.yaml|bun\.lockb?|cargo\.lock|poetry\.lock|uv\.lock|gemfile\.lock|composer\.lock)$'
p_vendor='(^|/)(vendor|node_modules)/|\.min\.(js|css)$|\.map$|\.pb\.go$|_pb2(_grpc)?\.py$|\.g\.dart$'
c_security='passw|secret|api.?key|signature|hmac|bearer|verify *= *false|insecureskipverify|subprocess|os\.system|shell *= *true|eval\(|innerhtml'
c_data='insert into|delete from|update .* set |select .* from|(create|alter|drop) (unique )?(table|index|column)|\.query\(|\.execute\('
c_money='for update|idempoten|mutex|(^|[^a-z])lock\(|go func|threading|async(io)?\.gather|promise\.all|decimal|tofixed|float\(|round\('

# Paths whose changed lines match a pattern, found with one git call per area.
# A path cannot contain "//", so "//" separates the entries safely.
changed_lines_match() {
  local p out="//"
  while IFS= read -r -d '' p; do out="$out$p//"; done \
    < <(d -i -G"$1" --name-only -z "$merge_base" "$head_sha")
  printf '%s' "$out"
}
in_list() { case "$1" in *"//$2//"*) return 0 ;; esac; return 1; }
has_generated_header() {
  local first
  first=$(g cat-file blob "$1" 2>/dev/null | head -n 5 | tr -d '\000')
  [[ $first =~ $header ]]
}

l_security=$(changed_lines_match "$c_security")
l_data=$(changed_lines_match "$c_data")
l_money=$(changed_lines_match "$c_money")

# Files that mention a generated-code marker anywhere. Only these are opened to
# check whether the marker is really in the first five lines.
header='Code generated .*DO NOT EDIT|@generated'
l_marked="//"
for rev in "$head_sha" "$merge_base"; do
  while IFS= read -r -d '' p; do l_marked="$l_marked${p#*:}//"; done \
    < <(g grep -I -l -z -E -e "$header" "$rev" 2>/dev/null)
done
shopt -s nocasematch # for every [[ =~ ]] below

n_files=0; n_added=0; n_deleted=0; n_code=0; n_tests=0
skipped=()

hint() { # name path-pattern list-of-content-matches
  if [[ $path =~ $2 ]] || in_list "$3" "$path"; then areas="$areas $1"; fi
}

show_file() { # added deleted path oldpath
  local add=$1 del=$2 path=$3 old=$4 reason="" areas=""

  # A migration is never skipped, whatever its name or header says.
  if ! [[ $path =~ $p_migration ]]; then
    if [[ $path =~ $p_lock ]]; then reason="lock file"
    elif [[ $path =~ $p_vendor ]]; then reason="vendored or built"
    elif in_list "$l_marked" "$path" &&
         { has_generated_header "$head_sha:$path" || has_generated_header "$merge_base:$path"; }; then
      reason="generated header"
    fi
  fi
  if [ -n "$reason" ]; then
    skipped+=("$(printf '%-18s %s' "$reason" "$(show "$path")")")
    return
  fi

  if [[ $path =~ $p_test ]]; then
    areas="tests"
    n_tests=$((n_tests + 1))
  else
    hint security "$p_security|$p_deps" "$l_security"
    hint data "$p_data|$p_migration" "$l_data"
    hint money "$p_money" "$l_money"
    hint contracts "$p_contract" "//"
    hint operations "$p_ops|$p_migration" "//"
    areas=${areas# }
    case "$path" in
      *.md|*.rst|*.txt|*.adoc) ;;
      *) n_code=$((n_code + 1)) ;;
    esac
  fi

  printf '%7s %7s  %-42s %s' "$add" "$del" "${areas:--}" "$(show "$path")"
  if [ "$old" != "$path" ]; then printf '  (was %s)' "$(show "$old")"; fi
  printf '\n'
  n_files=$((n_files + 1))
  case "$add" in -) ;; *) n_added=$((n_added + add)) ;; esac
  case "$del" in -) ;; *) n_deleted=$((n_deleted + del)) ;; esac
}

printf 'base        %s  (%s)\n' "$base_sha" "$base"
printf 'head        %s  (%s)\n' "$head_sha" "$head"
printf 'merge base  %s\n' "$merge_base"
printf 'diff        git diff %s %s\n\n' "$merge_base" "$head_sha"
if [ "$(g rev-parse --verify --quiet 'HEAD^{commit}')" = "$head_sha" ] &&
   [ -n "$(g status --porcelain 2>/dev/null | head -n 1)" ]; then
  printf 'note: the work tree has uncommitted or untracked files. They are not included.\n\n'
fi
printf '%7s %7s  %-42s %s\n' added deleted 'areas to consider' file

# With -z a normal record is "added TAB deleted TAB path". A rename is
# "added TAB deleted TAB" followed by the old and new paths as separate records.
while IFS= read -r -d '' rec; do
  add=${rec%%$'\t'*}; rest=${rec#*$'\t'}
  del=${rest%%$'\t'*}; path=${rest#*$'\t'}
  old=$path
  if [ -z "$path" ]; then
    IFS= read -r -d '' old
    IFS= read -r -d '' path
  fi
  show_file "$add" "$del" "$path" "$old"
done < <(d --numstat -z "$merge_base" "$head_sha")

printf '\ntotal: %d files, +%d -%d\n' "$n_files" "$n_added" "$n_deleted"
if [ "$n_code" -gt 0 ] && [ "$n_tests" -eq 0 ]; then
  printf 'note: files changed outside documentation, but no test file did.\n'
fi
if [ "${#skipped[@]}" -gt 0 ]; then
  printf '\nleft out of the totals (check that each one really is generated):\n'
  printf '  %s\n' "${skipped[@]}"
fi
