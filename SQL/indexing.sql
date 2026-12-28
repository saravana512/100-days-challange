Simplified B-tree execution illustration
PostgreSQL can seek to the required key using the B-tree index and continue scanning from that position.
5. Practical experiment in PostgreSQL
Let's create a test table containing 1 million records.

Step 1: Create table
CREATE TABLE pagination_test (
    id BIGSERIAL PRIMARY KEY,
    name TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);


Step 2: Insert 1 million records
INSERT INTO pagination_test (name)
SELECT 'Employee ' || i
FROM generate_series(1, 1000000) AS i;


Step 3: Update statistics
VACUUM ANALYZE pagination_test;


Step 4: Test small OFFSET
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM pagination_test
ORDER BY id
LIMIT 10 OFFSET 0;


Step 5: Test large OFFSET
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM pagination_test
ORDER BY id
LIMIT 10 OFFSET 900000;


Expected execution plan structure:
Limit (actual rows=10 loops=1)
  -> Index Scan using pagination_test_pkey
     on pagination_test
     (actual rows=900010 loops=1)


Step 6: Test keyset pagination
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM pagination_test
WHERE id > 900000
ORDER BY id
LIMIT 10;


Expected execution plan structure:
Limit (actual rows=10 loops=1)
  -> Index Scan using pagination_test_pkey
     on pagination_test
     (actual rows=10 loops=1)

     Index Cond: (id > 900000)


Compare the following metrics in your execution plans:
- Execution Time
- Actual Rows
- Shared Hit Blocks
- Shared Read Blocks
- Index Condition




CREATE TABLE employees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

SELECT *
FROM employees
ORDER BY id ASC
LIMIT 10;


SELECT *
FROM employees
WHERE id > '550e8400-e29b-41d4-a716-446655440000'
ORDER BY id ASC
LIMIT 10;


CREATE INDEX idx_employees_created_id
ON employees (created_at DESC, id DESC);


SELECT *
FROM employees
ORDER BY created_at DESC, id DESC
LIMIT 10;


SELECT *
FROM employees
WHERE (created_at, id) < (
    '2026-12-28 10:30:00+05:30'::timestamptz,
    '550e8400-e29b-41d4-a716-446655440000'::uuid
)
ORDER BY created_at DESC, id DESC
LIMIT 10;