-- Each query returns violating rows; a healthy demo returns zero rows for every check.
-- Q1 duplicate transaction business ID (demo logical-transaction grain)
SELECT transaction_id FROM fact_transaction GROUP BY transaction_id HAVING COUNT(*)>1;
-- Q2 duplicate account/currency/day including across SCD versions
SELECT a.account_id,b.currency_dim_key,b.date_dim_key FROM fact_account_balance_daily b JOIN dim_account a ON a.account_dim_key=b.account_dim_key GROUP BY a.account_id,b.currency_dim_key,b.date_dim_key HAVING COUNT(*)>1;
-- Q3 duplicate daily FX source
SELECT from_currency_dim_key,to_currency_dim_key,rate_date,rate_source FROM dim_exchange_rate GROUP BY from_currency_dim_key,to_currency_dim_key,rate_date,rate_source HAVING COUNT(*)>1;
-- Q4 customer SCD overlap (half-open dates)
SELECT a.customer_dim_key,b.customer_dim_key FROM dim_customer a JOIN dim_customer b ON a.customer_id=b.customer_id AND a.customer_dim_key<b.customer_dim_key AND a.effective_date<COALESCE(b.end_date,'9999-12-31') AND b.effective_date<COALESCE(a.end_date,'9999-12-31');
-- Q5 account SCD overlap
SELECT a.account_dim_key,b.account_dim_key FROM dim_account a JOIN dim_account b ON a.account_id=b.account_id AND a.account_dim_key<b.account_dim_key AND a.effective_date<COALESCE(b.end_date,'9999-12-31') AND b.effective_date<COALESCE(a.end_date,'9999-12-31');
-- Q6 transaction version validity and owner consistency
SELECT f.transaction_id FROM fact_transaction f JOIN dim_date d ON d.date_dim_key=f.transaction_date_dim_key JOIN dim_customer c ON c.customer_dim_key=f.customer_dim_key JOIN dim_account a ON a.account_dim_key=f.account_dim_key JOIN dim_customer owner ON owner.customer_dim_key=a.customer_dim_key WHERE d.full_date<c.effective_date OR d.full_date>=COALESCE(c.end_date,'9999-12-31') OR d.full_date<a.effective_date OR d.full_date>=COALESCE(a.end_date,'9999-12-31') OR owner.customer_id<>c.customer_id;
-- Q7 booked FX reconciliation (rounded to four decimals)
SELECT transaction_id FROM fact_transaction WHERE exchange_rate_to_usd<=0 OR ABS(usd_amount-ROUND(original_amount*exchange_rate_to_usd,4))>0.00001;
-- Q8 snapshot FX and intraday range reconciliation
SELECT account_balance_dim_key FROM fact_account_balance_daily WHERE exchange_rate_to_usd<=0 OR ABS(balance_usd_amount-ROUND(balance_amount*exchange_rate_to_usd,4))>0.00001 OR minimum_balance>balance_amount OR maximum_balance<balance_amount OR average_daily_balance<minimum_balance OR average_daily_balance>maximum_balance;
-- Q9 settlement completeness and chronology
SELECT f.transaction_id FROM fact_transaction f JOIN dim_date d ON d.date_dim_key=f.transaction_date_dim_key LEFT JOIN dim_date sd ON sd.date_dim_key=f.settlement_date_dim_key WHERE (f.settlement_date_dim_key IS NULL AND (f.settlement_currency_dim_key IS NOT NULL OR f.settlement_amount IS NOT NULL OR f.settlement_exchange_rate IS NOT NULL)) OR (f.settlement_date_dim_key IS NOT NULL AND (f.settlement_currency_dim_key IS NULL OR f.settlement_amount IS NULL OR f.settlement_exchange_rate IS NULL OR f.settlement_exchange_rate<=0 OR sd.full_date<d.full_date));
-- Q10 exactly one current customer version for each demo customer
SELECT customer_id FROM dim_customer GROUP BY customer_id HAVING SUM(CASE WHEN is_current THEN 1 ELSE 0 END)<>1;
