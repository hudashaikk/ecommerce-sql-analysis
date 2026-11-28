-- =====================================================================
-- Olist E-Commerce Analysis | Data quality checks
-- Always validate the data before analysing it.
-- =====================================================================
USE olist;

-- DQ1. Row counts per table (compare with the Kaggle file sizes)
SELECT 'customers' AS tbl, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'sellers',        COUNT(*) FROM sellers
UNION ALL SELECT 'products',       COUNT(*) FROM products
UNION ALL SELECT 'orders',         COUNT(*) FROM orders
UNION ALL SELECT 'order_items',    COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',  COUNT(*) FROM order_reviews;

-- DQ2. Orders that have no line items (cancelled / unavailable orders are expected here)
SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE oi.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- DQ3. "Delivered" orders that are missing a delivery date
SELECT COUNT(*) AS delivered_without_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NULL;

-- DQ4. Orders with more than one review (raw data has duplicates)
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (
    SELECT order_id
    FROM order_reviews
    GROUP BY order_id
    HAVING COUNT(*) > 1
) t;

-- DQ5. Products with no category name
SELECT COUNT(*) AS products_without_category
FROM products
WHERE product_category_name IS NULL;

-- DQ6. Orders where amount paid differs from items + freight by more than 1 currency unit
SELECT COUNT(*) AS orders_with_payment_mismatch
FROM (
    SELECT oi.order_id,
           SUM(oi.price + oi.freight_value) AS items_total,
           MAX(p.paid)                      AS paid_total
    FROM order_items oi
    JOIN (SELECT order_id, SUM(payment_value) AS paid
          FROM order_payments GROUP BY order_id) p ON p.order_id = oi.order_id
    GROUP BY oi.order_id
    HAVING ABS(SUM(oi.price + oi.freight_value) - MAX(p.paid)) > 1
) t;

-- DQ7. Date range covered by the data
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM orders;
