---
name: shell-scripting
description: "Write or review shell scripts that behave the same on macOS and Linux and fail safely: deciding whether shell is the right tool, sh or bash, bash 3.2 and BSD versus GNU tools, quoting, arrays, the real limits of set -e and pipefail, exit codes, safe file changes, secrets, temporary files, signals, dry runs and tests. Use when writing, fixing or reviewing a .sh file, a CI step or an install, backup or clean-up script."
---

# Shell scripting

A shell script is good at starting other programs and connecting them. It is poor at noticing that something went wrong. Most of this skill is about the second part.

Bundled files:

- [assets/starter.sh](assets/starter.sh): a commented bash script to copy. It runs as it is.
- [scripts/replace-in-files.sh](scripts/replace-in-files.sh): a complete example that edits files under a directory, with a dry run, confirmation and clean-up.
- [scripts/test-replace-in-files.sh](scripts/test-replace-in-files.sh): its tests, for normal use, odd file names, failure, interruption and repeated runs.
- [references/portability.md](references/portability.md): sh versus bash, bash 3.2, and BSD versus GNU options.
- [references/errors-and-signals.md](references/errors-and-signals.md): what `set -e` misses, exit codes and traps, with results from three shells.
- [references/review-list.md](references/review-list.md): what to look for in review, with ShellCheck codes.

## 1. Decide whether to use shell

Use it for a short sequence of commands: call a build tool, move some files, wrap a program with fixed options.

Choose a language with real data structures and exceptions when any of these is true:

