#!/usr/bin/env bash
# Run a command many times and report how often it fails.
set -u

usage() {
  cat <<'EOF'
Usage: repeat.sh [-n RUNS] [-x] [-o FILE] -- COMMAND [ARG...]

Runs COMMAND repeatedly and counts the runs that exit with a non-zero status.

  -n RUNS   number of runs (default 20)
  -x        stop at the first failure
  -o FILE   save the output of the first failing run to FILE (overwritten)
  -h, --help  show this help

Exit status: 0 if every run passed, 1 if any run failed, 2 for wrong usage.

Example: repeat.sh -n 200 -x -o first-failure.txt -- ./run-one-test daily_total
EOF
}

runs=20
stop_early=0
save_to=""

[ "${1:-}" != --help ] || { usage; exit 0; }

while getopts ":n:xo:h" opt; do
  case "$opt" in
    n) runs=$OPTARG ;;
    x) stop_early=1 ;;
    o) save_to=$OPTARG ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
shift $((OPTIND - 1))

case "$runs" in
  '' | *[!0-9]* | 0*) echo "repeat.sh: RUNS must be a positive whole number" >&2; exit 2 ;;
esac
if [ "$#" -eq 0 ]; then
  usage >&2
  exit 2
fi
if ! command -v "$1" >/dev/null 2>&1; then
  echo "repeat.sh: command not found: $1" >&2
  exit 2
fi

output=$(mktemp) || exit 2
trap 'rm -f "$output"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

failed=0
done_runs=0
while [ "$done_runs" -lt "$runs" ]; do
  done_runs=$((done_runs + 1))
  "$@" >"$output" 2>&1 </dev/null
  status=$?
  if [ "$status" -ne 0 ]; then
    failed=$((failed + 1))
    if [ "$failed" -eq 1 ]; then
      echo "first failure: run $done_runs, exit status $status"
      if [ -n "$save_to" ]; then
        cp "$output" "$save_to" || exit 2
      fi
    fi
    if [ "$stop_early" -eq 1 ]; then
      break
    fi
  fi
done

echo "runs: $done_runs, failed: $failed, passed: $((done_runs - failed))"
[ "$failed" -eq 0 ]
