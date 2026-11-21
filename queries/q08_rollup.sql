-- q08_rollup.sql
-- ROLLUP on a hierarchy (ch11 slides 30 to 31).
-- Revenue by year, quarter and month with subtotals for every level of the
-- date hierarchy. With n = 3 attributes, ROLLUP produces n + 1 = 4 groupings:
-- (year, quarter, month), (year, quarter), (year) and () for the grand total.

SELECT CASE WHEN GROUPING(d.year)    = 1 THEN 'all' ELSE d.year::text          END AS year,
       CASE WHEN GROUPING(d.quarter) = 1 THEN 'all' ELSE 'Q' || d.quarter      END AS quarter,
       CASE WHEN GROUPING(d.month)   = 1 THEN 'all' ELSE lpad(d.month::text, 2, '0') END AS month,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d USING (date_key)
GROUP BY ROLLUP (d.year, d.quarter, d.month)
ORDER BY d.year NULLS LAST, d.quarter NULLS LAST, d.month NULLS LAST;

-- Compare with CUBE on the same three attributes.
SELECT 'ROLLUP' AS operator, count(*) AS result_rows
FROM (SELECT 1 FROM dw.fact_sales f JOIN dw.dim_date d USING (date_key)
      GROUP BY ROLLUP (d.year, d.quarter, d.month)) r
UNION ALL
SELECT 'CUBE', count(*)
FROM (SELECT 1 FROM dw.fact_sales f JOIN dw.dim_date d USING (date_key)
      GROUP BY CUBE (d.year, d.quarter, d.month)) c;