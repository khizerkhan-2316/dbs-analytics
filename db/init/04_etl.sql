-- 04_etl.sql
-- Extract from oltp, transform (clean, merge, derive), load into the star schema in dw.
-- (ch11 slides 10 to 11.)
--
-- Cleaning rules:
--   C1  Duplicate customers: rows with the same email after lower() and trim() are one
--       person. The lowest customer_id survives, and orders from the others are moved to it.
--   C2  City names: trimmed, capitalised and mapped from known aliases
--       ('Århus' -> 'Aarhus', 'Copenhagen' -> 'København', 'Ålborg' -> 'Aalborg').
--   C3  Only completed orders count as sales. Cancelled and returned orders are left out.
--   C4  Order lines with quantity <= 0 are left out.
--
-- Derived attributes:
--   D1  amount = quantity * unit_price
--   D2  customer segment from the number of completed orders:
--       occasional (0-8), regular (9-20), loyal (21+)
--   D3  dim_date is generated from the calendar, it has no source table
--
-- The script can be run again at any time. It empties dw and loads everything from scratch.

CREATE SCHEMA IF NOT EXISTS etl;
SET search_path TO dw, etl, public;

-- Rule C2: clean up a city name.
CREATE OR REPLACE FUNCTION etl.clean_city(raw text) RETURNS text
LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE lower(trim(raw))
               WHEN 'århus'      THEN 'Aarhus'
               WHEN 'copenhagen' THEN 'København'
               WHEN 'ålborg'     THEN 'Aalborg'
               ELSE initcap(trim(raw))
           END
$$;

BEGIN;

TRUNCATE dw.fact_sales, dw.dim_date, dw.dim_product, dw.dim_store, dw.dim_customer, dw.etl_log
    RESTART IDENTITY;

-- ---------------------------------------------------------------------------
-- dim_date (D3): one row per day in the period covered by the orders
-- ---------------------------------------------------------------------------
INSERT INTO dw.dim_date
SELECT to_char(d, 'YYYYMMDD')::int,
       d,
       extract(day FROM d),
       extract(isodow FROM d),
       (ARRAY['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'])
           [extract(isodow FROM d)::int],
       extract(isodow FROM d) IN (6, 7),
       extract(month FROM d),
       (ARRAY['January','February','March','April','May','June','July','August',
              'September','October','November','December'])[extract(month FROM d)::int],
       extract(quarter FROM d),
       extract(year FROM d)
FROM generate_series(
         (SELECT min(ordered_at)::date FROM oltp.orders),
         (SELECT max(ordered_at)::date FROM oltp.orders),
         interval '1 day') AS g(d0)
CROSS JOIN LATERAL (SELECT d0::date AS d) x;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'dim_date loaded', count(*), 'generated from the calendar' FROM dw.dim_date;

-- ---------------------------------------------------------------------------
-- dim_product: category name copied in (denormalisation)
-- ---------------------------------------------------------------------------
INSERT INTO dw.dim_product (product_id, name, item_type, category, color, size, list_price)
SELECT p.product_id, p.name, p.item_type, c.name, p.color, p.size, p.price
FROM oltp.products p
JOIN oltp.categories c USING (category_id)
ORDER BY p.product_id;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'dim_product loaded', count(*), NULL FROM dw.dim_product;

-- ---------------------------------------------------------------------------
-- dim_store
-- ---------------------------------------------------------------------------
INSERT INTO dw.dim_store (store_id, name, city, region, channel)
SELECT store_id, name, city, region, channel
FROM oltp.stores
ORDER BY store_id;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'dim_store loaded', count(*), NULL FROM dw.dim_store;

-- ---------------------------------------------------------------------------
-- Customers: C1 duplicates, C2 city spelling, D2 segment
-- ---------------------------------------------------------------------------

-- C1: map every source customer to the id that survives (the lowest id per email).
CREATE TEMP TABLE customer_map ON COMMIT DROP AS
SELECT customer_id,
       min(customer_id) OVER (PARTITION BY lower(trim(email))) AS survivor_id
FROM oltp.customers;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'C1 duplicate customers merged', count(*),
       'source rows that point to another surviving customer'
FROM customer_map
WHERE customer_id <> survivor_id;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'C2 city names corrected', count(*),
       'surviving customers whose city spelling was changed'
FROM oltp.customers c
JOIN customer_map m ON m.customer_id = c.customer_id AND m.customer_id = m.survivor_id
WHERE etl.clean_city(c.city) <> c.city;

-- D2: completed orders per surviving customer.
CREATE TEMP TABLE customer_orders ON COMMIT DROP AS
SELECT m.survivor_id, count(*) AS n_orders
FROM oltp.orders o
JOIN customer_map m USING (customer_id)
WHERE o.status = 'completed'
GROUP BY m.survivor_id;

INSERT INTO dw.dim_customer (customer_id, city, country, segment)
SELECT c.customer_id,
       etl.clean_city(c.city),
       c.country,
       CASE WHEN coalesce(co.n_orders, 0) <= 8 THEN 'occasional'
            WHEN co.n_orders <= 20            THEN 'regular'
            ELSE 'loyal' END
FROM oltp.customers c
JOIN customer_map m ON m.customer_id = c.customer_id AND m.customer_id = m.survivor_id
LEFT JOIN customer_orders co ON co.survivor_id = c.customer_id
ORDER BY c.customer_id;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'dim_customer loaded', count(*), NULL FROM dw.dim_customer;

-- ---------------------------------------------------------------------------
-- fact_sales: C3 only completed orders, C4 only quantity > 0, D1 amount
-- ---------------------------------------------------------------------------
INSERT INTO dw.etl_log (step, rows, note)
SELECT 'order lines in source', count(*), NULL FROM oltp.order_lines;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'C3 lines in cancelled or returned orders removed', count(*), NULL
FROM oltp.order_lines l JOIN oltp.orders o USING (order_id)
WHERE o.status <> 'completed';

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'C4 lines with quantity <= 0 removed', count(*), 'counted among completed orders only'
FROM oltp.order_lines l JOIN oltp.orders o USING (order_id)
WHERE o.status = 'completed' AND l.quantity <= 0;

INSERT INTO dw.fact_sales
    (date_key, product_key, store_key, customer_key, order_id, line_no, quantity, unit_price, amount)
SELECT to_char(o.ordered_at, 'YYYYMMDD')::int,
       dp.product_key,
       ds.store_key,
       dc.customer_key,
       l.order_id,
       l.line_no,
       l.quantity,
       l.unit_price,
       l.quantity * l.unit_price
FROM oltp.order_lines l
JOIN oltp.orders o        ON o.order_id = l.order_id
JOIN customer_map m       ON m.customer_id = o.customer_id
JOIN dw.dim_customer dc   ON dc.customer_id = m.survivor_id
JOIN dw.dim_product dp    ON dp.product_id = l.product_id
JOIN dw.dim_store ds      ON ds.store_id = o.store_id
WHERE o.status = 'completed'
  AND l.quantity > 0
ORDER BY l.order_id, l.line_no;

INSERT INTO dw.etl_log (step, rows, note)
SELECT 'fact_sales loaded', count(*), NULL FROM dw.fact_sales;

COMMIT;

-- Update the planner's statistics after the big load.
ANALYZE dw.dim_date, dw.dim_product, dw.dim_store, dw.dim_customer, dw.fact_sales;