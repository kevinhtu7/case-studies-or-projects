# Incremental Orders Pipeline on Databricks

A pipeline that loads new order files as they arrive, updates existing orders, sets bad rows aside, and refreshes reporting tables without anyone clicking run.

**Built with:** Databricks (Free Edition), PySpark, SQL, Delta Lake, Auto Loader, Databricks Jobs

![The bronze, silver, and gold tasks, all succeeded](images/1_pipeline.png)

## The problem

An online store sends one file of orders each month. Some rows are new orders. Others are older orders that have since been delivered, so the same order can arrive twice.

Stacking the files together would count those orders twice. Simply removing duplicates could keep the old version and lose the delivery date. This pipeline keeps one current row per order.

## Result

| | |
|---|---|
| Orders in the original dataset | 99,441 |
| Monthly files processed | 26 |
| Rows across those files | 135,871 |
| Repeat rows handled as updates | 36,430 |
| **Orders in the final silver table** | **99,441, with 0 duplicates** |

![Total rows and distinct orders both equal 99,441](images/4_check.png)

## How it works

```mermaid
flowchart LR
    A[Monthly CSV files] --> B[Bronze: raw data]
    B --> C[Silver: clean, one row per order]
    B --> D[Quarantine: bad rows with a reason]
    C --> E[Gold: monthly summary]
```

| Layer | What it does |
|---|---|
| **Bronze** | Auto Loader ingests only files it has not seen, and records the source file and load time on every row |
| **Silver** | Fixes data types, quarantines bad rows, keeps the latest version of each order, and merges it into the table |
| **Gold** | Summarizes orders, delivery time, and late deliveries by month, plus orders by status |

A file arrival trigger starts the job when a new file lands. If silver ever contains duplicate orders, the job fails before gold is updated.

![One manual run followed by three started by file arrival](images/2_runs.png)

## Design decisions

**Why `MERGE`?** It checks whether an order is already in the table. If it is, the row is updated with newer details. If not, it is inserted. An update is only allowed from a newer file, so old data arriving late cannot overwrite current data.

![Merge result showing updated and inserted rows](images/3_merge.png)

**How does it know what to load?** The trigger decides when the job runs. The checkpoint decides what gets loaded, by tracking which files were already ingested.

**Why quarantine bad rows?** So that good rows are still ingested. Bad rows are saved with a reason and a source file, so they can be traced and fixed.

## What I tested

| Test | Result |
|---|---|
| Ran the same load twice | No rows were added the second time |
| The trigger missed a file | The next run loaded it, because it was not in the checkpoint |
| Sent a file with 3 broken rows and 1 good one | The good row loaded and the 3 broken rows were quarantined |
| Sent the oldest files last | The final count was still correct |

![Three quarantined rows, each with a reason](images/5_quarantine.png)

## What the data shows

Late deliveries reached 12.4% in November 2017, the busiest month, and 19% in March 2018. March had fewer orders than November, so volume alone does not explain the delays. By June 2018, the late rate was down to 1.2%.

![Monthly orders, delivery days, and late percentage](images/6_gold.png)

## What I would improve

* **Process only new rows in silver.** Bronze is incremental, but silver rereads all of bronze on every run. That is fine at this size and would be slow and costly at millions of rows.
* **Add the other tables**, such as payments and order items, to report on revenue.
* **Alert on quarantine volume**, so a sudden jump in bad rows gets noticed.

## Run it yourself

1. Create a free Databricks account and import the files in `notebooks/`.
2. Run `00_setup`.
3. Download the [Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and upload `olist_orders_dataset.csv` to the `workspace.bronze.source` volume.
4. Run `01_generate_monthly_files`. It creates the monthly files and sends the first one.
5. Create a job with `02_bronze`, `03_silver`, and `04_gold`, in that order.
6. Run the job once, then add a file arrival trigger on `/Volumes/workspace/bronze/landing/`.
7. Run `simulate_arrival` to send the remaining files. Run `simulate_bad_file` to test the quarantine.

## About the data

This project uses the public Olist Brazilian ecommerce dataset. The original is a single file, so I split it into monthly files to simulate new data arriving over time. The broken rows were created on purpose for testing.
