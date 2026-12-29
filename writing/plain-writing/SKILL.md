---
name: plain-writing
description: "Write or edit prose so a specific reader can understand it, trust it and act on it: purpose, structure, tone, evidence, concision, accuracy and correct technical terms. Use when drafting or revising a document, report, guide, README, proposal, announcement or long message, when a text is described as unclear, wordy, vague or too technical, or when a draft needs a careful edit without changing its meaning."
---

# Plain writing

Plain writing means the intended reader finds what they need, understands it on the first reading, and can act on it. It does not mean short words at any cost. A text for database engineers can be plain and still say "isolation level".

Do not use this procedure to rewrite text whose exact wording carries legal, contractual or safety force. Suggest changes and leave the decision to the owner. Leave quotations, error messages and command output exactly as they are.

## Before you write

Answer these four questions in one line each. If you cannot, find out before drafting, because no amount of sentence editing repairs a text aimed at the wrong reader.

1. **Who reads it?** Name a role and what that person already knows, for example "branch librarians who use the catalogue daily and have never seen its database".
2. **What will they do after reading?** Decide, follow steps, look something up, or understand a cause.
3. **What is the one thing they must take away?** Write it as a full sentence. "Search changes" is a topic. "Search will ignore accents from 3 March" is a message.
4. **What evidence do you have?** List the claims you intend to make and where each comes from.

With mixed readers, write the opening for the person who decides and put specialist detail in later, labelled sections. Do not average the two into a text that suits neither.

## Structure

- **Put the conclusion, request or answer first**, then the support, then background. Busy readers often stop early. Two exceptions: instructions follow the order of the work, and bad news to a person may need one sentence of context first.
- **Give each section one job** and a heading that says what it contains. "Bookings made before 3 March are unaffected" helps a scanning reader more than "Notes".
- **Open each paragraph with its point.** Read only the first sentences in sequence. If they do not form a usable summary, reorder.
- **Match the form to the content.** Use prose for reasoning, numbered lists for ordered steps, bullets for parallel items, and a table for the same attributes across several things. Reasoning split into bullets loses the "because" and "unless" that connect it.

## Sentences

