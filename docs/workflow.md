# How the skills fit together

You do not need all of these for every change. A small, reversible fix needs a look at the code, a test and a clear commit. Add steps when a mistake would be costly or hard to undo.

```mermaid
flowchart LR
  A[Understand] --> B{Small and reversible?}
  B -- yes --> D[Build]
  B -- no --> C[Plan and agree]
  C --> D
  D --> E[Prove]
  E --> F[Review]
  F -- changes needed --> D
  F -- ready --> G[Commit and release]
```

| Step | Question to answer | Skills |
|---|---|---|
| Understand | What is needed, and how will we know it is done? | [issue-to-change](../planning/issue-to-change/SKILL.md), [evidence-research](../planning/evidence-research/SKILL.md) |
| Plan and agree | Which approach, at what cost, and who approves it? | [plan-first](../planning/plan-first/SKILL.md), [system-design](../planning/system-design/SKILL.md), [openspec-change](../planning/openspec-change/SKILL.md), [decision-records](../planning/decision-records/SKILL.md) |
| Build | What is the smallest clear change? | [focused-work](../engineering/focused-work/SKILL.md), [debugging](../engineering/debugging/SKILL.md), [code-simplifier](../engineering/code-simplifier/SKILL.md) |
| Prove | What shows that it works, and what was not checked? | [test-quality](../quality/test-quality/SKILL.md), [prove](../quality/prove/SKILL.md), [e2e-test](../quality/e2e-test/SKILL.md) |
| Review | What could hurt users or the system? | [code-review](../quality/code-review/SKILL.md), [security-review](../quality/security-review/SKILL.md), [review-feedback](../quality/review-feedback/SKILL.md) |
| Commit and release | Can someone else understand it and undo it? | [commits-and-pull-requests](../delivery/commits-and-pull-requests/SKILL.md), [release](../delivery/release/SKILL.md) |

Committing, pushing, merging and changing production are separate permissions. Agreement to one is not agreement to the next.
