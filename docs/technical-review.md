# Technical review

The original SQL and JSON are unchanged. Logical relationships match; three visual canvas edges are absent in the original (counterparty account, settlement date, settlement currency). The alternative JSON adds those edge records only; the original screenshot still has the original layout and lines.

| Issue | Recommended action |
|---|---|
| Transaction ID not unique; event vs transaction grain ambiguous | Define stable logical transaction identity; separate lifecycle event fact and ledger postings |
| Daily snapshot surrogate uniqueness does not enforce business grain | Enforce stable account ID + currency + date in ETL or durable-key design |
| Date-based SCD fields do not enforce validity/overlap | Use half-open intervals, atomic version changes, overlap checks and current uniqueness; use timestamps for intraday changes |
| Account and fact both carry customer version key | Define owner changes and point-in-time key resolution; avoid using stale account-linked customer for historical segment |
| Daily FX reference allows duplicate quotes | Enforce pair/day/source uniqueness for one selected quote, version corrections, specify rate direction and rounding |
| Native amounts across currencies | Group by currency or convert consistently; preserve booked rate and amount |
| Status include_in_revenue flag | Completed gross transaction volume is not revenue; build fee/interest/cost facts for profitability |
| No full state-change audit | Keep immutable event IDs, timestamps and source versions; define settlement and reversal handling |
| Cascading FK deletions / SET NULL | Review audit retention; prefer controlled archival and RESTRICT where appropriate |
| No demonstrated scale | Benchmark representative date-partitioned columnar workloads, skew, compaction and cost |
| Seven-year retention | Scenario assumption; actual legal obligations vary by jurisdiction, data and policy |

Validation uses SQLite with adapted DDL and an independent Decimal reconciliation for small synthetic amounts. PostgreSQL-specific optional migration, live ETL, compliance and throughput are untested. Sample snapshots are independent illustrative balances, not a complete reconciled ledger.
