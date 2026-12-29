---
name: evidence-research
description: "Answer a question from evidence you have checked: frame what the answer will decide, judge sources, trace claims to their original, separate findings from interpretation, handle conflicting evidence and record confidence. Use before choosing a technology, approach or standard, when a statistic or best practice needs checking, when sources disagree, or when someone asks what the evidence says."
---

# Evidence research

The aim is an answer that someone else could check. It includes what you found, how sure you are, and what you
could not establish.

## When to use it

Use it when being wrong would be costly or when the claim is one you have only heard repeated. Do not use it for
facts you can observe directly: running the command, reading the code or measuring the system beats reading
about it.

Match the effort to the stakes. A reversible library choice may need one page of official documentation. A
multi-year commitment needs several independent sources and probably your own test.

## Steps

### 1. Frame the question

Write down:

- **The decision** this research serves. If no answer could change what you do, stop here.
- **Three to six specific questions.** "Is X good?" cannot be answered. "Does X keep acknowledged writes when
  one node fails?" can.
- **What you expect to find**, and what evidence would change your mind. Writing it first makes it harder to
  collect only agreeable sources.
- **When you will stop**, by time or by the point at which the decision is clear.

Keep search queries generic. Do not put private names, code or customer data into a public search.

### 2. Look at what you already have

Check existing notes, decisions and measurements. Note the date and version of each, since an answer that was
right for an old version may be wrong now.

### 3. Search for the best kind of source for each question

No single ranking of sources works for every question. Official documentation is the authority on what a product
promises, and a weak source on whether it beats a competitor.

| Question | Strongest source | Weak for this |
|---|---|---|
| What does it promise or support? | Official documentation or specification for your version | Tutorials, old answers |
| What does it really do? | Source code, or a test you run | Documentation alone |
| Which version is current? | The package registry or release page | Memory, articles |
| Does this practice improve outcomes? | Studies with a comparison, then reviews of such studies | Success stories |
| How does it fail in use? | Incident reports, issue trackers, people who stopped using it | Vendor case studies |
| How do others solve it? | Their own engineering accounts and code | Summaries by third parties |

Widespread adoption shows that something can work in somebody's conditions. Record those conditions (scale,
team, budget) before you treat it as a reason.

Search for the opposite view on purpose: "problems with", "migrated away from", "criticism of", "failed to
replicate".

### 4. Check the source before reading it closely

Leave the page and see what others say about who is behind it. Then decide whether it deserves careful reading.
Fact checkers work this way. In a
[study of 45 people](https://stacks.stanford.edu/file/druid:yk133ht8603/Wineburg%20McGrew_Lateral%20Reading%20and%20the%20Nature%20of%20Expertise.pdf),
Wineburg and McGrew found that historians and students tended to stay on a site and trust its logo, domain and
references. Fact checkers left quickly to check it from outside, and reached better-supported conclusions in
less time. The authors call the study exploratory, and its tasks concerned social and political websites.

Details, including what to look for in each kind of source, are in
[references/judging-sources.md](references/judging-sources.md).

### 5. Trace important claims to the original

Follow the links until you reach whoever did the measuring or made the rule. Read the part that supports the
claim, not only the abstract. Record that you opened it.

This step catches real errors. A
[review of 46 studies](https://peerreviewcongress.org/abstract/quotation-inaccuracy-in-medicine-a-systematic-review-and-meta-analysis)
covering 32,074 quotations in medical papers found that about 17% did not match the source they cited, and about
8% were seriously wrong. That was peer-reviewed literature.

If the trail ends at an article with no source, or in a loop of articles citing each other, treat the claim as
unsupported however often it appears.

### 6. Separate the finding from its interpretation

For each source that matters, write three lines:

- **Finding:** what was observed, in whom or what, under which conditions.
- **Authors' interpretation:** what they think it means.
- **Your inference:** what you think it means for your case, and the gap you are jumping.

### 7. Deal with disagreement

Do not count sources and side with the majority. Ten articles repeating one blog post are one source. Work
through these in order:

1. Are they answering the same question, for the same version, scale and definition?
2. Do they share an origin, so that they are not independent?
3. Is one closer to the original, or stronger in method?
4. Can you run a small test that separates them?
5. If it is still unresolved, report both positions and choose the option that costs least if you are wrong.

### 8. Record confidence

| Level | Use when | It would take this to change it |
|---|---|---|
| High | Original evidence opened, fits your conditions, and independent sources or your own test agree | A surprising new result |
| Medium | Original opened, but it is a single source or your conditions differ | One good contrary source |
| Low | Indirect, dated, contested, or inferred | Any direct evidence |
| Unknown | Looked and did not find | Say where you looked |

Lower the level for bias, inconsistency, indirectness, imprecision or results likely to have gone unpublished.
Those are the five reasons in the
[GRADE approach](https://www.cochrane.org/authors/handbooks-and-manuals/handbook/current/chapter-14) used for
health evidence. The four levels above are a simplification for everyday work, not GRADE ratings.

### 9. Report

Use [assets/research-note.md](assets/research-note.md). Put the answer first, then the evidence, then what you
could not verify. A reader should be able to tell which statements are findings and which are yours.

## Worked example

**Claim met in an article:** "Every interruption costs 23 minutes, as shown by Mark, Gudith and Klocke (2008)."

**Trace.** Open [the paper](https://ics.uci.edu/~gmark/chi08-mark.pdf). The figure of 23 minutes does not appear
in it.

**Finding.** In a laboratory email task with 48 participants, interrupted people completed the main task in less
time than uninterrupted people, with no significant difference in errors. They reported more stress,
frustration, time pressure and effort.

**Authors' interpretation.** People compensate by working faster, and pay for it in strain.

**Your inference.** Fewer interruptions would probably reduce strain on your team. The paper does not support a
claim about minutes saved, and a short email task may not resemble a day of design work.

**Poor report:** "Research proves interruptions waste 23 minutes each."

**Good report:** "The cited paper does not contain the 23-minute figure. It found faster work and higher stress
in a short laboratory task. Confidence that interruptions raise strain: medium. Confidence in any minutes-lost
figure: unknown, because we did not find an original source for it."

## Common failures

- **Reading only the summary.** Abstracts and search results drop conditions and limits.
- **Evidence for a neighbouring claim.** The study is sound but measured something else.
- **Recency as quality.** New is better for versions and prices. It is not automatically better for principles.
- **Expertise carried across fields.** Authority in one subject says little about another.
- **Precise numbers with no method.** Ask who measured, how, and on how many.
- **Never stopping.** When two further sources would not change the decision, write it up.

## Check the result

- You opened every source you cite, and can point to the passage.
- Each important claim is marked as finding, interpretation or inference.
- You looked for contrary evidence and say what you found.
- Gaps are listed.
- The recommendation follows from the evidence, and states what would change it.

If the decision needs recording, `decision-records` is a natural next step. If the material deserves a full
explanation for other readers, see `research-article`.
