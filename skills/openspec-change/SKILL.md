---
name: openspec-change
description: "Take a request from unclear to verified and archived using OpenSpec change folders: find the real problem, set scope, write testable requirements and scenarios, design, split into tasks, implement in small units, check the result against the specification and archive it. Use when proposing, specifying, designing, implementing, reviewing or archiving a tracked change, when a repository has an openspec/ directory, or when work is large or risky enough that people should agree on behaviour before code is written."
---

# OpenSpec change

A change moves a system from one agreed behaviour to another. The expensive mistakes are made early:
solving the wrong problem, building on an unchecked assumption, or leaving "done" undefined. This
skill puts the thinking in the order that finds those mistakes while they are still a line of text.

Conventions and commands were checked against OpenSpec 2.5.0. Run `openspec --version` first; if yours
differs, confirm commands with `openspec <command> --help`. Exact file formats, delta rules and commands
are in [references/openspec-format.md](references/openspec-format.md).

## Decide whether to use it

Use a change folder when at least one of these is true:

- Behaviour that users or other systems rely on will change.
- People could reasonably disagree about what "done" means.
- A mistake would be hard to undo: data migration, public interface, security, money, privacy.
- The work spans several sessions, people or components.

Do not use it when the overhead buys nothing:

- Typos, formatting, routine dependency patches, a one-line fix with an obvious cause. A clear commit
  message and a regression test are enough.
- A throwaway experiment. Run it, then open a change for what you decide to keep.
- An emergency. Restore service first, then record the lasting behaviour change if there is one.
- A repository that does not use OpenSpec. Do not introduce it as a side effect of another task. The
  steps below still work with a single design document.

A refactor, tooling or documentation change with no behaviour change can still use a folder for its
design and tasks. Declare `skip_specs: true` in `.openspec.yaml` instead of inventing a requirement.

## How the parts relate

| Part | Question it answers | It is wrong when |
| --- | --- | --- |
| `proposal.md` | Why change, what changes, what stays out? | It solves a different problem from the one people have |
| `specs/<capability>/spec.md` | What will be observably true afterwards? | A tester could not tell pass from fail |
| `design.md` | How, and why this way over the alternatives? | It ignores a constraint, or only restates the proposal |
| `tasks.md` | In what order, and how is each step proved? | A task has no check, or traces to nothing |
| Implementation | Does the system now behave that way? | It differs from the specs |
| Validation | Is the evidence real? | Boxes are ticked without a result |
| Archive | What is true now? | `openspec/specs/` describes something that did not ship |

```mermaid
flowchart LR
    proposal[Proposal: why and scope] --> specs[Specs: observable behaviour]
    proposal --> design[Design: approach and decisions]
    specs --> tasks[Tasks: ordered, checkable steps]
    design --> tasks
    tasks --> code[Implementation]
    code --> check{Matches the specs?}
    check -->|yes| archive[Archive: specs become current truth]
    check -.->|code is wrong| code
    check -.->|requirement is wrong| specs
    check -.->|approach is wrong| design
    check -.->|problem is wrong| proposal
```

Specs and design both follow from the proposal and may be drafted in either order. Tasks need both.
The dotted arrows are normal work, not failure: these files are a live plan until archive.

## Steps

### 1. Understand the request and the existing system

1. Restate the request in one sentence. List the words that could mean two things.
2. Run `openspec list` for changes in flight and `openspec list --specs` for capabilities. Read every related
   spec in full, including scenarios, with `openspec show <capability> --type spec`.
3. Read the code, tests, data and recent history on the affected path. Observe the current behaviour
   yourself: run it, query it, or read a test that proves it. A spec can be out of date.
4. Write down what you saw and where. If spec and code disagree, find out which one is intended before
   changing either.

### 2. Find the actual problem

Requests usually arrive as solutions ("add a reminder email"). Ask what goes wrong today, for whom, how
often, and what they do instead. Then test the link: if the requested thing existed, would the problem
stop? If not, say so and show the evidence.

Write the problem without naming a solution. If you cannot, you do not understand it yet.

