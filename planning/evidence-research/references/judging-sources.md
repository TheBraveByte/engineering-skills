# Judging sources

Use this when a source will carry weight in your answer. It is not a form to complete for every page you open.

## Read around the source first

Three questions, answered from outside the page itself:

1. **Who is behind it?** Look up the organisation or author elsewhere. Who funds them, and what do they gain if
   you believe this?
2. **What do others say about it?** Search the name together with words such as "criticism" or "funding".
3. **Where did the claim start?** Search for the claim itself, not only the page.

Before clicking a search result, scan the whole results page. Wineburg and McGrew call this click restraint. The
order of results is not an order of reliability.

Signals that mislead: a professional design, a .org domain, a long reference list, an author with a title, a
formal abstract. All of them are easy to produce.

## Read an important paper in passes

S. Keshav's [How to read a paper](https://web.stanford.edu/class/cs114/reading-keshav.pdf) describes three
passes. Adapted here:

| Pass | Read | Decide |
|---|---|---|
| 1 | Title, abstract, introduction, headings, conclusions | Is it relevant, and what kind of paper is it? |
| 2 | Figures, tables, method; skip the proofs | What is the main claim, and what evidence supports it? |
| 3 | Everything, rebuilding the argument yourself | Which assumptions are hidden, and would you have reached the same result? |

Most papers need only the first pass. A paper that your decision rests on needs the third for the relevant
section.

## Questions by type of source

**Study or experiment**
- What was compared with what? Without a comparison there is no effect, only a description.
- Who took part, how many, and how do they differ from your case?
- What was measured? Is it the thing you care about or a stand-in for it?
- How large is the effect, and how uncertain? Statistical significance does not say that an effect is large
  enough to matter.
- Did the authors choose the analysis before seeing the data?
- Has anyone repeated it?

**Benchmark**
- Who ran it, and do they sell one of the products?
- Do data size, hardware, configuration and concurrency resemble yours?
- Were all the products tuned with equal care?
- Are high percentiles shown, or only averages?
- Can you run it?

**Official documentation**
- Is it for your version?
- Is this a guarantee, a default or an example?
- What does it leave out? Limits are often on a separate page.

**Engineering account or case study**
- What were their scale, team and constraints?
- How long had the system been running when they wrote it?
- What would they have written if it had failed? Failures are published less often.

**Standard or law**
- Is this the current edition? Is the passage a requirement or informative text?
- Is it the text itself, or somebody's summary?

**Expert opinion**
- Is the subject within their field?
- Do they state how sure they are? Martin Fowler's
  [Monolith first](https://martinfowler.com/bliki/MonolithFirst.html) is a good example: it gives clear advice
  and says that the evidence is sparse. People who quote only the advice make it sound more certain than its
  author did.

## When sources conflict

| What you see | Likely reason | What to do |
|---|---|---|
| Opposite results | Different version, scale, population or definition | Put the conditions side by side in a table |
| Same number everywhere | One origin | Find it, and count it once |
| Vendor and critic disagree | Each has an interest | Look for a third party, or test it |
| Older and newer disagree | The thing changed, or a better method was used | Find out which. They lead to different conclusions |
| One guide contradicts itself or its companion | Different purposes | Read both passages in full |

An example of the last row: Google's
[Site Reliability Engineering](https://sre.google/sre-book/service-level-objectives/) book warns against
choosing a service target from current performance. The
[companion workbook](https://sre.google/workbook/implementing-slos/) uses current performance as a starting
point. Read in full, they fit together. Measured performance is an acceptable first draft, and a poor final
target if nobody asks what users need.

"Three studies found an effect and five did not" does not mean there is no effect. A small study can miss a real
one. The [Cochrane Handbook](https://www.cochrane.org/authors/handbooks-and-manuals/handbook/current/chapter-12)
rejects counting statistically significant results for this reason. Compare effect sizes and uncertainty.

## Signs that you should stop trusting a source

- The cited reference does not say what it is cited for.
- Strong conclusions, no method.
- Every result favours the publisher.
- Contrary evidence is not mentioned, although you found it easily.
- The claim fits any outcome, so nothing could show it to be wrong.