- You need to parse JSON, CSV or HTML, or handle nested data. (One `jq` filter is fine.)
- A step must be undone if a later step fails.
- You need decimal arithmetic, dates across time zones, or several jobs at once with their results.
- It must run on Windows without a Unix layer.
- It is growing. The [Google style guide](https://google.github.io/styleguide/shellguide.html) draws the line at 100 lines. The number matters less than the direction: rewriting is cheapest early. The bundled example is about 200 lines with comments, which shows what careful file editing costs in shell.

If the script exists already and works, a long one is not a reason to rewrite it today. A new requirement from the list above is.

## 2. Choose sh or bash, and say so

| Where it runs | Choose | Check with |
|---|---|---|
| Minimal container, init script, a Debian or Ubuntu `#!/bin/sh` hook | `#!/bin/sh`, POSIX features only | `dash script.sh` |
| Developers' machines and CI, including macOS | `#!/usr/bin/env bash`, limited to bash 3.2 features | `/bin/bash` on a Mac |
| A server image you control | bash, any version you install | a version check at the top |

Pick bash if you need arrays, `[[ ]]` or file names read with `read -d ''`. Do not write `#!/bin/sh` and use bash features: on macOS `/bin/sh` is bash in POSIX mode and accepts them, while [Debian's is dash](https://wiki.debian.org/DashAsBinSh) and stops with a syntax error. The script then works for its author and fails in CI.

## 3. Quote every expansion

An unquoted `$name` is split at spaces and then each piece is matched against file names. In a directory of 47 files, `v='a  *'; set -- $v` produced 48 arguments. Quoted, it produced one.

~~~bash
# Poor: breaks on spaces, on "*", and on a file called "-rf"
for f in $(ls $dir); do rm $f; done

# Good
for f in "$dir"/*; do
  [ -e "$f" ] || continue        # no match leaves the pattern itself
  rm -- "$f"
done
~~~

- Pass arguments on with `"$@"`, never `$*` or `$@`.
- End options with `--`, or start paths with `./`, so a name beginning with a dash is not an option.
- Use `printf '%s\n' "$value"` for data. `echo` treats backslashes and `-n` differently between shells.
- For files under a tree, use `find ... -exec cmd {} +`, or `find ... -print0` with `while IFS= read -r -d '' file`.
- Build a command in an array, not a string. Quotes inside a string are characters, not syntax.

~~~bash
options=(--archive --exclude '*.tmp')
if [ "$verbose" = true ]; then options+=(--verbose); fi
rsync "${options[@]}" -- "$source/" "$target/"
~~~

With `set -u`, bash 3.2 reports `unbound variable` when it expands an empty array. Check the length first, or write `${options[@]+"${options[@]}"}`.

## 4. Handle errors where they happen

Start with `set -euo pipefail` in bash, or `set -eu` in sh, and treat it as a safety net. It does not stop the script when:

- the failing command is inside a function called from `if`, `&&`, `||` or `!`;
- the failure is in `local x=$(cmd)` or `export x=$(cmd)`, or in `echo "$(cmd)"`;
- the failure is inside `<(cmd)`.

It also stops when nothing is wrong: `grep` returns 1 for "no match", and with `pipefail` a pipe into `head` can report 141.

~~~bash
# Poor: if the export fails, the copy is deleted anyway
backup() { pg_dump shop >new.sql; mv new.sql current.sql; rm -f old.sql; }
backup || echo "backup failed"     # the || turns set -e off inside backup

# Good
backup() {
  pg_dump shop >new.sql || return 1
  mv new.sql current.sql || return 1
  rm -f old.sql
}
~~~

Rules that follow:

1. Write `|| die "what failed"` or `|| return 1` where failure matters.
2. Declare and assign on separate lines: `local x; x=$(cmd)`.
3. Always check `cd`: `cd -- "$dir" || exit 1`. Otherwise the next command runs in the wrong place.
4. Do not write `a && b || c` for if/else. `c` also runs when `b` fails.
5. Exit 0 for success, 1 for failure, 2 for wrong usage, and document anything else.

## 5. Change files safely

1. **Plan before acting.** List what will change, completely, before changing anything. If the listing fails, stop.
2. **Show the plan.** For anything destructive or wide, make the dry run the default and require `--apply`. Otherwise offer `--dry-run`. A redirection happens even when the command is only printed, so guard `>file` as well.
3. **Confirm with facts.** Say how many items and where. Ask only if standard input is a terminal (`[ -t 0 ]`). With no terminal, require `--yes` and do not guess.
4. **Write beside, then rename.** Write a temporary file in the same directory, check it, then `mv` it over the original. A rename within one file system is [atomic](https://pubs.opengroup.org/onlinepubs/9799919799/functions/rename.html). Across file systems `mv` copies, and a reader can see half a file. Never write to a file you are still reading.
5. **Make a second run harmless.** Test for the wanted result and skip when it is there: `mkdir -p`, `cmp -s`, "add the line only if it is missing". Then recovery from any interruption is to run it again.
6. **Guard deletions.** `rm -rf -- "${build_dir:?}"` fails when the variable is empty. Refuse `/` and the home directory. Prefer deleting a directory the script created.

## 6. Temporary files, secrets, permissions

- `work=$(mktemp -d "${TMPDIR:-/tmp}/name.XXXXXX")` works on both systems and creates a private directory. Keep the X's last: macOS does not replace them before a suffix.
- Never put a secret in a command's arguments. `ps` shows them. Give it on standard input or in a file only you can read, for example `curl --config -`. The environment is better than arguments but every child process inherits it.
- Do not use `set -x` around secrets, and do not print the environment in logs.
- Set `umask 077` before creating private files. Changing the mode afterwards leaves a gap. `mkdir -p -m 700 a/b` applies the mode only to `b`.
- Read settings from the environment with a default or a clear failure: `${PORT:-8080}`, `${API_URL:?set API_URL}`.
- `sudo cmd >file` opens the file as you, not as root. Use `cmd | sudo tee file >/dev/null`.

## 7. Clean up on every exit

Set the variables that clean-up reads, then the traps, then create things. Let a signal handler clean up and stop the script with the same signal, so the caller sees 130 or 143 and not an ordinary status. The starter has this pattern. Bash runs a trap only when the current foreground command has finished, so a long `sleep` delays it. SIGKILL cannot be caught, which is another reason to make reruns safe.

## 8. Talk to the user

Results go to standard output, everything else to standard error, so `x=$(script)` stays clean. Provide `--help` with a purpose, a usage line, options, exit statuses and one example of anything surprising. A wrong option prints one line on standard error and exits 2. Error messages name the file or value and what to do.

## 9. Test it

1. `bash -n script.sh` finds syntax errors only.
2. Run [ShellCheck](https://www.shellcheck.net/wiki/) if you have it. It reads the shebang to choose a dialect. Without it, go through [references/review-list.md](references/review-list.md) by hand, and say that you did so.
3. Run it with the oldest shell you support, and with `dash` if the first line says sh.
4. Cover five cases: normal use, names with spaces, line breaks, `*` and a leading dash, a failure part-way, an interruption, and a second run.

To test an interruption without guessing at timing, put a stand-in command first on `PATH` that signals its parent at a known moment. The bundled test does this with `sed`.

Run the example's tests:

~~~bash
TEST_SHELL=/bin/bash scripts/test-replace-in-files.sh
~~~

They pass with macOS `/bin/bash` 3.2.57 and `/bin/sh`. The scripts have been checked against the ShellCheck wiki by reading, not by running ShellCheck, and have not been run on Linux.

## Worked example

Request: point every config file of an appointment booking service at a new mail host.

~~~text
$ replace-in-files.sh --from mail.old.example --to mail.new.example --name '*.conf' config
would change ./config/reminders.conf
would change ./config/site\ two/booking.conf
replace-in-files: dry run: 2 file(s) would change; add --apply to change them
~~~

Read the list, then add `--apply`. If the run is stopped after the first file, that file is complete, the second is untouched, and the same command finishes the job. A one-line `sed -i` over `$(grep -rl ...)` would have failed on macOS, split `site two` into two names, and treated the dots as "any character".