### 3. Set scope, constraints and assumptions

- **Scope**: one intent, sayable in a sentence. If the sentence needs "and also", split the change.
- **Out of scope**: name the neighbouring work a reader would expect to find, so that its absence is a
  decision and not an oversight.
- **Constraints**: facts you may not change, such as a deadline, a law, an interface others call.
- **Assumptions**: things you believe but have not checked. Give each one a way to check it and what
  breaks if it is false. Check the ones that would change the design now. Carry the rest openly.

Ask the requester a question only when the answer changes the outcome and you cannot find it yourself.
Offer your best answer with it, so they can confirm rather than compose.

### 4. Write the proposal

Create the folder with `openspec new change <name>`. Use a lowercase, hyphenated name that starts with a
verb, such as `expire-uncollected-holds`. Write Why, What Changes, Capabilities and Impact, with scope
limits and assumptions under What Changes or Impact. The capability list is a contract: each entry
needs a matching delta spec. If the change goes against a recorded decision, say so there and explain what
new evidence justifies it.

**Stop here if the problem or scope is still disputed.** Everything after this multiplies the error.

### 5. Write requirements and acceptance criteria

Each requirement states one observable behaviour with SHALL or MUST. Each scenario is an acceptance
criterion: a starting state, a trigger and an outcome someone can check.

- Poor: "The system SHALL handle old holds properly."
- Good: "If a ready hold is not collected by its pickup deadline, the system SHALL expire the hold within
  one hour of the deadline."

Cover the boundary, the failure, the repeat and the simultaneous case as well as the normal one. Then ask
which single case you would be most upset to see broken, and check that a scenario names it. Keep
libraries, tables and class names out: if the implementation could change without anyone outside
noticing, it belongs in the design.

Sentence patterns, keyword strength and more good and poor pairs are in
[references/requirements-and-design.md](references/requirements-and-design.md).

### 6. Identify risks and failure modes

For each step in the new behaviour, ask what happens if it fails, runs twice, runs late, runs at the same
time as another, or half completes. Ask also what happens to data that exists before the change.

For each credible answer decide: prevent it, detect it, or accept it. A failure that users can see
becomes a scenario. A failure of the mechanism goes in the design with how it is noticed.

### 7. Design, and record decisions

Skip `design.md` when the approach is obvious and contained. Write it for changes that cross components,
alter data, add a dependency, or carry security, performance or migration risk. State in the proposal
that you skipped it, or reviewers will wonder.

- Sketch at least two approaches that really differ, including the smallest one that meets the
  requirements. Your first idea is rarely compared with anything otherwise.
- Take the simplest approach that satisfies every scenario. Extra flexibility must point to a requirement
  that exists today.
- For each decision record: the choice, the reason tied to a constraint or requirement, the strongest
  alternative and why it lost, and what would make you reopen it.
- Where several records change together, say which must succeed or fail as one and which may catch up later,
  and what a reader sees in between.
- Resolve any question that would change the specs, approach or tasks before moving on. Only deferrable
  questions may stay open.

Draw a diagram only where it answers a question that prose answers badly. Choosing one, and valid
examples of each kind, are in [references/mermaid-diagrams.md](references/mermaid-diagrams.md).

### 8. Split and sequence the tasks

- A task is a checkbox, small enough for one session, and says how it is verified.
- Order by dependency, then put the riskiest assumption as early as you can. Discovering that the approach
  fails is cheap in the first task and expensive in the last.
- Keep the system working after every group. Add new structure, move to it, then remove the old.
- Tests and documentation belong in the group whose work needs them, not in a final group.
- Every requirement traces to a task, and every task to a requirement, a decision or a risk. Delete tasks
  that trace to nothing. They are scope growth.

### 9. Review the plan before writing code

Run `openspec validate <name> --strict`. It checks structure, not sense, so then read the files in order
(proposal, specs, design, tasks) and ask:

1. Would I be content if the system did exactly this and nothing more?
2. What did nobody write down?
3. What is the simplest part we could remove?

Get agreement from whoever owns the behaviour. A second reviewer is worth most here, because changing a
paragraph costs less than changing code.

