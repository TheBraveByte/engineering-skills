# Lock levels of common schema changes

Use this to answer two questions before running DDL on a busy table: what does it block, and for how long?

The lock levels come from the PostgreSQL documentation for [explicit locking](https://www.postgresql.org/docs/current/explicit-locking.html), [ALTER TABLE](https://www.postgresql.org/docs/current/sql-altertable.html), [CREATE INDEX](https://www.postgresql.org/docs/current/sql-createindex.html), [DROP INDEX](https://www.postgresql.org/docs/current/sql-dropindex.html) and [REINDEX](https://www.postgresql.org/docs/current/sql-reindex.html). Every statement except the `CONCURRENTLY` forms was also run on PostgreSQL 18.7 while reading `pg_locks`, and rewrites were detected by a change in `pg_relation_filenode`.

## What each lock blocks

| Lock | Plain reads | Writes | Conflicts with itself |
|---|---|---|---|
| `SHARE UPDATE EXCLUSIVE` | Allowed | Allowed | Yes |
| `SHARE` | Allowed | Blocked | No |
| `SHARE ROW EXCLUSIVE` | Allowed | Blocked | Yes |
| `ACCESS EXCLUSIVE` | Blocked | Blocked | Yes |

A lock is normally held until the transaction ends, so a brief statement followed by a slow one in the same transaction is not brief.

## Columns

All of these take `ACCESS EXCLUSIVE`, except `SET STATISTICS`.

| Statement | Work under the lock |
|---|---|
| `ADD COLUMN`, no default | Catalogue only |
| `ADD COLUMN ... DEFAULT 7` or `DEFAULT now()` | Catalogue only. A non-volatile default is evaluated once and stored |
| `ADD COLUMN ... DEFAULT clock_timestamp()` or `gen_random_uuid()` | Table rewrite, because the default is volatile |
| `ADD COLUMN ... GENERATED ALWAYS AS (...) STORED`, or an identity column | Table rewrite |
| `ADD COLUMN ... GENERATED ALWAYS AS (...) VIRTUAL` (18 and later) | Catalogue only |
| `DROP COLUMN`, `RENAME COLUMN`, `SET DEFAULT` | Catalogue only |
| `TYPE bigint` from `int` | Table and index rewrite |
| `TYPE varchar(20)` from `varchar(10)`, or `varchar` to `text` | Catalogue only |
| `TYPE varchar(5)` from `varchar(10)` | Table rewrite |
| `SET NOT NULL` | Full scan, unless a validated `CHECK (col IS NOT NULL)` already proves it |
| `SET STATISTICS` | `SHARE UPDATE EXCLUSIVE`, catalogue only |

## Constraints

| Statement | Lock | Work under the lock |
|---|---|---|
| `ADD CHECK` | `ACCESS EXCLUSIVE` | Full scan |
| `ADD CHECK ... NOT VALID` | `ACCESS EXCLUSIVE` | Catalogue only |
| `ADD CONSTRAINT n NOT NULL col NOT VALID` (18 and later) | `ACCESS EXCLUSIVE` | Catalogue only |
| `ADD FOREIGN KEY` | `SHARE ROW EXCLUSIVE` on **both** tables | Checks every referencing row |
| `ADD FOREIGN KEY ... NOT VALID` | `SHARE ROW EXCLUSIVE` on **both** tables | Catalogue only |
| `VALIDATE CONSTRAINT` | `SHARE UPDATE EXCLUSIVE`, plus `ROW SHARE` on the referenced table for a foreign key | Full scan while reads and writes continue |
| `ADD UNIQUE` or `ADD PRIMARY KEY` | `ACCESS EXCLUSIVE` | Builds the index |
| `ADD UNIQUE USING INDEX` | `ACCESS EXCLUSIVE` | Catalogue only, given an index built concurrently. `ADD PRIMARY KEY USING INDEX` also scans if the columns are not already `NOT NULL` |
| `DROP CONSTRAINT`, check | `ACCESS EXCLUSIVE` | Catalogue only |
| `DROP CONSTRAINT`, foreign key | `ACCESS EXCLUSIVE` on **both** tables | Catalogue only |

The foreign key rows surprise people most. A change to a quiet child table also locks the busy parent.

## Indexes

| Statement | Lock on the table | Notes |
|---|---|---|
| `CREATE INDEX` | `SHARE` | Blocks writes for the whole build |
| `CREATE INDEX CONCURRENTLY` | `SHARE UPDATE EXCLUSIVE` | Two scans, and waits for older transactions. Not inside a transaction, and not on a partitioned parent |
| `DROP INDEX` | `ACCESS EXCLUSIVE` | Brief once granted, but it joins the queue |
| `DROP INDEX CONCURRENTLY` | Does not block reads or writes | One index at a time. Cannot drop an index that backs a constraint |
| `REINDEX INDEX` | `SHARE`, plus `ACCESS EXCLUSIVE` on the index | In practice also blocks most reads, because planning touches every index |
| `REINDEX INDEX CONCURRENTLY` | `SHARE UPDATE EXCLUSIVE` | A failure leaves an invalid index ending in `_ccnew` or `_ccold` |

## Triggers, partitions and maintenance

| Statement | Lock |
|---|---|
| `CREATE TRIGGER`, `DISABLE TRIGGER` | `SHARE ROW EXCLUSIVE` |
| `DROP TRIGGER` | `ACCESS EXCLUSIVE` |
| `CREATE TABLE ... PARTITION OF` | `ACCESS EXCLUSIVE` on the parent |
| `ATTACH PARTITION` | `SHARE UPDATE EXCLUSIVE` on the parent, `ACCESS EXCLUSIVE` on the attached table and any default partition. Scans the attached table unless a valid `CHECK` proves the bounds |
| `DETACH PARTITION` | `ACCESS EXCLUSIVE` on the parent and the partition |
| `DETACH PARTITION ... CONCURRENTLY` | `SHARE UPDATE EXCLUSIVE` on the parent, and `ACCESS EXCLUSIVE` on the partition in its second phase. Not possible with a default partition |
| `VACUUM`, `ANALYZE` | `SHARE UPDATE EXCLUSIVE` |
| `VACUUM FULL`, `CLUSTER`, `TRUNCATE` | `ACCESS EXCLUSIVE` |
| `REPACK (CONCURRENTLY)` (19 and later) | `ACCESS EXCLUSIVE` only while swapping files |

## Two sequences worth memorising

**Make a column `NOT NULL`:**

```sql
ALTER TABLE loan ADD CONSTRAINT note_present CHECK (note IS NOT NULL) NOT VALID;  -- brief
ALTER TABLE loan VALIDATE CONSTRAINT note_present;                                -- scans, does not block writes
ALTER TABLE loan ALTER COLUMN note SET NOT NULL;                                  -- brief, scan skipped
ALTER TABLE loan DROP CONSTRAINT note_present;                                    -- brief
```

On 1,000,000 rows, `SET NOT NULL` took under 1 ms after validation and 149 ms without it. The second figure grows with the table and is spent under `ACCESS EXCLUSIVE`.

**Add a unique constraint:**

```sql
CREATE UNIQUE INDEX CONCURRENTLY member_email_key ON member (email);
ALTER TABLE member ADD CONSTRAINT member_email_key UNIQUE USING INDEX member_email_key;
```

## Check a statement yourself

On a scratch database with the same schema:

```sql
BEGIN;
ALTER TABLE loan ADD COLUMN returned_at timestamptz;
SELECT relation::regclass, mode FROM pg_locks
WHERE pid = pg_backend_pid() AND locktype = 'relation' AND granted;
ROLLBACK;
```
