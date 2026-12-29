# <System> design

*<Three to five sentences: the problem, the recommendation, the main cost of it, and the decision you need.>*

Date: YYYY-MM-DD. Author: <name>. Reviewers: <names>. Status: draft | in review | approved | superseded

## 1. Problem and scope

<What happens today, who is affected, why now, and where this document stops. Facts only.>

**Goals**

- <Observable result with a number>

**Non-goals**

- <Something reasonable that is left out, and why>

## 2. Requirements

| Quality | Target | How measured | Measured, given or assumed |
|---|---|---|---|
| Peak load | | | |
| Latency at percentile | | | |
| Availability | | | |
| Tolerable data loss | | | |
| Recovery time | | | |
| Consistency | | | |
| Retention and privacy | | | |
| Budget | | | |

**Hard requirements** (missing one rules an option out): <list>

## 3. Estimates

<Arithmetic, line by line. End with the assumption that matters most, and how it was checked.>

## 4. Options

### 4.1 Do nothing

<What continues, and its cost. Right if: ...>

### 4.2 <Simplest viable option>

<Shape, cost, risk. Right if: ...>

### 4.3 <Option with a different shape>

<Shape, cost, risk. Right if: ...>

### 4.4 Comparison

| | Do nothing | <Simplest> | <Other> |
|---|---|---|---|
| Meets hard requirements | | | |
| <Quality that differs> | | | |
| <Quality that differs> | | | |

**Recommendation:** <option>, because <the differences that decided it>.

## 5. Design

### 5.1 Overview

<A diagram only if it is clearer than a paragraph. Add a caption that says what to notice.>

### 5.2 Components and data ownership

| Component | Responsible for | Owns this data | Requirement that justifies it |
|---|---|---|---|
| | | | |

### 5.3 Interfaces

<The operations that matter, their errors, and what happens when they are repeated.>

### 5.4 Data and constraints

<Main entities, the rules that must always hold, and where each is enforced.>

### 5.5 Now and later

<What happens in one transaction, what follows, and the longest acceptable delay.>

## 6. Failure

| Part | Failure | Effect on the user | How we notice | What the system does | Recovery |
|---|---|---|---|---|---|
| | | | | | |

**Risks accepted:** <risk, owner>

## 7. Security, privacy and operation

<Valuable data and entry points, access rules, objectives and alerts, who runs it.>

## 8. Rollout

| Step | Done when | How to undo it |
|---|---|---|
| | | |

## 9. Cost

| Stage | Monthly cost | Largest part |
|---|---|---|
| | | |

## 10. What would change this decision

| Trigger | Measured by | Action |
|---|---|---|
| | | |

## 11. Open questions

| Question | Blocks | Owner | Current assumption |
|---|---|---|---|
| | | | |

## References

- <Title, link, date opened>

## Significant revisions

- YYYY-MM-DD: first draft
