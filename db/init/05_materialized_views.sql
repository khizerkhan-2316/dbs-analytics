-- 05_materialized_views.sql
-- Precomputed aggregates (ch11 slides 32 to 33).
--
-- Instead of precomputing every grouping of a cube, one aggregate is stored at a
-- fine level: sales per category, item type, color and size. Coarser groupings
-- (per color, per size, the whole cube) can then be computed from these few
-- hundred rows instead of from the ~900 000 rows in fact_sales.
--
-- A materialized view stores the result of its query on disk. It does not update
-- itself: after new data is loaded it must be refreshed with
--   REFRESH MATERIALIZED VIEW dw.mv_sales_by_product_attr;

DROP MATERIALIZED VIEW IF EXISTS dw.mv_sales_by_product_attr;

CREATE MATERIALIZED VIEW dw.mv_sales_by_product_attr AS
SELECT p.category,
       p.item_type,
       p.color,
       p.size,
       sum(f.quantity) AS items,
       sum(f.amount)   AS revenue,
       count(*)        AS sales_lines
FROM dw.fact_sales f
JOIN dw.dim_product p USING (product_key)
GROUP BY p.category, p.item_type, p.color, p.size;

ANALYZE dw.mv_sales_by_product_attr;