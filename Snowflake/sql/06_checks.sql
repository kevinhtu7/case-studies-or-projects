USE ROLE ACCOUNTADMIN;
USE WAREHOUSE OLIST_WH;
USE SCHEMA OLIST.MARTS;

-- every check should return 0
SELECT 'duplicate items' AS check_name,
  COUNT(*) - COUNT(DISTINCT order_id || '-' || order_item_id) AS problems
FROM FACT_ORDER_ITEMS
UNION ALL
SELECT 'duplicate orders', COUNT(*) - COUNT(DISTINCT order_id) FROM FACT_ORDERS
UNION ALL
SELECT 'duplicate customers', COUNT(*) - COUNT(DISTINCT customer_id) FROM DIM_CUSTOMER
UNION ALL
SELECT 'items with no customer', COUNT(*)
FROM FACT_ORDER_ITEMS f LEFT JOIN DIM_CUSTOMER d ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL
UNION ALL
SELECT 'items with no product', COUNT(*)
FROM FACT_ORDER_ITEMS f LEFT JOIN DIM_PRODUCT d ON f.product_id = d.product_id
WHERE d.product_id IS NULL
UNION ALL
SELECT 'items with no seller', COUNT(*)
FROM FACT_ORDER_ITEMS f LEFT JOIN DIM_SELLER d ON f.seller_id = d.seller_id
WHERE d.seller_id IS NULL
UNION ALL
SELECT 'items with no date', COUNT(*)
FROM FACT_ORDER_ITEMS f LEFT JOIN DIM_DATE d ON f.purchase_date = d.date_day
WHERE d.date_day IS NULL
UNION ALL
SELECT 'negative prices', COUNT_IF(price < 0) FROM FACT_ORDER_ITEMS;

-- Fan out demo: joining items directly to payments overstates revenue
SELECT 'correct' AS version, COUNT(*) AS total_rows, SUM(price) AS revenue
FROM FACT_ORDER_ITEMS
UNION ALL
SELECT 'joined to payments', COUNT(*), SUM(i.price)
FROM FACT_ORDER_ITEMS i
JOIN FACT_PAYMENTS p ON i.order_id = p.order_id;
