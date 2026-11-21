-- q09_grouping_sets.sql
-- GROUPING SETS (ch11 slide 30): choose exactly which groupings to compute.
-- One query gives a small overview of 2025 from three different angles:
--   (category, channel)   revenue per category in store and on the web
--   (region)              revenue per region, physical stores and web shops
--   (segment)             revenue per customer segment
--   ()                    the grand total
-- GROUPING() labels each row with the grouping it belongs to.

SELECT CASE
           WHEN GROUPING(p.category, s.channel) = 0 THEN 'category x channel'
           WHEN GROUPING(s.region) = 0              THEN 'region'
           WHEN GROUPING(c.segment) = 0             THEN 'segment'
           ELSE 'total'
       END                                   AS grouping,
       coalesce(p.category, s.region, c.segment, 'all') AS value,
       s.channel,
       round(sum(f.amount) / 1e6, 1)         AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d     USING (date_key)
JOIN dw.dim_product p  USING (product_key)
JOIN dw.dim_store s    USING (store_key)
JOIN dw.dim_customer c USING (customer_key)
WHERE d.year = 2025
GROUP BY GROUPING SETS (
    (p.category, s.channel),
    (s.region),
    (c.segment),
    ()
)
ORDER BY 1, 2, 3;