USE ROLE ACCOUNTADMIN;
USE WAREHOUSE OLIST_WH;
USE SCHEMA OLIST.MARTS;

-- 1. What share of customers buy again?
WITH per_person AS (
  SELECT c.customer_unique_id, COUNT(*) AS orders
  FROM FACT_ORDERS o
  JOIN DIM_CUSTOMER c ON o.customer_id = c.customer_id
  WHERE o.order_status NOT IN ('canceled', 'unavailable')
  GROUP BY c.customer_unique_id
)
SELECT
  COUNT(*) AS customers,
  COUNT_IF(orders > 1) AS repeat_customers,
  ROUND(100 * COUNT_IF(orders > 1) / COUNT(*), 2) AS repeat_pct
FROM per_person;

-- 2. Do late deliveries lower review scores?
SELECT
  is_late,
  COUNT(*) AS orders,
  ROUND(AVG(review_score), 2) AS avg_score,
  ROUND(100 * COUNT_IF(review_score = 1) / COUNT(*), 1) AS one_star_pct
FROM FACT_ORDERS
WHERE is_late IS NOT NULL AND review_score IS NOT NULL
GROUP BY is_late;

-- 3. Which sellers have the most late orders? (50+ orders only)
WITH seller_orders AS (
  SELECT DISTINCT i.seller_id, i.order_id, o.is_late
  FROM FACT_ORDER_ITEMS i
  JOIN FACT_ORDERS o ON i.order_id = o.order_id
  WHERE o.is_late IS NOT NULL
)
SELECT
  seller_id,
  COUNT(*) AS orders,
  ROUND(100 * COUNT_IF(is_late) / COUNT(*), 1) AS late_pct
FROM seller_orders
GROUP BY seller_id
HAVING COUNT(*) >= 50
ORDER BY late_pct DESC
LIMIT 10;

-- 4. How is monthly revenue trending?
WITH monthly AS (
  SELECT d.month_start, SUM(f.price) AS revenue
  FROM FACT_ORDER_ITEMS f
  JOIN DIM_DATE d ON f.purchase_date = d.date_day
  WHERE f.order_status NOT IN ('canceled', 'unavailable')
    AND d.month_start BETWEEN '2017-01-01' AND '2018-08-01'  -- skip nearly empty months
  GROUP BY d.month_start
)
SELECT
  month_start,
  revenue,
  LAG(revenue) OVER (ORDER BY month_start) AS previous_month,
  ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY month_start) - 1), 1) AS growth_pct
FROM monthly
ORDER BY month_start;

-- 5. Which 10 categories earn the most?
SELECT
  p.category,
  SUM(f.price) AS revenue,
  COUNT(*) AS items_sold
FROM FACT_ORDER_ITEMS f
JOIN DIM_PRODUCT p ON f.product_id = p.product_id
WHERE f.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.category
ORDER BY revenue DESC
LIMIT 10;
