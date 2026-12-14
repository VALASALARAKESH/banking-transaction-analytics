# Banking Transaction Analytics

A dimensional data modeling portfolio project for banking transactions, historical customer/account attributes, currency conversion, settlement and daily account balances. The baseline is the supplied reference model; the sample dataset and analytical SQL are original demonstration extensions.

**SQL · PostgreSQL · Hybrid star/snowflake · SCD Type 2 · Periodic snapshots · Multi-currency analytics**

## Business problem
Finance, Risk and Operations need consistent transaction volume, status monitoring, account balances, customer segments and exchange-rate reporting. Design targets in the challenge are 100M+ accounts, 1B+ daily transactions, 100+ currencies and seven years of audit retention. These are scenario assumptions, not measured results or universal legal requirements.

## Original data model

![Original banking data model with transparent background](assets/erd.png)

The source WebP, SQL and JSON are preserved. The PNG has the original resolution (1951 × 2048), with only the external white matte and Saved badge removed; no table is redrawn. Original visual connections and layout imperfections remain. `model/schema-canvas-complete.json` is a separate optional export that adds the three missing visual edges (counterparty account, settlement date and settlement currency); its logical schema is unchanged. The canvas has not been re-rendered in the original editor.

## Model inventory

| Table | Columns | Grain / purpose |
|---|---:|---|
| fact_transaction | 17 | One logical transaction, including failed/pending (demo convention) |
| fact_account_balance_daily | 11 | One stable account, currency, business date |
| dim_account | 10 | One account historical version |
| dim_customer | 10 | One customer historical version |
| dim_date | 8 | One calendar date |
| dim_time | 6 | One time value (minute in this demo) |
| dim_currency | 5 | One currency |
| dim_account_type | 5 | One account type |
| dim_transaction_type | 5 | One transaction type |
| dim_transaction_status | 5 | One status |
| dim_exchange_rate | 6 | One directed currency pair, day and rate source |

11 tables, 88 columns, 18 logical foreign keys. Two fact tables share conformed Date, Account, Customer and Currency dimensions. Account Type is a normalized sub-dimension of Account; the exchange-rate reference table has two currency roles. The rate table contains a numeric measure, so it is not strictly a factless fact table.

### Transaction grain and role-playing dimensions

The supplied model does not enforce uniqueness of `transaction_id`. This demo defines a logical transaction as one request with a current status and optional settlement, not each status transition or each double-entry posting. For a full immutable audit trail, add a separate transaction event fact with event ID, transaction ID, timestamp, sequence, state and recorded time, and a separate ledger posting fact with debit/credit semantics. Do not count several states or two ledger legs as several payments. The same Date dimension plays transaction and settlement roles; Currency plays original and settlement roles; Account plays primary and counterparty roles. Nullable settlement attributes are expected until settlement is available. Multiple settlements require a separate settlement fact.

### FX and financial precision

Store original amount, booked USD amount and the actual original-to-USD rate on the fact. Example: fictional EUR 100 × 1.10 USD/EUR = USD 110 booked. Restating at a fictional 1.25 yields USD 125, but must not overwrite the booked USD 110. `settlement_exchange_rate` is interpreted in this demonstration as settlement units per original unit. Use explicit rate direction, source, timestamps, precision and rounding policy in production; rate corrections should be versioned. Original currency totals must be grouped by currency. The daily rate reference supports restatement, selecting one rate per pair/date/source and reporting missing rates explicitly. The demo rate source is `DEMO`, not a market quote.

### SCD Type 2

Account and Customer use surrogate keys and half-open date ranges: `effective_date <= fact_date < end_date` (NULL end is open). Demo customer C001 is Retail through Jan 1 and VIP from Jan 2; account A001 changes from Checking to Investment at the same boundary. Facts retain the version keys at event/snapshot time. Resolve incoming records using stable business IDs and event dates, end-date the old version and insert the new version atomically, prevent overlaps and multiple current versions, and handle late-arriving facts/changes. Day precision cannot distinguish intraday changes; use timestamps if needed. The sample includes historical versions, not a production SCD loader. Direct fact customer keys are authoritative for segmentation; account-to-customer links can become stale and require a documented owner/version policy.

### Semi-additive account balances