### 10. Implement in small units

1. Take the first unchecked task. Read the scenarios it serves.
2. Write or identify the check, and see it fail for the expected reason where that is practical.
3. Make the smallest change that passes. Run the wider checks the project requires.
4. Tick the box only after seeing the result. Add a short note when the evidence is not obvious.
5. If you notice unrelated work, record it elsewhere and leave it alone.
6. If the project wants commits as you go, a finished task group is a natural unit. Commit the updated
   change files with the code they describe.

Stop when reality contradicts the plan. Do not improvise past it; use the next table.

### 11. When a part turns out wrong

| What you learned | Fix first | Then |
| --- | --- | --- |
| The code does not meet a scenario | Code | Rerun the check |
| The scenario describes something nobody wants, or cannot be met | Spec, agreed with its owner | Design, tasks, code |
| The approach will not work, but the behaviour is right | Design: record what was learned | Tasks, code. Specs stay unchanged |
| A task is unnecessary or missing | `tasks.md`, with the reason | Carry on |
| The scope is too large | Narrow the proposal, specs and tasks together | Open a second change for the rest |
| The problem or intent is different | Stop | Start a new change; keep or delete the old one deliberately |
| Another change altered the same requirement | Re-copy the current requirement into your delta | Validate again |

Fix the earliest wrong part, then work forward. Patching only the code leaves the documents lying, and
archive copies the specs into the permanent record. Never weaken a requirement just because the code
fails it. That is a decision for whoever owns the behaviour.

### 12. Validate and review against the specification

Go through the change scenario by scenario, not file by file:

- **Complete**: every scenario has evidence, such as a test name, command output or recorded observation.
- **Correct**: the evidence would fail if the behaviour were wrong. Break it once if in doubt.
- **Coherent**: the code follows the recorded decisions, or the design was updated to match.
- **Contained**: nothing in the diff lacks a requirement, decision or risk behind it.

Report gaps plainly. "Not tested: the clock-change case" is useful. "All done" is not.

### 13. Archive

Archive when the behaviour is live, or at the point your team has agreed (usually after merge), because
`openspec/specs/` must describe the system as it is.

1. Check that every task is ticked with evidence. Remove dropped tasks from the checklist and record the
   reason in plain text. Do not tick work that was not done.
2. Run `openspec validate <name> --strict`.
3. Run `openspec archive <name>` and read what it says. It validates, merges the deltas into
   `openspec/specs/` and moves the folder to `openspec/changes/archive/YYYY-MM-DD-<name>/`. Do not move
   the folder by hand: the specs would silently stay out of date.
4. `--yes` answers every confirmation, including the warning about unfinished tasks. Check them yourself
   before using it.
5. Read the resulting spec as a newcomer would, run `openspec validate --specs`, and review the diff.
6. Close any open question or decision record that this change settled.

Leave archived folders alone. A correction is a new change.

## Common failures

| Symptom | Cause | Response |
| --- | --- | --- |
| Code exists before the problem is agreed | Writing code felt like progress | Treat it as an experiment. Return to step 2 |
| "It should already..." in a document | Assumption stated as fact | Check it, or list it as an assumption |
| Requirements name tables or libraries | Design leaked into the spec | Move the detail, keep the observable effect |
| One task called "implement feature" | Decisions are being postponed | Split until each part has its own check |
| Options for needs nobody has | Designing for imagined futures | Remove them; note what would bring them back |
| Three documents repeat each other | Filling in templates | Keep each fact in one place and point to it |

## Output

A folder with a proposal, delta specs, a design where it earns its place, and tasks with evidence; an
implementation that matches; and, after archive, updated main specs. When reporting, give the change name,
its state, which scenarios have evidence, what was dropped, and what remains uncertain.

## References

- [Worked example](references/worked-example.md): one change from vague request to archive, with good and
  poor requirements, criteria, decisions and tasks.
- [OpenSpec format and commands](references/openspec-format.md)
- [Requirements and design](references/requirements-and-design.md)
- [Mermaid diagrams](references/mermaid-diagrams.md)
