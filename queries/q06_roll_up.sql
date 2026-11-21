-- q06_roll_up.sql
-- Roll-up (ch11 slides 22 to 23): move from a fine level of a hierarchy to a
-- coarser one. Store hierarchy: store -> city -> region. Physical stores, 2025.

-- Level 1: store
SELECT s.region,
       s.city,
       s.name                        AS store,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d  USING (date_key)
JOIN dw.dim_store s USING (store_key)
WHERE d.year = 2025 AND s.channel = 'store'
GROUP BY s.region, s.city, s.name
ORDER BY s.region, s.city, s.name;

-- Level 2: roll up to city
SELECT s.region,
       s.city,
       count(DISTINCT s.store_key)   AS stores,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d  USING (date_key)
JOIN dw.dim_store s USING (store_key)
WHERE d.year = 2025 AND s.channel = 'store'
GROUP BY s.region, s.city
ORDER BY s.region, s.city;

-- Level 3: roll up to region
SELECT s.region,
       count(DISTINCT s.store_key)   AS stores,
       round(sum(f.amount) / 1e6, 1) AS revenue_mio_kr
FROM dw.fact_sales f
JOIN dw.dim_date d  USING (date_key)
JOIN dw.dim_store s USING (store_key)
WHERE d.year = 2025 AND s.channel = 'store'
GROUP BY s.region
ORDER BY revenue_mio_kr DESC;