SELECT p.category,
       round(sum(f.amount) FILTER (WHERE s.channel = 'store') / 1e6, 1) AS store_mio_kr,
       round(sum(f.amount) FILTER (WHERE s.channel = 'web')   / 1e6, 1) AS web_mio_kr,
       round(sum(f.amount) / 1e6, 1)                                    AS total_mio_kr,
       round(100 * sum(f.amount) FILTER (WHERE s.channel = 'web') / sum(f.amount), 1) AS web_pct
FROM dw.fact_sales f
JOIN dw.dim_date d    USING (date_key)
JOIN dw.dim_product p USING (product_key)
JOIN dw.dim_store s   USING (store_key)
WHERE d.year = 2025                       -- the slice
GROUP BY p.category
ORDER BY total_mio_kr DESC;