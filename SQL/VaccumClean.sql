-- PostgreSQL: VACUUM vs. VACUUM FULL
--
-- | Feature                        | VACUUM                  | VACUUM FULL      |
-- |--------------------------------|-------------------------|------------------|
-- | Reclaims dead tuple space      | Yes, for reuse in table | Yes, via rewrite |
-- | Usually shrinks the table file | No                      | Yes              |
-- | Rewrites the entire table      | No                      | Yes              |
-- | Concurrent reads and writes    | Generally allowed       | Blocked          |
-- | Main table lock                | SHARE UPDATE EXCLUSIVE  | ACCESS EXCLUSIVE |
-- | Typical use                    | Routine maintenance     | Only when needed |
--
-- Plain VACUUM can briefly take an ACCESS EXCLUSIVE lock to remove empty
-- pages at the end of the table and return that space to the operating system.

-- Autovacuum settings
-- SHOW displays the current setting; it does not change it or start a vacuum.
-- Outputs below are PostgreSQL defaults, not results from your server.
-- Reference: https://www.postgresql.org/docs/current/runtime-config-vacuum.html
--
-- 1. autovacuum
-- Default output: on (boolean: on/off).
-- Enables automatic VACUUM and ANALYZE; track_counts must also be enabled.
-- "on" does not mean a worker is currently running or vacuuming every table.
-- Autovacuum performs regular VACUUM, never VACUUM FULL.
-- Even when off, PostgreSQL can force vacuuming to prevent ID wraparound.
SHOW autovacuum;

-- 2. autovacuum_vacuum_threshold
-- Default output: 50 (row versions, also called tuples).
-- The fixed base added to the size-dependent trigger calculated below.
-- UPDATE and DELETE leave obsolete row versions that VACUUM can reclaim
-- once they are no longer needed by any transaction.
-- This is not a standalone "run after 50 changes" setting.
SHOW autovacuum_vacuum_threshold;

-- 3. autovacuum_vacuum_scale_factor
-- Default output: 0.2 (a fraction: 0.2 = 20%).
-- Adds a fraction of the table's estimated row count to the fixed base.
-- Lower values make a table eligible with fewer dead tuples; higher values
-- allow more dead tuples to accumulate before this trigger is reached.
SHOW autovacuum_vacuum_scale_factor;

-- 4. autovacuum_naptime
-- Default output: 1min (one minute; values without units mean seconds).
-- Minimum delay between autovacuum processing rounds for a given database.
-- Each round checks which tables need VACUUM or ANALYZE.
-- It does not vacuum every table every minute or set the vacuum duration.
-- Worker availability, workload, and conflicting locks can delay work.
SHOW autovacuum_naptime;

-- When does an UPDATE/DELETE-triggered autovacuum become eligible?
-- trigger = autovacuum_vacuum_threshold
--         + (autovacuum_vacuum_scale_factor * estimated table row count)
--
-- Example: 10,000 estimated rows with the defaults above:
-- trigger = 50 + (0.2 * 10,000) = 2,050 dead tuples.
-- The table becomes eligible when estimated dead tuples EXCEED 2,050.
-- Execution happens when an autovacuum worker can process the table,
-- not immediately when the threshold is crossed.
--
-- On versions supporting autovacuum_vacuum_max_threshold, that setting
-- caps this trigger unless it is -1 (no cap).
-- Table storage parameters can override the threshold, scale factor, or
-- autovacuum enablement; SHOW does not display those per-table overrides.
-- Insert activity and ID-wraparound prevention have separate triggers,
-- and ANALYZE uses its own thresholds.

-- Monitor dead tuples and maintenance history
-- pg_stat_user_tables contains statistics for user tables in this database.
-- schemaname / relname: schema and table name.
-- n_live_tup: estimated number of live row versions.
-- n_dead_tup: estimated number of dead row versions, not an exact count.
-- last_vacuum: last manual VACUUM (VACUUM FULL is not counted).
-- last_autovacuum: last automatic VACUUM.
-- last_analyze / last_autoanalyze: last manual / automatic refresh of the
-- planner's table statistics; ANALYZE does not reclaim dead tuple space.
-- NULL timestamps mean no corresponding event is recorded in these stats;
-- they do not prove the table has never been maintained.
-- Highest estimated dead tuple counts appear first, not necessarily the
-- tables wasting the most disk space (row sizes and reclaimability vary).

