---
name: explaining-technical-work
description: "Explain code, a system, an incident or a technical concept to a named reader: find out what they already know, choose prose, a diagram or a worked trace, separate what was verified from what was inferred, and check that the explanation worked. Use when asked how something works, why something happened, what a piece of code does, or to brief a new colleague, manager, support team or customer on a technical subject."
---

# Explaining technical work

An explanation succeeds when a particular person can do something they could not do before: predict what the code returns, choose between two designs, or tell a customer what happened. "Explain it clearly" has no test. "The support lead can say which bookings were affected" does.

Use this for understanding. If the reader needs to carry out a task, write steps. If they need to look up exact values, write reference material. [Diataxis](https://diataxis.fr/start-here/) separates these because each interrupts the others: a reader following steps does not want design history. Link to the other kinds and do not mix them in.

## 1. Name the reader and the outcome

Write one sentence: "After this, [person or role] can [observable thing]." If several readers need different outcomes, write separate explanations or clearly separate sections.

## 2. Find out what they know

People who know a subject well tend to skip steps and leave terms undefined, so your own sense of what is obvious is weak evidence. Use the best source available:

1. **Ask.** "How would you describe what happens when someone books a slot?" tells you more than "Do you know how booking works?", which invites a yes.
2. **Look at what they have written or done.** The words in their question show their current picture, including any mistake in it.
3. **If you cannot reach them,** write down your assumptions and put the main one in the text: "This assumes you have used the booking screen but not its code."

Then list the ideas your explanation depends on. For each, decide: known, needs one sentence, or needs its own explanation first. If more than two or three need their own explanation, narrow the outcome.

If their question rests on a wrong assumption, say so early and kindly. Otherwise they will fit everything you say into the wrong picture.

## 3. Establish the facts

Read the code, run it, check the logs or reproduce the behaviour before explaining it. Names and comments describe intentions and may be out of date. Keep three kinds of statement apart in your notes and in the text:

- **Verified**: you ran it, read it or measured it, and can say where.
- **Inferred**: it follows from what you saw, but you did not observe it.
- **Unknown**: say so, and say what would settle it.

## 4. Choose the form

| The difficulty is | Use | Because |
| --- | --- | --- |
| Why, trade-offs, cause | Prose | It can carry "because", "unless" and "even though" |
| What happens to a value, step by step | A worked trace with real values | The reader checks each step against the last |
| How parts connect, or who calls whom | A structure diagram | Related parts sit together, so less searching is needed |
| Order across several actors | A sequence diagram or a timeline | Overlap and order are visible |
| The same questions about several options | A table | Rows and columns line up the comparison |
| An unfamiliar idea | One concrete case, then the general rule | The rule has something to attach to |

A diagram is not better by default. [Larkin and Simon](https://mechanism.ucsd.edu/bill/teaching/F12/cs200/Readings/larkin.whyadiagramissometimesworth.1987.pdf) argue that diagrams help when they place together what is used together, and only for people who know how to read them. If a sentence says the same thing ("the site calls the payment service, which calls the bank"), write the sentence. When you do draw, show one idea, label the arrows, and state the conclusion in the text, which also serves readers who cannot see the image.

**Adjust for experience.** Worked examples help people who are new to a kind of problem. A [2023 meta-analysis](https://doi.org/10.1007/s10648-023-09745-1) of 55 mathematics studies found a medium average benefit, larger with correct examples than incorrect ones. That is mathematics teaching, so apply it to software with some caution. As people gain skill the same support can [get in their way](https://education.nsw.gov.au/about-us/education-data-and-research/cese/publications/literature-reviews/cognitive-load-theory). Give an experienced reader the answer and the surprising part, and put the full trace after it.

## 5. Write it

1. Answer the question in one or two sentences.
2. Give the smallest picture that makes the answer make sense.
3. Walk through one concrete case with real values.
4. State the general rule, then its limits and exceptions.
5. Say where to look next: file, dashboard or person.

Introduce a term only when it is needed, and keep each label beside the thing it describes. If you use an analogy, say where it stops being true. "A cache is like a notepad beside the phone" is fine until someone asks why the notepad is wrong, so add "and nobody updates it when the number changes".

### By subject

- **Code.** Start with its purpose and who calls it, then the normal path, then the edge cases. Explain intent and consequence. Do not narrate syntax line by line.
- **A system.** Start with what it does for its users, then follow one request from end to end. Name the boundaries where things fail or ownership changes. Leave out parts that play no role in the question.
- **An incident.** Impact, then cause, then what ended it, then what will change. Give times with a time zone. Separate the trigger (what set it off that day) from the underlying cause (what made it possible). Describe decisions by what people could see at the time, and [do not assign blame](https://sre.google/sre-book/postmortem-culture/), because blame hides the conditions that need fixing.
- **A concept.** Start with the problem it solves, show one example and one near miss that does not qualify, then define it.

Worked explanations of a system problem, an incident and a concept are in [references/examples.md](references/examples.md).

## 6. Check that it worked

- Ask the reader to use it: "What would this return for 12 days late?" or "What would you tell the customer?" A nod, or "yes, that makes sense", tells you little.
- If they get it wrong, find the first step where your pictures differ and change that step. Repeating the same words more slowly rarely helps.
- If nobody is available, ask someone outside the work to read it and say it back. Failing that, leave it for a day and answer the outcome from step 1 using only the text.
- Check every value, name and link against the source again. An explanation with one wrong number loses the reader's trust in the rest.

## Worked example: code

A finance colleague asks why a customer who returned a book 5 days late was charged 75 cents, not 1.25.

```python
def late_fee_cents(days_late, cap=500):
    chargeable = max(0, days_late - 2)
    return min(chargeable * 25, cap)
```

**Poor**

> The function takes days_late and a default cap parameter. It uses max to clamp the subtraction to zero, assigns it to chargeable, then returns the min of the product and the cap.

Every statement is true, and the colleague still cannot answer the customer. It describes syntax and never mentions the grace period.

**Good**

> The first 2 days are free, so a book returned 5 days late is charged for 3 days: 3 x 25 cents = 75 cents. No single book is charged more than 5.00.
>
> | Days late | Days charged | Before the limit | Fee |
> | --- | --- | --- | --- |
> | 1 | 0 | 0.00 | 0.00 |
> | 5 | 3 | 0.75 | 0.75 |
> | 30 | 28 | 7.00 | 5.00 |
>
> I ran the function for these three cases. I have not checked whether the published fee policy mentions the 2 free days.

The answer comes first, the rows cover the free period, the ordinary case and the limit, and the last line separates what was run from what is unknown. To check it, ask what a 4 day delay costs. The answer should be 50 cents.

## Common failures

- **A tour of everything.** The writer explains all they learned. Cut whatever does not serve the outcome.
- **The same explanation for everyone.** A manager gets function names and an engineer gets an analogy.
- **A diagram with no conclusion.** Fifteen boxes and no statement of what to notice.
- **Confident guessing.** An inference is written as fact, and the reader acts on it.
- **History in place of reasons.** What happened in each meeting is not why the design is the way it is.
