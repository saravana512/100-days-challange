\ir 00-demo-data.sql

-- The queries below simulate two workers. In production, run each assigned
-- range on a separate connection against the same persistent source table;
-- a temporary table is visible only in the connection that created it.
--
-- Use half-open ranges [lower, upper). Worker A excludes 90101, so only
-- worker B owns that boundary. Gaps in IDs do not cause overlap.

-- Worker A
SELECT id, item_name
FROM pagination_demo
WHERE id >= 90001 AND id < 90101
ORDER BY id;

-- Worker B
SELECT id, item_name
FROM pagination_demo
WHERE id >= 90101 AND id < 90201
ORDER BY id;

-- Pick boundaries that cover the input once. Equal-width ranges can have
-- uneven row counts. If a range is large, keyset-page or stream within it.
-- Parallel workers normally see separate snapshots. For a consistent export
-- of changing data, coordinate a shared PostgreSQL snapshot or a fixed
-- source. Merge in range order only if globally sorted output is required.
