-- q05_drill_down.sql
-- Drill-down (ch11 slides 22 to 23): move from a coarse level of a hierarchy to a
-- finer one. Date hierarchy: year -> quarter -> month. Electronics revenue in 2025.

-- Level 1: year
SELECT d.year,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d    USING (date_key)
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Electronics' AND d.year = 2025
GROUP BY d.year;

-- Level 2: drill down to quarter
SELECT d.year,
       d.quarter,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d    USING (date_key)
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Electronics' AND d.year = 2025
GROUP BY d.year, d.quarter
ORDER BY d.quarter;

-- Level 3: drill down to month
SELECT d.year,
       d.quarter,
       d.month,
       d.month_name,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d    USING (date_key)
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Electronics' AND d.year = 2025
GROUP BY d.year, d.quarter, d.month, d.month_name
ORDER BY d.month;