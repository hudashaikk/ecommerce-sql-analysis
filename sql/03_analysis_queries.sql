-- =====================================================================
-- Olist E-Commerce Analysis | 20 business questions
-- Dialect: MySQL 8+ / MariaDB 10.6+
--
-- Definitions used throughout
--   Revenue (GMV) = SUM(order_items.price) for DELIVERED orders, freight excluded
--   Customer      = customer_unique_id (customer_id changes with every order)
-- =====================================================================
USE olist;

-- ---------------------------------------------------------------------
-- SECTION A: BUSINESS OVERVIEW
-- ---------------------------------------------------------------------

-- Q1. What is the overall size of the business?
SELECT COUNT(DISTINCT o.order_id)                                    AS total_orders,
       COUNT(DISTINCT c.customer_unique_id)                          AS unique_customers,
       COUNT(DISTINCT oi.seller_id)                                  AS active_sellers,
       ROUND(SUM(oi.price), 2)                                       AS revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2)          AS avg_order_value
FROM orders o
JOIN customers   c  ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
WHERE o.order_status = 'delivered';

-- Q2. How many orders end up in each status, and what share is lost?
SELECT order_status,
       COUNT(*)                                          AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- Q3. How do orders, revenue and average order value trend month by month?
SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')      AS order_month,
       COUNT(DISTINCT o.order_id)                            AS orders,
       ROUND(SUM(oi.price), 2)                               AS revenue,
       ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2)  AS avg_order_value
FROM orders o
JOIN order_items oi ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY order_month
ORDER BY order_month;

-- Q4. What is the month-over-month revenue growth?  (CTE + LAG)
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
           SUM(oi.price)                                    AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_month
)
SELECT order_month,
       ROUND(revenue, 2)                                                       AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY order_month), 2)                      AS prev_month_revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY order_month))
                 / LAG(revenue) OVER (ORDER BY order_month), 2)                AS mom_growth_pct
FROM monthly
ORDER BY order_month;

-- Q5. What is the cumulative (running) revenue over time?
WITH monthly AS (
    SELECT DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
           SUM(oi.price)                                    AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_month
)
SELECT order_month,
       ROUND(revenue, 2)                                              AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY order_month), 2)             AS cumulative_revenue
FROM monthly
ORDER BY order_month;

-- ---------------------------------------------------------------------
-- SECTION B: PRODUCTS & CATEGORIES
-- ---------------------------------------------------------------------

-- Q6. Which 10 product categories earn the most revenue?
SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       COUNT(*)                          AS items_sold,
       ROUND(SUM(oi.price), 2)           AS revenue,
       ROUND(AVG(oi.price), 2)           AS avg_item_price
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY revenue DESC
LIMIT 10;

-- Q7. Pareto (80/20) check: how many categories generate 80% of revenue?
WITH cat AS (
    SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM order_items oi
    JOIN orders   o ON o.order_id   = oi.order_id
    JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category
),
ranked AS (
    SELECT category,
           revenue,
           SUM(revenue) OVER (ORDER BY revenue DESC ROWS UNBOUNDED PRECEDING) AS running_revenue,
           SUM(revenue) OVER ()                                               AS total_revenue,
           ROW_NUMBER() OVER (ORDER BY revenue DESC)                          AS category_rank
    FROM cat
)
SELECT category_rank,
       category,
       ROUND(revenue, 2)                                   AS revenue,
       ROUND(100 * running_revenue / total_revenue, 2)     AS cumulative_pct,
       CASE WHEN 100 * running_revenue / total_revenue <= 80 THEN 'Top 80%' ELSE 'Long tail' END AS bucket
FROM ranked
ORDER BY category_rank;

-- Q8. Which high-revenue categories have the worst customer reviews?
WITH order_score AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews
    GROUP BY order_id
),
cat AS (
    SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(oi.price)   AS revenue,
           AVG(os.score)   AS avg_review,
           COUNT(*)        AS items_sold
    FROM order_items oi
    JOIN orders   o  ON o.order_id   = oi.order_id
    JOIN products p  ON p.product_id = oi.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    LEFT JOIN order_score os ON os.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY category
),
ranked AS (
    SELECT *, RANK() OVER (ORDER BY revenue DESC) AS revenue_rank FROM cat
)
SELECT category, revenue_rank, ROUND(revenue, 2) AS revenue,
       ROUND(avg_review, 2) AS avg_review, items_sold
FROM ranked
WHERE revenue_rank <= 20
ORDER BY avg_review ASC;

-- Q9. Which categories have the heaviest freight burden relative to price?
SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       COUNT(*)                                                  AS items_sold,
       ROUND(AVG(oi.price), 2)                                   AS avg_price,
       ROUND(AVG(oi.freight_value), 2)                           AS avg_freight,
       ROUND(100 * SUM(oi.freight_value) / SUM(oi.price), 2)     AS freight_pct_of_price
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
HAVING COUNT(*) >= 50
ORDER BY freight_pct_of_price DESC
LIMIT 10;

