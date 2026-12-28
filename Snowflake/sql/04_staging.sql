USE ROLE ACCOUNTADMIN;
USE WAREHOUSE OLIST_WH;
USE SCHEMA OLIST.STAGING;

-- ORDERS
CREATE OR REPLACE TABLE STG_ORDERS AS
SELECT
  order_id,
  customer_id,
  LOWER(TRIM(order_status)) AS order_status,
  TRY_TO_TIMESTAMP(order_purchase_timestamp) AS purchased_at,
  TRY_TO_TIMESTAMP(order_approved_at) AS approved_at,
  TRY_TO_TIMESTAMP(order_delivered_carrier_date) AS shipped_at,
  TRY_TO_TIMESTAMP(order_delivered_customer_date) AS delivered_at,
  TRY_TO_DATE(LEFT(order_estimated_delivery_date, 10)) AS estimated_delivery_date
FROM OLIST.RAW.ORDERS;

SELECT
  COUNT(*) AS total_rows,
  COUNT_IF(r.order_purchase_timestamp IS NOT NULL AND s.purchased_at IS NULL) AS bad_purchase_dates,
  COUNT_IF(r.order_delivered_customer_date IS NOT NULL AND s.delivered_at IS NULL) AS bad_delivery_dates,
  COUNT_IF(s.delivered_at IS NULL) AS no_delivery_date
FROM OLIST.RAW.ORDERS r
JOIN STG_ORDERS s ON r.order_id = s.order_id;

SELECT order_status, COUNT(*) AS orders
FROM STG_ORDERS
WHERE delivered_at IS NULL
GROUP BY order_status
ORDER BY orders DESC;

-- ORDER PAYMENTS
CREATE OR REPLACE TABLE STG_ORDER_PAYMENTS AS
SELECT
  order_id,
  TRY_TO_NUMBER(payment_sequential) AS payment_sequential,
  LOWER(TRIM(payment_type)) AS payment_type,
  TRY_TO_NUMBER(payment_installments) AS payment_installments,
  TRY_TO_NUMBER(payment_value, 10, 2) AS payment_value
FROM OLIST.RAW.ORDER_PAYMENTS;

SELECT
  COUNT(*) AS total_rows,
  COUNT_IF(payment_value IS NULL) AS missing_values,
  COUNT_IF(payment_value = 0) AS zero_payments,
  SUM(payment_value) AS total_paid
FROM STG_ORDER_PAYMENTS;

SELECT p.payment_type, o.order_status, COUNT(*) AS row_count
FROM STG_ORDER_PAYMENTS p
JOIN STG_ORDERS o ON p.order_id = o.order_id
WHERE p.payment_value = 0
GROUP BY p.payment_type, o.order_status;

-- ORDER ITEMS
CREATE OR REPLACE TABLE STG_ORDER_ITEMS AS
SELECT
  order_id,
  TRY_TO_NUMBER(order_item_id) AS order_item_id,
  product_id,
  seller_id,
  TRY_TO_TIMESTAMP(shipping_limit_date) AS shipping_limit_at,
  TRY_TO_NUMBER(price, 10, 2) AS price,
  TRY_TO_NUMBER(freight_value, 10, 2) AS freight_value
FROM OLIST.RAW.ORDER_ITEMS;

SELECT
  COUNT(*) AS total_rows,
  COUNT_IF(price IS NULL) AS missing_prices,
  COUNT_IF(shipping_limit_at IS NULL) AS missing_dates,
  SUM(price) AS total_price,
  SUM(freight_value) AS total_freight
FROM STG_ORDER_ITEMS;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT review_id) AS unique_reviews,
  COUNT(DISTINCT order_id) AS unique_orders
FROM OLIST.RAW.ORDER_REVIEWS;

-- ORDER REVIEWS
CREATE OR REPLACE TABLE STG_ORDER_REVIEWS AS
SELECT
  review_id,
  order_id,
  TRY_TO_NUMBER(review_score) AS review_score,
  TRIM(review_comment_title) AS comment_title,
  TRIM(review_comment_message) AS comment_message,
  TRY_TO_TIMESTAMP(review_creation_date) AS created_at,
  TRY_TO_TIMESTAMP(review_answer_timestamp) AS answered_at
FROM OLIST.RAW.ORDER_REVIEWS
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY order_id
  ORDER BY answered_at DESC, review_id
) = 1;

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS unique_orders,
  COUNT_IF(review_score IS NULL) AS missing_scores,
  MIN(review_score) AS lowest,
  MAX(review_score) AS highest
FROM STG_ORDER_REVIEWS;

-- CUSTOMERS
CREATE OR REPLACE TABLE STG_CUSTOMERS AS
SELECT
  customer_id,
  customer_unique_id,
  customer_zip_code_prefix AS zip_code,
  INITCAP(TRIM(customer_city)) AS city,
  UPPER(TRIM(customer_state)) AS state
FROM OLIST.RAW.CUSTOMERS;

-- SELLERS
CREATE OR REPLACE TABLE STG_SELLERS AS
SELECT
  seller_id,
  seller_zip_code_prefix AS zip_code,
  INITCAP(TRIM(seller_city)) AS city,
  UPPER(TRIM(seller_state)) AS state
FROM OLIST.RAW.SELLERS;

-- PRODUCTS
-- English name first, then Portuguese, then 'unknown'
CREATE OR REPLACE TABLE STG_PRODUCTS AS
SELECT
  p.product_id,
  COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
  TRY_TO_NUMBER(p.product_name_lenght) AS name_length,
  TRY_TO_NUMBER(p.product_description_lenght) AS description_length,
  TRY_TO_NUMBER(p.product_photos_qty) AS photo_count,
  TRY_TO_NUMBER(p.product_weight_g) AS weight_g,
  TRY_TO_NUMBER(p.product_length_cm) AS length_cm,
  TRY_TO_NUMBER(p.product_height_cm) AS height_cm,
  TRY_TO_NUMBER(p.product_width_cm) AS width_cm
FROM OLIST.RAW.PRODUCTS p
LEFT JOIN OLIST.RAW.PRODUCT_CATEGORY_NAME_TRANSLATION t
  ON p.product_category_name = t.product_category_name;

-- GEOLOCATION
-- one row per zip, ignoring points outside Brazil
CREATE OR REPLACE TABLE STG_GEOLOCATION AS
WITH typed AS (
  SELECT
    geolocation_zip_code_prefix AS zip_code,
    TRY_TO_DOUBLE(geolocation_lat) AS lat,
    TRY_TO_DOUBLE(geolocation_lng) AS lng
  FROM OLIST.RAW.GEOLOCATION
)
SELECT zip_code, AVG(lat) AS latitude, AVG(lng) AS longitude
FROM typed
WHERE lat BETWEEN -34 AND 6 AND lng BETWEEN -74 AND -34
GROUP BY zip_code;

-- check everything
SELECT 'customers' AS table_name, COUNT(*) AS total_rows, COUNT(DISTINCT customer_id) AS unique_keys FROM STG_CUSTOMERS
UNION ALL
SELECT 'sellers', COUNT(*), COUNT(DISTINCT seller_id) FROM STG_SELLERS
UNION ALL
SELECT 'products', COUNT(*), COUNT(DISTINCT product_id) FROM STG_PRODUCTS
UNION ALL
SELECT 'reviews', COUNT(*), COUNT(DISTINCT order_id) FROM STG_ORDER_REVIEWS
UNION ALL
SELECT 'geolocation', COUNT(*), COUNT(DISTINCT zip_code) FROM STG_GEOLOCATION;
