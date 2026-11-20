-- 02_oltp_data.sql
-- Fills the source tables with data.

SET search_path TO oltp;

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