-- ---------------------------------------------------------------------
-- SECTION C: CUSTOMERS & GEOGRAPHY
-- ---------------------------------------------------------------------

-- Q10. Which states drive revenue, and what share does each hold?
SELECT c.customer_state,
       COUNT(DISTINCT o.order_id)                              AS orders,
       ROUND(SUM(oi.price), 2)                                 AS revenue,
       ROUND(100 * SUM(oi.price) / SUM(SUM(oi.price)) OVER (), 2) AS revenue_share_pct
FROM orders o
JOIN customers   c  ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id   = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY revenue DESC;

-- Q11. What share of customers are repeat buyers?
WITH cust_orders AS (
    SELECT c.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*)                                             AS total_customers,
       SUM(orders > 1)                                      AS repeat_customers,
       ROUND(100 * SUM(orders > 1) / COUNT(*), 2)           AS repeat_rate_pct,
       ROUND(AVG(orders), 3)                                AS avg_orders_per_customer
FROM cust_orders;

-- Q12. How much revenue do the top 10% of customers generate?  (NTILE)
WITH spend AS (
    SELECT c.customer_unique_id, SUM(oi.price) AS total_spend
    FROM orders o
    JOIN customers   c  ON c.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id   = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
decile AS (
    SELECT customer_unique_id, total_spend,
           NTILE(10) OVER (ORDER BY total_spend DESC) AS spend_decile
    FROM spend
)
SELECT spend_decile,
       COUNT(*)                                                    AS customers,
       ROUND(SUM(total_spend), 2)                                  AS revenue,
       ROUND(100 * SUM(total_spend) / SUM(SUM(total_spend)) OVER (), 2) AS revenue_share_pct,
       ROUND(AVG(total_spend), 2)                                  AS avg_spend
FROM decile
GROUP BY spend_decile
ORDER BY spend_decile;

-- Q13. Cohort retention: of the customers who first bought in month X,
--      what % bought again 1, 2, 3... months later?
WITH cust_orders AS (
    SELECT c.customer_unique_id,
           EXTRACT(YEAR_MONTH FROM o.order_purchase_timestamp) AS order_ym
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
cohorts AS (
    SELECT customer_unique_id, order_ym,
           MIN(order_ym) OVER (PARTITION BY customer_unique_id) AS cohort_ym
    FROM cust_orders
),
activity AS (
    SELECT cohort_ym,
           PERIOD_DIFF(order_ym, cohort_ym)   AS months_since_first,
           COUNT(DISTINCT customer_unique_id) AS active_customers
    FROM cohorts
    GROUP BY cohort_ym, months_since_first
)
SELECT a.cohort_ym,
       a.months_since_first,
       a.active_customers,
       ROUND(100 * a.active_customers / s.cohort_size, 2) AS retention_pct
FROM activity a
JOIN (SELECT cohort_ym, active_customers AS cohort_size
      FROM activity WHERE months_since_first = 0) s ON s.cohort_ym = a.cohort_ym
WHERE a.months_since_first BETWEEN 0 AND 6
ORDER BY a.cohort_ym, a.months_since_first;

-- Q14. For customers who came back, how long did the second purchase take?
WITH ord AS (
    SELECT c.customer_unique_id AS cu,
           o.order_purchase_timestamp AS ts,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                              ORDER BY o.order_purchase_timestamp) AS rn
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
gaps AS (
    SELECT a.cu, DATEDIFF(b.ts, a.ts) AS days_to_second_order
    FROM ord a
    JOIN ord b ON b.cu = a.cu AND a.rn = 1 AND b.rn = 2
)
SELECT COUNT(*)                                         AS repeat_customers,
       ROUND(AVG(days_to_second_order), 1)              AS avg_days_to_second_order,
       ROUND(100 * SUM(days_to_second_order <= 30) / COUNT(*), 2) AS pct_within_30_days,
       ROUND(100 * SUM(days_to_second_order <= 90) / COUNT(*), 2) AS pct_within_90_days
FROM gaps;

-- Q15. RFM segmentation: who are our champions and who is at risk?
WITH ref AS (
    SELECT MAX(order_purchase_timestamp) AS ref_date FROM orders
),
rfm_base AS (
    SELECT c.customer_unique_id,
           DATEDIFF((SELECT ref_date FROM ref), MAX(o.order_purchase_timestamp)) AS recency_days,
           COUNT(DISTINCT o.order_id)                                            AS frequency,
           SUM(oi.price)                                                         AS monetary
    FROM orders o
    JOIN customers   c  ON c.customer_id = o.customer_id
    JOIN order_items oi ON oi.order_id   = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,   -- 5 = most recent
           CASE WHEN frequency >= 3 THEN 5
                WHEN frequency = 2  THEN 3
                ELSE 1 END                            AS f_score,   -- most buy only once
           NTILE(5) OVER (ORDER BY monetary ASC)      AS m_score    -- 5 = biggest spenders
    FROM rfm_base
),
segmented AS (
    SELECT *,
           CASE
               WHEN r_score >= 4 AND f_score >= 3 AND m_score >= 4 THEN 'Champions'
               WHEN f_score >= 3                                   THEN 'Loyal'
               WHEN r_score >= 4 AND m_score >= 4                  THEN 'Big new spenders'
               WHEN r_score >= 4                                   THEN 'Recent customers'
               WHEN r_score <= 2 AND m_score >= 4                  THEN 'At risk (high value)'
               WHEN r_score <= 2                                   THEN 'Lost / hibernating'
               ELSE 'Needs attention'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                            AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)    AS pct_customers,
       ROUND(SUM(monetary), 2)                             AS revenue,
       ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS pct_revenue,
       ROUND(AVG(recency_days), 0)                         AS avg_recency_days,
       ROUND(AVG(monetary), 2)                             AS avg_spend
FROM segmented
GROUP BY segment
ORDER BY revenue DESC;

-- ---------------------------------------------------------------------
-- SECTION D: PAYMENTS
-- ---------------------------------------------------------------------

-- Q16. Which payment methods do customers use, and how do instalments differ?
SELECT p.payment_type,
       COUNT(DISTINCT p.order_id)                                  AS orders,
       ROUND(SUM(p.payment_value), 2)                              AS total_paid,
       ROUND(AVG(p.payment_value), 2)                              AS avg_payment,
       ROUND(AVG(p.payment_installments), 2)                       AS avg_installments,
       ROUND(100 * SUM(p.payment_value) / SUM(SUM(p.payment_value)) OVER (), 2) AS pct_of_value
FROM order_payments p
JOIN orders o ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_paid DESC;

-- ---------------------------------------------------------------------
-- SECTION E: DELIVERY & OPERATIONS
-- ---------------------------------------------------------------------

-- Q17. Which states have the slowest delivery and the highest late rate?
SELECT c.customer_state,
       COUNT(*)                                                                       AS delivered_orders,
       ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS avg_delivery_days,
       ROUND(100 * SUM(o.order_delivered_customer_date > o.order_estimated_delivery_date)
                 / COUNT(*), 2)                                                       AS late_rate_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY avg_delivery_days DESC;

-- Q18. How much does late delivery hurt customer satisfaction?
WITH order_score AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews
    GROUP BY order_id
)
SELECT CASE
           WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date                    THEN '1. On time'
           WHEN DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) <= 3       THEN '2. 1-3 days late'
           WHEN DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) <= 7       THEN '3. 4-7 days late'
           ELSE '4. 8+ days late'
       END                       AS delivery_bucket,
       COUNT(*)                  AS orders,
       ROUND(AVG(os.score), 2)   AS avg_review_score,
       ROUND(100 * SUM(os.score <= 2) / COUNT(os.score), 2) AS pct_bad_reviews
