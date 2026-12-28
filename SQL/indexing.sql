-- ============================================================================
-- PostgreSQL indexes: concepts, practical examples, and query tuning
-- ============================================================================
-- An index is a separate data structure that helps PostgreSQL find rows without
-- scanning every row in a table. Indexes can also provide sorted output and
-- enforce constraints such as PRIMARY KEY and UNIQUE.
--
-- Trade-off: indexes use disk and memory, and INSERT/UPDATE/DELETE must maintain
-- them. Add indexes to support measured queries, not simply to every column.
--
-- This lesson uses a TEMP table, so its sample data and indexes disappear when
-- the database session ends. The one-million-row insert can take time; change
-- generate_series(1, 1000000) to generate_series(1, 100000) for a smaller demo.
-- Run the statements in a PostgreSQL session, preferably a scratch database.


-- 1. Build a session-local data set
-- ---------------------------------------------
CREATE TEMP TABLE indexing_demo (
    id         BIGINT PRIMARY KEY,
    email      TEXT NOT NULL,
    status     TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    metadata   JSONB NOT NULL,
    tags       TEXT[] NOT NULL
);

INSERT INTO indexing_demo (id, email, status, created_at, metadata, tags)
SELECT
    g.id,
    'user-' || g.id || '@example.com',
    CASE WHEN g.id % 10 = 0 THEN 'active' ELSE 'inactive' END,
    TIMESTAMPTZ '2026-01-01 00:00:00+00' + g.id * INTERVAL '1 second',
    jsonb_build_object(
        'tier', CASE WHEN g.id % 100 = 0 THEN 'gold' ELSE 'standard' END
    ),
    ARRAY[CASE WHEN g.id % 2 = 0 THEN 'engineering' ELSE 'sales' END]
FROM generate_series(1, 1000000) AS g(id);

-- ANALYZE gathers column statistics for the planner. PostgreSQL uses those
-- statistics to estimate how many rows a query will return and choose a plan.
ANALYZE indexing_demo;


-- 2. Start with a baseline and read the plan
-- ------------------------------------------
-- EXPLAIN shows the plan PostgreSQL expects to use; it does not run the query.
EXPLAIN
SELECT id, email
FROM indexing_demo
WHERE email = 'user-900000@example.com';

-- EXPLAIN ANALYZE runs the query and reports actual timing and row counts.
-- BUFFERS reports cache hits and disk reads. ANALYZE executes the statement,
-- so use care with statements that modify data or have side effects.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email
FROM indexing_demo
WHERE email = 'user-900000@example.com';

-- The primary key already created a unique B-tree index on id. PostgreSQL can
-- use it for equality, range comparisons, and ordered scans:
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email
FROM indexing_demo
WHERE id BETWEEN 900000 AND 900009
ORDER BY id;

-- An index scan is not automatically faster. For a query returning a large
-- fraction of a table, reading the table sequentially may cost less. Plans
-- vary with table size, statistics, cache state, and PostgreSQL version.


-- 3. B-tree: the general-purpose default
-- --------------------------------------
-- B-tree is the default index type and is suitable for equality, ranges,
-- comparisons, and ORDER BY on ordinary scalar values.
CREATE INDEX indexing_demo_email_idx
    ON indexing_demo (email) INCLUDE (status);

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email
FROM indexing_demo
WHERE email = 'user-900000@example.com';

-- An index can also support ordering. This index may help queries that filter
-- or sort by created_at; whether it is chosen depends on the query and data.
CREATE INDEX indexing_demo_created_at_idx ON indexing_demo (created_at);

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at
FROM indexing_demo
WHERE created_at >= TIMESTAMPTZ '2026-01-12 00:00:00+00'
ORDER BY created_at
LIMIT 20;


-- 4. Multicolumn indexes: order and leftmost-prefix behavior
-- ----------------------------------------------------------
-- Put columns commonly constrained by equality first, followed by range or
-- ordering columns. Column order matters: (status, created_at) is not the
-- same index as (created_at, status).
CREATE INDEX indexing_demo_status_created_idx
    ON indexing_demo (status ASC, created_at DESC);

