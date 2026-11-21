-- q11_association_rules.sql
-- Association rules (ch11 slides 50 to 51): "customers who buy A also buy B".
-- Each completed order is one transaction. For a rule A => B:
--   support(A => B)    = orders containing both A and B / all orders
--   confidence(A => B) = orders containing both A and B / orders containing A
-- Only rules above a minimum support are kept, as on the slides.

WITH basket AS (                  -- one row per (order, product), duplicates removed
    SELECT DISTINCT f.order_id, f.product_key
    FROM dw.fact_sales f
),
n_orders AS (
    SELECT count(DISTINCT order_id) AS n FROM basket
),
item_count AS (                   -- in how many orders each product appears
    SELECT product_key, count(*) AS orders_with_item
    FROM basket
    GROUP BY product_key
),
pair_count AS (                   -- in how many orders each pair appears together
    SELECT a.product_key AS a_key, b.product_key AS b_key, count(*) AS orders_with_both
    FROM basket a
    JOIN basket b ON a.order_id = b.order_id AND a.product_key <> b.product_key
    GROUP BY a.product_key, b.product_key
)
SELECT pa.name                                                 AS if_bought,
       pb.name                                                 AS then_also,
       pc.orders_with_both,
       round(100.0 * pc.orders_with_both / n.n, 2)             AS support_pct,
       round(100.0 * pc.orders_with_both / ic.orders_with_item, 1) AS confidence_pct
FROM pair_count pc
JOIN item_count ic     ON ic.product_key = pc.a_key
JOIN dw.dim_product pa ON pa.product_key = pc.a_key
JOIN dw.dim_product pb ON pb.product_key = pc.b_key
CROSS JOIN n_orders n
WHERE 100.0 * pc.orders_with_both / n.n >= 0.2            -- minimum support: 0.2 % of orders
ORDER BY confidence_pct DESC
LIMIT 15;