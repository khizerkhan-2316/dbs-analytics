-- 04_etl.sql
-- Extract from oltp, transform (clean, merge, derive), load into the star schema in dw.
-- (ch11 slides 10 to 11.)
-- The script can be run again at any time. It empties dw and loads everything from scratch.

SET search_path TO dw, public;

BEGIN;

TRUNCATE dw.fact_sales, dw.dim_date, dw.dim_product, dw.dim_store, dw.dim_customer, dw.etl_log
    RESTART IDENTITY;

-- ---------------------------------------------------------------------------
-- dim_date: one row per day in the period covered by the orders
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

COMMIT;