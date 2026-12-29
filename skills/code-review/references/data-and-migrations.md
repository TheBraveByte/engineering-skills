# Reviewing data and migrations

Question: can this change lose, corrupt or lock data, or make the database do far more work?

Code can be rolled back in minutes. A dropped column cannot. Give anything that alters stored data more attention than its line count suggests. The locking details below are for PostgreSQL. Other engines differ, so check their documentation.

## How to check a migration

1. For each statement, find the lock it takes, on which table, and how long it holds it at production size. An empty local database tells you nothing about duration.
2. Assume old and new code run at the same time. Does the old code work with the new schema? Does the new code work before the migration has finished?
3. Stop it halfway. Can it be run again? What is left behind?
4. Ask how to undo it, and whether undoing it loses rows written since.

### What to look for

- **Edited history.** A migration that has already run somewhere must not be changed. Databases that applied it will never see the edit.
- **Blocking locks.** Most forms of `ALTER TABLE` take an [`ACCESS EXCLUSIVE` lock](https://www.postgresql.org/docs/current/sql-altertable.html), which blocks reads as well as writes. Even an instant change can hurt: while it waits for a long query to finish, [later requests queue behind it](https://github.com/postgres/postgres/blob/master/src/backend/storage/lmgr/README). A short [`lock_timeout`](https://www.postgresql.org/docs/current/runtime-config-client.html) with a retry limits this.
- **Table rewrites and scans.** Changing a column type usually rewrites the table. Adding a column rewrites it when the default is volatile, such as `clock_timestamp()`, but not when the default is a constant. `SET NOT NULL` scans the table unless a validated constraint already proves there are no nulls.
- **Constraints on large tables.** Adding a foreign key or check as `NOT VALID` and validating it later avoids the long scan under the stronger lock.
- **Index builds.** A plain `CREATE INDEX` blocks writes until it finishes. `CREATE INDEX CONCURRENTLY` does not, but it [cannot run inside a transaction](https://www.postgresql.org/docs/current/sql-createindex.html), and a failed build leaves an invalid index that must be dropped.
- **Removal and renaming.** Running code may still use the old name. Spread the change over releases: add the new form, write both, copy old rows, switch reads, then remove. This is called [expand and contract](https://martinfowler.com/bliki/ParallelChange.html).
- **Backfills.** One update over millions of rows holds row locks and creates a burst of work. Look for batches, a way to resume, and correct handling of rows written during the backfill.

## How to check a query

Say how often it runs (per request, per item, per minute) and how many rows it examines at today's size and at ten times that. Look for:

- A query inside a loop over results.
- No limit on a table that grows, or a filter with no index to support it.
- Paging by an order that is not unique, which can repeat or skip rows.
- A transaction held open during a network call.
- Several related writes without a transaction, so a failure leaves half of them.
- A job that polls constantly when there is rarely work.
- Joins that multiply rows before a sum. Null values that make `NOT IN` return nothing.
- A changed meaning for existing rows: unit, scale, time zone or status value.

Ask for the query plan on realistic data when the answer decides the finding.

## What not to report

- A missing index on a table that stays small.
- "Add a cache" without knowing how often the query runs.
- Query style, where the plan is the same.
- Locking on a table created in the same migration, since nothing uses it yet.

## Example

```sql
ALTER TABLE loans ADD COLUMN branch_id bigint NOT NULL REFERENCES branches (id);
```

Finding: this fails as soon as `loans` contains a row, because existing rows have no value for a `NOT NULL` column without a default. It passes in the test suite, where the table is empty. The deployment would stop at this step.

Correction, in separate migrations:

1. Add the column as nullable, and add the foreign key as `NOT VALID`. Deploy code that fills it for new loans.
2. Fill existing rows in batches, then validate the foreign key.
3. Add `CHECK (branch_id IS NOT NULL) NOT VALID`, validate it, set `NOT NULL`, and drop the check.

Cost: three steps and a period in which readers must accept null. For a table of a few thousand rows with a maintenance window, one migration with a backfill is enough. Say which case applies before asking for the longer route.
