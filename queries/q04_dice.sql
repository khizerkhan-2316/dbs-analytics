-- q04_dice.sql
-- Dice (ch11 slide 21): select a sub-cube by restricting several dimensions
-- to a few values each. Here 2 regions x 2 quarters x 2 categories = 8 cells.

SELECT s.region,
       'Q' || d.quarter         AS quarter,
       p.category,
       sum(f.quantity)          AS items,
       round(sum(f.amount) / 1e6, 2) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d    USING (date_key)
JOIN dw.dim_product p USING (product_key)
JOIN dw.dim_store s   USING (store_key)
WHERE d.year = 2025
  AND d.quarter  IN (3, 4)                          -- time:     two quarters
  AND s.region   IN ('Hovedstaden', 'Midtjylland')  -- store:    two regions
  AND p.category IN ('Clothing', 'Electronics')     -- product:  two categories
GROUP BY s.region, d.quarter, p.category
ORDER BY s.region, d.quarter, p.category;