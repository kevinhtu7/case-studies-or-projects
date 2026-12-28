USE ROLE ACCOUNTADMIN;
USE WAREHOUSE OLIST_WH;
USE SCHEMA OLIST.RAW;

-- Is customer_id really a person?
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT customer_id) AS customer_ids,
  COUNT(DISTINCT customer_unique_id) AS actual_people
FROM CUSTOMERS;

-- Which orders have the most payment rows?
SELECT
  order_id,
  COUNT(*) AS payment_rows
FROM ORDER_PAYMENTS
GROUP BY order_id
ORDER BY payment_rows DESC
LIMIT 10;

-- Which orders have the most items?
SELECT order_id, count(*) AS order_nums
FROM ORDER_ITEMS
GROUP BY order_id
ORDER BY order_nums DESC
LIMIT 3;
