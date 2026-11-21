-- verify.sql
-- Sanity checks after the build. Every check prints ok = t when it passes.
-- Run with:  docker compose exec db psql -U dbs -d shop -f /checks/verify.sql

\echo '--- Row counts ---'
SELECT 'oltp.customers' AS tbl, count(*) FROM oltp.customers
UNION ALL SELECT 'oltp.products',    count(*) FROM oltp.products
UNION ALL SELECT 'oltp.orders',      count(*) FROM oltp.orders
UNION ALL SELECT 'oltp.order_lines', count(*) FROM oltp.order_lines
UNION ALL SELECT 'dw.dim_date',      count(*) FROM dw.dim_date
UNION ALL SELECT 'dw.dim_product',   count(*) FROM dw.dim_product
UNION ALL SELECT 'dw.dim_store',     count(*) FROM dw.dim_store
UNION ALL SELECT 'dw.dim_customer',  count(*) FROM dw.dim_customer
UNION ALL SELECT 'dw.fact_sales',    count(*) FROM dw.fact_sales;

\echo '--- Checks ---'
-- 1. Revenue in the warehouse equals revenue from valid lines in the source.
SELECT 'revenue reconciles' AS check,
       (SELECT sum(amount) FROM dw.fact_sales) =
       (SELECT sum(l.quantity * l.unit_price)
          FROM oltp.order_lines l JOIN oltp.orders o USING (order_id)
         WHERE o.status = 'completed' AND l.quantity > 0) AS ok
UNION ALL
-- 2. Source lines = loaded + removed by C3 + removed by C4.
SELECT 'line counts add up',
       (SELECT rows FROM dw.etl_log WHERE step = 'order lines in source') =
       (SELECT sum(rows) FROM dw.etl_log
         WHERE step IN ('fact_sales loaded',
                        'C3 lines in cancelled or returned orders removed',
                        'C4 lines with quantity <= 0 removed'))
UNION ALL
-- 3. No duplicate emails survive.
SELECT 'one customer per email',
       (SELECT count(*) FROM dw.dim_customer) =
       (SELECT count(DISTINCT lower(trim(email))) FROM oltp.customers)
UNION ALL
-- 4. No dirty city spellings in the warehouse.
SELECT 'cities are clean',
       NOT EXISTS (SELECT 1 FROM dw.dim_customer
                    WHERE city <> trim(city)
                       OR city IN ('Århus', 'Copenhagen', 'Ålborg')
                       OR city <> initcap(city))
UNION ALL
-- 5. Every sale has a matching day in dim_date.
SELECT 'dim_date covers all sales',
       NOT EXISTS (SELECT 1 FROM dw.fact_sales f
                    LEFT JOIN dw.dim_date d USING (date_key) WHERE d.date_key IS NULL);