-- lock-retry.sql: run ONE short, lock-taking DDL step without queueing the application behind it.
--
-- Why: while an ALTER TABLE waits for its lock, every later query that conflicts with the
-- requested lock waits behind it. This script gives up after a short wait, releases its place
-- in the queue, pauses, and tries again.
--
-- Use it for steps that are fast once they hold the lock: ADD COLUMN without a rewrite,
-- ADD CONSTRAINT ... NOT VALID, DROP COLUMN, SET DEFAULT, CREATE TRIGGER.
-- Do not use it for a step that scans or rewrites the table while holding the lock, because
-- lock_timeout limits waiting, not holding. CREATE INDEX CONCURRENTLY and VALIDATE CONSTRAINT
-- do not need it (the first cannot run inside a DO block at all).
--
-- How to run: outside any transaction. The block commits by itself, so inside BEGIN, or in a
-- migration tool that wraps files in a transaction, it stops with "invalid transaction
-- termination". Turn the wrapping off for this file.
--
-- A statement_timeout covers the whole block, pauses included, and changing it inside the block
-- does not extend it. If your role has a default one, raise it on the session beforehand.
--
-- Edit the five constants below and nothing else. Requires PostgreSQL 11 or later.

DO $lock_retry$
DECLARE
    -- 1. The table whose lock is contended. It must exist. Used only for the diagnostic message.
    c_table        CONSTANT regclass := 'public.loan';
    -- 2. A query returning true when the step is already in place, so a rerun does nothing.
    c_done_check   CONSTANT text := $q$
        SELECT EXISTS (
            SELECT 1 FROM pg_attribute
            WHERE attrelid = 'public.loan'::regclass
              AND attname = 'returned_at' AND NOT attisdropped)
    $q$;
    -- 3. Exactly one DDL statement.
    c_step         CONSTANT text := $q$
        ALTER TABLE public.loan ADD COLUMN returned_at timestamptz
    $q$;
    -- 4. How long each attempt may hold up the queue. Keep it below the latency users tolerate.
    c_lock_wait    CONSTANT text := '500ms';
    -- 5. How many attempts before giving up and failing the deployment step.
    c_max_attempts CONSTANT int := 20;

    v_done     boolean;
    v_attempt  int := 0;
    v_pause    numeric;
    v_holders  text;
BEGIN
    LOOP
        EXECUTE c_done_check INTO v_done;
        IF v_done IS NULL THEN
            RAISE EXCEPTION 'the done check returned no value; it must return true or false';
        END IF;
        IF v_done THEN
            RAISE NOTICE 'step is in place after % attempt(s)', v_attempt;
            RETURN;
        END IF;

        v_attempt := v_attempt + 1;
        BEGIN
            -- Local to the transaction, so it is set again on every attempt.
            PERFORM set_config('lock_timeout', c_lock_wait, true);
            EXECUTE c_step;
            v_done := true;
        EXCEPTION
            -- Only a lock timeout is retried. A syntax error, a duplicate object or a
            -- violated constraint will not improve with waiting, so it stops the script.
            WHEN lock_not_available THEN
                v_done := false;
        END;

        IF v_done THEN
            COMMIT;     -- releases the lock now rather than at the end of the script
            CONTINUE;   -- the check at the top confirms the result
        END IF;

        SELECT string_agg(format('pid %s (%s, transaction age %s)',
                                 a.pid, a.state, date_trunc('second', clock_timestamp() - a.xact_start)), '; ')
          INTO v_holders
          FROM pg_locks l
          JOIN pg_stat_activity a USING (pid)
         WHERE l.locktype = 'relation'
           AND l.database = (SELECT oid FROM pg_database WHERE datname = current_database())
           AND l.relation = c_table
           AND l.granted
           AND l.pid <> pg_backend_pid();

        ROLLBACK;       -- end the transaction before pausing, so nothing is held meanwhile

        IF v_attempt >= c_max_attempts THEN
            RAISE EXCEPTION 'gave up after % attempts; sessions holding locks on %: %',
                v_attempt, c_table, coalesce(v_holders, 'none visible now')
                USING HINT = 'Find out why those transactions are long before raising the limits.';
        END IF;

        -- Back off up to 10 seconds, with jitter so the attempts do not line up with a
        -- periodic job that causes the contention.
        v_pause := least(10, 0.5 * power(1.5, v_attempt - 1)) * (0.5 + random() / 2);
        RAISE NOTICE 'attempt % timed out; holders: %; next try in % s',
            v_attempt, coalesce(v_holders, 'none visible now'), round(v_pause, 1);
        PERFORM pg_sleep(v_pause);
    END LOOP;
END
$lock_retry$;
