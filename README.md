# RedFlag — The Fraud Files

## Project overview

RedFlag is a SQL-based fraud detection project completed as part of The Unlox Academy's minor project series. It investigates suspicious transaction patterns in PayFast, a fictional payment aggregator, using a synthetic financial dataset. The objective is to identify transactions, users and merchants that warrant further investigation through transparent, rule-based SQL queries.

## Dataset

- 200,594 transactions
- 14,755 unique users
- 800 merchants
- January–June 2024
- Source: academy-provided synthetic transaction dataset

The raw transaction dataset is intentionally excluded from this public repository in accordance with the project brief.

## Fraud detection patterns

| No. | Pattern | Detection objective |
|---|---|---|
| 1 | Velocity fraud | Unusually high daily transaction frequency |
| 2 | Round-amount clustering | Repeated round-value payments |
| 3 | Card testing | Repeated low-value transactions |
| 4 | Failed-then-succeeded | Rapid success following failed payments |
| 5 | Odd-hour concentration | Activity concentrated in overnight hours |
| 6 | Mule accounts | Rapid movement of credited funds |
| 7 | Refund abuse | Unusually high refund rates |
| 8 | Merchant collusion | Concentration of payment volume among a small number of users |
| 9 | Just-under-threshold | Repeated payments immediately below a threshold |
| 10 | Dormant-then-active | Sudden activity after a long inactive period |
| 11 | Velocity spike | Unusual monthly transaction frequency |
| 12 | Geographic impossibility | Rapid transactions across different cities |

## Technologies

- MySQL Server and MySQL Workbench
- SQL aggregation, filtering, conditional expressions and subqueries
- Common table expressions (CTEs) and window functions
- GitHub for documentation and version control

## How to run

1. Install and start MySQL Server, then connect using MySQL Workbench.
2. Obtain the original `redflag_transactions.sql` file from the academy. Import it into a dedicated local environment; the import recreates the `redflag` database.
3. Verify the import with `SELECT COUNT(*) FROM redflag.transactions;` (expected: 200594).
4. Open the RedFlag project SQL file in Workbench and execute the twelve pattern queries against the `redflag` database.
5. Review each result grid and the corresponding findings in the SQL file.

## Sample query output

![Velocity fraud — MySQL query results](Pattern_01_Velocity_Fraud.png)

## Interpretation and limitations

The queries flag potentially suspicious activity; a flag does not prove fraud. The same user may appear in multiple patterns, and result counts may represent users, user-days or merchants. Pattern 11 is particularly sensitive to whether inactive months are included in the monthly average. The findings should be interpreted using the baseline implemented in the SQL file and the actual MySQL outputs.

AI assistance was used for SQL guidance, reference queries, validation and documentation. Review the queries and findings against the project requirements and actual execution results.
