#!/usr/bin/env bash
#
# Wait until the checks on a GitHub pull request finish, then report the result
# through the exit code. Reads only: it never pushes, comments, reruns or merges.
# Requires the GitHub CLI (gh), signed in. Written for bash 3.2 and later.

set -u

readonly EXIT_PASSED=0
readonly EXIT_FAILED=1
readonly EXIT_ERROR=2
readonly EXIT_TIMEOUT=3
readonly EXIT_NO_CHECKS=4

# A single failed call in the middle of a long wait is usually the network, so
# give up only after this many in a row. A failure on the first call is reported
# at once, because it is more likely a wrong pull request or a missing sign-in.
readonly MAX_CONSECUTIVE_ERRORS=3

timeout=1800
interval=30
grace=120
repo=""
head=""
required=0
fail_fast=0
pr=""

usage() {
  cat <<'EOF'
Usage: wait-for-checks.sh [options] <pull-request>

Wait for the checks on a GitHub pull request to finish.

Arguments:
  <pull-request>         Number, URL or branch name

Options:
  -R, --repo OWNER/REPO  Repository, if not the one in the current directory
      --head SHA         Ignore results until this commit is the head of the pull
                         request. Pass it after a push, so that results for the
                         previous commit are not mistaken for the new ones
      --required         Look only at checks that branch rules require
      --fail-fast        Stop at the first failure instead of waiting for all
                         checks, which would show every failure at once
  -t, --timeout SECONDS  Longest total wait (default 1800)
  -i, --interval SECONDS Time between polls; must be below the timeout
                         (default 30)
  -g, --grace SECONDS    How long "no checks reported" is taken to mean "not
                         started yet" (default 120, 0 to give up at once)
  -h, --help             Show this text

A pass is reported only after two polls in a row agree, because some checks
register after others have already finished.

Exit codes:
  0  Passed: every check finished and none failed (skipped checks are allowed)
  1  Failed: at least one check failed or was cancelled, even if others were
     still running when the time ran out
  2  Usage error, or gh is missing, not signed in, or keeps returning errors
  3  Timed out with checks unfinished, or before the pull request reached --head
  4  No checks were reported within the grace period
EOF
}

say() { printf '%s\n' "$*" >&2; }

usage_error() {
  say "wait-for-checks: $1"
  say "Run with --help for usage."
  exit "$EXIT_ERROR"
}

need_value() {
  if [ "$2" -lt 2 ]; then usage_error "$1 needs a value"; fi
}

# At most six digits, and no leading zero, which bash would read as octal.
is_count() { [[ $1 =~ ^(0|[1-9][0-9]{0,5})$ ]]; }

while [ $# -gt 0 ]; do
  case $1 in
    -h | --help) usage; exit "$EXIT_PASSED" ;;
    -R | --repo) need_value "$1" $#; repo=$2; shift 2 ;;
    --head) need_value "$1" $#; head=$2; shift 2 ;;
    -t | --timeout) need_value "$1" $#; timeout=$2; shift 2 ;;
    -i | --interval) need_value "$1" $#; interval=$2; shift 2 ;;
    -g | --grace) need_value "$1" $#; grace=$2; shift 2 ;;
    --required) required=1; shift ;;
    --fail-fast) fail_fast=1; shift ;;
    -*) usage_error "unknown option: $1" ;;
    '') usage_error "the pull request is empty" ;;
    *)
      if [ -n "$pr" ]; then usage_error "expected one pull request, got: $pr and $1"; fi
      pr=$1
      shift
      ;;
  esac
done

if [ -z "$pr" ]; then usage_error "missing pull request"; fi
if ! is_count "$timeout" || [ "$timeout" -eq 0 ]; then
  usage_error "--timeout must be a whole number of seconds from 1 to 999999, got: $timeout"
fi
if ! is_count "$interval" || [ "$interval" -eq 0 ]; then
  usage_error "--interval must be a whole number of seconds from 1 to 999999, got: $interval"
fi
if ! is_count "$grace"; then
  usage_error "--grace must be a whole number of seconds from 0 to 999999, got: $grace"
fi
if [ "$interval" -ge "$timeout" ]; then
  usage_error "--interval ($interval) must be below --timeout ($timeout)"
fi
repo_pattern='^([A-Za-z0-9.-]+/)?[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$'
if [ -n "$repo" ] && ! [[ $repo =~ $repo_pattern ]]; then
  usage_error "--repo must look like OWNER/REPO, got: $repo"
fi
if [ -n "$head" ] && ! [[ $head =~ ^[0-9a-f]{7,40}$ ]]; then
  usage_error "--head must be a commit id of 7 to 40 lowercase hex digits, got: $head"
fi
if ! command -v gh >/dev/null 2>&1; then
  say "wait-for-checks: gh was not found on PATH. See https://cli.github.com"
  exit "$EXIT_ERROR"
fi

child=""
work=$(mktemp -d "${TMPDIR:-/tmp}/wait-for-checks.XXXXXX") || {
  say "wait-for-checks: could not create a temporary directory"
  exit "$EXIT_ERROR"
}

# Called by the traps below.
# shellcheck disable=SC2329
clean_up() {
  if [ -n "$child" ]; then kill "$child" 2>/dev/null; fi
  rm -rf "$work"
}
trap clean_up EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

