---
name: database-migrations
description: "Plan, write and ship database schema and data migrations so that the running version keeps working and a failed release can be undone: expand and contract across releases, short locks, batched backfills, rerunnable steps, and up, down, up checks. Use for any change to a schema, constraint, index or stored data, when reviewing a migration file, or when a column or table has to be renamed, split, retyped or removed."
---

# Database migrations

A deployment is not one instant. For minutes or hours, old and new application versions run against the same database, and a rollback puts the old version back on the new schema. A migration is safe when both versions work against the schema it leaves behind.

The method applies to any relational database. The SQL and lock statements are for PostgreSQL and were checked on version 18.

**Not for:** a throwaway or unreleased database, where recreating it is simpler, or speeding up a slow query with no schema change (see `postgres-efficiency`).

## Inputs

- The change you want, and which released versions of which programs read or write the affected tables. Include reports, scheduled jobs and other services.
- Approximate row counts and write rate of each table.
- The project's migration tool, its naming rule, and whether it wraps each file in a transaction.
- How deployment orders things: whether migrations run before, during or after new code starts.

## 1. Classify the change

| Change | Compatible with the running version? | Path |
|---|---|---|
| New table, new nullable column, new index | Yes | One migration |
| New column that must be filled in | Not at first | Expand, backfill, then constrain |
| New constraint on existing data | Only if current writers already obey it | Add `NOT VALID`, fix the data, validate |
| Rename, split, or change of type or meaning | No | Expand and contract, over several releases |
| Drop column or table | Only after nothing uses it | Contract, in a later release |

Classify by what the running code does, not by how small the diff looks. A rename is one line and breaks every running instance. Watch for hidden readers: `SELECT *`, object mappers that list every known column, views, and exports.

## 2. Expand, migrate, contract

