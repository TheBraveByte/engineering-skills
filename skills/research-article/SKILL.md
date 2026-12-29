---
name: research-article
description: "Turn research into an article that lets a reader understand a topic and check the reasoning: a summary that stands alone, headings that make claims, evidence before interpretation, a running example, limits and sources. Includes a template for a reusable pattern. Use when findings are worth explaining to others, when a topic needs a lasting reference, or when a long analysis must be made readable."
---

# Research article

A research article explains. It helps a reader understand a subject well enough to form their own view.

| You need | Write |
|---|---|
| A reader to understand a topic or a set of findings | A research article: [assets/research-article.md](assets/research-article.md) |
| A technique described so that it can be reused | A pattern: [assets/pattern.md](assets/pattern.md) |
| Approval for a specific plan | A design document, which ends in a request |
| A lasting note of what was chosen | A decision record |
| A quick answer | A paragraph. Do not write an article |

## Before you write

You need checked evidence. If you have not opened the sources, do that first. `evidence-research` describes one
way.

Write three sentences for yourself:

1. **Reader:** who they are, and what they already know.
2. **Question:** the one question the article answers.
3. **Answer:** your current answer in one sentence.

If you cannot write the third, you are still researching. Drafting can help you think, but do not publish it as
an article.

## Steps

### 1. Build the argument before the prose

List the claims the reader must accept to reach your answer. Then fill in a table:

| Claim | Evidence | Kind | Strongest objection |
|---|---|---|---|
| | | Observed, sourced or inferred | |

- A claim with no evidence is removed, marked as an assumption, or sent back for research.
- Evidence that supports no claim is left out, even if it took a day to find.
- If you cannot name an objection, you have not looked for one.

This table is the part to have reviewed early. Changing an argument is cheap now and expensive after drafting.

### 2. Put the claims in order

Order them by what the reader needs next, which is rarely the order in which you discovered them. A usual
sequence is the problem in a concrete case, how things work, the evidence, where it stops working, and what
follows.

Choose one running example and keep it throughout. Then change it once, to show where the idea fails.

### 3. Draft

- **Headings state the claim.** Read in sequence, they should give the argument. S. Keshav notes in
  [How to read a paper](https://web.stanford.edu/class/cs114/reading-keshav.pdf) that most readers make only one
  pass, using the title, abstract, headings and conclusions. Write those parts for that reader.
- **Evidence comes before interpretation.** Say what was observed, then what you think it means.
- **Mark inference** with plain words: "this suggests", "we have not tested this".
- **Give numbers their conditions.** "40 ms" means little without the load, data size and percentile.
- **State the strongest objection** and answer it, or concede the point.
- **Say what each table or figure shows** in its caption.
- **Move side topics** to a clearly marked aside, or remove them.

### 4. Write the summary last

Two to four sentences: the question, the answer, how sure you are, and the main limit. It should be useful to
someone who reads nothing else. It is not an introduction.

### 5. Close with limits

Say where the conclusion applies, where it does not, what would change it, and what is still open. Name who
could answer each open question.

## Worked example

Subject: why browsing far into a library catalogue is slow. The measurements are invented.

| Part | Poor | Good |
|---|---|---|
| Heading | "Pagination overview" | "Page 5,000 is slow because the database still produces the skipped rows" |
| Summary | "This article explores pagination techniques and their trade-offs." | "Deep pages of the catalogue are slow because rows skipped by an offset are still computed. Continuing from the last item seen avoids that work, but gives up jumping to an arbitrary page. We measured this on our own catalogue only." |
| Limit | "Results may vary." | "We tested one sort order on 2 million records. We have not tested sorting by relevance." |

**Poor paragraph**

> Offset pagination is a well-known anti-pattern and does not scale. Modern systems use cursors.

No source, no mechanism, no conditions. "Modern" does the work of an argument.

**Good paragraph**

> The PostgreSQL manual says that rows skipped by `OFFSET` still have to be computed by the server, so a large offset
> might be inefficient ([LIMIT and OFFSET](https://www.postgresql.org/docs/current/queries-limit.html)). That
> matches what we saw: response time grew with page number. We infer that the first few pages, which most readers
> never leave, gain little from a change.

The source's own caution ("might") survives, the observation is separate, and the inference is labelled.

## Check the result

1. Read only the title, summary and headings. Is the argument there?
2. For each claim, ask how the reader would check it.
3. Open every link again and confirm that it supports the sentence beside it.
4. Look for statements that are more certain than their source.
5. Ask someone from the intended audience to tell you the answer after one reading.
6. Compare with existing documents on the subject. If they conflict, say so and say which is current.

## Common failures

- **The research diary.** It follows your path instead of the reader's need.
- **The balanced list.** Every option gets equal space and the reader is left without an answer.
- **The hidden recommendation.** The article argues for a decision without saying so. Ask for the decision
  openly in a design document.
- **Borrowed certainty.** "Studies show" with one study behind it.
- **Going stale without notice.** Date the article, name the versions, and log significant revisions.

## What is preference here

The italic summary, asides, captions and revision log are house style. So are numbered file names and choosing
one diagram format, such as Mermaid, that can be stored as text. Follow the project's conventions where they
differ. The parts to keep are the standalone summary, claims tied to evidence, labelled inference and stated
limits.
