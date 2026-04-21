-- =========================================================================
-- Day 1 - Step 2: Create RAW tables that mirror the source CSVs 1:1.
-- No transforms here - raw zone is an exact copy of source.
-- =========================================================================

USE ROLE      TRANSFORMER;
USE WAREHOUSE RETAIL_WH;
USE DATABASE  RETAIL_DB;
USE SCHEMA    RAW;

CREATE OR REPLACE TABLE CUSTOMERS (
    customer_id   NUMBER(10,0),
    first_name    STRING,
    last_name     STRING,
    email         STRING,
    country       STRING,
    signup_date   DATE,
    _loaded_at    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE PRODUCTS (
    product_id    NUMBER(10,0),
    product_name  STRING,
    category      STRING,
    price         NUMBER(10,2),
    _loaded_at    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE ORDERS (
    order_id      NUMBER(10,0),
    customer_id   NUMBER(10,0),
    product_id    NUMBER(10,0),
    quantity      NUMBER(10,0),
    order_date    DATE,
    status        STRING,
    _loaded_at    TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

SHOW TABLES IN SCHEMA RAW;
