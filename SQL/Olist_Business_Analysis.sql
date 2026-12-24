


-- 1. Delivery Performance Analysis


-- 1.1 Average estimated and actual delivery time (days)
SELECT
    ROUND(AVG(DATEDIFF(order_estimated_delivery_date,
                       order_purchase_timestamp)), 2) AS avg_estimated_delivery_days,
    ROUND(AVG(DATEDIFF(order_delivered_customer_date,
                       order_purchase_timestamp)), 2) AS avg_actual_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- 1.2 Percentage of delivered orders that arrived late
SELECT
    COUNT(*) AS delivered_orders,
    SUM(CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date
            THEN 1 ELSE 0
        END) AS late_orders,
    ROUND(
        SUM(CASE
                WHEN order_delivered_customer_date > order_estimated_delivery_date
                THEN 1 ELSE 0
            END) * 100.0 / COUNT(*),
        2
    ) AS late_delivery_percentage
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;

-- 1.3 States with the highest number of delayed orders
SELECT
    c.customer_state,
    COUNT(o.order_id) AS total_delayed_orders
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date > o.order_estimated_delivery_date
GROUP BY c.customer_state
ORDER BY total_delayed_orders DESC;

-- 1.4 Month-wise delayed delivered orders
SELECT
    MONTHNAME(order_purchase_timestamp) AS order_month,
    COUNT(order_id) AS delayed_orders
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date > order_estimated_delivery_date
GROUP BY MONTH(order_purchase_timestamp),
         MONTHNAME(order_purchase_timestamp)
ORDER BY delayed_orders DESC;


-- =========================================================
-- 2. Customer Satisfaction Analysis
-- =========================================================

-- 2.1 Overall average review score
SELECT
    ROUND(AVG(review_score), 2) AS average_review_score
FROM reviews;

-- 2.2 Count of one-star and five-star reviews
SELECT
    SUM(CASE WHEN review_score = 1 THEN 1 ELSE 0 END) AS one_star_reviews,
    SUM(CASE WHEN review_score = 5 THEN 1 ELSE 0 END) AS five_star_reviews
FROM reviews;

-- 2.3 States with the lowest average review score
SELECT
    c.customer_state,
    ROUND(AVG(r.review_score), 2) AS average_review_score
FROM reviews r
JOIN orders o
    ON r.order_id = o.order_id
JOIN customers c
    ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY average_review_score ASC;

-- 2.4 Compare review scores for late vs on-time deliveries
SELECT
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status,

    ROUND(AVG(r.review_score), 2) AS average_review_score

FROM orders o

JOIN reviews r
    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL

GROUP BY
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END;

-- 2.5 Percentage of reviews below 3 stars
SELECT
    ROUND(
        SUM(CASE WHEN review_score < 3 THEN 1 ELSE 0 END) * 100.0
        / COUNT(*),
        2
    ) AS percentage_reviews_below_3
FROM reviews;


-- =========================================================
-- 3. Customer Retention Analysis
-- =========================================================

-- 3.1 Number of unique customers
SELECT
    COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;

-- 3.2 Month in which the most customers made their first purchase
-- A customer's acquisition month is based on their first order date.
SELECT
    MONTHNAME(first_order_date) AS acquired_month,
    COUNT(*) AS new_customers
FROM (
    SELECT
        c.customer_unique_id,
        MIN(o.order_purchase_timestamp) AS first_order_date
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS customer_first_date
GROUP BY MONTH(first_order_date),
         MONTHNAME(first_order_date)
ORDER BY new_customers DESC;

-- 3.3 Customers who placed more than one order (repeat customers)
SELECT
    COUNT(*) AS repeat_customers
FROM (
    SELECT
        c.customer_unique_id
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(DISTINCT o.order_id) > 1
) AS repeat_customer_list;

-- 3.4 Repeat purchase rate (percentage of unique customers with 2+ orders)
SELECT
    ROUND(
        SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) * 100.0
        / COUNT(*),
        2
    ) AS repeat_purchase_rate_percentage
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS customer_order_counts;


-- =========================================================
-- 4. Seller Performance Analysis
-- =========================================================

-- 4.1 Number of unique sellers
SELECT
    COUNT(DISTINCT seller_id) AS unique_sellers
FROM sellers;

-- 4.2 Top 10 sellers by number of orders
SELECT
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) AS total_orders
FROM order_items oi
GROUP BY oi.seller_id
ORDER BY total_orders DESC
LIMIT 10;

-- 4.3 Top 10 sellers by item revenue
SELECT
    oi.seller_id,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id
ORDER BY total_revenue DESC
LIMIT 10;

-- 4.4 Average review score by seller
SELECT
    oi.seller_id,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN reviews r
    ON oi.order_id = r.order_id
GROUP BY oi.seller_id
ORDER BY avg_review_score DESC
LIMIT 10;

-- 4.5 Average delivery delay by seller (days)
-- Positive values mean delivery occurred after the estimated date.
SELECT
    oi.seller_id,
    ROUND(
        AVG(DATEDIFF(o.order_delivered_customer_date,
                     o.order_estimated_delivery_date)),
        2
    ) AS avg_delay_days
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY oi.seller_id
ORDER BY avg_delay_days DESC;


-- =========================================================
-- 5. Product & Revenue Analysis
-- =========================================================

-- 5.1 Total revenue from delivered orders (item price only)
SELECT
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- 5.2 Average order value (item price only)
SELECT
    ROUND(
        SUM(oi.price) / COUNT(DISTINCT o.order_id),
        2
    ) AS average_order_value
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered';

-- 5.3 Product categories generating the highest revenue
SELECT
    p.product_category_name,
    ROUND(SUM(oi.price), 2) AS category_revenue
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name
ORDER BY category_revenue DESC;

-- 5.4 Top 10 products by revenue
SELECT
    oi.product_id,
    ROUND(SUM(oi.price), 2) AS product_revenue
FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.product_id
ORDER BY product_revenue DESC
LIMIT 10;

-- 5.5 Number of items sold by product category
SELECT
    p.product_category_name,
    COUNT(*) AS items_sold
FROM order_items oi
JOIN products p
    ON oi.product_id = p.product_id
JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.product_category_name
ORDER BY items_sold DESC;
