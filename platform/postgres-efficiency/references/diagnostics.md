# Diagnostic queries

All of these only read. On production, run them in a session that cannot run away:

```sql
BEGIN READ ONLY;
SET LOCAL statement_timeout = '5s';
SET LOCAL lock_timeout = '500ms';
-- query here
ROLLBACK;
```

## Who is blocking whom

```sql
SELECT pid, state, wait_event_type, wait_event,
       clock_timestamp() - xact_start  AS transaction_age,
       clock_timestamp() - query_start AS query_age,
       pg_blocking_pids(pid)           AS blocked_by,
       left(query, 80)                 AS query
FROM pg_stat_activity
WHERE datname = current_database() AND pid <> pg_backend_pid() AND state <> 'idle'
ORDER BY xact_start NULLS LAST LIMIT 20;
```

`pg_blocking_pids` also counts a session that is ahead in the queue, so follow the chain to a session whose own list is empty. That one is the cause, and it is often `idle in transaction`.

From version 19 `log_lock_waits` is [on by default](https://www.postgresql.org/docs/19/release-19.html). On earlier versions, enable it so that long lock waits leave a record.

## Indexes that are never used

```sql
SELECT s.schemaname, s.relname, s.indexrelname, s.idx_scan, s.last_idx_scan,
       pg_size_pretty(pg_relation_size(s.indexrelid)) AS size
FROM pg_stat_user_indexes s
JOIN pg_index i USING (indexrelid)
WHERE NOT i.indisunique AND NOT i.indisexclusion
ORDER BY s.idx_scan, pg_relation_size(s.indexrelid) DESC
LIMIT 20;
```

Counts are per server, so repeat this on each replica that serves reads. `last_idx_scan` exists from version 16. Check when the statistics were last reset (`stats_reset` in `pg_stat_database`) before trusting a zero.

## Indexes left invalid by a failed concurrent build

```sql
SELECT indexrelid::regclass AS index_name, indrelid::regclass AS table_name
FROM pg_index WHERE NOT indisvalid;
```

An invalid index is not used by queries but can still add cost to writes. If no build is running, drop it with `DROP INDEX CONCURRENTLY` and build again.

## Foreign keys without a supporting index

```sql
SELECT c.conrelid::regclass AS referencing_table, c.conname
FROM pg_constraint c
WHERE c.contype = 'f'
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid AND i.indisvalid AND i.indpred IS NULL
      AND (string_to_array(i.indkey::text, ' ')::int2[])[1:cardinality(c.conkey)] @> c.conkey);
```

Not every result needs an index. If parent rows are never deleted and their keys never change, the only benefit is to joins.

## Updates that miss the heap-only path

```sql
SELECT relname, n_tup_upd, n_tup_hot_upd,
       round(100.0 * n_tup_hot_upd / nullif(n_tup_upd, 0), 1) AS hot_percent,
       n_dead_tup, last_autovacuum
FROM pg_stat_user_tables
ORDER BY n_tup_upd DESC
LIMIT 10;
```

A low percentage on a frequently updated table means that an updated column is indexed, or that pages have no free space. Remove the index if it is unused, or lower the table's `fillfactor`, which applies to pages written from then on.