This is the [parallel change](https://martinfowler.com/bliki/ParallelChange.html) pattern. Each row is a separate deployment that can stay in place indefinitely.

| Stage | Schema | Application |
|---|---|---|
| Expand | Add the new shape beside the old one | Unchanged |
| Write both | No change | Writes old and new, reads old |
| Backfill | Copy old rows in batches | Unchanged |
| Read new | Add constraints once the data is proven | Reads new, still writes both |
| Stop writing old | Drop any `NOT NULL` on the old column first | Uses only new |
| Contract | Drop the old shape | Unchanged |

Start writing both **before** the backfill. Otherwise, rows changed after the backfill passes them are left stale.

Keep writing both while reading the new shape. That is what lets you roll back to the previous release without losing recent data. Once you stop, returning to a version that reads the old shape needs a reverse copy, so hold that step until you are confident.

## 3. Write the migration

- **Create the file with the project's tool.** It sets the version and order. Hand-numbered files collide between branches.
- **Never edit a migration that has run anywhere shared.** Databases that already ran it will not run it again, so environments drift apart without an error. Write a new one.
- **One lock-taking step per transaction**, because locks last until commit.
- **Separate schema changes from data changes.** They fail differently, take different times and need different retries. If the project marks files that write data, add the marker.
- **Make steps rerunnable where they can stop half way.** This matters most for files that run outside a transaction. `IF NOT EXISTS` checks only the name, not the definition, and it accepts an invalid index.
- **Do not import application models into a migration.** The model will change later, and the old migration must still run.

### Locks on a busy table

| Instead of | Use | Reason |
|---|---|---|
| `CREATE INDEX` | `CREATE INDEX CONCURRENTLY` | The plain form [blocks writes](https://www.postgresql.org/docs/current/sql-createindex.html) during the build |
| `ADD CONSTRAINT ... CHECK` or `FOREIGN KEY` | The same with `NOT VALID`, then `VALIDATE CONSTRAINT` in another transaction | [Validation](https://www.postgresql.org/docs/current/sql-altertable.html) lets reads and writes continue |
| `SET NOT NULL` directly | A validated `CHECK (col IS NOT NULL)` first | The scan under an exclusive lock is skipped |
| `ADD COLUMN ... DEFAULT gen_random_uuid()` | Add it without a default, set the default, backfill | A volatile default rewrites the table |
| `ALTER COLUMN ... TYPE bigint` | A new column with expand and contract | The type change rewrites the table |

Brief statements still wait for their lock, and [everything arriving later waits behind them](https://github.com/postgres/postgres/blob/master/src/backend/storage/lmgr/README). Set a short timeout and retry:

```sql
BEGIN;
SET LOCAL lock_timeout = '500ms';
ALTER TABLE loan ADD COLUMN returned_at timestamptz;
COMMIT;
```

If it fails with `canceling statement due to lock timeout`, nothing has changed. Wait a few seconds and run it again. If it keeps failing, find the long transaction that holds the table.

`CREATE INDEX CONCURRENTLY` cannot run inside a transaction, so use the tool's setting for that file. For example, goose uses [`-- +goose NO TRANSACTION`](https://github.com/pressly/goose). Leave `lock_timeout` off for that statement, since it must wait for older transactions. If it fails, drop the invalid index before retrying.

## 4. Backfill in batches

One large `UPDATE` holds its row locks until the end, produces a burst of write-ahead log that replicas must replay, and loses all progress if it fails. Walk the primary key and commit each batch:

```sql
CREATE PROCEDURE backfill_loan_state(p_batch int DEFAULT 5000, p_pause numeric DEFAULT 0.1)
LANGUAGE plpgsql AS $$
DECLARE
    v_last bigint := 0;
    v_next bigint;
BEGIN
    LOOP
        SELECT max(id) INTO v_next
          FROM (SELECT id FROM loan WHERE id > v_last ORDER BY id LIMIT p_batch) b;
        EXIT WHEN v_next IS NULL;
        UPDATE loan SET state = upper(status)
         WHERE id > v_last AND id <= v_next AND state IS NULL;
        COMMIT;
        v_last := v_next;
        PERFORM pg_sleep(p_pause);
    END LOOP;
END $$;

CALL backfill_loan_state(5000, 0.1);
```

The `state IS NULL` condition makes it safe to rerun and stops it overwriting values already written by the application. Walking the key avoids searching past completed rows on every batch. Run it outside a transaction, because the procedure commits.

Choose a batch that finishes well under a second, and watch replica lag and lock waits. Prove completion with a count before adding any constraint:

```sql
SELECT count(*) FROM loan WHERE state IS NULL OR state <> upper(status);  -- expect 0
```

## 5. Decide how to undo it

| Stage | How to undo |
|---|---|
| Expand | Leave the unused column in place. Dropping it can wait |
| Backfill | Usually nothing. Keep the old column as the source |
| Constraint | Drop the constraint |
| Contract | A backup or a forward fix. The data is gone |

Write the down migration to match the up. Treat it as a development and test tool: in production, a down that drops a column also drops what users wrote since. If a step cannot be reversed, make the down fail with a clear message rather than do nothing.

Before a contract step, confirm that nothing uses the old shape: search the code, check that no instance runs an older version, and look for the column name in the database's own query statistics.

## 6. Check it

1. Lint. A tool such as [Squawk](https://squawkhq.com/docs/) flags lock-heavy PostgreSQL statements.
2. On an empty database, run all migrations up, the new one down, then up again. Compare the schema dumps after the first and second up.
3. Regenerate any generated query or model code and confirm that nothing else changed.
4. Run the **previous** release's tests against the **new** schema. This is the check most often missed, and it tests the actual claim.
5. Time it on a copy with production-like volume, with a session writing to the table at the same time.

Run production migrations through the project's normal release path, with whoever owns that database agreeing. Do not fix a failed migration by hand in production: the tool's record would no longer match the schema.

## Worked example: rename `member.phone` to `contact_number`

**Poor.** One migration, shipped with the code that uses the new name:

```sql
ALTER TABLE member RENAME COLUMN phone TO contact_number;
```

The lock is brief, so it looks safe. But instances still running the old version fail on every query that mentions `phone`, and rolling back the application makes all of them fail.

**Better.**

| Release | Migration | Code | Safe to roll back to the previous release? |
|---|---|---|---|
| 14 | `ADD COLUMN contact_number text` | None | Yes |
| 15 | None | Write both, read `phone` | Yes |
| 15, after rollout | Batched backfill, then a check that finds 0 differences | None | Yes |
| 16 | None | Read `contact_number`, write both | Yes, `phone` is still current |
| 17 | None | Stop using `phone` | Yes. Going back to 15 needs a reverse copy, because it reads `phone` |
| 18 | `DROP COLUMN phone` | None | Yes to 17, no further |

If six steps cost more than the better name is worth, keep the old column name and map it in the application. That is often the right answer.

## Output

For each step: the migration file, the lock it takes and for how long, the release it belongs to, how to undo it, and the query that proves it worked. State what must be true before the contract step may run.

## Common failures

- The migration runs after new code starts, and the code needs the new column. Check the deployment order.
- A backfill runs inside the migration file, so the deployment waits for hours or times out.
- The contract step ships with the expand step because it looked tidy.
- A foreign key is added to a quiet table and blocks writes on the busy table it refers to, because both are locked.
- An added enumeration value reaches old code that cannot handle it. Release code that tolerates the value first.
