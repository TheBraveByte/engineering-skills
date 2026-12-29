# Read-only checks

Confirm first that you are pointed at the environment you mean, and that your account is limited to reading. A read-only role protects you better than care does.

## HTTP

```bash
curl -sS -o /dev/null --max-time 10 \
  -w 'status=%{http_code} dns=%{time_namelookup} connect=%{time_connect} tls=%{time_appconnect} first_byte=%{time_starttransfer} total=%{time_total}\n' \
  https://booking.example.org/health
```

The times are cumulative from the start, so subtract neighbours to get the length of each phase. A large gap between `tls` and `first_byte` points at the server. Request only addresses that are safe to repeat. A `GET` is meant to have no side effects, but check if you did not write the endpoint.

## Kubernetes

```bash
kubectl config current-context
kubectl -n booking get deploy,rs,pods -o wide
kubectl -n booking events --types=Warning
kubectl -n booking describe pod <pod>
kubectl -n booking logs <pod> --since=30m --tail=500
kubectl -n booking logs <pod> --previous --tail=200      # the container before its last restart
kubectl -n booking rollout history deployment/booking
kubectl -n booking top pod
```

Events are kept for a limited time, so copy them early. Compare the age of the pods with your start time: pods younger than the incident may be a symptom.

**Not read-only, or not harmless:**

| Command | Why |
|---|---|
| `kubectl exec`, `kubectl cp` | Run processes inside the container |
| `kubectl debug` | Can [add a container to the running pod](https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/) |
| `kubectl rollout restart`, `rollout undo`, `scale`, `delete`, `edit` | Change the system |
| `kubectl get secret -o yaml` | Prints secrets, which are [only base64 encoded](https://kubernetes.io/docs/concepts/configuration/secret/), into your terminal history and notes |

## PostgreSQL

```sql
BEGIN READ ONLY;
SET LOCAL statement_timeout = '5s';
SET LOCAL lock_timeout = '500ms';

-- What is running or stuck, oldest transaction first
SELECT pid, state, wait_event_type, wait_event,
       clock_timestamp() - xact_start  AS transaction_age,
       clock_timestamp() - query_start AS query_age,
       pg_blocking_pids(pid)           AS blocked_by,
       left(query, 80)                 AS query
FROM pg_stat_activity
WHERE datname = current_database() AND pid <> pg_backend_pid() AND state <> 'idle'
ORDER BY xact_start NULLS LAST LIMIT 20;

-- Sessions by application and state
SELECT application_name, state, count(*)
FROM pg_stat_activity
WHERE datname = current_database()
GROUP BY application_name, state ORDER BY count(*) DESC;

ROLLBACK;
```

`idle in transaction` with a growing age means that the application opened a transaction and is busy elsewhere. If `blocked_by` has entries, follow them to the session that is not blocked itself.

**Not harmless:** `EXPLAIN ANALYZE` executes the statement. `pg_cancel_backend` and `pg_terminate_backend` stop other people's work. `pg_stat_reset` erases evidence, along with the [counters that autovacuum relies on](https://www.postgresql.org/docs/current/monitoring-stats.html). An unbounded `count(*)` on a large table adds load when there is least to spare.

## Changes in the repository

```bash
TZ=UTC git log --first-parent --since='2026-03-03 06:00 +0000' --until='2026-03-03 10:00 +0000' \
  --date=iso-strict-local --format='%h %cd %s' origin/main
git diff --stat <previous-release>..<current-release>
git log --oneline <previous-release>..<current-release> -- path/to/booking
```

These show when a change was committed, not when it was deployed. Take deployment times from the deployment system.

## Logs

1. Pick a narrow window on both sides of the start, and the same window from the day before for comparison.
2. Count by message or error type before reading any single line. The new type matters more than the most frequent one.
3. Follow one failing request by its request identifier through every service.
4. Read the first error in time order. Later ones are often its consequences.