Readers expect certain things in certain places. [Gopen and Swan](https://wstomv.win.tue.nl/quotes/science-of-scientific-writing.html) describe these as expectations, not rules, so break one when you have a reason.

- **Start with what the reader already has, end with what is new.** The end of a sentence gets the most emphasis, so put the important part there.
- **Keep the verb close to its subject.** A long insertion between them makes the reader hold the subject in memory while waiting.
- **Put the action in the verb.** "The team reviewed the schedule", not "a review of the schedule was carried out by the team".
- **Name who acts** when it matters who does it. Use the passive when the actor is unknown, irrelevant or obvious: "The backup is encrypted."
- **Give "this", "it" and "they" one clear referent.** Write "this delay", not a bare "this", when two things could be meant.
- **Split a sentence that carries two ideas.** [GOV.UK](https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/writing-guidelines/clear-language/) suggests splitting those over 25 words. Treat the number as a reason to look, not a limit. A clear sentence of 30 words is better than three fragments that lose the logic.

## Technical terms

| Situation | Do this |
| --- | --- |
| Every reader knows the term | Use it. A paraphrase is longer and less exact. |
| Some readers do not, and it recurs | Define it briefly at first use, then use only that term. |
| Some readers do not, and it appears once | Say what it means and drop the term. |
| An everyday word is equally exact | Use the everyday word. |
| The term has a precise meaning you do not intend | Replace it. Do not write "deadlock" for "slow" or "significant" for "large". |

Use one name for one thing throughout. If "patron" becomes "member" halfway down, readers may look for a difference. Repetition is a smaller cost than that doubt.

## Claims and evidence

- Match the strength of the wording to the evidence: "we measured", "the logs suggest", "we assume".
- Hedge once, on the uncertain part, and say what makes it uncertain. "This may possibly suggest" says nothing. "Based on two days of traffic, so weekends are not covered" is useful.
- Give a number its unit, period and comparison: "from 4.1 to 2.3 seconds, median, over the week of 6 May".
- Link the source beside the claim it supports. Open it and check that it says what you wrote.
- If a fact is missing, leave a visible gap such as "[confirm date with the events team]". Do not fill it with something plausible.

## Tone

Write as you would speak to that reader across a table: direct, calm and specific. State problems without blame or alarm. Avoid "simply", "just" and "obviously", which tell a stuck reader that the fault is theirs. Leave out claims about how valuable or exciting the subject is and give the fact that would make a reader think so.

## Editing procedure

Work from large to small. Polishing a paragraph you later delete is wasted effort, and polished text is harder to delete.

1. **List what must survive.** Note every fact, number, condition, exception, name and obligation ("must", "may", "should").
2. **Purpose.** Compare the draft with the four answers above. Cut or move whatever serves no reader need.
3. **Accuracy.** Check each claim against its source. Recalculate totals and percentages. Run the commands you quote.
4. **Order.** Put the main message first. Check headings and first sentences in sequence.
5. **Paragraphs.** One point each, with the connection to the previous one clear.
6. **Sentences and words.** Apply the sections above and the replacements in [references/wording.md](references/wording.md).
7. **Compare with the list from step 1.** Restore anything lost. Shortening often drops "only", "unless" or "up to", and each of those changes the meaning.
8. **Read it aloud**, then proofread names, dates, links and spelling.

If the text is not yours, keep the author's position and voice. Report factual doubts separately and do not quietly correct them.

## Worked example

**Before**

> In order to facilitate an improved experience for all users, it should be noted that a number of changes are going to be implemented with regard to the reservation functionality. Following the completion of an evaluation of usage, a reduction in the hold period will be effected, with the exception of interlibrary loans. Users are advised to take appropriate action.

**After**

> From 3 March, we will keep a reserved book for 5 days instead of 10. Interlibrary loans stay at 10 days.
>
> In January, 7 in 10 collected reservations were picked up within 3 days, while other readers waited for the rest. If you cannot come within 5 days, extend the hold once from your account page.

What changed: the change and date now come first, the exception survived, "appropriate action" became an action, and "evaluation of usage" became the finding. The date, periods and figures were not in the original. The editor had to get them from the author, and should have left marked gaps if no one could supply them.

## Checking the result

The strongest check is a person like the intended reader. Ask them to read a section and say in their own words what it means and what they would do next. Do not correct them. Treat a misunderstanding as a fault in the text. [Digital.gov](https://digital.gov/guides/plain-language/test/paraphrase-testing) recommends 6 to 9 people for a public document. For an internal note, one is far better than none.

Do not treat a readability score as proof. Most formulas count word and sentence length, so they cannot tell whether a text is true, ordered well or useful. [Jarrett and Redish](https://www.uxmatters.com/mt/archives/2019/07/readability-formulas-7-reasons-to-avoid-them-and-what-to-do-instead.php) describe different formulas and programs disagreeing about the same text, and edits that improved a score without improving comprehension. A poor score can point you to a passage worth rereading. Do not write to reach a target grade unless a policy requires one.

Before you finish, confirm:

- The first two sentences tell the reader what this is and what is wanted from them.
- Every claim has a source, a measurement or an honest qualifier.
- Every condition and exception from the original is present.
- Each term has one meaning and one name.
- Nothing remains that you could delete without a reader missing it.

## Common failures

- **Shorter but wrong.** A condition was cut as clutter. Step 7 catches this.
- **Simplified for a specialist.** Exact terms were replaced with loose ones, so the expert must guess. Experts still want concise, well-organised text, as [Nielsen Norman Group](https://www.nngroup.com/articles/plain-language-experts/) found, but in their own vocabulary.
- **Everything is a bullet.** The argument disappeared and the reader has to rebuild it.
- **The background comes first** because that is the order in which the writer learned it.