-- This query can use both index keys: status is equality-constrained and
-- created_at is used for the range and requested order.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, status, created_at
FROM indexing_demo
WHERE status = 'active'
  AND created_at >= TIMESTAMPTZ '2026-01-12 00:00:00+00'
ORDER BY created_at DESC
LIMIT 20;

-- The same index can generally help a query on its leading status column:
SELECT id
FROM indexing_demo
WHERE status = 'active';

-- It usually cannot efficiently seek directly on created_at alone because
-- status is the leading key. Add a separate created_at index only if measured
-- queries need it (the single-column index above is included for comparison).

-- B-tree indexes can be scanned backward. The index above supports
-- status ASC, created_at DESC and, scanned backward, status DESC, created_at
-- ASC. It does not directly provide every possible combination of directions.


-- 5. Covering indexes with INCLUDE
-- --------------------------------
-- The email index created above includes status. INCLUDE stores non-key
-- columns in the index and can allow an index-only scan when the query needs
-- only included/key columns and visibility-map state lets PostgreSQL avoid
-- checking the table. Included columns do not help filtering or sorting.

EXPLAIN (ANALYZE, BUFFERS)
SELECT status
FROM indexing_demo
WHERE email = 'user-900000@example.com';


-- 6. Partial indexes: index only the rows of interest
-- ----------------------------------------------------
-- A partial index can be smaller and cheaper to maintain when queries
-- repeatedly target a subset. The query predicate must imply the index
-- predicate for PostgreSQL to use it.
CREATE INDEX indexing_demo_active_created_idx
    ON indexing_demo (created_at DESC)
    WHERE status = 'active';

EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at
FROM indexing_demo
WHERE status = 'active'
ORDER BY created_at DESC
LIMIT 20;

-- A query for inactive rows cannot use this partial index to find those rows.


-- 7. Expression indexes: index the expression used by the query
-- --------------------------------------------------------------
-- Without a matching expression index, wrapping an indexed value in a function
-- often prevents using a plain index on that value.
CREATE INDEX indexing_demo_lower_email_idx
    ON indexing_demo (lower(email));

SELECT id, email
FROM indexing_demo
WHERE lower(email) = lower('USER-900000@EXAMPLE.COM');

-- Keep the query expression consistent with the indexed expression. An
-- expression index has storage and write costs just like a regular index.


-- 8. Other index types: choose by operator and data shape
-- -------------------------------------------------------
-- B-tree is the right starting point for most scalar lookups. Other index
-- types are useful for specific operators and require suitable operator classes.

-- GIN is useful for membership/containment searches in arrays, JSONB, and
-- full-text search. It can be larger and more expensive to update than B-tree.
CREATE INDEX indexing_demo_tags_gin_idx
    ON indexing_demo USING GIN (tags);

SELECT id
FROM indexing_demo
WHERE tags @> ARRAY['engineering'];

CREATE INDEX indexing_demo_metadata_gin_idx
    ON indexing_demo USING GIN (metadata);

SELECT id
FROM indexing_demo
WHERE metadata @> '{"tier":"gold"}'::jsonb;

-- For JSONB workloads, a targeted expression index can be smaller than a GIN
-- index over the whole document. Choose based on the operators in real queries:
CREATE INDEX indexing_demo_metadata_tier_idx
    ON indexing_demo ((metadata ->> 'tier'));

SELECT id
FROM indexing_demo
WHERE metadata ->> 'tier' = 'gold';

-- GiST supports operator families such as geometric, range, and some
-- full-text/spatial operations. The exact operators and extensions matter.
-- Example shape only (requires a range column and a matching GiST operator):
-- CREATE INDEX reservations_during_gist_idx
--     ON reservations USING GIST (during);
-- SELECT * FROM reservations WHERE during && tstzrange(:start_at, :end_at);

