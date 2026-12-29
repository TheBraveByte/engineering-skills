# engineering-skills

A collection of 39 written methods, called skills, for software engineering, design and technical writing. Each one explains when to use it, the steps, the reasons behind them, a worked example, common failures and how to check the result.

Claims are linked to their sources, and the skills say where the evidence is weak.

## Find a skill

The [skill index](docs/skill-index.md) lists all of them by task. Good places to start:

| You want to | Read |
|---|---|
| Agree on an approach before writing code | [plan-first](skills/plan-first/SKILL.md) |
| Find out why something is broken | [debugging](skills/debugging/SKILL.md) |
| Review a change | [code-review](skills/code-review/SKILL.md) |
| Write a script that fails safely | [shell-scripting](skills/shell-scripting/SKILL.md) |
| Write a resume | [resume-writing](skills/resume-writing/SKILL.md) |

[How the skills fit together](docs/workflow.md) follows one change from request to release.

## Use them

You can simply read them. Every skill is a folder with a `SKILL.md` file, and some add references, templates or scripts.

If you use a tool that loads skills from a folder, link them into it:

```bash
./install.sh --dry-run --into <skills folder>     # show what would happen
./install.sh --into <skills folder>               # link every skill
./install.sh --only debugging --into <skills folder>
./install.sh --uninstall --into <skills folder>   # remove only those links
```

The installer never replaces something that is already there. Add `--copy` for copies instead of links. Copies are yours to edit, and `--uninstall` leaves them alone. Links stop working when the repository moves, so uninstall before you move it and install again afterwards.

## What has been checked

The scripts are tested with bash 3.2 on macOS and current bash on Linux. Some examples have not been run, such as commands that need a live cluster. Where that matters, the skill says so. The organisations, people and figures in worked examples are invented. Product versions change, so compare commands with the version you have.

## Contribute

Corrections with a source or a failing case are especially welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE). Linked sources keep their own terms.