FROM orders o
JOIN order_score os ON os.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_bucket
ORDER BY delivery_bucket;

-- Q19. Who are the top 3 sellers in every state, and are they well reviewed?
WITH order_score AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews
    GROUP BY order_id
),
seller_stats AS (
    SELECT s.seller_id,
           s.seller_state,
           COUNT(DISTINCT oi.order_id)  AS orders,
           SUM(oi.price)                AS revenue,
           AVG(os.score)                AS avg_review
    FROM order_items oi
    JOIN orders  o  ON o.order_id  = oi.order_id
    JOIN sellers s  ON s.seller_id = oi.seller_id
    LEFT JOIN order_score os ON os.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY s.seller_id, s.seller_state
    HAVING COUNT(DISTINCT oi.order_id) >= 20          -- ignore tiny sellers
),
ranked AS (
    SELECT *,
           RANK() OVER (PARTITION BY seller_state ORDER BY revenue DESC) AS state_rank
    FROM seller_stats
)
SELECT seller_state, state_rank, seller_id, orders,
       ROUND(revenue, 2) AS revenue, ROUND(avg_review, 2) AS avg_review
FROM ranked
WHERE state_rank <= 3
ORDER BY seller_state, state_rank;

-- ---------------------------------------------------------------------
-- SECTION F: WHEN DO CUSTOMERS BUY?
-- ---------------------------------------------------------------------

-- Q20. Which day of week and time of day get the most orders?
SELECT DAYNAME(order_purchase_timestamp)                       AS day_of_week,
       CASE
           WHEN HOUR(order_purchase_timestamp) BETWEEN 0  AND 5  THEN '1. Night (00-05)'
           WHEN HOUR(order_purchase_timestamp) BETWEEN 6  AND 11 THEN '2. Morning (06-11)'
           WHEN HOUR(order_purchase_timestamp) BETWEEN 12 AND 17 THEN '3. Afternoon (12-17)'
           ELSE '4. Evening (18-23)'
       END                                                     AS time_of_day,
       COUNT(*)                                                AS orders
FROM orders
WHERE order_status = 'delivered'
GROUP BY day_of_week, time_of_day, DAYOFWEEK(order_purchase_timestamp)
ORDER BY DAYOFWEEK(order_purchase_timestamp), time_of_day;
