# Reviewing money and concurrency

Question: what happens when this runs twice, runs at the same time as itself, or stops halfway?

These two topics share a page because they fail in the same way. An amount, a stock level or a seat is a limited quantity, and the damage comes from counting it wrongly or spending it twice. The concurrency section applies to any shared state.

## How to check

List every write on the changed path and the transaction each belongs to. Then replay the operation:

1. The same request arrives twice, one after the other.
2. Two requests arrive together and interleave at the worst point.
3. The process stops after each write in turn.
4. An outside call succeeds, but the answer never arrives.

After each replay, write down what the records say. If they are wrong, you have the finding, its conditions and its effect.

## Repeated work

Clients, queues and payment providers repeat requests. The HTTP standard says a client [should not automatically retry a non-idempotent request](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.2) unless it knows that is safe, and a POST is not idempotent by definition. Look for:

- A stable key that identifies the operation, created before the first attempt and reused for each one.
- A unique constraint on that key. A lookup before the insert is not enough when requests overlap.
- The key and the effect recorded in the same transaction. If the key is saved first and the process stops, the retry is skipped and the work is lost. If it is saved last, the work is repeated.
- Events that arrive twice or out of order. [Stripe](https://docs.stripe.com/webhooks), for one, documents both.
- A database write and an outside call that cannot share a transaction. Which happens first, and what repairs the gap?

## Simultaneous work

- **Check, then act** ([CWE-367](https://cwe.mitre.org/data/definitions/367.html)). Code reads a value, decides, then writes. The value can change in between. Wrapping it in a transaction does not help at PostgreSQL's default level, Read Committed, where [each statement sees what was committed when that statement began](https://www.postgresql.org/docs/current/transaction-iso.html).
- **Lost update.** Two workers read 10, each subtracts 1, both write 9.
- **What prevents it.** A conditional update whose affected row count is checked, a unique or exclusion constraint, `SELECT ... FOR UPDATE` on a row both sides must lock, or a stricter isolation level with retries on failure.
- **Lock order.** Two paths that lock the same rows in a different order can deadlock.
- **In memory.** Shared maps, counters or caches without protection. Background tasks nobody waits for, whose errors vanish. Unlimited parallel calls. A process-level lock that is expected to protect several servers.

## Amounts

- Binary floating point for money. PostgreSQL's documentation [recommends `numeric` for monetary amounts](https://www.postgresql.org/docs/current/datatype-numeric.html) and describes the floating-point types as inexact. Whole numbers of the smallest unit also work.
- Rounding: at which step, in which direction, and to how many decimals for this currency. Not every currency has two.
- Splitting: do the parts add up to the total? 100.00 in three parts of 33.33 loses 0.01.
- An amount without its currency, or a sum across currencies.
- A price or total taken from the client.
- Zero, negative and very large amounts. A refund larger than what was paid, counting earlier refunds.
- A balance changed with no matching record of why. If the project keeps a ledger, both sides belong in one transaction, and corrections are new entries.
- Money credited on a claim that has not been verified, such as a redirect back from a payment page.

## What not to report

- A race that a constraint, conditional update or existing lock already prevents. Find it and move on.
- A distributed lock where one database constraint is enough.
- Rounding that matches a documented rule, even an unusual one.
- Floating point for values that are not money or counts, such as a chart position.

## Example

```python
voucher = db.fetch_one("SELECT uses_left FROM vouchers WHERE code = %s", [code])
if voucher.uses_left > 0:
    db.execute("UPDATE vouchers SET uses_left = uses_left - 1 WHERE code = %s", [code])
    apply_discount(order)
```

Finding: two orders that read `uses_left = 1` before either update both get the discount, and `uses_left` becomes -1. A shared code sent by email makes this likely. Each extra use costs the full discount.

Correction: decide and write in one statement.

```sql
UPDATE vouchers SET uses_left = uses_left - 1 WHERE code = %s AND uses_left > 0;
```

Apply the discount only if one row changed. PostgreSQL checks the condition again after waiting for the other transaction, so the second order changes no rows. The update and the order must share a transaction, or a failure between them uses up the voucher. Side effect: orders using the same code now wait for each other, so keep outside calls out of that transaction.
