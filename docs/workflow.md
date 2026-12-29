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
| Understand | What is needed, and how will we know it is done? | [issue-to-change](../skills/issue-to-change/SKILL.md), [evidence-research](../skills/evidence-research/SKILL.md) |
| Plan and agree | Which approach, at what cost, and who approves it? | [plan-first](../skills/plan-first/SKILL.md), [system-design](../skills/system-design/SKILL.md), [openspec-change](../skills/openspec-change/SKILL.md), [decision-records](../skills/decision-records/SKILL.md) |
| Build | What is the smallest clear change? | [focused-work](../skills/focused-work/SKILL.md), [debugging](../skills/debugging/SKILL.md), [code-simplifier](../skills/code-simplifier/SKILL.md) |
| Prove | What shows that it works, and what was not checked? | [test-quality](../skills/test-quality/SKILL.md), [prove](../skills/prove/SKILL.md), [e2e-test](../skills/e2e-test/SKILL.md) |
| Review | What could hurt users or the system? | [code-review](../skills/code-review/SKILL.md), [security-review](../skills/security-review/SKILL.md), [review-feedback](../skills/review-feedback/SKILL.md) |
| Commit and release | Can someone else understand it and undo it? | [commits-and-pull-requests](../skills/commits-and-pull-requests/SKILL.md), [release](../skills/release/SKILL.md) |

Committing, pushing, merging and changing production are separate permissions. Agreement to one is not agreement to the next.
