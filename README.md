# Ecommerce Sales Warehouse in Snowflake

A personal project that takes about 100,000 real orders from raw CSV files to a tested star schema in Snowflake, then uses it to answer five business questions.

**Tools:** Snowflake, SQL, Python (pandas, Snowflake connector), Jupyter, VS Code

## Key findings

All amounts are in Brazilian reais (R$).

1. **Growth stalled in 2018.** Monthly revenue climbed through 2017 and peaked at R$1.0M in November. It then leveled off, and June to August 2018 averaged about 13% below March to May.
2. **Late orders get far worse reviews.** They average 2.27 stars, compared to 4.29 for orders that arrive on time. More than half of late orders (53.8%) get one star, against 6.6% of on time orders.
3. **Almost nobody comes back.** Only 3.04% of customers (2,888 of 94,990) placed more than one order, so growth depended on finding new customers.
4. **Health and beauty leads.** It earned R$1.26M. Watches and gifts came close at R$1.20M with far fewer items sold (5,970 against 9,634).

**Recommendation:** Put on time delivery first, starting with the high volume sellers that have the highest late rates (query 3 in `sql/07_analysis.sql`). About 7% of reviewed deliveries were late, but they draw one star reviews at 8 times the rate of on time orders. The data shows a strong link, not proof that lateness alone causes the low scores.

![Monthly revenue](docs/monthly_revenue.png)

![Top 10 categories](docs/top_categories.png)

## How it works

```mermaid
flowchart LR
    A[9 CSV files] -->|Python PUT| B[Snowflake stage]
    B -->|COPY INTO| C[RAW<br/>untouched text]
    C -->|SQL| D[STAGING<br/>typed and cleaned]
    D -->|SQL| E[MARTS<br/>facts and dimensions]
    E --> F[Checks and analysis]
```

| Layer | Purpose |
|---|---|
| RAW | Exact copy of the source files, with every column stored as text |
| STAGING | Correct data types, tidy text, one review per order, one location per zip code |
| MARTS | Star schema used for analysis |

## Data model

```mermaid
erDiagram
    DIM_CUSTOMER ||--o{ FACT_ORDERS : places
    DIM_CUSTOMER ||--o{ FACT_ORDER_ITEMS : buys
    DIM_PRODUCT ||--o{ FACT_ORDER_ITEMS : "sold as"
    DIM_SELLER ||--o{ FACT_ORDER_ITEMS : sells
    DIM_DATE ||--o{ FACT_ORDER_ITEMS : "purchased on"
    DIM_DATE ||--o{ FACT_ORDERS : "purchased on"
    FACT_ORDERS ||--o{ FACT_ORDER_ITEMS : contains
    FACT_ORDERS ||--o{ FACT_PAYMENTS : "paid by"
```

| Fact table | One row is |
|---|---|
| FACT_ORDER_ITEMS | One item in an order |
| FACT_ORDERS | One order, with its delivery time and review score |
| FACT_PAYMENTS | One payment on an order |

## Design decisions

**Payments have their own fact table.** An order can have several payments. Joining payments directly to items copies each item once per payment, which adds 4,951 false rows and overstates revenue by 4.5%.

| Version | Rows | Revenue (R$) |
|---|---|---|
| Correct | 112,650 | 13,591,643.70 |
| Joined to payments | 117,601 | 14,209,115.34 |

**Raw data loads as text.** A badly formatted value cannot stop the load, and staging can be rebuilt at any time without loading the files again.

**The latest review wins.** Some orders have more than one review. `QUALIFY ROW_NUMBER()` keeps the most recent, leaving 98,673 reviews from 99,224.

**Repeat buyers use `customer_unique_id`.** The source creates a new `customer_id` for every order, so counting that column would show no repeat customers.

## Data quality

* Row counts for all 9 raw tables match the source files.
* Item count and total price match between staging and the fact table.
* Total payments of R$16,008,872.12 match a separately published analysis of the same dataset.
* All 8 checks in `sql/06_checks.sql` return zero problems. They cover duplicate keys, missing customers, products, sellers and dates, and negative prices.

Snowflake standard tables do not enforce primary or foreign keys, so these checks do that job.

**Known data issues, left as they are:**
* 2,965 orders have no delivery date recorded.
* 9 payments have a value of zero: 6 vouchers and 3 canceled orders with no payment type.
* September to December 2016 and September 2018 are nearly empty, so the revenue trend covers January 2017 to August 2018.

## Repository

```
02_load_raw.ipynb      loads all 9 files into Snowflake
sql/
  01_setup.sql         warehouse, database and schemas
  03_explore.sql       questions asked of the raw data
  04_staging.sql       cleaned tables
  05_marts.sql         facts and dimensions
  06_checks.sql        data quality checks and the payments join demo
  07_analysis.sql      five business questions
docs/                  screenshots and PDF summary
```

## Run it yourself

1. Download the [Olist dataset from Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and put the 9 CSV files in a folder named `data`.
2. Install the packages: `python -m pip install jupyter python-dotenv "snowflake-connector-python[pandas]"`
3. Create a `.env` file with `SF_ACCOUNT`, `SF_USER` and `SF_PASSWORD`.
4. Run `sql/01_setup.sql` in Snowflake.
5. Run `02_load_raw.ipynb`.
6. Run the remaining SQL files in number order.

## What I would add next

* Scheduled loads that only pick up new data
* Automated tests that run after every load
* The same pipeline in Databricks with PySpark, to compare the two

## Data source

Brazilian E-Commerce Public Dataset by Olist, published on Kaggle under CC BY-NC-SA 4.0. The data is not included in this repository.
