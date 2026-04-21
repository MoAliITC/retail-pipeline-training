-- =========================================================================
-- Day 1 - Step 3: Load CSVs via an internal named stage.
-- Two options -- pick ONE:
--
--   Option A (GUI, easiest for students):
--     Snowsight  ->  Data  ->  RETAIL_DB  ->  RAW  ->  CUSTOMERS
--     Click "Load Data", upload data/raw_customers.csv, accept defaults.
--     Repeat for PRODUCTS and ORDERS.
--
--   Option B (SQL + SnowSQL CLI, realistic production flow):
--     Run the SQL below, then run the PUT commands from SnowSQL.
-- =========================================================================

USE ROLE      TRANSFORMER;
USE WAREHOUSE RETAIL_WH;
USE SCHEMA    RETAIL_DB.RAW;

-- ---------- 1. Named file format (CSV with header) ----------
CREATE OR REPLACE FILE FORMAT CSV_STANDARD
    TYPE = 'CSV'
    FIELD_DELIMITER = ','
    SKIP_HEADER = 1
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'
    NULL_IF = ('', 'NULL', 'null')
    EMPTY_FIELD_AS_NULL = TRUE;

-- ---------- 2. Internal stage ----------
CREATE OR REPLACE STAGE RETAIL_STAGE
    FILE_FORMAT = CSV_STANDARD;

-- ---------- 3. PUT files onto the stage ----------
-- Run these in SnowSQL (they don't work in the Snowsight worksheet UI):
--
--   snowsql -a <account> -u <user>
--   USE SCHEMA RETAIL_DB.RAW;
--   PUT file://C:/Users/H.T/Desktop/New folder/retail-pipeline-training/data/raw_customers.csv @RETAIL_STAGE;
--   PUT file://C:/Users/H.T/Desktop/New folder/retail-pipeline-training/data/raw_products.csv  @RETAIL_STAGE;
--   PUT file://C:/Users/H.T/Desktop/New folder/retail-pipeline-training/data/raw_orders.csv    @RETAIL_STAGE;

LIST @RETAIL_STAGE;   -- should show 3 files (as .gz after auto-compression)

-- ---------- 4. COPY INTO the raw tables ----------
COPY INTO CUSTOMERS (customer_id, first_name, last_name, email, country, signup_date)
FROM @RETAIL_STAGE/raw_customers.csv.gz
FILE_FORMAT = (FORMAT_NAME = CSV_STANDARD)
ON_ERROR = 'ABORT_STATEMENT';

COPY INTO PRODUCTS (product_id, product_name, category, price)
FROM @RETAIL_STAGE/raw_products.csv.gz
FILE_FORMAT = (FORMAT_NAME = CSV_STANDARD)
ON_ERROR = 'ABORT_STATEMENT';

COPY INTO ORDERS (order_id, customer_id, product_id, quantity, order_date, status)
FROM @RETAIL_STAGE/raw_orders.csv.gz
FILE_FORMAT = (FORMAT_NAME = CSV_STANDARD)
ON_ERROR = 'ABORT_STATEMENT';

-- ---------- 5. Sanity checks ----------
SELECT 'customers' AS tbl, COUNT(*) AS row_count FROM CUSTOMERS
UNION ALL SELECT 'products', COUNT(*) FROM PRODUCTS
UNION ALL SELECT 'orders',   COUNT(*) FROM ORDERS;
-- Expected: 10, 8, 30
