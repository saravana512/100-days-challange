-- Shared setup. Run through an example with psql; the table lives only in
-- that connection. The primary key already provides a B-tree index on id.
CREATE TEMP TABLE pagination_demo (
    id BIGINT PRIMARY KEY,
    item_name TEXT NOT NULL
);

INSERT INTO pagination_demo (id, item_name)
SELECT n, 'Item ' || n
FROM generate_series(1, 100000) AS g(n);

ANALYZE pagination_demo;
