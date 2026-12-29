# Contributing

By taking part you agree to the [code of conduct](CODE_OF_CONDUCT.md). Report security problems as described in [SECURITY.md](SECURITY.md).

## Before you start

- **A correction:** open a pull request. Include the source, or the case that fails.
- **A new skill:** open an issue first. Say which task it helps with, and why an existing skill does not cover it. Extending a skill is usually better than adding a similar one.

## What a skill looks like

```text
<domain>/<name>/
  SKILL.md       required, at most 300 lines
  references/    detail that only some readers need
  assets/        templates to copy
  scripts/       tested scripts
```

`SKILL.md` begins with two fields and nothing else:

```yaml
---
name: folder-name
description: "What it does and when to use it, in at most 1024 characters."
---
```

Put the skill in the domain where a reader would look first. If none fits, suggest one in the issue. The name is unique across all domains, matches the folder and uses lowercase letters, digits and single hyphens.

## How to write one

- Say when to use it, and when not to.
- Give the reason with each instruction, so that readers can judge the exceptions.
- Include a worked example, and show a poor version beside a good one where that helps.
- End with checks the reader can carry out.
- Use plain words and short sentences. Do not use em or en dashes.
- Make it work alone. Naming another skill is fine, but depending on it is not.
- Do not tie it to a company, product or tool unless the skill is about that tool.

## Sources

Open every source you cite, and link to the original. Separate what a study found from what you conclude. If you could not check something, write that down. Do not copy text from other works: explain the idea in your own words and link to it.

## Keep private information out

No names, email addresses, employers, clients, internal project names, credentials or paths from your own machine, including in examples, screenshots and commit messages. Use invented examples, such as a library or an appointment service. Your commit's author name and email become public, so set them to values you are happy to share.

## Scripts

Scripts inside a skill must support bash 3.2, explain themselves with `--help`, and offer a dry run or ask before they change or delete anything. Test normal use, unusual file names, a failure and a second run.

## Check your change

```bash
scripts/check.sh
```

Add the skill to [docs/skill-index.md](docs/skill-index.md), and say in the pull request what you tested and what you did not. By contributing, you agree that your work is published under the [MIT licence](LICENSE).
