USE ROLE ACCOUNTADMIN;
USE WAREHOUSE OLIST_WH;
USE SCHEMA OLIST.MARTS;

-- DIM
CREATE OR REPLACE TABLE DIM_CUSTOMER AS
SELECT c.customer_id, c.customer_unique_id, c.zip_code, c.city, c.state,
       g.latitude, g.longitude
FROM OLIST.STAGING.STG_CUSTOMERS c
LEFT JOIN OLIST.STAGING.STG_GEOLOCATION g ON c.zip_code = g.zip_code;

CREATE OR REPLACE TABLE DIM_SELLER AS
SELECT s.seller_id, s.zip_code, s.city, s.state, g.latitude, g.longitude
FROM OLIST.STAGING.STG_SELLERS s
LEFT JOIN OLIST.STAGING.STG_GEOLOCATION g ON s.zip_code = g.zip_code;

CREATE OR REPLACE TABLE DIM_PRODUCT AS
SELECT * FROM OLIST.STAGING.STG_PRODUCTS;

-- one row per day, 2016 through 2018
CREATE OR REPLACE TABLE DIM_DATE AS
WITH days AS (
  SELECT DATEADD(day, ROW_NUMBER() OVER (ORDER BY SEQ4()) - 1, '2016-01-01'::DATE) AS date_day
  FROM TABLE(GENERATOR(ROWCOUNT => 1096))
)
SELECT
  date_day,
  YEAR(date_day) AS year,
  QUARTER(date_day) AS quarter,
  MONTH(date_day) AS month,
  MONTHNAME(date_day) AS month_name,
  DAYNAME(date_day) AS day_name,
  DATE_TRUNC('month', date_day) AS month_start
FROM days;

-- one row per order
CREATE OR REPLACE TABLE FACT_ORDERS AS
SELECT
  o.order_id,
  o.customer_id,
  o.purchased_at::DATE AS purchase_date,
  o.order_status,
  DATEDIFF(day, o.purchased_at, o.delivered_at) AS days_to_deliver,
  o.delivered_at::DATE > o.estimated_delivery_date AS is_late,
  r.review_score
FROM OLIST.STAGING.STG_ORDERS o
LEFT JOIN OLIST.STAGING.STG_ORDER_REVIEWS r ON o.order_id = r.order_id;

-- one row per payment
CREATE OR REPLACE TABLE FACT_PAYMENTS AS
SELECT order_id, payment_sequential, payment_type, payment_installments, payment_value
FROM OLIST.STAGING.STG_ORDER_PAYMENTS;

-- FACTS
CREATE OR REPLACE TABLE FACT_ORDER_ITEMS AS
SELECT
  i.order_id,
  i.order_item_id,
  o.customer_id,                    -- customer, from orders
  i.product_id,
  i.seller_id,
  o.purchased_at::DATE AS purchase_date,   -- date only, time dropped
  o.order_status,
  i.price,
  i.freight_value,
  i.price+i.freight_value AS item_total       -- price plus freight
FROM OLIST.STAGING.STG_ORDER_ITEMS i
JOIN OLIST.STAGING.STG_ORDERS o
  ON i.order_id = o.order_id;

-- both rows should match
SELECT 'staging' AS source, COUNT(*) AS total_rows, SUM(price) AS total_price
FROM OLIST.STAGING.STG_ORDER_ITEMS
UNION ALL
SELECT 'fact', COUNT(*), SUM(price)
FROM FACT_ORDER_ITEMS;
