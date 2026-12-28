\ir 00-demo-data.sql

-- One query, one transaction, explicit batches. NO SCROLL means this cursor
-- is for forward reads only. Keep all commands on the same connection.
BEGIN;

DECLARE item_cursor NO SCROLL CURSOR FOR
    SELECT id, item_name
    FROM pagination_demo
    ORDER BY id;

FETCH FORWARD 100 FROM item_cursor;
FETCH FORWARD 100 FROM item_cursor;

-- This demo reads two batches. A real worker processes each fetch and
-- repeats until FETCH returns zero rows. CLOSE and end the transaction on
-- completion; roll back on errors. The cursor is not an API page token.
CLOSE item_cursor;
COMMIT;

-- A cursor bounds the number of rows transferred per fetch, not necessarily
-- the server's work or memory: a sort can still process the whole result.
-- Long-lived transactions can hold snapshots and delay vacuum cleanup.
