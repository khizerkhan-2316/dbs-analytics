-- q01_crosstab.sql
-- Cross-tab (ch11 slide 19): number of clothing items sold, by item type and color.
-- PostgreSQL has no PIVOT keyword (slide 26), so each column is an aggregate with FILTER.

SELECT p.item_type,
       sum(f.quantity) FILTER (WHERE p.color = 'dark')   AS dark,
       sum(f.quantity) FILTER (WHERE p.color = 'pastel') AS pastel,
       sum(f.quantity) FILTER (WHERE p.color = 'white')  AS white,
       sum(f.quantity) FILTER (WHERE p.color = 'black')  AS black,
       sum(f.quantity) FILTER (WHERE p.color = 'red')    AS red,
       sum(f.quantity) FILTER (WHERE p.color = 'blue')   AS blue
FROM dw.fact_sales f
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Clothing'
GROUP BY p.item_type
ORDER BY p.item_type;