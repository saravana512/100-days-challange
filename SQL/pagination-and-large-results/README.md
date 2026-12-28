# PostgreSQL pagination and large result sets

Pick a technique based on how the caller consumes rows: navigating pages, processing a result incrementally, splitting work, or exporting data. These are not all interchangeable.

| Technique | Performance characteristic | Good fit |
| --- | --- | --- |
| [LIMIT + OFFSET](./01-limit-offset.sql) | Reads and discards skipped rows; deeper offsets usually cost more | Small tables, shallow pages, simple page-number navigation |
| [Keyset pagination](./02-keyset-pagination.sql) | Seeks from the last key using a matching index | REST APIs, feeds, sequential navigation |
| [Database cursor](./03-database-cursor.sql) | Fetches bounded batches from one query in one transaction | Batch jobs that need explicit fetch control |
| [Streaming](./04-streaming.sql) | Client processes batches instead of buffering the complete result | Large result processing |
| [Range-based processing](./05-range-based.sql) | Separate workers seek into non-overlapping indexed ranges | Parallel jobs, backfills |
| [COPY](./06-copy-export.sql) | Exports rows directly in a bulk format without application pagination | Data migration, bulk CSV export |
| [Anchor-based pagination](./07-anchor-based.sql) | Seeks from a precomputed page boundary; building or refreshing anchors costs work | Deep numbered pages over a stable result set |
| [ROW_NUMBER](./08-row-number.sql) | Assigns row positions; may still process many preceding rows | Analytics or results that need explicit ranks |

## Run the examples

Use `psql` with a PostgreSQL scratch database. Each example loads the same [temporary dataset](./00-demo-data.sql) in its own session; it leaves no permanent database objects. `\ir` resolves the setup file relative to the example, not to your working directory. From the repository root:

```sh
psql -X -v ON_ERROR_STOP=1 -d your_scratch_database \
  -f SQL/pagination-and-large-results/02-keyset-pagination.sql
```

Run one example at a time. Streaming prints 10,000 rows; the COPY example shows how to redirect CSV to a file. For the page-number comparisons, page size is 100 and page 901 contains IDs `90001` through `90100` in this fixed dataset. The `90000` keyset cursor is the last ID of page 900 here, not a number to calculate from an offset in production.

For SELECT examples, put `EXPLAIN (ANALYZE, BUFFERS)` before the query to inspect actual rows, index conditions, and buffers. Compare the rows consumed by the scan, not just the rows returned by `Limit`. Timings and plan choices depend on data and cache state. See the [indexing tutorial](../indexing.sql) for more examples, including UUID primary keys.
