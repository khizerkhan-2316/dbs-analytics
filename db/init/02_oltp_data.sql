-- 02_oltp_data.sql
-- Fills the source tables with data.

SET search_path TO oltp;
SET max_parallel_workers_per_gather = 0;   -- random() must run in one process to be repeatable
SELECT setseed(0.42);                      -- same "random" numbers every run

-- Empty the tables first, so the script can be run again.
TRUNCATE categories, products, stores, customers, orders, order_lines;

-- ---------------------------------------------------------------------------
-- Categories
-- ---------------------------------------------------------------------------
INSERT INTO categories (category_id, name) VALUES
    (1, 'Clothing'), (2, 'Shoes'),  (3, 'Accessories'), (4, 'Electronics'),
    (5, 'Home'),     (6, 'Sports'), (7, 'Books'),       (8, 'Toys');

-- ---------------------------------------------------------------------------
-- Stores (18 physical + 2 web)
-- ---------------------------------------------------------------------------
INSERT INTO stores (store_id, name, city, region, channel) VALUES
    ( 1, 'København C',    'København',      'Hovedstaden', 'store'),
    ( 2, 'Nørrebro',       'København',      'Hovedstaden', 'store'),
    ( 3, 'Frederiksberg',  'Frederiksberg',  'Hovedstaden', 'store'),
    ( 4, 'Lyngby',         'Kongens Lyngby', 'Hovedstaden', 'store'),
    ( 5, 'Hillerød',       'Hillerød',       'Hovedstaden', 'store'),
    ( 6, 'Roskilde',       'Roskilde',       'Sjælland',    'store'),
    ( 7, 'Næstved',        'Næstved',        'Sjælland',    'store'),
    ( 8, 'Holbæk',         'Holbæk',         'Sjælland',    'store'),
    ( 9, 'Odense C',       'Odense',         'Syddanmark',  'store'),
    (10, 'Esbjerg',        'Esbjerg',        'Syddanmark',  'store'),
    (11, 'Kolding',        'Kolding',        'Syddanmark',  'store'),
    (12, 'Vejle',          'Vejle',          'Syddanmark',  'store'),
    (13, 'Aarhus C',       'Aarhus',         'Midtjylland', 'store'),
    (14, 'Aarhus N',       'Aarhus',         'Midtjylland', 'store'),
    (15, 'Herning',        'Herning',        'Midtjylland', 'store'),
    (16, 'Randers',        'Randers',        'Midtjylland', 'store'),
    (17, 'Aalborg',        'Aalborg',        'Nordjylland', 'store'),
    (18, 'Hjørring',       'Hjørring',       'Nordjylland', 'store'),
    (19, 'Webshop DK',     'Online',         'Online',      'web'),
    (20, 'Webshop Nordic', 'Online',         'Online',      'web');

-- ---------------------------------------------------------------------------
-- Products (500)
-- ---------------------------------------------------------------------------
WITH cat_meta (category_id, types, sized, pmin, pmax) AS (
    VALUES
        (1, ARRAY['shirt','skirt','dress','pants'],   true,  150,  600),
        (2, ARRAY['sneakers','boots','sandals'],      true,  300, 1200),
        (3, ARRAY['bag','scarf','belt','cap'],        false,  80,  500),
        (4, ARRAY['headphones','charger','speaker'],  false, 100, 2500),
        (5, ARRAY['lamp','mug','pillow'],             false,  50,  800),
        (6, ARRAY['ball','yoga mat','water bottle'],  false,  60,  700),
        (7, ARRAY['novel','cookbook'],                false,  80,  300),
        (8, ARRAY['puzzle','board game'],             false, 100,  500)
),
base AS (
    SELECT i,
           1 + (i - 1) % 8 AS category_id,
           random() AS r_type, random() AS r_color, random() AS r_size, random() AS r_price
    FROM generate_series(1, 500) AS i
),
picked AS (
    SELECT b.i,
           b.category_id,
           m.types[1 + floor(b.r_type * array_length(m.types, 1))::int] AS item_type,
           (ARRAY['dark','pastel','white','black','red','blue'])[1 + floor(b.r_color * 6)::int] AS color,
           CASE WHEN m.sized
                THEN (ARRAY['small','medium','large'])[1 + floor(b.r_size * 3)::int]
                ELSE 'one size' END AS size,
           round((m.pmin + b.r_price * (m.pmax - m.pmin))::numeric, -1) - 0.05 AS price
    FROM base b
    JOIN cat_meta m USING (category_id)
)
INSERT INTO products (product_id, name, item_type, category_id, color, size, price)
SELECT i,
       initcap(item_type) || ' ' || lpad(i::text, 3, '0'),
       item_type, category_id, color, size, price
