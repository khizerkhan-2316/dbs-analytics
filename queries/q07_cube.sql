-- q07_cube.sql
-- Data cube with CUBE (ch11 slides 20, 24, 27 to 28).
-- Clothing items sold, grouped by every combination of item type, color and size.
-- With n = 3 attributes, CUBE produces 2^3 = 8 groupings.
-- GROUPING() is used to show 'all' instead of null (slides 29 to 31).

SELECT CASE WHEN GROUPING(p.item_type) = 1 THEN 'all' ELSE p.item_type END AS item_type,
       CASE WHEN GROUPING(p.color)     = 1 THEN 'all' ELSE p.color     END AS color,
       CASE WHEN GROUPING(p.size)      = 1 THEN 'all' ELSE p.size      END AS size,
       sum(f.quantity) AS items
FROM dw.fact_sales f
JOIN dw.dim_product p USING (product_key)
WHERE p.category = 'Clothing'
GROUP BY CUBE (p.item_type, p.color, p.size)
ORDER BY GROUPING(p.item_type), GROUPING(p.color), GROUPING(p.size),
         p.item_type, p.color, p.size;

-- How many rows each of the 8 groupings produced.
SELECT grouped_by, count(*) AS groups
FROM (
    SELECT CASE WHEN GROUPING(p.item_type) = 1 THEN 'all' ELSE 'item_type' END || ', ' ||
           CASE WHEN GROUPING(p.color)     = 1 THEN 'all' ELSE 'color'     END || ', ' ||
           CASE WHEN GROUPING(p.size)      = 1 THEN 'all' ELSE 'size'      END AS grouped_by
    FROM dw.fact_sales f
    JOIN dw.dim_product p USING (product_key)
    WHERE p.category = 'Clothing'
    GROUP BY CUBE (p.item_type, p.color, p.size)
) c
GROUP BY grouped_by
ORDER BY count(*) DESC;