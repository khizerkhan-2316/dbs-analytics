-- q10_materialized_view.sql
-- Precomputation with a materialized view (ch11 slides 32 to 33).
-- The cube from Q7 is computed twice: once from fact_sales and once from the
-- materialized view dw.mv_sales_by_product_attr (built in 05_materialized_views.sql).
-- Timing, result equality, storage and refresh cost are compared.

\timing on

\echo '--- A. Q7 cube computed from fact_sales ---'
SELECT count(*) AS cube_rows, sum(items) FILTER (WHERE g = 7) AS grand_total
FROM (
    SELECT GROUPING(p.item_type, p.color, p.size) AS g, sum(f.quantity) AS items
    FROM dw.fact_sales f
    JOIN dw.dim_product p USING (product_key)
    WHERE p.category = 'Clothing'
    GROUP BY CUBE (p.item_type, p.color, p.size)
) a;

\echo '--- B. Same cube computed from the materialized view ---'
SELECT count(*) AS cube_rows, sum(items) FILTER (WHERE g = 7) AS grand_total
FROM (
    SELECT GROUPING(item_type, color, size) AS g, sum(items) AS items
    FROM dw.mv_sales_by_product_attr
    WHERE category = 'Clothing'
    GROUP BY CUBE (item_type, color, size)
) b;

\timing off

\echo '--- C. Do A and B give exactly the same rows? (0 = yes) ---'
SELECT count(*) AS differing_rows
FROM (
    (SELECT p.item_type, p.color, p.size, sum(f.quantity) AS items
       FROM dw.fact_sales f JOIN dw.dim_product p USING (product_key)
      WHERE p.category = 'Clothing'
      GROUP BY CUBE (p.item_type, p.color, p.size)
     EXCEPT
     SELECT item_type, color, size, sum(items)
       FROM dw.mv_sales_by_product_attr
      WHERE category = 'Clothing'
      GROUP BY CUBE (item_type, color, size))
    UNION ALL
    (SELECT item_type, color, size, sum(items)
       FROM dw.mv_sales_by_product_attr
      WHERE category = 'Clothing'
      GROUP BY CUBE (item_type, color, size)
     EXCEPT
     SELECT p.item_type, p.color, p.size, sum(f.quantity)
       FROM dw.fact_sales f JOIN dw.dim_product p USING (product_key)
      WHERE p.category = 'Clothing'
      GROUP BY CUBE (p.item_type, p.color, p.size))
) diff;

\echo '--- D. Storage: rows and size on disk ---'
SELECT 'dw.fact_sales' AS relation,
       (SELECT count(*) FROM dw.fact_sales) AS rows,
       pg_size_pretty(pg_total_relation_size('dw.fact_sales')) AS size
UNION ALL
SELECT 'dw.mv_sales_by_product_attr',
       (SELECT count(*) FROM dw.mv_sales_by_product_attr),
       pg_size_pretty(pg_total_relation_size('dw.mv_sales_by_product_attr'));

\echo '--- E. Cost of keeping the view up to date ---'
\timing on
REFRESH MATERIALIZED VIEW dw.mv_sales_by_product_attr;
\timing off