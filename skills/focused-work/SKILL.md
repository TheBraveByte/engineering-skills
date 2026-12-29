---
name: focused-work
description: "Carry out a task deliberately and without waste: settle the objective, read only what is relevant, reuse verified findings, set boundaries, separate independent from dependent work, keep process proportional, record decisions and open questions, and test assumptions before widening scope. Use at the start of any task longer than a few minutes, when work is sprawling or repeating itself, or when resuming after a break. Never trades correctness for speed."
---

# Focused work

Look for waste in four places: work on the wrong question, reading that changes nothing, checks repeated on
things that have not changed, and changes nobody asked for.

## The rule that comes first

Save effort by leaving out what does not affect the result. Never save it by leaving out what shows that the
result is right.

These are not optional, however small the task or close the deadline:

- Reading the code or text you are about to change, and whatever depends on it.
- Checking the result against the objective, by running or observing it.
- Repeating a check when the thing it covered has changed.
- Saying what you did not check.
- Stopping to ask when a wrong guess could destroy data, expose someone or cost money.

If time runs out, reduce the scope and say so. Do not reduce the checking.

## Steps

### 1. Understand the objective before investigating

Write four lines, using [assets/work-note.md](assets/work-note.md) for anything longer than an hour:

- **Result:** what will be true when this is finished.
- **Check:** how you will know, ideally a command or an observation.
- **Boundary:** what you will not touch.
- **Unknown:** what you would need to learn to be confident.

If two reasonable readings of the request lead to different work, ask now. If they lead to the same work, choose
one, write it down and continue.

