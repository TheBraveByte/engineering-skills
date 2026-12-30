# skills

[![check](https://github.com/TheBraveByte/skills/actions/workflows/check.yml/badge.svg?branch=main)](https://github.com/TheBraveByte/skills/actions/workflows/check.yml)

A collection of 42 written methods, called skills, for software engineering, design and writing, sorted by domain. Each one explains when to use it, the steps and the reasons behind them. Most include a worked example, common failures and a way to check the result.

I use them with coding agents. The agents plan, draft and check each other's work. I approve the plan, read the diff and decide what ships. The skills are plain Markdown, so people can follow them too.

Claims are linked to their sources, and the skills say where the evidence is weak.

## Domains

| Folder | What it covers | Skills |
|---|---|---|
| [planning](planning) | Decide what to build and how | 7 |
| [engineering](engineering) | Write, simplify and repair code | 5 |
| [quality](quality) | Test and review | 7 |
| [platform](platform) | Data, interfaces and operations | 5 |
| [design](design) | Interfaces, identity and the web | 8 |
| [writing](writing) | Explain things to people | 6 |
| [delivery](delivery) | Commit, combine and release | 4 |

## Find a skill

The [skill index](docs/skill-index.md) lists all of them. Good places to start:

| You want to | Read |
|---|---|
| Agree on an approach before writing code | [plan-first](planning/plan-first/SKILL.md) |
| Find out why something is broken | [debugging](engineering/debugging/SKILL.md) |
| Review a change | [code-review](quality/code-review/SKILL.md) |
| Write a script that fails safely | [shell-scripting](engineering/shell-scripting/SKILL.md) |
| Run a design project | [creative-studio](design/creative-studio/SKILL.md) |
| Write a resume | [resume-writing](writing/resume-writing/SKILL.md) |

[How the skills fit together](docs/workflow.md) follows one change from request to release.

## Use them

You can simply read them. Every skill is a folder with a `SKILL.md` file, and some add references, templates or scripts.

If you use a tool that loads skills from a folder, link them into it:

```bash
./install.sh --dry-run --into <skills folder>     # show what would happen
./install.sh --into <skills folder>               # link every skill
./install.sh --domain design --into <skills folder>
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
