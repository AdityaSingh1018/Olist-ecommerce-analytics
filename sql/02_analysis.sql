USE olist;

-- 1. What are the headline numbers?
SELECT ROUND(SUM(price),2) AS revenue,
       COUNT(DISTINCT order_id) AS orders,
       COUNT(DISTINCT customer_unique_id) AS customers,
       ROUND(SUM(price)/COUNT(DISTINCT order_id),2) AS avg_order_value
FROM fact_sales;

-- 2. How is revenue changing by month?
WITH m AS (
  SELECT DATE_FORMAT(order_date,'%Y-%m') AS month, SUM(price) AS revenue
  FROM fact_sales
  WHERE order_date >= '2017-01-01' AND order_date < '2018-09-01'
  GROUP BY month
)
SELECT month, revenue,
  ROUND((revenue - LAG(revenue) OVER (ORDER BY month))
        / LAG(revenue) OVER (ORDER BY month) * 100, 1) AS growth_pct
FROM m
ORDER BY month;

-- 3. Which categories earn the most?
SELECT p.category, SUM(s.price) AS revenue, COUNT(*) AS items_sold
FROM fact_sales s
JOIN clean_products p USING (product_id)
GROUP BY p.category
ORDER BY revenue DESC
LIMIT 10;

-- 4. Which states buy the most?
SELECT c.state, SUM(s.price) AS revenue,
       COUNT(DISTINCT s.order_id) AS orders
FROM fact_sales s
JOIN clean_customers c USING (customer_id)
GROUP BY c.state
ORDER BY revenue DESC;

-- 5. How do customers pay? 
SELECT payment_type, COUNT(DISTINCT order_id) AS orders,
       SUM(payment_value) AS amount
FROM fact_payments
GROUP BY payment_type
ORDER BY amount DESC;

-- 6. Do late deliveries hurt ratings?
SELECT CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery,
       COUNT(*) AS orders,
       ROUND(AVG(review_score),2) AS avg_review,
       ROUND(AVG(delivery_days),1) AS avg_days
FROM fact_orders
WHERE order_status = 'delivered' AND is_late IS NOT NULL
GROUP BY delivery;

-- 7. What happens to orders?
SELECT order_status, COUNT(*) AS orders
FROM fact_orders
GROUP BY order_status
ORDER BY orders DESC;

-- 8. Who are the top sellers? 
SELECT seller_id, SUM(price) AS revenue,
       COUNT(DISTINCT order_id) AS orders
FROM fact_sales
GROUP BY seller_id
ORDER BY revenue DESC
LIMIT 10;

-- 9. How many customers come back? 
SELECT ROUND(AVG(n > 1) * 100, 2) AS repeat_customer_pct
FROM (
  SELECT customer_unique_id, COUNT(DISTINCT order_id) AS n
  FROM fact_sales
  GROUP BY customer_unique_id
) t;