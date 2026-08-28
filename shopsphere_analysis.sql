USE shopsphere;
-- ============================================================
-- 1. ORDER STATUS DISTRIBUTION
-- ============================================================
SELECT order_status,
COUNT(*) AS total_orders,
ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM orders), 2) AS order_percentage
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- ============================================================
-- 2. ORDER VALUE BY STATUS
-- ============================================================
SELECT order_status, COUNT(*) AS total_orders,
SUM(order_total) AS total_order_value,
ROUND(AVG(order_total), 2) AS average_order_value
FROM orders
GROUP BY order_status
ORDER BY total_order_value DESC;

-- ============================================================
-- 3. OVERALL BUSINESS KPIs
-- ============================================================
SELECT COUNT(*) AS successful_orders,
ROUND(SUM(order_total), 2) AS total_revenue,
ROUND(AVG(order_total), 2) AS average_order_value
FROM orders
WHERE order_status IN ('Delivered', 'Shipped');

-- ============================================================
-- 4. REVENUE BY CATEGORY
-- ============================================================
SELECT c.category_name,
SUM(oi.line_total) AS total_revenue
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.category_id, c.category_name
ORDER BY total_revenue DESC;

-- ============================================================
-- 5. AVERAGE ITEM VALUE BY CATEGORY
-- ============================================================
SELECT c.category_name,
ROUND(AVG(oi.line_total), 2) AS average_item_value
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.category_name, c.category_id
ORDER BY average_item_value DESC;

-- ============================================================
-- 6. CATEGORY PERFORMANCE: REVENUE AND ORDERS
-- ============================================================
SELECT c.category_name,
SUM(oi.line_total) AS total_revenue,
COUNT(DISTINCT o.order_id) AS total_orders,
ROUND(SUM(oi.line_total) / COUNT(DISTINCT o.order_id), 2) AS average_revenue_per_order
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.category_id, c.category_name
ORDER BY average_revenue_per_order DESC;

-- ============================================================
-- 7. TOP 10 CUSTOMERS BY TOTAL SPENDING
-- ============================================================
SELECT c.customer_id, c.customer_name, 
COUNT(o.order_id) AS total_orders,
ROUND(SUM(o.order_total), 2) AS total_spent
FROM customers c JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.customer_id, c.customer_name
ORDER BY total_spent DESC
LIMIT 10;

-- ============================================================
-- 8. TOP 10 CUSTOMERS BY ORDER COUNT
-- ============================================================
SELECT c.customer_id, c.customer_name,
COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.customer_id, c.customer_name
ORDER BY total_orders DESC
LIMIT 10;

-- ============================================================
-- 9. HIGH-FREQUENCY CUSTOMERS
-- Customers with at least 5 successful orders
-- ============================================================
SELECT c.customer_id, c.customer_name,
COUNT(o.order_id) AS total_orders,
ROUND(SUM(o.order_total), 2) AS total_spent
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(o.order_id) >= 5
ORDER BY total_spent DESC, total_orders DESC
LIMIT 10;

-- ============================================================
-- 10. TOP 10 PRODUCTS BY QUANTITY SOLD
-- ============================================================
SELECT p.product_id, p.product_name,
SUM(oi.quantity) AS total_quantity_sold
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY p.product_id, p.product_name
ORDER BY total_quantity_sold DESC
LIMIT 10;

-- ============================================================
-- 11. TOP 3 PRODUCTS WITHIN EACH CATEGORY
-- ============================================================
WITH product_revenue AS (SELECT 
c.category_name, p.product_id, p.product_name,
SUM(oi.line_total) AS total_revenue
FROM orders o JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
WHERE o.order_status IN ('Delivered', 'Shipped')
GROUP BY c.category_name, p.product_id, p.product_name),
ranked_products AS (SELECT
category_name, product_name, total_revenue,
ROW_NUMBER() OVER (PARTITION BY category_name
ORDER BY total_revenue DESC) AS product_rank
FROM product_revenue)
SELECT category_name, product_name, total_revenue, product_rank
FROM ranked_products
WHERE product_rank <= 3
ORDER BY category_name, product_rank;

-- ============================================================
-- 12. PAYMENT METHOD PERFORMANCE
-- ============================================================
SELECT p.payment_method,
COUNT(DISTINCT p.order_id) AS total_orders,
SUM(p.payment_amount) AS total_payment
FROM payments p 
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status IN ('Delivered', 'Shipped')
AND p.payment_status = 'Paid'
GROUP BY p.payment_method
ORDER BY total_payment DESC;

-- ============================================================
-- 13. AVERAGE TRANSACTION VALUE BY PAYMENT METHOD
-- ============================================================
SELECT p.payment_method,
COUNT(DISTINCT p.order_id) AS total_orders,
SUM(p.payment_amount) AS total_payment,
ROUND(SUM(p.payment_amount) / COUNT(DISTINCT p.order_id), 2) AS average_transaction_value
FROM payments p
JOIN orders o ON p.order_id = o.order_id
WHERE o.order_status IN ('Delivered', 'Shipped')
AND p.payment_status = 'Paid'
GROUP BY p.payment_method
ORDER BY average_transaction_value DESC;

-- ============================================================
-- 14. CANCELLED AND RETURNED ORDERS
-- ============================================================
SELECT order_status,
COUNT(*) AS total_orders,
SUM(order_total) AS total_order_value,
ROUND(AVG(order_total), 2) AS average_total_value
FROM orders
WHERE order_status IN ('Cancelled', 'Returned')
GROUP BY order_status
ORDER BY total_order_value DESC;

-- ============================================================
-- 15. MONTHLY REVENUE AND MONTH-OVER-MONTH GROWTH
-- ============================================================
WITH monthly_revenue AS (SELECT 
DATE_FORMAT(order_date, '%Y-%m') AS order_month,
SUM(order_total) AS monthly_revenue
FROM orders
WHERE order_status IN ('Delivered', 'Shipped')
GROUP BY DATE_FORMAT(order_date, '%Y-%m')
),
revenue_with_previous AS (
SELECT order_month, monthly_revenue,
LAG(monthly_revenue) OVER (ORDER BY order_month) AS previous_month_revenue
FROM monthly_revenue)
SELECT order_month, monthly_revenue, previous_month_revenue,
ROUND((monthly_revenue - previous_month_revenue)* 100.0 / previous_month_revenue, 2
) AS mom_growth_percentage
FROM revenue_with_previous
ORDER BY order_month;

-- ============================================================
-- 16. CUSTOMERS WITH NO ORDERS
-- ============================================================
SELECT c.customer_id, c.customer_name, c.email
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

-- ============================================================
-- 17. ONE-TIME VS REPEAT CUSTOMERS
-- ============================================================
SELECT customer_type, customer_count,
ROUND(customer_count * 100.0 / SUM(customer_count) OVER (), 2
) AS customer_percentage
FROM (SELECT
CASE WHEN order_count = 1 
THEN 'One-Time Customer'
ELSE 'Repeat Customer'
END AS customer_type,
COUNT(*) AS customer_count
FROM (SELECT customer_id,
COUNT(order_id) AS order_count
FROM orders
WHERE order_status IN ('Delivered', 'Shipped')
GROUP BY customer_id) AS customer_orders
GROUP BY 
CASE WHEN order_count = 1 
THEN 'One-Time Customer'
ELSE 'Repeat Customer'
END) AS customer_segments;
