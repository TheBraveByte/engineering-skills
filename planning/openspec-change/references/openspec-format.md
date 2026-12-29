# OpenSpec format and commands

Checked against OpenSpec 2.5.0 on 29 December 2026, using the documentation, the built-in
`spec-driven` schema and, where the documentation is silent, the validator and archive source at that tag.
Points taken only from source are marked "(source)" because they can change without notice.

## Layout

```text
openspec/
  config.yaml                       project settings
  specs/<capability>/spec.md        how the system behaves now
  changes/<name>/
    .openspec.yaml                  metadata: schema, created, optional markers
    proposal.md                     why, what, capabilities, impact
    specs/<capability>/spec.md      delta against the current spec
    design.md                       how, when it is needed
    tasks.md                        checklist
  changes/archive/YYYY-MM-DD-<name>/
```

A capability names lasting behaviour (`holds`), not the work (`add-hold-expiry`). It may be nested, such as
`circulation/holds`; follow the organisation already in the repository. A delta must be a `spec.md` inside a
capability folder whose path matches the main spec exactly. Change names use lowercase letters, digits and
single hyphens.

## Proposal, design and tasks

The built-in templates use these headings:

| File | Headings |
| --- | --- |
| `proposal.md` | `## Why`, `## What Changes`, `## Capabilities` (`### New Capabilities`, `### Modified Capabilities`), `## Impact` |
| `design.md` | `## Context`, `## Goals / Non-Goals`, `## Decisions`, `## Risks / Trade-offs`; optionally `## Migration Plan`, `## Open Questions` |
| `tasks.md` | `## 1. Group name`, then `- [ ] 1.1 Task and how it is verified` |

The concepts page shows an older proposal shape (Intent, Scope, Approach). Follow the template that
`openspec instructions proposal --change <name>` prints for your project, since a project can use its own
schema. Mark breaking changes with **BREAKING** in the proposal.

Only `- [ ]` and `- [x]` are progress. `- [~]` and `- [-]` count as unfinished, and a plain bullet is not tracked.
Archiving, and work that can only happen after it, goes in a final `## Workflow follow-up` section as plain bullets.

## Main spec

```markdown
# Holds Specification

## Purpose
Lets members reserve titles that are on loan and collect them from a branch.

## Requirements

### Requirement: Hold cancellation
The system SHALL let a member cancel a waiting hold.

#### Scenario: Member cancels a waiting hold
- **GIVEN** a member with a waiting hold
- **WHEN** the member cancels it
- **THEN** the hold no longer appears in the queue
```

- Requirement headings use exactly three hashes and scenario headings exactly four. A scenario at the wrong
  level or written as a bullet is not read as a scenario.
- Every requirement needs SHALL or MUST in its text and at least one scenario.
- Every scenario needs a trigger (GIVEN or WHEN) and an outcome (THEN). AND continues the step above it.
  Bold keywords follow the template; the documentation also shows them plain.
- Keep the requirement text to 500 characters or fewer. Longer text is a warning.

## Delta sections

| Section | Use it for | Effect on archive |
| --- | --- | --- |
| `## Purpose` | A capability that does not exist yet | Becomes the new spec's Purpose. Ignored for an existing spec |
| `## ADDED Requirements` | Behaviour that is new | Appended |
| `## MODIFIED Requirements` | Behaviour that exists and changes | Replaces the whole requirement block |
| `## REMOVED Requirements` | Behaviour that goes away | Deleted |
| `## RENAMED Requirements` | A new name, same behaviour | Heading replaced |

**Purpose.** For a new capability, put it first and write 50 characters or more. Without it the new spec gets
a "TBD" placeholder. To change an existing Purpose, edit the main spec directly.

