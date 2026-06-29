# Raw data — Olist Brazilian E-Commerce

The CSVs are **not committed** (they're large and freely available). Download
them here before running the setup scripts.

## How to get it

**Option 1 — Manual download (no account hassle):**
1. Go to <https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce> (free
   Kaggle account required).
2. Click **Download** (a single `archive.zip`).
3. Unzip its contents directly into this folder (`data/raw/`).

**Option 2 — Kaggle CLI:**
```bash
pip install kaggle                      # one-time
# put your kaggle.json API token in ~/.kaggle/ (Account → Create New Token)
kaggle datasets download -d olistbr/brazilian-ecommerce -p data/raw --unzip
```

## Expected files (9)

After unzipping, this folder should contain exactly:

```
olist_customers_dataset.csv
olist_geolocation_dataset.csv
olist_order_items_dataset.csv
olist_order_payments_dataset.csv
olist_order_reviews_dataset.csv
olist_orders_dataset.csv
olist_products_dataset.csv
olist_sellers_dataset.csv
product_category_name_translation.csv
```

All are UTF-8, comma-separated, with a header row and quoted text fields. The
load scripts in [../../sql/00_setup/](../../sql/00_setup/) expect these exact
filenames.
