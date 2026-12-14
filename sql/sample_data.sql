-- Synthetic dataset; rates are fictional, not historical market rates.
-- Load once into an empty schema. Dates are UTC for the demo.
INSERT INTO dim_date VALUES
(20260101,'2026-01-01','Thursday','January',1,2026,TRUE,FALSE),
(20260102,'2026-01-02','Friday','January',1,2026,TRUE,FALSE),
(20260103,'2026-01-03','Saturday','January',1,2026,FALSE,FALSE);
INSERT INTO dim_time VALUES (900,'09:00:00',9,0,'Morning',TRUE),(1200,'12:00:00',12,0,'Afternoon',TRUE);
INSERT INTO dim_customer VALUES
(1,'C001','Synthetic Customer A','DE','Retail','Verified',NULL,'2025-01-01','2026-01-02',FALSE),
(2,'C001','Synthetic Customer A','DE','VIP','Verified',NULL,'2026-01-02',NULL,TRUE),
(3,'C002','Synthetic Customer B','US','Retail','Verified',NULL,'2025-01-01',NULL,TRUE);
INSERT INTO dim_account_type VALUES (1,'CHECK','Checking','Deposit',FALSE),(2,'INV','Investment','Investment',TRUE);
INSERT INTO dim_account VALUES
(1,'A001',1,1,'Open','2025-01-01',NULL,'2025-01-01','2026-01-02',FALSE),
(2,'A001',2,2,'Open','2025-01-01',NULL,'2026-01-02',NULL,TRUE),
(3,'A002',3,1,'Open','2025-01-01',NULL,'2025-01-01',NULL,TRUE);
INSERT INTO dim_currency VALUES (1,'USD','US Dollar','US',TRUE),(2,'EUR','Euro','EU',TRUE),(3,'GBP','Pound Sterling','GB',TRUE);
INSERT INTO dim_transaction_type VALUES (1,'PAY','Payment','Transfer',TRUE),(2,'DEP','Deposit','Deposit',TRUE);
INSERT INTO dim_transaction_status VALUES (1,'COMPLETED','Completed',TRUE,TRUE),(2,'FAILED','Failed',FALSE,FALSE),(3,'PENDING','Pending',FALSE,FALSE);
INSERT INTO dim_exchange_rate VALUES
(1,2,1,'2026-01-01',1.10,'DEMO'),(2,2,1,'2026-01-02',1.20,'DEMO'),(3,2,1,'2026-01-03',1.25,'DEMO'),
(4,1,1,'2026-01-01',1,'DEMO'),(5,1,1,'2026-01-02',1,'DEMO'),(6,1,1,'2026-01-03',1,'DEMO'),(7,3,1,'2026-01-02',1.30,'DEMO');
-- Positive transaction amounts are gross magnitudes, not signed ledger postings.
-- settlement_exchange_rate means settlement units per original unit.
INSERT INTO fact_transaction VALUES
(1,1,3,1,20260101,900,20260102,1,1,2,1,100,110,112,1.10,1.12,'TX001'),
(2,2,NULL,2,20260102,900,20260103,1,1,2,1,200,240,242,1.20,1.21,'TX002'),
(3,3,NULL,3,20260102,1200,NULL,1,2,1,NULL,50,50,NULL,1,NULL,'TX003'),
(4,3,NULL,3,20260102,1200,NULL,1,3,3,NULL,100,130,NULL,1.30,NULL,'TX004'),
(5,3,NULL,3,20260103,900,20260103,2,1,1,1,300,300,300,1,1,'TX005');
-- Snapshot amounts are supplied by an illustrative ledger feed, not derived from the five events.
INSERT INTO fact_account_balance_daily VALUES
(1,1,1,20260101,2,1000,1100,1000,900,1100,1.10),
(2,3,3,20260101,1,500,500,500,450,550,1),
(3,2,2,20260102,2,1200,1440,1100,1000,1200,1.20),
(4,3,3,20260102,1,600,600,550,500,600,1),
(5,2,2,20260103,2,1200,1500,1200,1200,1200,1.25),
(6,3,3,20260103,1,900,900,750,600,900,1);