**MODIFIED.** Copy the entire current requirement, including every scenario, then edit the copy. The heading
must match the current one. Validation and archive both refuse a block that omits a scenario the current spec
has, and a renamed scenario counts as omitted. If a scenario must disappear, remove the requirement and add a
replacement under a different name; the same name may not appear under both sections (source). A note such as
"previously 30 days" inside the block is copied into the main spec, so put history in the proposal.

**REMOVED.** Give the reason and what people should do instead:

```markdown
## REMOVED Requirements

### Requirement: Telephone renewal
**Reason**: Online and desk renewal cover every case.
**Migration**: Renew online or at any branch desk.
```

**RENAMED.** Each FROM line is followed by its TO line. If the behaviour changes as well, add a MODIFIED block
under the new name.

```markdown
## RENAMED Requirements

- FROM: `### Requirement: Hold cancellation`
- TO: `### Requirement: Hold withdrawal`
```

## Markers in .openspec.yaml

```yaml
schema: spec-driven
skip_specs: true
```

- `skip_specs: true`: the change alters no specified behaviour. Without it, a change with no deltas fails
  validation. With it, any file under the change's `specs/` is a conflict. If behaviour turns out to change,
  remove the marker and write the delta.
- `retire_capabilities: true`: allows archive to delete a capability's `spec.md` when the change removes its last
  requirement. Without it archive stops before changing anything. It also refuses while the spec contains
  anything outside its title, Purpose and requirement blocks.
- Your own keys must be top level and start with `x-`.

## Commands

| Need | Command |
| --- | --- |
| Set up a repository without editor integrations | `openspec init --tools none` |
| List active changes, or current specs | `openspec list`, `openspec list --specs` |
| Read a change or spec | `openspec show <name>`, adding `--type change` or `--type spec` if the name is ambiguous |
| Create a change | `openspec new change <name>` |
| See which files exist and what is next | `openspec status --change <name>` |
| Print the template and rules for one file | `openspec instructions <artifact> --change <name>` with `proposal`, `specs`, `design`, `tasks` or `apply` |
| Check a change, treating warnings as failures | `openspec validate <name> --strict` |
| Check everything, for continuous integration | `openspec validate --all --strict --json` |
| Find archived changes with unticked tasks | `openspec validate --archived` |
| Merge deltas and archive | `openspec archive <name>` |

`status` takes the name through `--change`, while `show`, `validate` and `archive` take it as an argument.
`status` reports whether planning files exist, not whether the work is done. If you decide that a change needs no
`design.md`, `status` goes on listing it as not yet written.

### What validate does not tell you

It checks headings, scenario structure, SHALL or MUST, metadata, task numbering and conflicts with the main
specs. It does not judge the proposal or design, or compare the code with the specs. Those are yours to review.

### Archive details

- It validates, asks for confirmation, merges the deltas, then moves the folder. If a merge or move fails it
  restores the specs.
- Unfinished tasks produce a warning and a question. `--yes` continues past the warning (source).
- With no terminal attached it stops and changes nothing unless `--yes` is given.
- `--skip-specs` leaves the main specs untouched for one run. For a change that never had deltas, prefer the
  `skip_specs` marker. For one that has them, the flag leaves the main specs wrong.
- `--no-validate` removes the protection. Fix the reported error instead.

### Two changes to one requirement

Both can be open at once, but the second to archive was written against a requirement that has since moved.
Copy the current block into its delta again, reapply the edit and validate. Check MODIFIED blocks by eye even
when validation passes: a block based on old wording that still has every scenario name will overwrite newer
wording without complaint.

## Sources

- [OpenSpec website](https://openspec.dev/)
- The guides in the `docs` folder of the project's source repository, version 2.5.0: `cli.md`, `commands.md`,
  `concepts.md`, `writing-specs.md`, `reviewing-changes.md`, `workflows.md` and `team-workflow.md`
- In the same version: the built-in schema (`schemas/spec-driven/schema.yaml`), the validator
  (`src/core/validation/validator.ts`) and the archive command (`src/core/archive.ts`)
