# Review list

Read in this order. The first group can lose data. ShellCheck codes link to its [wiki](https://www.shellcheck.net/wiki/), where each page explains the problem and the exceptions. Use the page to decide, not only the code.

## Can it destroy something

| Look for | Why | Code |
|---|---|---|
| `rm -rf "$dir/"*` with no guard | an empty variable makes it `/*`; write `"${dir:?}"` | [SC2115](https://www.shellcheck.net/wiki/SC2115) |
| `cd "$dir"` with no check | the next commands run where you already were | [SC2164](https://www.shellcheck.net/wiki/SC2164) |
| `grep x f \| sed ... >f` | the file is emptied while it is being read | [SC2094](https://www.shellcheck.net/wiki/SC2094) |
| `$dry_run && echo ... \|\| rm` | if `echo` fails, `rm` runs | [SC2015](https://www.shellcheck.net/wiki/SC2015) |
| `rm *` | a file called `-f` becomes an option; write `./*` | [SC2035](https://www.shellcheck.net/wiki/SC2035) |
| `eval`, or a command kept in a string | data becomes code; use an array or a function | [SC2294](https://www.shellcheck.net/wiki/SC2294), [SC2089](https://www.shellcheck.net/wiki/SC2089), [SC2090](https://www.shellcheck.net/wiki/SC2090) |

## Will it break on real input

| Look for | Code |
|---|---|
| Unquoted `$var` or `$(cmd)` | [SC2086](https://www.shellcheck.net/wiki/SC2086), [SC2046](https://www.shellcheck.net/wiki/SC2046) |
| A loop over `ls` or `$(find)` | [SC2045](https://www.shellcheck.net/wiki/SC2045), [SC2044](https://www.shellcheck.net/wiki/SC2044) |
| `find \| xargs` without `-print0` and `-0` | [SC2038](https://www.shellcheck.net/wiki/SC2038) |
| `read` without `-r` | [SC2162](https://www.shellcheck.net/wiki/SC2162) |
| `a=( $(cmd) )` | [SC2207](https://www.shellcheck.net/wiki/SC2207) |
| `printf "$text"` | [SC2059](https://www.shellcheck.net/wiki/SC2059) |

## Will it hide a failure

| Look for | Code |
|---|---|
| `local x=$(cmd)`, `export x=$(cmd)`, `readonly x=$(cmd)` | [SC2155](https://www.shellcheck.net/wiki/SC2155) |
| A function called in a condition that relies on `set -e` | [SC2310](https://www.shellcheck.net/wiki/SC2310), off by default |
| `cmd1 "$(cmd2)"` where `cmd2` can fail | [SC2312](https://www.shellcheck.net/wiki/SC2312), off by default |
| `! cmd` on its own line as a check | [SC2251](https://www.shellcheck.net/wiki/SC2251) |
| `$?` tested after another command has run | [SC2319](https://www.shellcheck.net/wiki/SC2319), [SC2320](https://www.shellcheck.net/wiki/SC2320) |
| `trap "... $var"` in double quotes | [SC2064](https://www.shellcheck.net/wiki/SC2064) |

## Will it run elsewhere

| Look for | Code |
|---|---|
| `[[ ]]`, arrays, `set -o pipefail` under `#!/bin/sh` | [SC3010](https://www.shellcheck.net/wiki/SC3010), [SC3054](https://www.shellcheck.net/wiki/SC3054), [SC3040](https://www.shellcheck.net/wiki/SC3040) |
| `sudo cmd >file` | [SC2024](https://www.shellcheck.net/wiki/SC2024) |
| `mkdir -p -m` | [SC2174](https://www.shellcheck.net/wiki/SC2174) |
| Tools and options that differ between systems | not covered by a code; see [portability.md](portability.md) |

## What no tool finds

- Is there a dry run, and does it take the same path as the real run?
- What is left behind if it stops at each step? Does running it again repair that?
- Can two copies run at once?
- Do messages name the file and go to standard error?
- Does any secret reach arguments, logs or a file others can read?

## Silencing a warning

Put the directive on the line before the command and give the reason, so the next reader can tell whether it still holds:

~~~bash
# The list is built from fixed words above, splitting is intended.
# shellcheck disable=SC2086
run_checks $check_names
~~~
