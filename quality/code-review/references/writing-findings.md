# Writing findings

A finding is finished when the author can agree or disagree without asking you a question.

## What every defect states

| Part | Question it answers |
|---|---|
| What | What is wrong? One sentence, as a fact about the code |
| Where | Which file and line, at the pinned commit? |
| Conditions | Which input, state or ordering triggers it? |
| Effect | What happens to the system or to a person? |
| Why it matters | How bad is it, how many are affected, can it be undone? |
| Correction | What is the smallest change that fixes it, and what does that change cost? |

Add the evidence: the path you followed through the code, or the command you ran and its output. If a missing test let the defect through, name the case the test should cover.

A short defect can carry all of this in three sentences. Use headings only when there is a lot to say.

## Style

- Write about the code. "This query omits the member" is easier to act on than "you forgot the member".
- Put the consequence in the first line. Authors read the first line of every comment and the rest of some.
- State certainty once. Either it fails, or it fails if a named condition holds.
- Give one finding per root cause. List the other places it appears inside that finding.
- Label optional points so they are not read as demands. [Google's guide](https://google.github.io/eng-practices/review/reviewer/comments.html) suggests prefixes such as "Nit" and "Optional" for this reason.
- Mention something done well when it is specific and true. Skip general praise.

## Useful findings

### A confirmed defect

> **Blocking: any member can renew another member's loan**
> `src/routes/loans.py:48`
>
> `renew_loan` loads the loan by the id in the URL and never compares its member with the signed-in member. The authentication middleware only checks that someone is signed in.
>
> A member who sends `POST /loans/7311/renew` with somebody else's loan id extends that loan, and the response shows the title and the borrower's name. Loan ids are sequential, so they are easy to guess. This exposes borrowing history for every member.
>
> Correction: filter by member in the query, as `GET /loans/{id}` does at line 22, and return 404 when nothing matches. Staff renew loans through a separate route, so this does not affect them. A test with two members would cover it.

This works because the reader can repeat it, the comparison shows the expected pattern, and the correction was checked against staff use.

### A race, with its timing

> **Blocking: the last appointment slot can be booked twice**
> `booking/service.ts:91`
>
> The code counts existing bookings, then inserts a new one. Two requests that both count before either inserts will both see the slot as free. No unique constraint exists on `(clinic_id, starts_at)`, and the database runs at its default isolation level, so both inserts succeed. Two patients arrive for the same time.
>
> Correction: add a unique constraint on those columns and turn the violation into the existing "slot taken" response. Existing duplicates will make the constraint fail to build, so check for them first.

### An assumption, asked as a question

> **Question: can the courier send the same event twice?**
> `shipping/webhook.go:33`
>
> Each "delivered" event sends the customer an email, and nothing records which events were handled. If the courier repeats events after a timeout, customers get duplicate emails. I could not find its delivery guarantee in the repository. If repeats are possible, storing the event id under a unique constraint would prevent this.

The reviewer names the unknown fact and what follows from it. The author can close it with one link.

### A limited defect, ranked honestly

> **Should fix: the export fails for an empty catalogue**
> `export/csv.py:17`
>
> `rows[0].keys()` raises `IndexError` when the filter matches no books, so the user sees a server error in place of an empty file. No data is affected. Taking the header from the column list avoids the lookup.

### A suggestion

> **Optional:** `parse_isbn` in `catalogue/isbn.py` already strips hyphens, so lines 12 to 19 could call it. The current code is correct.

### No findings

> No defects found at `4be91c7...`. I traced the new discount rule for a normal basket, an empty basket and an expired code, and confirmed that the rounding matches the invoice module. The three new tests fail when the rule is removed. I did not check the page layout.

## Unhelpful findings

| As written | Problem | What to do |
|---|---|---|
| "This could cause a race condition." | No ordering, no result | Name the two operations and what the data looks like afterwards, or drop it |
| "Consider adding error handling here." | Does not say which error or what goes wrong | "When the tax service times out, line 40 returns 0 and the order is placed without tax" |
| "Blocking: `getData` is a bad name." | Preference ranked as a defect | Drop it, or mark it optional with a better name |
| "SQL injection risk in this query." | The value comes from a constant list ten lines above | Read where the value comes from before writing |
| "Why didn't you use a queue?" | Reads as criticism and hides the concern | State the failure the queue would prevent, if there is one |
| "Needs more tests." | The author cannot tell when it is done | Name the behaviour that can break unnoticed |
| "Critical!!! This will take down production." | Alarm in place of evidence | State the conditions and let the rank carry the weight |
| "Same issue as above in other files." | Leaves the search to the author | List the locations |

## The same finding, before and after

Before:

> The retry logic looks dangerous, please rethink this.

After:

> **Blocking: a slow payment can charge the customer twice**
> `checkout/pay.rb:62`
>
> When the provider takes longer than 5 seconds, the client gives up and sends the charge again. The first request may still succeed, and the second carries no idempotency key, so the provider treats it as new. Customers on slow connections would see two charges and need a refund.
>
> Correction: create one key per order before the first attempt and send it with every attempt. The key must be stored with the order, because one generated inside the retry loop would differ each time.

The second version took longer to write and saves a round of questions. It also prevented a plausible wrong fix.

## Before you send

1. Open every cited line at the pinned commit.
2. Remove anything you would not defend in a conversation.
3. Read the blocking findings and ask whether you would delay a release for each one. If not, lower the rank.
4. Check that the tone would be fine if you were the one receiving it.