-- BRIN stores summaries for physical block ranges. It is compact and can be
-- effective on very large tables when values correlate with physical row order
-- (often append-oriented timestamps). It is not a substitute for B-tree on
-- selective point lookups.
CREATE INDEX indexing_demo_created_at_brin_idx
    ON indexing_demo USING BRIN (created_at);

-- Hash is for equality comparisons only. B-tree is usually a more versatile
-- default, so use hash only after checking the workload and plans.
-- CREATE INDEX some_table_value_hash_idx
--     ON some_table USING HASH (value);


-- 9. Unique indexes and constraints
-- ----------------------------------
-- A PRIMARY KEY or UNIQUE constraint automatically creates a unique B-tree
-- index. Do not create a duplicate index for the same key columns.
-- A unique index can also enforce uniqueness for an expression or a subset:
-- CREATE UNIQUE INDEX users_lower_email_unique_idx
--     ON users (lower(email));
--
-- CREATE UNIQUE INDEX one_active_subscription_per_user_idx
--     ON subscriptions (user_id)
--     WHERE status = 'active';


-- 10. Pagination: OFFSET versus keyset (seek) pagination
-- -------------------------------------------------------
-- OFFSET is simple and useful for shallow pages, but the server still has to
-- walk past skipped rows. Work generally grows with the offset.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email
FROM indexing_demo
ORDER BY id
LIMIT 10 OFFSET 900000;

-- Keyset pagination resumes after the last key from the previous page. The
-- unique id gives a stable, indexed cursor and avoids counting skipped rows.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, email
FROM indexing_demo
WHERE id > 900000
ORDER BY id
LIMIT 10;

-- For a non-unique sort key, include a unique tie-breaker in both the order and
-- cursor. This avoids missing or repeating rows that share created_at.
CREATE INDEX indexing_demo_created_id_desc_idx
    ON indexing_demo (created_at DESC, id DESC);

-- First page:
SELECT id, email, created_at
FROM indexing_demo
ORDER BY created_at DESC, id DESC
LIMIT 10;

-- Next page: replace the example cursor with the last row returned previously.
-- The row comparison follows the same descending sort order: values less than
-- the cursor come later in DESC order.
SELECT id, email, created_at
FROM indexing_demo
WHERE (created_at, id) < (
    TIMESTAMPTZ '2026-01-11 10:00:00+00',
    900000
)
ORDER BY created_at DESC, id DESC
LIMIT 10;

-- Keyset pagination is fast for sequential navigation but does not naturally
-- support jumping directly to an arbitrary page number. Cursor values should
-- come from the last row of the previous page, not be guessed from an offset.


