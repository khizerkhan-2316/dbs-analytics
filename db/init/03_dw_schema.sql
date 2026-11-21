-- 03_dw_schema.sql
-- Data warehouse as a star schema (ch11 slides 12 to 14).

DROP SCHEMA IF EXISTS dw CASCADE;
CREATE SCHEMA dw;
SET search_path TO dw;

CREATE TABLE dim_date (
    date_key     integer  PRIMARY KEY,           -- yyyymmdd, e.g. 20251224
    full_date    date     NOT NULL UNIQUE,
    day_of_month smallint NOT NULL,
    day_of_week  smallint NOT NULL,              -- 1 = Monday ... 7 = Sunday
    day_name     text     NOT NULL,
    is_weekend   boolean  NOT NULL,
    month        smallint NOT NULL,
    month_name   text     NOT NULL,
    quarter      smallint NOT NULL,
    year         smallint NOT NULL
);

CREATE TABLE dim_product (
    product_key  serial        PRIMARY KEY,
    product_id   integer       NOT NULL UNIQUE,  -- id from the source
    name         text          NOT NULL,
    item_type    text          NOT NULL,
    category     text          NOT NULL,         -- copied in from oltp.categories
    color        text          NOT NULL,
    size         text          NOT NULL,
    list_price   numeric(10,2) NOT NULL
);

CREATE TABLE dim_store (
    store_key    serial  PRIMARY KEY,
    store_id     integer NOT NULL UNIQUE,
    name         text    NOT NULL,
    city         text    NOT NULL,
    region       text    NOT NULL,
    channel      text    NOT NULL
);

CREATE TABLE dim_customer (
    customer_key serial  PRIMARY KEY,
    customer_id  integer NOT NULL UNIQUE,        -- the surviving id after duplicates are merged
    city         text    NOT NULL,               -- cleaned spelling
    country      text    NOT NULL,
    segment      text    NOT NULL                -- occasional / regular / loyal
);

CREATE TABLE fact_sales (
    date_key     integer       NOT NULL REFERENCES dim_date,
    product_key  integer       NOT NULL REFERENCES dim_product,
    store_key    integer       NOT NULL REFERENCES dim_store,
    customer_key integer       NOT NULL REFERENCES dim_customer,
    order_id     bigint        NOT NULL,
    line_no      integer       NOT NULL,
    quantity     integer       NOT NULL CHECK (quantity > 0),
    unit_price   numeric(10,2) NOT NULL,
    amount       numeric(12,2) NOT NULL,         -- quantity * unit_price
    PRIMARY KEY (order_id, line_no)
);

-- What each ETL step did, for the report.
CREATE TABLE etl_log (
    step       text        NOT NULL,
    rows       bigint      NOT NULL,
    note       text,
    logged_at  timestamptz NOT NULL DEFAULT now()
);