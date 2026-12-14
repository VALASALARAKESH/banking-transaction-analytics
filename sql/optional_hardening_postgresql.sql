-- Optional PostgreSQL changes: apply only after profiling and approval. Not tested here.
-- This assumes one row per logical transaction; for event history use a separate event fact.
ALTER TABLE fact_transaction ADD CONSTRAINT uq_transaction_id UNIQUE(transaction_id);
ALTER TABLE dim_exchange_rate ADD CONSTRAINT uq_daily_rate UNIQUE(from_currency_dim_key,to_currency_dim_key,rate_date,rate_source);
ALTER TABLE dim_exchange_rate ADD CONSTRAINT positive_rate CHECK(exchange_rate>0);
CREATE UNIQUE INDEX uq_customer_current ON dim_customer(customer_id) WHERE is_current;
CREATE UNIQUE INDEX uq_account_current ON dim_account(account_id) WHERE is_current;
ALTER TABLE dim_customer ADD CHECK ((end_date IS NULL)=is_current AND (end_date IS NULL OR end_date>effective_date));
ALTER TABLE dim_account ADD CHECK ((end_date IS NULL)=is_current AND (end_date IS NULL OR end_date>effective_date));
-- This only protects a surrogate version; enforce stable account ID/day/currency in ETL or a separate durable-key table.
ALTER TABLE fact_account_balance_daily ADD UNIQUE(account_dim_key,date_dim_key,currency_dim_key);
-- Replace cascade/SET NULL relationships with RESTRICT where required by audit policy (not automated here).
-- For overlapping intervals use an exclusion constraint or transactional ETL check after selecting the production database design.