SECONDS=0 # bash counts this up by itself

# Run in the background and wait, so that a signal is handled at once.
pause() {
  sleep "$1" &
  child=$!
  wait "$child"
  child=""
}

# Run gh with its output in $work/out and $work/err, and return its status.
# A call still running at the deadline is stopped, and the wait ends there.
run_gh() {
  local status
  GH_PROMPT_DISABLED=1 NO_COLOR=1 gh "$@" >"$work/out" 2>"$work/err" </dev/null &
  child=$!
  while kill -0 "$child" 2>/dev/null; do
    if [ "$SECONDS" -ge "$timeout" ]; then
      kill "$child" 2>/dev/null
      wait "$child" 2>/dev/null
      child=""
      time_out
    fi
    sleep 1
  done
  wait "$child"
  status=$?
  child=""
  return "$status"
}

last_state="no answer from GitHub yet"
passed=0 skipped=0 pending=0 bad=0 bad_list=""

report_failure() {
  say "Failed: $passed passed, $bad failed, $skipped skipped, $pending pending"
  printf '%s' "$bad_list"
  exit "$EXIT_FAILED"
}

# A failure already seen will not turn into a pass by waiting, so it outranks
# the timeout.
time_out() {
  if [ "$bad" -gt 0 ]; then report_failure; fi
  say "Timed out after ${timeout}s: $last_state"
  exit "$EXIT_TIMEOUT"
}

progress() {
  if [ "$1" != "$last_state" ]; then say "[${SECONDS}s] $1"; fi
  last_state=$1
}

view_args=(pr view "$pr" --json headRefOid --jq .headRefOid)
# With --json, gh exits 0 whatever the checks did, so the result is read from
# the bucket field: pass, fail, pending, skipping or cancel.
check_args=(pr checks "$pr" --json "bucket,name,link"
  --jq '.[] | [.bucket, .name, .link] | @tsv')
if [ -n "$repo" ]; then
  view_args+=(--repo "$repo")
  check_args+=(--repo "$repo")
fi
if [ "$required" -eq 1 ]; then check_args+=(--required); fi

# Sets result to one of: passed failed pending none old-head error
poll() {
  local status bucket name link current
  result=error

  if [ -n "$head" ]; then
    run_gh "${view_args[@]}" || return
    current=$(cat "$work/out")
    case $current in
      "$head"*) ;;
      *)
        bad=0
        result=old-head
        return
        ;;
    esac
  fi

  run_gh "${check_args[@]}"
  status=$?
  if [ "$status" -ne 0 ]; then
    if grep -Eq 'no (required )?checks reported' "$work/err"; then result=none; fi
    return
  fi

  passed=0 skipped=0 pending=0 bad=0 bad_list=""
  while IFS=$'\t' read -r bucket name link; do
    case $bucket in
      pass) passed=$((passed + 1)) ;;
      skipping) skipped=$((skipped + 1)) ;;
      pending) pending=$((pending + 1)) ;;
      fail | cancel)
        bad=$((bad + 1))
        bad_list="$bad_list  $bucket: $name  $link"$'\n'
        ;;
      *)
        printf 'unexpected check state from gh: %s\n' "$bucket" >"$work/err"
        return
        ;;
    esac
  done <"$work/out"

  if [ $((passed + skipped + pending + bad)) -eq 0 ]; then
    result=none
  elif [ "$bad" -gt 0 ] && { [ "$pending" -eq 0 ] || [ "$fail_fast" -eq 1 ]; }; then
    result=failed
  elif [ "$pending" -gt 0 ]; then
    result=pending
  else
    result=passed
  fi
}

first=1
errors=0
confirming=""

while :; do
  poll
  counts="$passed passed, $bad failed, $skipped skipped, $pending pending"

  if [ "$result" = error ]; then
    errors=$((errors + 1))
    say "gh error: $(head -n 3 "$work/err" | tr '\n' ' ')"
    if [ "$first" -eq 1 ] || [ "$errors" -ge "$MAX_CONSECUTIVE_ERRORS" ]; then
      exit "$EXIT_ERROR"
    fi
  else
    errors=0
  fi
  first=0

  case $result in
    failed) report_failure ;;
    passed)
      if [ "$confirming" = "$counts" ]; then
        say "Passed: $counts"
        if [ "$passed" -eq 0 ]; then say "Note: every check was skipped, so nothing was tested."; fi
        exit "$EXIT_PASSED"
      fi
      confirming=$counts
      progress "$counts; polling once more to confirm"
      ;;
    pending) confirming=""; progress "$counts" ;;
    old-head) confirming=""; progress "waiting for the pull request to reach $head" ;;
    none)
      confirming=""
      if [ "$SECONDS" -ge "$grace" ]; then
        say "No checks reported after ${SECONDS}s."
        exit "$EXIT_NO_CHECKS"
      fi
      progress "no checks reported yet"
      ;;
  esac

  remaining=$((timeout - SECONDS))
  if [ "$remaining" -le 0 ]; then time_out; fi
  if [ "$interval" -lt "$remaining" ]; then pause "$interval"; else pause "$remaining"; fi
  if [ "$SECONDS" -ge "$timeout" ]; then time_out; fi
done
