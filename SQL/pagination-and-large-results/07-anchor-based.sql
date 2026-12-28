\ir 00-demo-data.sql

-- Precompute the first ID on each page for a fixed result, order and page
-- size (100). This build reads the full result once. The anchor table is
-- small relative to the source: one row per page.
CREATE TEMP TABLE pagination_anchor (
    page_number BIGINT PRIMARY KEY,
    first_id BIGINT NOT NULL
);

INSERT INTO pagination_anchor (page_number, first_id)
SELECT (rn - 1) / 100 + 1, id
FROM (
    SELECT id, row_number() OVER (ORDER BY id) AS rn
    FROM pagination_demo
) AS numbered
WHERE (rn - 1) % 100 = 0;

ANALYZE pagination_anchor;

-- Jump to page 901: look up its anchor, then seek into the source by ID.
-- Use >= because the anchor belongs on this page. A missing anchor gives
-- NULL from the scalar subquery and no result rows.
SELECT id, item_name
FROM pagination_demo
WHERE id >= (
    SELECT first_id FROM pagination_anchor WHERE page_number = 901
)
ORDER BY id
LIMIT 100;

-- Reuse anchors across many requests (e.g. store them for an immutable or
-- versioned result). Changes to rows, filters, sort order or page size can
-- invalidate page numbers. Rebuild/version the anchors with the result;
-- building them for each request defeats the purpose.
