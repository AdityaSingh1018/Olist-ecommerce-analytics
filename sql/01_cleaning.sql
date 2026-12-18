USE olist;

-- Duplicate orders (expect none)
SELECT order_id, COUNT(*) FROM raw_orders
GROUP BY order_id HAVING COUNT(*) > 1;

-- Missing dates
SELECT COUNT(*) AS total,
       SUM(order_approved_at IS NULL) AS no_approval,
       SUM(order_delivered_customer_date IS NULL) AS no_delivery
FROM raw_orders;

-- Order statuses
SELECT order_status, COUNT(*) FROM raw_orders GROUP BY order_status;

-- Products without a category
SELECT COUNT(*) FROM raw_products WHERE product_category_name IS NULL;

-- Categories without an English name
SELECT DISTINCT p.product_category_name
FROM raw_products p
LEFT JOIN raw_translation t USING (product_category_name)
WHERE t.product_category_name IS NULL;

-- Orders with more than one review
SELECT order_id, COUNT(*) FROM raw_reviews
GROUP BY order_id HAVING COUNT(*) > 1;

-- Odd payment values
SELECT * FROM raw_payments
WHERE payment_value <= 0 OR payment_type = 'not_defined';








DROP TABLE IF EXISTS clean_orders, clean_items, clean_customers,
  clean_products, clean_sellers, clean_reviews, clean_payments;

CREATE TABLE clean_orders AS
SELECT CAST(order_id AS CHAR(32)) AS order_id,
       CAST(customer_id AS CHAR(32)) AS customer_id,
       LOWER(TRIM(order_status)) AS order_status,
       CAST(order_purchase_timestamp AS DATETIME) AS purchased_at,
       CAST(order_delivered_customer_date AS DATETIME) AS delivered_at,
       CAST(order_estimated_delivery_date AS DATETIME) AS estimated_at
FROM raw_orders;

CREATE TABLE clean_items AS
SELECT CAST(order_id AS CHAR(32)) AS order_id,
       CAST(order_item_id AS UNSIGNED) AS order_item_id,
       CAST(product_id AS CHAR(32)) AS product_id,
       CAST(seller_id AS CHAR(32)) AS seller_id,
       CAST(price AS DECIMAL(10,2)) AS price,
       CAST(freight_value AS DECIMAL(10,2)) AS freight_value
FROM raw_items;

CREATE TABLE clean_customers AS
SELECT CAST(customer_id AS CHAR(32)) AS customer_id,
       CAST(customer_unique_id AS CHAR(32)) AS customer_unique_id,
       LOWER(TRIM(customer_city)) AS city,
       UPPER(TRIM(customer_state)) AS state
FROM raw_customers;

CREATE TABLE clean_products AS
SELECT CAST(p.product_id AS CHAR(32)) AS product_id,
       COALESCE(t.product_category_name_english,
                p.product_category_name, 'unknown') AS category
FROM raw_products p
LEFT JOIN raw_translation t
  ON p.product_category_name = t.product_category_name;

CREATE TABLE clean_sellers AS
SELECT CAST(seller_id AS CHAR(32)) AS seller_id,
       LOWER(TRIM(seller_city)) AS seller_city,
       UPPER(TRIM(seller_state)) AS seller_state
FROM raw_sellers;

CREATE TABLE clean_reviews AS
SELECT CAST(order_id AS CHAR(32)) AS order_id, review_score
FROM (
  SELECT order_id, review_score,
         ROW_NUMBER() OVER (PARTITION BY order_id
           ORDER BY review_answer_timestamp DESC) AS rn
  FROM raw_reviews
) x
WHERE rn = 1;

CREATE TABLE clean_payments AS
SELECT CAST(order_id AS CHAR(32)) AS order_id,
       payment_type,
       CAST(payment_value AS DECIMAL(10,2)) AS payment_value
FROM raw_payments
WHERE payment_value > 0 AND payment_type <> 'not_defined';

-- Keys and indexes make joins fast
ALTER TABLE clean_orders ADD PRIMARY KEY (order_id), ADD INDEX (customer_id);
ALTER TABLE clean_items ADD PRIMARY KEY (order_id, order_item_id);
ALTER TABLE clean_customers ADD PRIMARY KEY (customer_id);
ALTER TABLE clean_products ADD PRIMARY KEY (product_id);
ALTER TABLE clean_sellers ADD PRIMARY KEY (seller_id);
ALTER TABLE clean_reviews ADD PRIMARY KEY (order_id);
ALTER TABLE clean_payments ADD INDEX (order_id);








-- One row per item sold (delivered orders only)
CREATE OR REPLACE VIEW fact_sales AS
SELECT i.order_id, i.order_item_id, i.product_id, i.seller_id,
       o.customer_id, c.customer_unique_id,
       DATE(o.purchased_at) AS order_date,
       i.price, i.freight_value
FROM clean_items i
JOIN clean_orders o ON i.order_id = o.order_id
JOIN clean_customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered';

-- One row per order (all statuses)
CREATE OR REPLACE VIEW fact_orders AS
SELECT o.order_id, o.customer_id, o.order_status,
       DATE(o.purchased_at) AS order_date,
       DATEDIFF(o.delivered_at, o.purchased_at) AS delivery_days,
       CASE WHEN o.delivered_at IS NULL THEN NULL
            WHEN DATE(o.delivered_at) > DATE(o.estimated_at) THEN 1
            ELSE 0 END AS is_late,
       r.review_score
FROM clean_orders o
LEFT JOIN clean_reviews r ON o.order_id = r.order_id;

CREATE OR REPLACE VIEW fact_payments AS
SELECT p.order_id, p.payment_type, p.payment_value,
       DATE(o.purchased_at) AS order_date
FROM clean_payments p
JOIN clean_orders o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered';