---
name: postgres-efficiency
description: "Make PostgreSQL work cost less and block less: find the statements that matter, read EXPLAIN by blocks and rows, keep polling and scheduled jobs cheap when there is nothing to do, remove per-item queries, add indexes the planner will use, choose DDL by its lock level, and prove the gain with before and after numbers. Use when writing or reviewing SQL, a queue or periodic job, a trigger, an index, or DDL on a busy table, or when a database is slow or overloaded."
---

# PostgreSQL efficiency

Three questions decide whether database work is cheap: how many blocks one execution touches, how often it runs, and what it makes others wait for. A 20 ms query that runs twice a day is fine. The same query in a loop that polls every second on twenty workers runs 1.7 million times a day.

Commands and measurements here were checked on PostgreSQL 18. The linked documentation is for the current release, 19, and differences are marked. Run `SELECT version()` first.

**Not for:** choosing a database, server sizing, or tuning configuration parameters. For planning a whole migration across releases, see `database-migrations`.

## Inputs

- The statement with realistic parameter values, or the job or endpoint that produces it.
- The schema of the tables involved, with row counts and existing indexes.
- How often it runs, and how many processes run it at once.
- Read access to a copy with production-like volume. Plans on an empty development database are not evidence, because [the planner prefers a sequential scan on tiny tables](https://www.postgresql.org/docs/current/indexes-examine.html).

## 1. Find the statement worth fixing

Rank by total time, not by the slowest single run. With the [`pg_stat_statements`](https://www.postgresql.org/docs/current/pgstatstatements.html) extension installed:

```sql
SELECT queryid, calls,
       round(total_exec_time)                          AS total_ms,
       round(mean_exec_time::numeric, 2)               AS mean_ms,
       rows,
       (shared_blks_hit + shared_blks_read) / nullif(calls, 0) AS blocks_per_call,
       temp_blks_written,
       left(query, 70)                                 AS query
FROM pg_stat_statements
WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
ORDER BY total_exec_time DESC
LIMIT 20;
```

| Pattern | Likely problem | Go to |
|---|---|---|
| Very high `calls`, about one row each | One query per item | Step 4 |
| High `blocks_per_call`, few rows | Reads far more than it returns | Steps 2 and 5 |
| High `calls`, close to zero rows | Polling an empty queue | Step 3 |
| `temp_blks_written` above zero | Sort or hash spilling to disk | Step 2 |

The counters accumulate, so take two snapshots and compare them over a known interval. Resetting them destroys history that other people may be using.

## 2. Read the plan by blocks and rows

```sql
EXPLAIN (ANALYZE, BUFFERS, SETTINGS) SELECT ...;
```

`ANALYZE` [really executes the statement](https://www.postgresql.org/docs/current/sql-explain.html). For `INSERT`, `UPDATE` or `DELETE`, wrap it in `BEGIN` and `ROLLBACK` on a copy: the locks, triggers and dead rows are real even when the change is rolled back.

Look in this order:

1. **Buffers.** Blocks are 8 kB by default, and their count is steadier between runs than milliseconds, which depend on cache and load.
2. **`Rows Removed by Filter`.** A large number means rows were fetched and thrown away.
3. **Estimated against actual rows.** An error of ten times or more usually explains a bad join choice. Run `ANALYZE` on the table before anything else.
4. **`loops`.** Time and rows are averages per loop, so [multiply by `loops`](https://www.postgresql.org/docs/current/using-explain.html).

Then ask whether the work is needed at all. Fewer columns, a `LIMIT`, or dropping an unused count is cheaper than any index.

## 3. Make periodic work cheap when idle

Most runs of a poller, scheduler or cleanup job find nothing, so design for that case.

- **Index exactly the pending rows.** A partial index holds only the work still to do, so an empty queue costs a block or two however much history the table keeps.
- **Do not write when nothing changed.** PostgreSQL stores a new row version even if the values are identical. Setting a column to itself on 50,000 rows wrote 12 MB of write-ahead log in a test. Adding `WHERE col IS DISTINCT FROM new_value` reduced that to 124 kB.
- **Claim in small batches** with [`FOR UPDATE SKIP LOCKED`](https://www.postgresql.org/docs/current/sql-select.html), so workers pass over each other's rows instead of queueing. It returns a deliberately incomplete view, which suits queues and nothing that needs a correct total.
- **Back off when empty**, with jitter, and return to the short interval when work appears.
- **Wake on notification, and still poll slowly.** `NOTIFY` is [delivered at commit](https://www.postgresql.org/docs/current/sql-notify.html), and only to sessions listening at that moment, so a disconnected worker misses it. Commit the `LISTEN` first, [then check the table](https://www.postgresql.org/docs/current/sql-listen.html), then wait. `LISTEN` belongs to a session, so it does not work through a pooler that changes connection per transaction.

```sql
CREATE INDEX CONCURRENTLY job_ready_idx ON job (run_after) WHERE state = 'ready';

WITH next AS (
    SELECT id FROM job
    WHERE state = 'ready' AND run_after <= now()
    ORDER BY run_after
    LIMIT 10
    FOR UPDATE SKIP LOCKED
)
UPDATE job j SET state = 'running', attempts = attempts + 1
FROM next WHERE j.id = next.id
RETURNING j.id, j.payload;
```

On a table with 300,000 finished jobs and none ready, that inner `SELECT` read 2,206 blocks without the index and 1 block with it.

Commit the claim before doing slow work. Holding the transaction open during a network call keeps locks and prevents vacuum from removing dead rows. A worker can then die after claiming, so also decide how a stale `running` row returns to the queue.

## 4. Replace per-item queries with set queries

**Poor.** One round trip per loan:

```python
for loan in loans:
    loan.member = db.query_one("SELECT id, full_name FROM member WHERE id = %s", loan.member_id)
```

**Better.** One statement, matched up in memory:

```python
ids = list({loan.member_id for loan in loans})
rows = db.query("SELECT id, full_name FROM member WHERE id = ANY(%s)", ids)
```

For 200 members this went from 200 calls and 603 block reads to 1 call and 30. Network time adds to the difference: at 1 ms per round trip, 200 calls spend 200 ms waiting.

The same applies to writes: use a multi-row `INSERT`, or `UPDATE ... FROM` a list of values. Cap the batch size so that one statement does not hold thousands of row locks. Object mappers hide this problem, so check with a test that counts queries for 1 item and for 50; the count should not grow.

## 5. Add indexes the planner will use

Write the index from the query: equality columns first, then the range or sort column. Move a constant condition into a partial index when it selects a small share of the table.

| The query or index | Why the index is not used | Fix |
|---|---|---|
| `lower(email) = ...` with an index on `email` | The expression differs from the indexed one | Index `lower(email)`, or store it normalised |
| `due_at::date = '2026-02-01'` | Same reason | `due_at >= '2026-02-01' AND due_at < '2026-02-02'` |
| `status = $1` with a partial index on `status = 'open'` | A generic plan [cannot prove the condition](https://www.postgresql.org/docs/current/indexes-partial.html) | Write the literal in the query |
| `name LIKE 'abc%'` in a non-C collation | The sort order does not support prefix matching | Use the [`text_pattern_ops`](https://www.postgresql.org/docs/current/indexes-opclass.html) operator class |
| Second column only, index on `(a, b)` | The leading column is unconstrained | Put the filtered column first in an index. From version 18 the planner can [skip scan](https://www.postgresql.org/docs/current/indexes-multicolumn.html) instead, but only when `a` has few distinct values |

Every index adds work to writes. An update that changes no indexed column can be [heap-only](https://www.postgresql.org/docs/current/storage-hot.html) and avoid new index entries, so indexing a frequently updated column removes that saving. Before adding one, check whether extending an existing index would serve both queries.

PostgreSQL does not index the referencing side of a foreign key for you. Without that index, each delete of a parent row scans the child table. [references/diagnostics.md](references/diagnostics.md) has queries for missing foreign key indexes, unused indexes and invalid indexes.

Before dropping an index, check usage on every replica as well, over a period that includes month-end jobs, and confirm that it does not enforce a constraint.

## 6. Change busy tables without stopping them

What matters is the lock a statement takes and how long it holds it. [references/lock-levels.md](references/lock-levels.md) lists this statement by statement. Two effects cause most outages:

- **The queue.** An `ALTER TABLE` waiting behind one long read blocks every query that arrives after it. In a test, a primary key lookup waited 2.5 seconds behind an `ALTER` that was itself still waiting.
- **Work under the lock.** Adding a column with a constant default is a catalogue change. Adding one with `DEFAULT gen_random_uuid()` rewrites the whole table under `ACCESS EXCLUSIVE`.

Rules that follow:

1. Give each lock-taking statement a short `lock_timeout` and retry it. [assets/lock-retry.sql](assets/lock-retry.sql) does this, reports who holds the lock, and is safe to rerun.
2. Split a constraint in two: `ADD CONSTRAINT ... NOT VALID` is brief, and `VALIDATE CONSTRAINT` scans while reads and writes continue.
3. Build and drop indexes with `CONCURRENTLY`, outside a transaction. Do not set a `lock_timeout` for the build. It has to wait for older transactions, and a timeout leaves an invalid index behind.
4. Keep one lock-taking step per transaction. Locks are held until commit.

After any concurrent build, check `pg_index.indisvalid`. `IF NOT EXISTS` finds the invalid index by name and reports success without building anything.

## 7. Treat triggers as part of the statement

A trigger adds its cost to every write, invisibly to the person writing it. `EXPLAIN ANALYZE` shows it on a `Trigger` line.

- Prefer one statement-level trigger with a transition table to a row-level trigger that runs a query. Inserting 20,000 rows while maintaining 100 counters took 805 ms with a row trigger and 35 ms with a statement trigger.
- Add `WHEN (OLD.status IS DISTINCT FROM NEW.status)` to row triggers. For an `AFTER` trigger a false condition means [no event is queued](https://www.postgresql.org/docs/current/trigger-definition.html). `UPDATE OF status` alone fires whenever the column is named in `SET`, changed or not.
- A trigger that updates a shared counter makes all writers to that counter take turns. If that hurts, insert delta rows and sum them periodically.
- No network calls or long work in a trigger. It runs inside the caller's transaction and holds the caller's locks.

```sql
CREATE TRIGGER loan_count_insert
AFTER INSERT ON loan
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT EXECUTE FUNCTION add_loan_counts();
```

## 8. Measure before and after

Keep the data, parameters and settings the same, run each version several times, and discard the first run if you want cached numbers. Record the plan as well as the time.

**Worked example.** A library lists the 50 longest-overdue open loans. The `loan` table has 1,000,000 rows, 0.5% of them open.

```sql
SELECT id, member_id, due_at FROM loan
WHERE status = 'open' AND due_at < timestamptz '2026-03-01'
ORDER BY due_at LIMIT 50;

CREATE INDEX CONCURRENTLY loan_open_due_idx ON loan (due_at) WHERE status = 'open';
```

| | Before | After |
|---|---|---|
| Plan | Sequential scan, then sort | Index scan, already in order |
| Rows discarded by filter | 999,576 | 0 |
| Blocks touched | 18,185 | 52 |
| Execution time | 94.7 ms | 0.3 ms |
| Index size | none | 128 kB (the primary key is 21 MB) |

An ordinary index on `status` would have been larger, would have needed maintenance for every closed loan, and would still have required the sort.

After release, compare `calls`, `blocks_per_call` and `total_ms` for the same `queryid` over the same length of time. Changing the query text gives it a new `queryid`, so record both.

## Output

Report the statement, how often it runs, the plan before and after with block counts, what the change costs (index size, write overhead, lock taken), and how to undo it. State which numbers come from a copy and which from production.

## Common failures

- Judging by a single timing that came from a warm cache.
- Adding an index for one slow query and never checking that the plan uses it.
- Raising `lock_timeout` until the DDL succeeds. That lengthens the queue it was meant to limit. Find the long transaction instead.
- Leaving sessions `idle in transaction`, which hold locks and delay vacuum. Fix the code path, and consider [`idle_in_transaction_session_timeout`](https://www.postgresql.org/docs/current/runtime-config-client.html) for the role.