Balances are point-in-time stocks: sum across compatible accounts on the same date and in a common currency, not across dates. Use the last complete reporting snapshot for period-end balances, or calculate a separately defined time-weighted average. Daily minimums and maximums are not generally additive across accounts (extrema can occur at different times). Snapshots in this demo are illustrative independent ledger inputs, not derived from the five transaction rows. Validate completeness against an account universe and use a business calendar/cutoff. Multi-currency accounts require a currency-level snapshot grain.

## Analytics and KPI definitions

- Gross completed transaction volume: `SUM(usd_amount)` with completed status. This is not bank revenue or profit.
- Native transaction amount: group by original currency. Never sum different currencies as if identical units.
- Failed/pending monitoring: count all logical transactions by status; failure rate is failed / all. A failure is not confirmed fraud.
- Historical segmentation and account type: join the fact to stored surrogate version keys.
- Daily balances: sum USD balances grouped by snapshot date. Do not sum daily totals across time.
- FX restatement: use one explicit reporting date and source, preserve original booked USD. Missing rates must be reported, not silently dropped in production.
- Settlement volume: use settlement date and settlement currency, separate from transaction date.

Profitability requires fee, interest, cost, loss and ledger facts, which are absent. Customer lifetime value is an attribute in the original model, not a calculated metric; churn needs account lifecycle/cohort definitions. Suspicious pattern analysis needs event timestamps, status history and additional signals; this is not a fraud classifier.

## Run locally

Python 3, standard library only:

```bash
python tests/validate.py
```

The test harness adapts ALTER TABLE foreign keys to SQLite inline constraints without modifying the original SQL. It checks SQL/JSON agreement, foreign keys, executes 10 analytics and 10 quality queries, reconciles demo amounts with Python Decimal, and injects two errors to test detection. SQLite does not enforce PostgreSQL numeric precision, so this is not a financial certification or live PostgreSQL test.

For PostgreSQL, create a dedicated empty database and run (once):

```bash
psql -v ON_ERROR_STOP=1 --single-transaction -d banking_demo -f sql/schema.sql -f sql/sample_data.sql
psql -v ON_ERROR_STOP=1 -d banking_demo -f sql/analytics_queries.sql
psql -v ON_ERROR_STOP=1 -d banking_demo -f sql/quality_checks.sql
```

The quality queries should each return zero rows. Optional PostgreSQL constraints in `sql/optional_hardening_postgresql.sql` are a separate, untested migration. Do not run destructive commands or the reference schema against real banking data.

## Demonstration results

| Metric | Synthetic result |
|---|---:|
| Logical transactions | 5 |
| Completed / failed / pending | 3 / 1 / 1 |
| Completed gross USD volume | 650 |
| Retail / VIP completed USD volume | 410 / 240 |
| Daily balance USD Jan 1 / Jan 2 / Jan 3 | 1600 / 2040 / 2400 |
| Failed transaction rate | 20% |

All values are fictional and intentionally small. See `docs/local-validation.json` for reproducible query results.

## Production considerations

At the scenario scale, 1B transactions/day × 365 × 7 ≈ 2.555 trillion transaction rows before lifecycle events; 100M accounts × 365 × 7 ≈ 255.5 billion snapshots assuming one currency per account, constant population and no leap days. Consider date-partitioned columnar warehouse/lakehouse storage, appropriate clustering, incremental ingestion, idempotent stable IDs, preaggregates, and partition pruning. Benchmark representative workloads and retention costs; traditional FK indexes alone do not prove scale. Use restricted access, data classification, encryption, tokenized identifiers, auditable change history, reconciliations and legal retention/deletion policy. Original cascading FKs can erase historical facts; review and replace where audit preservation is needed. Seven years is a design assumption, not compliance certification.

## Repository structure

- `assets/`: original WebP and transparent PNG
- `model/`: original JSON and optional complete canvas edges
- `sql/`: original DDL, synthetic seed, analytics, quality checks, optional PostgreSQL hardening
- `tests/`: local validation harness
- `docs/`: actual local test results and technical review

## Attribution and scope

Based on the user-provided Banking Transaction Analytics learning challenge, reference ERD, SQL and JSON. Original reference materials belong to their respective owners; confirm redistribution permission before making a public repository. Demonstration extensions are clearly separated. No live bank data, production benchmark, compliance assessment or database deployment is claimed.