Pólya's method for problems also begins with understanding the problem and ends with looking back at the result
([course notes, Reed College](https://people.reed.edu/~zdaugherty/teaching/m308f18/notes/Lecture04print.pdf)).

### 2. Read with a question

Before opening something, name what you expect to learn from it. Then:

1. Look at the structure first: file names, headings, a search for the term.
2. Read the parts that bear on the question in full, including their edge cases. A skimmed function is a
   frequent source of wrong changes.
3. Follow dependencies outward until they no longer affect the answer.
4. Stop when you can predict what the next file will say, or when it could not change your plan.

Reading too little is also waste. If you are guessing at behaviour that you could look up in a minute, look it
up.

### 3. Reuse what you have verified

Write a finding once, with where it came from and what version it describes: "Loans are capped at 10 in
`loan_policy`, line 42, at commit 3f2a". Then decide by this table:

| Situation | Reuse or check again |
|---|---|
| You read it, and it has not changed since | Reuse |
| It changed, or something it depends on changed | Check again |
| You inferred it, or someone told you | Check before relying on it |
| You no longer know where it came from | Check again |
| Being wrong would be serious or permanent | Check again just before acting |
| A result contradicts it | Check again, and distrust what you built on it |

A quick way to see whether something changed is to compare versions, such as `git diff --stat <commit> --
<path>`, instead of reading it again.

### 4. Set the boundary, and hold it

You will notice other problems. Sort them as they appear:

- **Blocks the result:** part of the task. Do it.
- **Makes the result wrong or unsafe:** report it now, and agree on what to do.
- **Everything else:** one line in the notes, then return.

### 5. Test the assumption that everything rests on

Before widening the work, ask which belief would waste the most effort if false, and test that one with the
smallest possible check. Change one case and see it work from start to finish before you change forty. Run one
record before the whole file.

If the test fails, you have lost minutes. This is also the point at which to change the plan without regret.

### 6. Separate independent from dependent work

For each piece, ask: does it need a result from another, and could the two change the same thing?

| Relation | Do |
|---|---|
| Neither needs the other, and they touch different things | Do them in either order, together, or give one to someone else |
| B needs a result from A | A first. Do not guess the result in order to start B |
| B needs only the shape of A's result | Agree on the shape, write it down, then work on both |
| Both change the same thing | One after the other |

Start long waits, such as a slow build, first, and do independent work meanwhile. Group small questions of the
same kind, such as several lookups, into one round.

When work is split, one person must still check the combined result. Parts that are each correct can disagree.

### 7. Limit switching

Finish a step, or bring it to a point where the next action is written down, before you turn to something else.

What the evidence supports is modest:

- [Laboratory experiments](https://www.apa.org/pubs/journals/releases/xhp274763.pdf) found that switching
  between simple tasks takes extra time, and more when the rules are complex.
- [Two experiments by Leroy](https://ideas.repec.org/a/eee/jobhdp/v109y2009i2p168-181.html) found that people
  have difficulty moving their attention away from an unfinished task, and perform worse on the next one.
- [Another laboratory study](https://ics.uci.edu/~gmark/chi08-mark.pdf) found that interrupted people finished
  an email task faster, with no more errors, but with more stress and effort.

None of these gives a number of minutes lost for each interruption in ordinary work, so do not quote one.

### 8. Keep process and documents proportional

Ask what would go wrong without it, and who would read it.

| Work | Enough process |
|---|---|
| Reversible, understood, one place | Make the change, check it, describe it in a sentence |
| Several parts, or some uncertainty | A short plan, a check for each part |
| Hard to undo, or affects other people | Written plan, agreement beforehand, a way back, a second reviewer |

Move up a row when you are surprised. Do not move down because you are in a hurry.

Write a document only if someone will need it after the task. A note that nobody would miss can be left out.

### 9. Estimate from experience

Ask how long the last similar task took, and use that before imagining how this one will go. In
[a study of 37 students](https://web.mit.edu/curhan/www/docs/Articles/biases/67_J_Personality_and_Social_Psychology_366,_1994.pdf),
those who finished their theses took 55.5 days on average after predicting 33.9. In a later experiment, linking
the prediction to past experience removed the optimism on average, although individual predictions were no more
accurate. So treat an estimate as a range, and update it when you learn something.

### 10. Close

- Run the check from step 1 and look at the output yourself.
- Reread the request and compare it, point by point, with what you did.
- Record decisions made on the way, with a reason each, and questions still open, with who can answer.
- Report what was done, what was checked, what was not, and what you noticed but left alone.

## Worked example

**Request:** "The library catalogue shows the wrong closing time on Saturdays. Please fix it."

**Poor.** Read the whole calendar module. Notice old date handling and start replacing it. Reread the module
after lunch. Change 31 files. Run no test for Saturday, because time is short. Report "refactored opening
hours".

**Good.**

1. *Result:* Saturday shows 16:00. *Check:* a test for a Saturday, and the page itself. *Boundary:* display
   only. *Unknown:* is the stored time wrong, or the display?
2. Test that unknown first. The stored value is 16:00. The page shows 17:00. The data is right, so half of the
   possible work disappears.
3. Search for where the page formats the time. Read that function in full and its two callers. It uses the
   weekday rule for every day.
4. Fix it. The Saturday test fails before and passes after. The weekday and Sunday tests still pass. Look at the
   page.
5. Noticed: public holidays have no rule at all. That is a separate problem, so report it and leave the code
   alone.
6. Report: "Saturday now shows 16:00. Checked with tests for each day of the week, and on the page. Not checked:
   the printed timetable, which uses other code. Holidays appear to have no rule. Do you want that looked at?"

It is a smaller change, checked more thoroughly.

## When the work is sprawling

Stop and answer these:

1. What is the result? Is what I am doing now needed for it?
2. What have I learned in the last half hour that changed my plan? If nothing, why am I still reading?
3. Which assumption have I not tested?
4. Am I repeating a check on something that has not changed?
5. What is the smallest thing I could finish and check now?

The half hour is only a convenient interval. Choose one that suits the task.

## Common failures

- **Speed mistaken for focus.** Skipped checks return as rework, usually for someone else.
- **Investigation as a refuge.** More reading feels safe when the next step is a decision.
- **Stale confidence.** Relying on a finding from before the last change.
- **Helpful extras.** Each must be reviewed, tested and maintained by someone who did not ask for it.
- **Silent narrowing.** Doing less than was asked is sometimes right. Not saying so never is.

## Check the result

- The check from step 1 was run after the last change.
- Every change can be traced to the request.
- Findings you relied on have a source, and were still current when you used them.
- Someone could continue from your notes without asking you.
- What you did not check is stated.
