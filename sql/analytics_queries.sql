-- Q1: Gross completed volume in USD by event date (not revenue).
SELECT d.full_date, COUNT(*) AS completed_count, SUM(f.usd_amount) AS gross_usd FROM fact_transaction f JOIN dim_date d ON d.date_dim_key=f.transaction_date_dim_key JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key WHERE s.is_completed GROUP BY d.full_date ORDER BY d.full_date;
-- Q2: Native gross amounts must remain grouped by currency.
SELECT c.currency_code, SUM(f.original_amount) AS native_amount FROM fact_transaction f JOIN dim_currency c ON c.currency_dim_key=f.original_currency_dim_key JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key WHERE s.is_completed GROUP BY c.currency_code ORDER BY c.currency_code;
-- Q3: All transaction statuses retained for monitoring.
SELECT s.status_code, COUNT(*) AS attempts FROM fact_transaction f JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key GROUP BY s.status_code ORDER BY s.status_code;
-- Q4: Historical segmentation; use the fact's version key.
SELECT c.customer_segment, SUM(f.usd_amount) AS gross_usd FROM fact_transaction f JOIN dim_customer c ON c.customer_dim_key=f.customer_dim_key JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key WHERE s.is_completed GROUP BY c.customer_segment ORDER BY c.customer_segment;
-- Q5: Account type at transaction time.
SELECT t.account_type_name, SUM(f.usd_amount) AS gross_usd FROM fact_transaction f JOIN dim_account a ON a.account_dim_key=f.account_dim_key JOIN dim_account_type t ON t.account_type_dim_key=a.account_type_dim_key JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key WHERE s.is_completed GROUP BY t.account_type_name ORDER BY t.account_type_name;
-- Q6: Point-in-time portfolio balance; never sum dates together.
SELECT d.full_date, SUM(f.balance_usd_amount) AS end_of_day_usd FROM fact_account_balance_daily f JOIN dim_date d ON d.date_dim_key=f.date_dim_key GROUP BY d.full_date ORDER BY d.full_date;
-- Q7: Latest available common snapshot date; confirm completeness in production.
SELECT SUM(balance_usd_amount) AS latest_usd FROM fact_account_balance_daily WHERE date_dim_key=(SELECT d.date_dim_key FROM dim_date d JOIN fact_account_balance_daily b ON b.date_dim_key=d.date_dim_key ORDER BY d.full_date DESC LIMIT 1);
-- Q8: Restate completed amounts at one fictional reporting date and source, preserving booked USD separately.
SELECT f.transaction_id,f.usd_amount AS booked_usd,ROUND(f.original_amount*r.exchange_rate,4) AS restated_usd FROM fact_transaction f JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key JOIN dim_exchange_rate r ON r.from_currency_dim_key=f.original_currency_dim_key JOIN dim_currency c ON c.currency_dim_key=r.to_currency_dim_key WHERE s.is_completed AND c.currency_code='USD' AND r.rate_date='2026-01-03' AND r.rate_source='DEMO' ORDER BY f.transaction_id;
-- Q9: Settlement by settlement date and currency; not transaction date.
SELECT d.full_date,c.currency_code,SUM(f.settlement_amount) AS settled_native FROM fact_transaction f JOIN dim_date d ON d.date_dim_key=f.settlement_date_dim_key JOIN dim_currency c ON c.currency_dim_key=f.settlement_currency_dim_key JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key WHERE s.is_completed GROUP BY d.full_date,c.currency_code ORDER BY d.full_date,c.currency_code;
-- Q10: Failure ratio; this is not a confirmed fraud rate.
SELECT COUNT(*) AS attempts,SUM(CASE WHEN s.status_code='FAILED' THEN 1 ELSE 0 END) AS failed,100.0*SUM(CASE WHEN s.status_code='FAILED' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0) AS failure_pct FROM fact_transaction f JOIN dim_transaction_status s ON s.transaction_status_dim_key=f.transaction_status_dim_key;
