-- 01_oltp_schema.sql
-- Source system (OLTP): a normalised webshop database built for recording orders.

DROP SCHEMA IF EXISTS oltp CASCADE;
CREATE SCHEMA oltp;
SET search_path TO oltp;

CREATE TABLE categories (
    category_id  integer PRIMARY KEY,
    name         text    NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id   integer PRIMARY KEY,
    name         text          NOT NULL,
    item_type    text          NOT NULL,   
    category_id  integer       NOT NULL REFERENCES categories,
    color        text          NOT NULL,
    size         text          NOT NULL,
    price        numeric(10,2) NOT NULL CHECK (price > 0)
);

CREATE TABLE stores (
    store_id     integer PRIMARY KEY,
    name         text NOT NULL,
    city         text NOT NULL,
    region       text NOT NULL,
    channel      text NOT NULL CHECK (channel IN ('store', 'web'))
);

CREATE TABLE customers (
    customer_id  integer   PRIMARY KEY,
    name         text      NOT NULL,
    email        text      NOT NULL,        -- not unique on purpose: duplicates exist
    city         text      NOT NULL,       
    country      text      NOT NULL,
    created_at   timestamp NOT NULL
);

CREATE TABLE orders (
    order_id     bigint    PRIMARY KEY,
    customer_id  integer   NOT NULL REFERENCES customers,
    store_id     integer   NOT NULL REFERENCES stores,
    ordered_at   timestamp NOT NULL,
    status       text      NOT NULL CHECK (status IN ('completed', 'cancelled', 'returned'))
);

CREATE TABLE order_lines (
    order_id     bigint        NOT NULL REFERENCES orders,
    line_no      integer       NOT NULL,
    product_id   integer       NOT NULL REFERENCES products,
    quantity     integer       NOT NULL,    -- no CHECK on purpose: bad values exist
    unit_price   numeric(10,2) NOT NULL,
    PRIMARY KEY (order_id, line_no)
);

CREATE INDEX ON orders (customer_id);
CREATE INDEX ON order_lines (product_id);