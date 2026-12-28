\ir 00-demo-data.sql

-- ORDER BY a unique key so rows have a deterministic position.
-- Offset = (one-based page number - 1) * page size.
SELECT id, item_name
FROM pagination_demo
ORDER BY id
LIMIT 100 OFFSET 0;

-- Page 901: the index may avoid a sort, but PostgreSQL still has to skip
-- 90,000 qualifying rows before it returns the next 100.
SELECT id, item_name
FROM pagination_demo
ORDER BY id
LIMIT 100 OFFSET 90000;

-- Use for small results or shallow page-number navigation. Inserts or deletes
-- before the offset between requests can shift rows, causing repeats or gaps.
