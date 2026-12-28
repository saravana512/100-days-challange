\ir 00-demo-data.sql

-- From the repository root, save only CSV output with psql's quiet mode:
-- psql -X -q -v ON_ERROR_STOP=1 -d your_scratch_database \
--   -f SQL/pagination-and-large-results/06-copy-export.sql > items.csv
--
-- STDOUT sends the data to the client; no server-side file path or special
-- file-write privileges are needed. Only sort if the consumer needs order.
-- Remove the WHERE clause to export the full data set.
COPY (
    SELECT id, item_name
    FROM pagination_demo
    WHERE id <= 1000
    ORDER BY id
) TO STDOUT WITH (FORMAT csv, HEADER true);

-- To import, use COPY FROM STDIN or psql \copy with a matching target schema
-- and explicit column list. Check the export command's exit status: a
-- failed export can leave a partial file. COPY is for bulk transfer, not
-- interactive pages.
