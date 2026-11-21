-- q02_crosstab_totals.sql
-- Cross-tab with totals (ch11 slides 19 and 29 to 31):
-- clothing items sold by item type and color, plus a total per row and a total row.
-- ROLLUP adds the total row, GROUPING() labels it 'all' instead of null.

SELECT CASE WHEN GROUPING(p.item_type) = 1 THEN 'all'
            ELSE p.item_type END                         AS item_type,
       sum(f.quantity) FILTER (WHERE p.color = 'dark')   AS dark,
       sum(f.quantity) FILTER (WHERE p.color = 'pastel') AS pastel,
       sum(f.quantity) FILTER (WHERE p.color = 'white')  AS white,
       sum(f.quantity) FILTER (WHERE p.color = 'black')  AS black,
       sum(f.quantity) FILTER (WHERE p.color = 'red')    AS red,
       sum(f.quantity) FILTER (WHERE p.color = 'blue')   AS blue,
       sum(f.quantity)                                   AS total
FROM dw.fact_sales f
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Clothing'
GROUP BY ROLLUP (p.item_type)
ORDER BY GROUPING(p.item_type), p.item_type;