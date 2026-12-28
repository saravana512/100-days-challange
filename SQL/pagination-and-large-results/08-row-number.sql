\ir 00-demo-data.sql

-- Number the result in a stable order, then filter to the requested
-- positions in the outer query. Put any dataset filters inside the inner
-- query if you want ranks within the filtered set.
SELECT rn, id, item_name
FROM (
    SELECT row_number() OVER (ORDER BY id) AS rn, id, item_name
    FROM pagination_demo
) AS numbered
WHERE rn BETWEEN 90001 AND 90100
ORDER BY rn;

-- The index can help supply the window order, but row numbers still need to
-- be assigned to preceding rows. Some PostgreSQL versions can stop once rn
-- exceeds the upper bound; that still isn't a seek to row 90001.
-- Use this when row positions are part of the result. For top-N per group,
-- use PARTITION BY group_key inside OVER and filter to rn <= N outside.
