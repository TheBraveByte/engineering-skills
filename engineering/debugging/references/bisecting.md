# Bisecting

Bisecting finds a boundary by halving the range each time. It needs an ordered range, one end known to be good,
one end known to be bad, and a test that gives a clear answer. A thousand commits take about ten tests.

It tells you **where** behaviour changed. You still need to explain why. The commit may only have exposed an
older defect.

## Commits

    git bisect start
    git bisect bad                 # the current commit fails
    git bisect good v2.3.0         # this one is known to work
    # test the commit that git checks out, then say one of:
    git bisect good
    git bisect bad
    git bisect skip                # this commit cannot be tested
    # when finished:
    git bisect reset

Test both ends yourself before you start. A wrong end sends the search to a wrong answer without any warning.

Bisecting checks out other commits, so save or commit your own work first, or use a separate clone.

### Automatically

    git bisect start HEAD v2.3.0
    git bisect run /path/outside/the/repository/check.sh

The exit code of the script decides:

| Exit code | Meaning |
|---|---|
| 0 | Good |
| 1 to 127, except 125 | Bad |
| 125 | Cannot be tested, skip |
| Anything else | Stop the bisect |

Example of `check.sh`:

    #!/bin/sh
    make build || exit 125        # broken build: skip, do not blame it
    ./run-one-test daily_total    # its exit code is the verdict

Points to watch:

- Keep the script outside the repository, since checking out old commits would change or remove it.
- A missing command returns 127, which counts as bad. Make sure the test exists at the old commits, or bring it
  with you.
- Test for the exact failure. Another failure at an old commit should be skipped, not called bad.
- An intermittent failure makes "good" unreliable. Repeat the test at each commit enough times to trust it.

### Useful options

- `git bisect start -- path/to/part` considers only commits that touched that path.
- `git bisect start --first-parent` stays on the main line, and names the merge that brought the change in.
- `git bisect old` and `git bisect new` replace good and bad when the change is not a defect, for example when
  something became faster.

Reference: [git bisect](https://git-scm.com/docs/git-bisect).

## Other things you can halve

| Range | Good end | Bad end | Half step |
|---|---|---|---|
| Input file | Empty or minimal file | The file that fails | Keep one half, test it |
| Configuration | Default | Yours | Apply half of the differences |
| Pipeline | First stage | Last stage | Inspect the data in the middle |
| Dependencies | Old lock file | New lock file | Update half of them |
| Time | Last correct record | First wrong record | Look at the middle |

For a pipeline, start in the middle. If the data is right there, the defect is later.

Simple halving fails when the cause is a combination, because neither half fails alone. Then remove smaller
pieces one at a time and keep each removal that still fails. This is the idea of
[delta debugging](https://www.debuggingbook.org/html/DeltaDebugger.html). It needs a repeatable test, and three
possible answers: passes, fails in the same way, and cannot tell.
