\ir 00-demo-data.sql

-- First page: no cursor yet.
SELECT id, item_name
FROM pagination_demo
ORDER BY id
LIMIT 100;

-- Next page deep in the result: 90000 is an example last ID from a previous
-- page. In an app, bind the actual last ID as $1 and reuse the same filters.
-- Use a strict > so the previous page's last row is not returned again.
SELECT id, item_name
FROM pagination_demo
WHERE id > 90000
ORDER BY id
LIMIT 100;

-- Works with UUID PKs too: bind a UUID and compare with > for ascending
-- order, or use < with ORDER BY id DESC. Random UUID order is not time order.
-- An indexed seek does not require contiguous IDs, but it cannot jump to a
-- page number without a boundary. Separate requests are not one snapshot:
-- rows newly inserted behind the cursor won't appear in that traversal.