-- UUID primary keys: point lookups and chronological pagination
-- ------------------------------------------------------------
-- PRIMARY KEY automatically creates a unique B-tree index on the native UUID
-- column. Do not create a second index on id. gen_random_uuid() generates
-- random version 4 UUIDs and is built in on PostgreSQL 13+.
CREATE TEMP TABLE indexing_uuid_demo (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Seed a known ID for lookups, then give groups of rows the same timestamp
-- so pagination demonstrates why a tie-breaker matters.
INSERT INTO indexing_uuid_demo (id, created_at)
VALUES (
    UUID '550e8400-e29b-41d4-a716-446655440000',
    TIMESTAMPTZ '2026-01-01 00:00:00+00'
);

INSERT INTO indexing_uuid_demo (created_at)
SELECT TIMESTAMPTZ '2026-01-01 00:00:00+00'
       + ((g.n - 1) / 4) * INTERVAL '1 second'
FROM generate_series(1, 10000) AS g(n);

ANALYZE indexing_uuid_demo;

-- Look for an Index Cond on id. Bind UUID parameters (or cast the parameter),
-- rather than casting the indexed column to text.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at
FROM indexing_uuid_demo
WHERE id = UUID '550e8400-e29b-41d4-a716-446655440000';

-- The same primary-key index supports a range and ORDER BY id. This pages
-- in UUID sort order, not creation order: UUIDv4 values are random.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at
FROM indexing_uuid_demo
WHERE id > UUID '550e8400-e29b-41d4-a716-446655440000'
ORDER BY id
LIMIT 10;

-- For newest-first pagination, index the actual sort keys. UUID is used only
-- to break ties between rows with the same timestamp.
CREATE INDEX indexing_uuid_demo_created_id_idx
    ON indexing_uuid_demo (created_at DESC, id DESC);

SELECT id, created_at
FROM indexing_uuid_demo
ORDER BY created_at DESC, id DESC
LIMIT 10;

-- For page two, the subquery gets the last row of page one. In an app, reuse
-- that row's values instead: WHERE (created_at, id) < ($1::timestamptz, $2::uuid).
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, created_at
FROM indexing_uuid_demo
WHERE (created_at, id) < (
    SELECT created_at, id
    FROM indexing_uuid_demo
    ORDER BY created_at DESC, id DESC
    LIMIT 1 OFFSET 9
)
ORDER BY created_at DESC, id DESC
LIMIT 10;

-- UUID keys use 16 bytes versus 8 for BIGINT. Random UUIDv4 inserts are
-- spread across the B-tree, with less write locality than sequential BIGINT
-- keys. Use UUIDs when independent ID generation matters; benchmark both if
-- index size or write throughput is important.


-- UUID primary key only (no created_at or other date column)
-- -----------------------------------------------------------
-- Option A: keyset pagination on the primary key itself (works for any UUID).
-- Uses only the PK index and gives a stable, complete traversal with no
-- duplicates or gaps, which is useful for exports, batch jobs, and syncs.
-- With random UUIDv4 values, the order is NOT creation order.
--
--   First page:  SELECT * FROM t ORDER BY id LIMIT 10;
--   Next page:   SELECT * FROM t WHERE id > $1::uuid ORDER BY id LIMIT 10;
--                ($1 = id of the last row on the previous page)
--
-- Option B: time-ordered UUIDv7 keys. Their first 48 bits are a Unix timestamp
-- in milliseconds, so ORDER BY id approximately follows creation order with
-- no extra column or index. PostgreSQL 18+ provides uuidv7() and
-- uuid_extract_timestamp(); older versions can use the function below.
-- Ordering within the same millisecond is random, and IDs from different
-- servers depend on clock accuracy, so this is approximate creation order.
CREATE FUNCTION pg_temp.uuid_generate_v7() RETURNS uuid
LANGUAGE sql VOLATILE AS $$
    -- Replace the first 6 bytes of a random UUID with epoch milliseconds,
    -- then change the version nibble from 4 (0100) to 7 (0111).
    SELECT encode(
        set_bit(
            set_bit(
                overlay(uuid_send(gen_random_uuid())
                        PLACING substring(int8send(floor(extract(epoch FROM clock_timestamp()) * 1000)::bigint) FROM 3)
                        FROM 1 FOR 6),
                52, 1),
            53, 1),
        'hex')::uuid
$$;

CREATE TEMP TABLE indexing_uuid_only_demo (
    id   UUID PRIMARY KEY DEFAULT pg_temp.uuid_generate_v7(),
    name TEXT NOT NULL
);

INSERT INTO indexing_uuid_only_demo (name)
SELECT 'Employee ' || g.n
FROM generate_series(1, 10000) AS g(n);

ANALYZE indexing_uuid_only_demo;

-- Newest-first pagination using only the PK index. PostgreSQL can scan the
-- B-tree backward, so ORDER BY id DESC needs no extra index.
SELECT id, name
FROM indexing_uuid_only_demo
ORDER BY id DESC
LIMIT 10;

-- Next page: pass the last id from the previous page as a uuid parameter.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name
FROM indexing_uuid_only_demo
WHERE id < (
    SELECT id FROM indexing_uuid_only_demo ORDER BY id DESC LIMIT 1 OFFSET 9
)
ORDER BY id DESC
LIMIT 10;

-- Read the embedded creation time (on PostgreSQL 18+, uuid_extract_timestamp(id)).
SELECT
    id,
    to_timestamp(
        ('x' || substr(replace(id::text, '-', ''), 1, 12))::bit(48)::bigint / 1000.0
    ) AS created_at_from_uuid
FROM indexing_uuid_only_demo
ORDER BY id DESC
LIMIT 5;

-- Date-range filters can also use the PK index by converting the boundary to
-- the smallest UUIDv7 for that millisecond. This finds rows created on or
-- after 2026-01-01; the zero-filled suffix includes all random bits.
SELECT count(*)
FROM indexing_uuid_only_demo
WHERE id >= (
    lpad(to_hex((extract(epoch FROM TIMESTAMPTZ '2026-01-01 00:00:00+00') * 1000)::bigint), 12, '0')
    || '70000000000000000000'
)::uuid;

-- Option C: if you need exact or reliable creation order, store it. You can
-- add a timestamp or a BIGINT identity column and index it with the id
-- tie-breaker:
--   ALTER TABLE t ADD COLUMN created_at timestamptz NOT NULL DEFAULT now();
--   CREATE INDEX t_created_id_idx ON t (created_at DESC, id DESC);
-- Existing rows get one shared timestamp, so their true historical order is
-- unknown. The id tie-breaker still makes pagination stable. Adding an identity
-- column rewrites the table and numbers existing rows in no guaranteed order.
--
-- Avoid ctid or xmin for ordering or pagination. These are internal row
-- locations and transaction IDs that change on UPDATE, VACUUM FULL, and
-- transaction ID wraparound.


-- 11. Make predicates index-friendly
-- -----------------------------------
-- A normal B-tree index is generally usable for equality/range predicates such
-- as: column = value, column >= value, and column BETWEEN low AND high.
--
-- Avoid changing the indexed column's type or applying a function unless a
-- matching expression index exists. Prefer comparing values of the same type.
-- A leading wildcard such as LIKE '%term' is not a normal B-tree prefix search;
-- consider trigram GIN/GiST indexes (pg_trgm extension) for substring search.
--
-- For OR predicates, PostgreSQL may combine indexes with a bitmap plan, but a
-- rewrite as UNION ALL is not automatically faster and can change duplicate
-- behavior. Compare plans and preserve the intended result semantics.


-- 12. Practical tuning and index maintenance
-- -------------------------------------------
-- * Use EXPLAIN (ANALYZE, BUFFERS) with representative parameters and data.
-- * Compare actual rows with estimated rows; large differences can indicate
--   stale statistics or skew. ANALYZE refreshes statistics.
-- * Check execution time and shared hit/read blocks across repeated runs.
--   The first run may read from disk; later runs may benefit from cache.
-- * Inspect pg_stat_user_indexes over time, but remember statistics reset and
--   low scan counts do not by themselves prove an index is safe to remove.
-- * Avoid redundant indexes: a wider index may overlap a narrower one, but
--   verify all query patterns before removing anything.
-- * Monitor index size, write latency, and vacuum/analyze activity in addition
--   to read-query latency.

SELECT
    indexrelname AS index_name,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes
WHERE relname = 'indexing_demo'
ORDER BY idx_scan DESC;

-- For production tables, CREATE INDEX CONCURRENTLY reduces blocking of writes,
-- but takes longer, performs more work, and cannot run inside a transaction
-- block. Use it when availability requires it; ordinary CREATE INDEX is often
-- simpler for a maintenance window or a new/empty table.
-- CREATE INDEX CONCURRENTLY users_created_at_idx ON users (created_at);

-- To remove an index that is confirmed to be unnecessary:
-- DROP INDEX indexing_demo_email_idx;
-- Do not drop indexes based only on one short observation of idx_scan.
