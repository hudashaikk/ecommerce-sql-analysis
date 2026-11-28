"""
Load the Olist Kaggle CSVs into MySQL.

Usage:
    1. Download "Brazilian E-Commerce Public Dataset by Olist" from Kaggle
       and unzip the CSVs into ./data/
    2. Run sql/01_schema.sql first to create the empty tables.
    3. pip install -r requirements.txt
    4. python python/load_data.py --user root --password YOUR_PASSWORD
"""
import argparse
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

# (csv file, table name, datetime columns) -- order matters because of foreign keys
FILES = [
    ("olist_customers_dataset.csv", "customers", []),
    ("olist_sellers_dataset.csv", "sellers", []),
    ("olist_products_dataset.csv", "products", []),
    ("product_category_name_translation.csv", "category_translation", []),
    ("olist_orders_dataset.csv", "orders", [
        "order_purchase_timestamp", "order_approved_at",
        "order_delivered_carrier_date", "order_delivered_customer_date",
        "order_estimated_delivery_date"]),
    ("olist_order_items_dataset.csv", "order_items", ["shipping_limit_date"]),
    ("olist_order_payments_dataset.csv", "order_payments", []),
    ("olist_order_reviews_dataset.csv", "order_reviews",
     ["review_creation_date", "review_answer_timestamp"]),
]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default="localhost")
    p.add_argument("--port", default=3306, type=int)
    p.add_argument("--user", default="root")
    p.add_argument("--password", default="")
    p.add_argument("--db", default="olist")
    p.add_argument("--data-dir", default="data")
    a = p.parse_args()

    # URL.create handles special characters (@ : / # etc.) in the password safely
    engine = create_engine(
        URL.create(
            "mysql+pymysql",
            username=a.user,
            password=a.password,
            host=a.host,
            port=a.port,
            database=a.db,
            query={"charset": "utf8mb4"},
        )
    )
    data_dir = Path(a.data_dir)

    for csv_name, table, date_cols in FILES:
        path = data_dir / csv_name
        if not path.exists():
            raise SystemExit(f"Missing file: {path}")
        df = pd.read_csv(path, parse_dates=date_cols)
        df = df.astype(object).where(df.notna(), None)  # NaN -> NULL
        df.to_sql(table, engine, if_exists="append", index=False,
                  chunksize=5000, method="multi")
        print(f"loaded {len(df):>7,} rows -> {table}")


if __name__ == "__main__":
    main()
