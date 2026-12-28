\ir 00-demo-data.sql

-- psql FETCH_COUNT retrieves a SELECT in batches instead of buffering all
-- rows before printing. Unaligned output avoids buffering for column sizing.
-- There is one SELECT; psql handles the cursor and fetches for you.
\pset format unaligned
\pset tuples_only on
\set FETCH_COUNT 500

SELECT id, item_name
FROM pagination_demo
WHERE id <= 10000
ORDER BY id;

\unset FETCH_COUNT
\pset tuples_only off
\pset format aligned

-- In an app, use your driver's streaming or server-side cursor API and
-- process each batch before reading more. Avoid fetchall() or collecting
-- batches into a list. Check your driver's transaction and buffering rules.
-- Streaming bounds client memory, not query execution time or server work.
