CREATE TABLE "dim_date" (
	"date_dim_key" INTEGER NOT NULL UNIQUE,
	"full_date" DATE NOT NULL UNIQUE,
	"day_of_week" VARCHAR(255) NOT NULL,
	"month_name" VARCHAR(255) NOT NULL,
	"quarter" INTEGER NOT NULL,
	"year" INTEGER NOT NULL,
	"is_business_day" BOOLEAN NOT NULL,
	"is_month_end" BOOLEAN NOT NULL,
	PRIMARY KEY("date_dim_key")
);

CREATE TABLE "dim_time" (
	"time_dim_key" INTEGER NOT NULL UNIQUE,
	"time_24hr" TIME NOT NULL,
	"hour_24" INTEGER NOT NULL,
	"minute" INTEGER NOT NULL,
	"time_period" VARCHAR(255) NOT NULL,
	"business_hour_flag" BOOLEAN NOT NULL,
	PRIMARY KEY("time_dim_key")
);

CREATE TABLE "dim_customer" (
	"customer_dim_key" INTEGER NOT NULL UNIQUE,
	"customer_id" VARCHAR(255) NOT NULL,
	"customer_name" VARCHAR(255) NOT NULL,
	"country_code" VARCHAR(255) NOT NULL,
	"customer_segment" VARCHAR(255) NOT NULL,
	"kyc_status" VARCHAR(255) NOT NULL,
	"lifetime_value" DECIMAL(15,2),
	"effective_date" DATE NOT NULL,
	"end_date" DATE,
	"is_current" BOOLEAN NOT NULL,
	PRIMARY KEY("customer_dim_key")
);

CREATE TABLE "dim_account" (
	"account_dim_key" INTEGER NOT NULL UNIQUE,
	"account_id" VARCHAR(255) NOT NULL,
	"customer_dim_key" INTEGER NOT NULL,
	"account_type_dim_key" INTEGER NOT NULL,
	"account_status" VARCHAR(255) NOT NULL,
	"open_date" DATE NOT NULL,
	"close_date" DATE,
	"effective_date" DATE NOT NULL,
	"end_date" DATE,
	"is_current" BOOLEAN NOT NULL,
	PRIMARY KEY("account_dim_key")
);

CREATE TABLE "dim_account_type" (
	"account_type_dim_key" INTEGER NOT NULL UNIQUE,
	"account_type_code" VARCHAR(255) NOT NULL UNIQUE,
	"account_type_name" VARCHAR(255) NOT NULL,
	"account_category" VARCHAR(255) NOT NULL,
	"is_interest_bearing" BOOLEAN NOT NULL,
	PRIMARY KEY("account_type_dim_key")
);

CREATE TABLE "dim_currency" (
	"currency_dim_key" INTEGER NOT NULL UNIQUE,
	"currency_code" VARCHAR(255) NOT NULL UNIQUE,
	"currency_name" VARCHAR(255) NOT NULL,
	"country_code" VARCHAR(255) NOT NULL,
	"is_major_currency" BOOLEAN NOT NULL,
	PRIMARY KEY("currency_dim_key")
);

CREATE TABLE "dim_transaction_type" (
	"transaction_type_dim_key" INTEGER NOT NULL UNIQUE,
	"transaction_type_code" VARCHAR(255) NOT NULL UNIQUE,
	"transaction_type_name" VARCHAR(255) NOT NULL,
	"transaction_category" VARCHAR(255) NOT NULL,
	"affects_balance" BOOLEAN NOT NULL,
	PRIMARY KEY("transaction_type_dim_key")
);

CREATE TABLE "dim_transaction_status" (
	"transaction_status_dim_key" INTEGER NOT NULL UNIQUE,
	"status_code" VARCHAR(255) NOT NULL UNIQUE,
	"status_name" VARCHAR(255) NOT NULL,
	"is_completed" BOOLEAN NOT NULL,
	"include_in_revenue" BOOLEAN NOT NULL,
	PRIMARY KEY("transaction_status_dim_key")
);

CREATE TABLE "dim_exchange_rate" (
	"exchange_rate_dim_key" BIGINT NOT NULL UNIQUE,
	"from_currency_dim_key" INTEGER NOT NULL,
	"to_currency_dim_key" INTEGER NOT NULL,
	"rate_date" DATE NOT NULL,
	"exchange_rate" DECIMAL(10,6) NOT NULL,
	"rate_source" VARCHAR(255) NOT NULL,
	PRIMARY KEY("exchange_rate_dim_key")
);

