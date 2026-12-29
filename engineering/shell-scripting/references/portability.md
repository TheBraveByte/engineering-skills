# Portability: sh, bash 3.2, BSD and GNU

The macOS column was run on macOS with `/bin/bash` 3.2.57, `/bin/sh` (the same bash in POSIX mode) and `/bin/dash`. The Linux column comes from the linked manual pages and was not run.

## Which shell is it

- macOS keeps bash at 3.2 and has used [zsh as the login shell since 10.15](https://support.apple.com/en-us/102360). The login shell does not matter to a script with a shebang line.
- Debian's `/bin/sh` is [dash](https://wiki.debian.org/DashAsBinSh).
- `#!/usr/bin/env bash` finds the first bash on `PATH`, which may be newer than `/bin/bash`. Test with both.

## Not in sh

| Feature | dash on macOS | In sh, write |
|---|---|---|
| `a=(1 2)` arrays | syntax error | `set -- 1 2` and `"$@"` |
| `[ a == b ]` | `unexpected operator` | `[ a = b ]` |
| `<(cmd)` | syntax error, also in macOS `sh` | write to a temporary file |
| `[[ ... ]]` | not in [POSIX](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/V3_chap02.html) | `[ ... ]` or `case` |
| `set -o pipefail` | not supported | see below |
| `local` | works, not in POSIX | acceptable if your target shells have it |

`pipefail` is in the 2024 edition of POSIX, so support depends on the age of the shell. Turn it on only where it exists: `(set -o pipefail) 2>/dev/null && set -o pipefail`. If the script depends on it, use bash.

## Not in bash 3.2

| Missing | Added in | Instead |
|---|---|---|
| `mapfile`, `readarray` | 4.0 | `while IFS= read -r line; do a+=("$line"); done < <(cmd)` |
| `declare -A` | 4.0 | `case`, or two plain arrays; often a sign to change language |
| `${x^^}`, `${x,,}` | 4.0 | `tr '[:lower:]' '[:upper:]'` |
| `&>>`, `globstar` | 4.0 | `>>file 2>&1`, `find` |
| `${a[-1]}` | 4.2 | `${a[${#a[@]}-1]}` |
| `wait -n`, `declare -n` | 4.3 | wait for each process id |
| `shopt -s inherit_errexit` | 4.4 | check each command substitution |
| empty `"${a[@]}"` with `set -u` | 4.4 | `${a[@]+"${a[@]}"}` |

Versions are from [BashFAQ 061](https://mywiki.wooledge.org/BashFAQ/061), [105](https://mywiki.wooledge.org/BashFAQ/105) and [112](https://mywiki.wooledge.org/BashFAQ/112). If you need one of these, check at the top and say what is wrong:

~~~bash
if [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
  echo "this script needs bash 4 or later, found $BASH_VERSION" >&2
  exit 1
fi
~~~

This line must parse in the old shell, and it does. A syntax the old shell cannot read later in the same file is only reached after the check, unless it is inside a function that is read first.

## Tools that differ

| Task | macOS (BSD) | Linux (GNU) | Works on both |
|---|---|---|---|
| Edit in place | `sed -i '' ...`; `sed -i 's/a/b/' f` fails with `invalid command code` | `sed -i ...`, [suffix optional](https://man7.org/linux/man-pages/man1/sed.1.html) | write to a temporary file, then `mv`. POSIX `sed` has no `-i` |
| Octal mode | `stat -f %Lp f` | [`stat -c %a f`](https://man7.org/linux/man-pages/man1/stat.1.html) (`-f` means file system) | first column of `ls -ld` |
| Date from seconds | `date -r 0` | [`date -d @0`](https://man7.org/linux/man-pages/man1/date.1.html) (`-r` takes a file) | keep seconds, or use another language |
| Yesterday | `date -v-1d` | `date -d yesterday` | none in POSIX |
| Resolve a path | `readlink -f` works on current macOS | `readlink -f` | `cd -- "$dir" && pwd -P` for directories |
| Temporary name | `x.XXXXXX.txt` is used literally | [accepts a suffix](https://man7.org/linux/man-pages/man1/mktemp.1.html) | put the X's last |
| `mktemp -t x` | `x` is a prefix | `x` is a template, deprecated | give a full path template |
| Empty input to `xargs` | command not run | [run once unless `-r`](https://man7.org/linux/man-pages/man1/xargs.1.html) | `xargs -r`, or `find -exec ... {} +` |
| Perl patterns | `grep -P` is an error | [only if built in](https://man7.org/linux/man-pages/man1/grep.1.html) | `grep -E` |
| All but the last line | `head -n -1` is an error | [works](https://man7.org/linux/man-pages/man1/head.1.html) | `sed '$d'` |
| `find -printf` | error | [works](https://man7.org/linux/man-pages/man1/find.1.html) | `find -exec` |
| `cp -R src/ dst` | the slash means "the contents of `src`" | do not count on that | `cp -R src/. dst` for contents, `cp -R src dst` for the directory |
| `timeout`, `flock` | not installed | usually present, check first | for a lock, `mkdir lockdir` |

`find -print0` and `xargs -0` and `-r` are now in POSIX ([find](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/find.html), [xargs](https://pubs.opengroup.org/onlinepubs/9799919799/utilities/xargs.html)). `-maxdepth` and `-delete` are not, though both systems have `-maxdepth`. Put it straight after the starting directory.

Detect a feature, not an operating system. `if date -d @0 >/dev/null 2>&1` still gives the right answer on a Mac with GNU tools installed. `uname` does not.

## Text and locale

`sed` on macOS stops with `illegal byte sequence` when a UTF-8 locale meets a byte that is not valid UTF-8. Use `LC_ALL=C` for byte-for-byte work and for a sort order that is the same everywhere. Do not use it when changing case or counting characters.

## A lock without flock

~~~bash
lock="${TMPDIR:-/tmp}/nightly-export.lock"
if ! mkdir "$lock" 2>/dev/null; then
  echo "already running, or left behind: $lock" >&2
  exit 1
fi
trap 'rmdir "$lock"' EXIT   # only after the lock is ours
~~~

`mkdir` checks and creates in one step. `mkdir -p` does not work here because it succeeds when the directory exists. A process stopped by SIGKILL leaves the lock behind, so name the path in the message ([BashFAQ 045](https://mywiki.wooledge.org/BashFAQ/045)).