FROM picked;

-- ---------------------------------------------------------------------------
-- Customers (20 000 clean, then 400 duplicates)
-- ---------------------------------------------------------------------------
WITH base AS (
    SELECT id, random() AS r_first, random() AS r_last, random() AS r_country,
           random() AS r_city, random() AS r_dirty, random() AS r_variant, random() AS r_created
    FROM generate_series(1, 20000) AS id
),
named AS (
    SELECT b.*,
           (ARRAY['Anna','Mads','Sofie','Lucas','Emma','Oliver','Ida','William','Freja','Noah',
                  'Clara','Victor','Laura','Emil','Maja','Magnus','Ella','Frederik','Alma','Oscar'])
               [1 + floor(r_first * 20)::int] AS first_name,
           (ARRAY['Jensen','Nielsen','Hansen','Pedersen','Andersen','Christensen','Larsen',
                  'Sørensen','Rasmussen','Jørgensen','Petersen','Madsen','Kristensen','Olsen',
                  'Thomsen','Khan','Ali','Berg','Holm','Lund'])
               [1 + floor(r_last * 20)::int] AS last_name,
           CASE WHEN r_country < 0.90 THEN 'Denmark'
                WHEN r_country < 0.95 THEN 'Sweden'
                WHEN r_country < 0.98 THEN 'Norway'
                ELSE 'Germany' END AS country
    FROM base b
),
located AS (
    SELECT n.*,
           CASE country
               WHEN 'Denmark' THEN
                   (ARRAY['København','København','København','København','Aarhus','Aarhus','Aarhus',
                          'Odense','Odense','Aalborg','Aalborg','Esbjerg','Roskilde','Kolding',
                          'Vejle','Herning','Randers','Frederiksberg','Næstved','Hillerød'])
                       [1 + floor(r_city * 20)::int]
               WHEN 'Sweden'  THEN (ARRAY['Malmö','Göteborg','Stockholm'])[1 + floor(r_city * 3)::int]
               WHEN 'Norway'  THEN (ARRAY['Oslo','Bergen'])[1 + floor(r_city * 2)::int]
               ELSE                (ARRAY['Hamburg','Berlin','Kiel'])[1 + floor(r_city * 3)::int]
           END AS clean_city
    FROM named n
)
INSERT INTO customers (customer_id, name, email, city, country, created_at)
SELECT id,
       first_name || ' ' || last_name,
       lower(first_name) || '.' || lower(last_name) || id || '@example.com',
       CASE WHEN r_dirty >= 0.12 THEN clean_city          -- 88 % spelled correctly
            WHEN r_variant < 0.25 THEN lower(clean_city)
            WHEN r_variant < 0.50 THEN upper(clean_city)
            WHEN r_variant < 0.75 THEN clean_city || ' '
            ELSE CASE clean_city
                     WHEN 'Aarhus'    THEN 'Århus'
                     WHEN 'København' THEN 'Copenhagen'
                     WHEN 'Aalborg'   THEN 'Ålborg'
                     ELSE ' ' || clean_city END
       END,
       country,
       timestamp '2022-01-01' + r_created * interval '4 years'
FROM located;

-- Duplicates: the same person registered again, with the email typed slightly differently.
WITH dup AS (
    SELECT 20000 + g AS new_id, 1 + floor(random() * 20000)::int AS src_id, random() AS r
    FROM generate_series(1, 400) AS g
)
INSERT INTO customers (customer_id, name, email, city, country, created_at)
SELECT d.new_id,
       c.name,
       CASE WHEN d.r < 0.5 THEN upper(left(c.email, 1)) || substr(c.email, 2)
            ELSE c.email || ' ' END,
       c.city,
       c.country,
       c.created_at + interval '30 days'
FROM dup d
JOIN customers c ON c.customer_id = d.src_id;