CREATE TABLE "fact_transaction" (
	"transaction_dim_key" BIGINT NOT NULL UNIQUE,
	"account_dim_key" INTEGER NOT NULL,
	"counterparty_account_dim_key" INTEGER,
	"customer_dim_key" INTEGER NOT NULL,
	"transaction_date_dim_key" INTEGER NOT NULL,
	"transaction_time_dim_key" INTEGER NOT NULL,
	"settlement_date_dim_key" INTEGER,
	"transaction_type_dim_key" INTEGER NOT NULL,
	"transaction_status_dim_key" INTEGER NOT NULL,
	"original_currency_dim_key" INTEGER NOT NULL,
	"settlement_currency_dim_key" INTEGER,
	"original_amount" DECIMAL(18,4) NOT NULL,
	"usd_amount" DECIMAL(18,4) NOT NULL,
	"settlement_amount" DECIMAL(18,4),
	"exchange_rate_to_usd" DECIMAL(10,6) NOT NULL,
	"settlement_exchange_rate" DECIMAL(10,6),
	"transaction_id" VARCHAR(255) NOT NULL,
	PRIMARY KEY("transaction_dim_key")
);

CREATE TABLE "fact_account_balance_daily" (
	"account_balance_dim_key" BIGINT NOT NULL UNIQUE,
	"account_dim_key" INTEGER NOT NULL,
	"customer_dim_key" INTEGER NOT NULL,
	"date_dim_key" INTEGER NOT NULL,
	"currency_dim_key" INTEGER NOT NULL,
	"balance_amount" DECIMAL(18,4) NOT NULL,
	"balance_usd_amount" DECIMAL(18,4) NOT NULL,
	"average_daily_balance" DECIMAL(18,4) NOT NULL,
	"minimum_balance" DECIMAL(18,4) NOT NULL,
	"maximum_balance" DECIMAL(18,4) NOT NULL,
	"exchange_rate_to_usd" DECIMAL(10,6) NOT NULL,
	PRIMARY KEY("account_balance_dim_key")
);

