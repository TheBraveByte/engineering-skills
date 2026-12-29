# Errors, exit codes and signals

Results are from `/bin/bash` 3.2.57, `/bin/sh` (the same bash in POSIX mode) and `/bin/dash` on macOS. Run a line yourself before relying on it in another shell.

## What set -e does

It ends the shell when a command fails, except in the condition of `if`, `while` or `until`, after `!`, in any part of an `&&` or `||` list but the last, and in any part of a pipeline but the last ([POSIX](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html)). The exception covers everything that runs inside, including whole functions.

| Script after `set -e` | bash | sh | dash |
|---|---|---|---|
| `f() { false; echo ran; }; if f; then echo ok; fi` | prints `ran`, `ok` | same | same |
| `f || echo no` with the same `f` | prints `ran` | same | same |
| `f() { local x=$(false); echo ran; }; f` | prints `ran` | same | same |
| `f() { local x; x=$(false); echo ran; }; f` | stops | stops | stops |
| `x=$(false; echo ran); echo "$x"` | prints `ran` | stops | stops |
| `echo "$(false)"; echo ran` | prints `ran` | same | same |
| `cat <(false); echo ran` | prints `ran` | syntax error | syntax error |
| `f() { [ -n "" ] && echo yes; }; f; echo ran` | stops | stops | stops |
| `n=$(printf 'a\n' \| grep -c z); echo "$n"` | stops | stops | stops |
| `i=0; ((i++)); echo ran` | prints `ran` | prints `ran` | no such syntax |

Three consequences:

- Adding `|| log "failed"` after a function call changes how the function behaves inside. Check errors inside the function.
- Do not end a function with `[ test ] && action`. When the test is false the function returns 1. Use `if`.
- `((i++))` returns 1 when the old value is 0. Whether that stops the script depends on the bash version, which is why [BashFAQ 105](https://mywiki.wooledge.org/BashFAQ/105) uses it as an exercise. `i=$((i + 1))` always succeeds.

Bash clears `-e` inside command substitution unless it is in POSIX mode or `inherit_errexit` is set ([Bash manual](https://tiswww.case.edu/php/chet/bash/bashref.html)). That explains the `x=$(false; ...)` row.

People disagree about `set -e`. [BashFAQ 105](https://mywiki.wooledge.org/BashFAQ/105) collects the surprises and records both views. Either choice is workable with explicit checks. Neither is safe without them.

## pipefail

Without it a pipeline reports only its last command, so `pg_dump shop | gzip >backup.gz` succeeds with a broken backup. With it, the status is that of the last command to fail.

The cost is false alarms. When `head` stops reading, the writer is ended by SIGPIPE. `yes | head -n 1` returned 141. Accept that case on purpose:

~~~bash
first=$(list_orders | head -n 1) || [ "$?" -eq 141 ] || die "cannot list orders"
~~~

For commands with several meanings of "not zero", look at the number:

~~~bash
if grep -qF -e "$isbn" -- "$catalogue"; then
  found=true
elif [ "$?" -eq 1 ]; then
  found=false
else
  die "cannot read $catalogue"
fi
~~~

## Failures that disappear

- `cmd | while read ...; do n=$((n + 1)); done` runs the loop in a subshell. `n` is unchanged afterwards. Feed the loop with `done < <(cmd)`, or from a file if you need the status of `cmd`.
- `while read -r line` skips a last line with no line break. Write `while IFS= read -r line || [ -n "$line" ]`.
- `x=$(cmd)` removes all trailing line breaks.
- `trap ... ERR` in bash follows the same exceptions as `set -e`. It adds a message, not coverage.

## Exit codes

| Code | Meaning |
|---|---|
| 0 | success |
| 1 | general failure |
| 2 | wrong usage, by convention |
| 126 | found but could not be run |
| 127 | not found |
| 128 + N | ended by signal N: 130 SIGINT, 141 SIGPIPE, 143 SIGTERM |

Keep your own codes below 126. If callers need to tell cases apart, document each one in `--help`.

## Signals and clean-up

| Behaviour | bash | sh | dash |
|---|---|---|---|
| EXIT trap runs when SIGTERM ends the script | yes | yes | no |
| Handler that cleans up, resets the trap and resends the signal | status 143 | 143 | 143 |
| Trap when the signal arrives during a foreground `sleep` | runs when `sleep` ends | same | same |
| Trap when the signal arrives during `sleep 3 & wait $!` | runs at once | same | same |

POSIX allows an EXIT trap to be skipped when a signal ends the shell, which is what dash does. So trap the signals as well:

~~~bash
on_signal() {
  trap - EXIT "$1"
  cleanup
  kill -s "$1" "$$"
}
trap cleanup EXIT
trap 'on_signal INT' INT
trap 'on_signal TERM' TERM
~~~

Why resend the signal: if you `exit 1` on Ctrl-C, a loop that calls your script sees an ordinary failure and carries on with the next item. Ending by the signal tells the caller that the user wants to stop ([SignalTrap](https://mywiki.wooledge.org/SignalTrap)).

Details that cause bugs:

- Record a file's name in a variable that `cleanup` can see, before or as you create it. A `local` variable in a function is easy to forget. The first version of the starter script had this fault, and only the interruption test showed it.
- Use single quotes: `trap 'rm -f -- "$tmp"' EXIT`. Double quotes expand `$tmp` when the trap is set, usually while it is still empty.
- A second `trap ... EXIT` replaces the first. Keep one `cleanup` function.
- A signal that was ignored when the script started cannot be trapped, for example SIGINT in a job started with `&` from another script.
- Stop your own background processes in `cleanup`, by process id.