SELECT
    schemaname,
    relname,
    n_live_tup,
    n_dead_tup,
    last_vacuum,
    last_autovacuum,
    last_analyze,
    last_autoanalyze
FROM pg_stat_user_tables
ORDER BY n_dead_tup DESC;

-- How close is each table to an UPDATE/DELETE-triggered autovacuum?
-- PostgreSQL does not expose a scheduled "next vacuum at" timestamp.
-- Do not calculate last_autovacuum + autovacuum_naptime: work is triggered
-- by table statistics and age, not by a fixed per-table timer.
--
-- This query uses pg_class.reltuples (the row estimate used for the trigger),
-- honors per-table overrides, and applies the maximum threshold if supported.
-- A missing maximum setting on older versions, or -1, means no cap.
-- Temporary tables and storage-free partitioned parents are excluded.
-- additional_dead_tuples_needed estimates how many more dead tuples would
-- exceed the trigger if the row estimate and settings stayed unchanged.
-- "Eligible" does not mean running: workers, locks, and workload affect timing.
-- Insert-based and ID-wraparound triggers are not evaluated here; a table
-- below this trigger (or with ordinary autovacuum disabled) may still be
-- vacuumed for those reasons, with wraparound protection overriding disablement.
WITH effective_settings AS (
    SELECT
        s.schemaname,
        s.relname,
        s.n_dead_tup,
        c.reltuples AS estimated_rows,
        current_setting('autovacuum')::boolean
            AND current_setting('track_counts')::boolean
            AND COALESCE(
                (o.options ->> 'autovacuum_enabled')::boolean, true
            ) AS autovacuum_enabled,
        COALESCE(
            (o.options ->> 'autovacuum_vacuum_threshold')::numeric,
            current_setting('autovacuum_vacuum_threshold')::numeric
        ) AS base_threshold,
        COALESCE(
            (o.options ->> 'autovacuum_vacuum_scale_factor')::numeric,
            current_setting('autovacuum_vacuum_scale_factor')::numeric
        ) AS scale_factor,
        COALESCE(
            (o.options ->> 'autovacuum_vacuum_max_threshold')::numeric,
            current_setting('autovacuum_vacuum_max_threshold', true)::numeric
        ) AS max_threshold
    FROM pg_stat_user_tables AS s
    JOIN pg_class AS c ON c.oid = s.relid
    CROSS JOIN LATERAL (
        SELECT jsonb_object_agg(option_name, option_value) AS options
        FROM pg_options_to_table(c.reloptions)
    ) AS o
    WHERE c.relkind IN ('r', 'm')
        AND c.relpersistence <> 't'
),
vacuum_triggers AS (
    SELECT
        *,
        CASE
            WHEN estimated_rows >= 0 THEN LEAST(
                base_threshold + scale_factor * estimated_rows::numeric,
                NULLIF(max_threshold, -1)
            )
        END AS dead_tuple_trigger
    FROM effective_settings
)
SELECT
    schemaname,
    relname,
    estimated_rows,
    n_dead_tup,
    dead_tuple_trigger,
    CASE
        WHEN dead_tuple_trigger IS NOT NULL THEN
            GREATEST(FLOOR(dead_tuple_trigger) + 1 - n_dead_tup, 0)
    END AS additional_dead_tuples_needed,
    CASE
        WHEN NOT autovacuum_enabled THEN 'Ordinary autovacuum disabled'
        WHEN dead_tuple_trigger IS NULL THEN 'Row estimate not available yet'
        WHEN n_dead_tup > dead_tuple_trigger THEN 'Eligible by dead-tuple trigger'
        ELSE 'Below dead-tuple trigger'
    END AS autovacuum_status
FROM vacuum_triggers
ORDER BY n_dead_tup DESC;