ALTER TABLE "dim_account"
ADD FOREIGN KEY("customer_dim_key") REFERENCES "dim_customer"("customer_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "dim_account"
ADD FOREIGN KEY("account_type_dim_key") REFERENCES "dim_account_type"("account_type_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "dim_exchange_rate"
ADD FOREIGN KEY("from_currency_dim_key") REFERENCES "dim_currency"("currency_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "dim_exchange_rate"
ADD FOREIGN KEY("to_currency_dim_key") REFERENCES "dim_currency"("currency_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("account_dim_key") REFERENCES "dim_account"("account_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("counterparty_account_dim_key") REFERENCES "dim_account"("account_dim_key")
ON UPDATE NO ACTION ON DELETE SET NULL;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("customer_dim_key") REFERENCES "dim_customer"("customer_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("transaction_date_dim_key") REFERENCES "dim_date"("date_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("transaction_time_dim_key") REFERENCES "dim_time"("time_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("settlement_date_dim_key") REFERENCES "dim_date"("date_dim_key")
ON UPDATE NO ACTION ON DELETE SET NULL;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("transaction_type_dim_key") REFERENCES "dim_transaction_type"("transaction_type_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("transaction_status_dim_key") REFERENCES "dim_transaction_status"("transaction_status_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("original_currency_dim_key") REFERENCES "dim_currency"("currency_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_transaction"
ADD FOREIGN KEY("settlement_currency_dim_key") REFERENCES "dim_currency"("currency_dim_key")
ON UPDATE NO ACTION ON DELETE SET NULL;

ALTER TABLE "fact_account_balance_daily"
ADD FOREIGN KEY("account_dim_key") REFERENCES "dim_account"("account_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_account_balance_daily"
ADD FOREIGN KEY("customer_dim_key") REFERENCES "dim_customer"("customer_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_account_balance_daily"
ADD FOREIGN KEY("date_dim_key") REFERENCES "dim_date"("date_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

ALTER TABLE "fact_account_balance_daily"
ADD FOREIGN KEY("currency_dim_key") REFERENCES "dim_currency"("currency_dim_key")
ON UPDATE NO ACTION ON DELETE CASCADE;

-- Indexes on foreign key columns
CREATE INDEX "idx_dim_account_customer_dim_key" ON "dim_account"("customer_dim_key");
CREATE INDEX "idx_dim_account_account_type_dim_key" ON "dim_account"("account_type_dim_key");
CREATE INDEX "idx_dim_exchange_rate_from_currency_dim_key" ON "dim_exchange_rate"("from_currency_dim_key");
CREATE INDEX "idx_dim_exchange_rate_to_currency_dim_key" ON "dim_exchange_rate"("to_currency_dim_key");
CREATE INDEX "idx_fact_transaction_account_dim_key" ON "fact_transaction"("account_dim_key");
CREATE INDEX "idx_fact_transaction_counterparty_account_dim_key" ON "fact_transaction"("counterparty_account_dim_key");
CREATE INDEX "idx_fact_transaction_customer_dim_key" ON "fact_transaction"("customer_dim_key");
CREATE INDEX "idx_fact_transaction_transaction_date_dim_key" ON "fact_transaction"("transaction_date_dim_key");
CREATE INDEX "idx_fact_transaction_transaction_time_dim_key" ON "fact_transaction"("transaction_time_dim_key");
CREATE INDEX "idx_fact_transaction_settlement_date_dim_key" ON "fact_transaction"("settlement_date_dim_key");
CREATE INDEX "idx_fact_transaction_transaction_type_dim_key" ON "fact_transaction"("transaction_type_dim_key");
CREATE INDEX "idx_fact_transaction_transaction_status_dim_key" ON "fact_transaction"("transaction_status_dim_key");
CREATE INDEX "idx_fact_transaction_original_currency_dim_key" ON "fact_transaction"("original_currency_dim_key");
CREATE INDEX "idx_fact_transaction_settlement_currency_dim_key" ON "fact_transaction"("settlement_currency_dim_key");
CREATE INDEX "idx_fact_account_balance_daily_account_dim_key" ON "fact_account_balance_daily"("account_dim_key");
CREATE INDEX "idx_fact_account_balance_daily_customer_dim_key" ON "fact_account_balance_daily"("customer_dim_key");
CREATE INDEX "idx_fact_account_balance_daily_date_dim_key" ON "fact_account_balance_daily"("date_dim_key");
CREATE INDEX "idx_fact_account_balance_daily_currency_dim_key" ON "fact_account_balance_daily"("currency_dim_key");

-- Relationships as drawn
-- dim_account.customer_dim_key -> dim_customer.customer_dim_key (many-to-one)
-- dim_account.account_type_dim_key -> dim_account_type.account_type_dim_key (many-to-one)
-- dim_exchange_rate.from_currency_dim_key -> dim_currency.currency_dim_key (many-to-one)
-- dim_exchange_rate.to_currency_dim_key -> dim_currency.currency_dim_key (many-to-one)
-- fact_transaction.account_dim_key -> dim_account.account_dim_key (many-to-one)
-- fact_transaction.counterparty_account_dim_key -> dim_account.account_dim_key (many-to-one)
-- fact_transaction.customer_dim_key -> dim_customer.customer_dim_key (many-to-one)
-- fact_transaction.transaction_date_dim_key -> dim_date.date_dim_key (many-to-one)
-- fact_transaction.transaction_time_dim_key -> dim_time.time_dim_key (many-to-one)
-- fact_transaction.settlement_date_dim_key -> dim_date.date_dim_key (many-to-one)
-- fact_transaction.transaction_type_dim_key -> dim_transaction_type.transaction_type_dim_key (many-to-one)
-- fact_transaction.transaction_status_dim_key -> dim_transaction_status.transaction_status_dim_key (many-to-one)
-- fact_transaction.original_currency_dim_key -> dim_currency.currency_dim_key (many-to-one)
-- fact_transaction.settlement_currency_dim_key -> dim_currency.currency_dim_key (many-to-one)
-- fact_account_balance_daily.account_dim_key -> dim_account.account_dim_key (many-to-one)
-- fact_account_balance_daily.customer_dim_key -> dim_customer.customer_dim_key (many-to-one)
-- fact_account_balance_daily.date_dim_key -> dim_date.date_dim_key (many-to-one)
-- fact_account_balance_daily.currency_dim_key -> dim_currency.currency_dim_key (many-to-one)