# E-Commerce Sales & Customer Behavior Analysis (SQL)

An end-to-end SQL analysis of ~100k orders from **Olist**, a Brazilian online marketplace. The project answers 20 real business questions on revenue, products, customers, payments, delivery performance and sellers, using joins, CTEs, window functions and cohort logic.

**Tools:** MySQL 8 · SQL (CTEs, window functions, NTILE, LAG, RANK) · Python (pandas, SQLAlchemy) for loading data

---

## Business problem
The marketplace wants to know where its revenue comes from, who its best customers are, whether customers come back, and how delivery performance affects satisfaction, so it can decide where to invest.

## Dataset
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, ~100k orders, 2016-2018).

Tables used: `customers`, `orders`, `order_items`, `order_payments`, `order_reviews`, `products`, `sellers`, `product_category_name_translation`.

## Project structure
```
ecommerce-sql-analysis/
├── data/                          # put the Kaggle CSVs here (not committed)
├── python/load_data.py            # loads the CSVs into MySQL
├── sql/
│   ├── 01_schema.sql              # database + tables, keys, indexes
│   ├── 02_data_quality_checks.sql # 7 validation checks
│   └── 03_analysis_queries.sql    # 20 business questions
├── docs/insights.md               # findings and recommendations
├── requirements.txt
└── README.md
```

## How to run
```bash
# 1. Download the dataset from Kaggle and unzip the CSVs into ./data/
# 2. Create the empty database and tables
mysql -u root -p < sql/01_schema.sql

# 3. Load the data
pip install -r requirements.txt
python python/load_data.py --user root --password YOUR_PASSWORD

# 4. Validate, then analyse
mysql -u root -p < sql/02_data_quality_checks.sql
mysql -u root -p < sql/03_analysis_queries.sql
```
Works on MySQL 8+ and MariaDB 10.6+.

## Key definitions
- **Revenue (GMV):** sum of item `price` for orders with status `delivered` (freight excluded).
- **Customer:** `customer_unique_id`. The raw `customer_id` changes with every order, so using it would hide repeat buyers.
- **Late delivery:** delivered after `order_estimated_delivery_date`.

## Business questions answered
| # | Question | SQL techniques |
|---|----------|----------------|
| Q1 | How big is the business? (orders, customers, sellers, revenue, AOV) | multi-table joins, `COUNT DISTINCT` |
| Q2 | How are orders split by status? | window `SUM() OVER ()` |
| Q3 | Monthly orders, revenue and AOV trend | `DATE_FORMAT`, `GROUP BY` |
| Q4 | Month-over-month revenue growth | CTE, `LAG` |
| Q5 | Cumulative revenue over time | running total window |
| Q6 | Top 10 categories by revenue | `LEFT JOIN`, `COALESCE` |
| Q7 | Pareto: which categories make 80% of revenue? | cumulative window, `CASE` |
| Q8 | High-revenue categories with poor reviews | CTE, `RANK` |
| Q9 | Categories with heaviest freight burden | `HAVING` |
| Q10 | Revenue share by customer state | `SUM(SUM()) OVER ()` |
| Q11 | Repeat-customer rate | CTE, conditional aggregation |
| Q12 | Revenue concentration across customer deciles | `NTILE` |
| Q13 | Cohort retention (months since first purchase) | `MIN() OVER`, `PERIOD_DIFF` |
| Q14 | Days to second purchase | `ROW_NUMBER`, self-join |
| Q15 | RFM customer segmentation | `NTILE`, `CASE` segmentation |
| Q16 | Payment methods and instalments | aggregation |
| Q17 | Delivery time and late rate by state | `DATEDIFF`, conditional aggregation |
| Q18 | Impact of late delivery on review scores | bucketing with `CASE` |
| Q19 | Top 3 sellers per state with review quality | `RANK() OVER (PARTITION BY ...)` |
| Q20 | Orders by day of week and time of day | `DAYNAME`, `HOUR` |

## Key insights
- Revenue: R$13.22M from 96,478 delivered orders (93,358 customers, 2,970 sellers); average order value R$137.04 (Q1).
- Retention is the weak spot: only 3.00% of customers ordered more than once (Q11), although 50.55% of those who do return within 30 days (Q14).
- The top 10% of customers generate 41.10% of revenue; the bottom 50% generate only 16.69% (Q12).
- "Big new spenders" and "At risk (high value)" customers hold 58.14% of revenue from 30.32% of customers (Q15).
- Late delivery hurts reviews: on-time orders average 4.29 stars, but orders 4-7 days late average 2.11 and 8+ days late 1.70 (Q18).
- The top 16 product categories generate 78% of revenue (Q7), and SP, RJ and MG generate 63.38% (Q10).

Full findings: [docs/insights.md](docs/insights.md)

## Recommendations
1. Prevent deliveries running 4+ days late. They are under 5% of orders but get 68-79% bad reviews.
2. Run a win-back campaign for the 13,891 "At risk (high value)" customers.
3. Offer a reorder incentive within 30 days of delivery, when repeat customers are most likely to return.

## Data quality notes
775 orders have no line items (cancelled or unavailable) and are excluded from revenue. 547 orders have duplicate reviews, so scores are averaged per order. 610 products have no category and are labelled "unknown". 8 delivered orders lack a delivery date and are excluded from delivery analysis.

## Screenshots
**Late delivery vs customer reviews (Q18)**
![Late delivery vs reviews](docs/screenshots/q18_late_delivery_vs_reviews.png)

**Customer spend deciles (Q12)**
![Customer spend deciles](docs/screenshots/q12_customer_spend_deciles.png)

**RFM customer segments (Q15)**
![RFM segments](docs/screenshots/q15_rfm_segments.png)

**Business overview (Q1)**
![Business overview](docs/screenshots/q01_business_overview.png)

More result screenshots are in [`docs/screenshots`](docs/screenshots).

## What I learned
- Handling data quirks: one customer with many `customer_id`s, duplicate reviews, orders with no items.
- Avoiding join fan-out when combining items, payments and reviews.
- Using window functions to answer ranking, growth and cohort questions in one query.
