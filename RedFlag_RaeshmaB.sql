-- =====================================================
-- REDFLAG - FRAUD DETECTION
-- Student: RAESHMA B
-- AI-assisted SQL practice
-- =====================================================

USE redflag;

-- PATTERN 1: VELOCITY FRAUD
SELECT user_id,
       DATE(txn_time) AS attack_date,
       COUNT(*) AS daily_txn_count
FROM transactions
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY daily_txn_count DESC;

-- FINDINGS:
-- 50 suspicious user-days were identified.
-- User 14569 made 60 transactions on 03 April 2024.
-- User 14556 made 60 transactions on 28 May 2024.
-- Unusually high daily transaction frequency may indicate
-- automated transactions or fraudulent account activity.


-- PATTERN 2: ROUND-AMOUNT CLUSTERING
SELECT user_id,
       COUNT(*) AS round_txn_count
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id
HAVING COUNT(*) >= 15
ORDER BY round_txn_count DESC;

-- FINDINGS:
-- 25 suspicious users were identified.
-- Users 14533 and 14534 each performed 30 round-amount
-- transactions.
-- Repeated transactions involving fixed round amounts
-- may indicate structured or automated payment activity.


-- PATTERN 3: CARD TESTING
SELECT user_id,
       DATE(txn_time) AS activity_date,
       COUNT(*) AS small_txn_count
FROM transactions
WHERE amount < 10
GROUP BY user_id, DATE(txn_time)
HAVING COUNT(*) >= 30
ORDER BY small_txn_count DESC;

-- FINDINGS:
-- 20 suspicious users were identified.
-- Users 14556 and 14569 each performed 60 transactions
-- below Rs.10 within a single day.
-- Repeated low-value transactions may indicate attempts
-- to validate stolen payment credentials.


-- PATTERN 4: FAILED-THEN-SUCCEEDED
SELECT f.user_id,
       COUNT(*) AS matched_failures
FROM transactions AS f
WHERE f.status = 'FAILED'
AND EXISTS (
    SELECT 1
    FROM transactions AS s
    WHERE s.user_id = f.user_id
      AND s.amount = f.amount
      AND s.status = 'SUCCESS'
      AND TIMESTAMPDIFF(
          SECOND, f.txn_time, s.txn_time
      ) BETWEEN 1 AND 120
)
GROUP BY f.user_id
HAVING COUNT(*) >= 20
ORDER BY matched_failures DESC;

-- FINDINGS:
-- 25 suspicious users were identified.
-- User 14595 recorded 35 qualifying failed attempts.
-- User 14593 recorded 34 qualifying failed attempts.
-- Repeated failures followed by rapid successful payments
-- may indicate suspicious payment attempts.

-- PATTERN 5: ODD-HOUR CONCENTRATION
SELECT user_id,
       COUNT(*) AS total_transactions,
       SUM(CASE
           WHEN HOUR(txn_time) BETWEEN 2 AND 4
           THEN 1 ELSE 0
       END) AS odd_hour_transactions,
       ROUND(
           100.0 * SUM(CASE
               WHEN HOUR(txn_time) BETWEEN 2 AND 4
               THEN 1 ELSE 0
           END) / COUNT(*), 2
       ) AS odd_hour_percentage
FROM transactions
GROUP BY user_id
HAVING total_transactions >= 30
   AND odd_hour_percentage >= 80
ORDER BY odd_hour_percentage DESC;

-- FINDINGS:
-- 20 suspicious users were identified.
-- User 14606 performed 94.23% of transactions
-- between 02:00 and 04:59.
-- User 14609 recorded an odd-hour concentration of 93.75%.
-- Such concentrated overnight activity warrants review.

-- PATTERN 6: MULE ACCOUNTS
SELECT c.user_id,
       COUNT(*) AS suspicious_credits
FROM transactions AS c
WHERE c.txn_type = 'CREDIT'
AND EXISTS (
    SELECT 1
    FROM transactions AS d
    WHERE d.user_id = c.user_id
      AND d.txn_type = 'DEBIT'
      AND d.amount >= 0.70 * c.amount
      AND TIMESTAMPDIFF(
          SECOND, c.txn_time, d.txn_time
      ) BETWEEN 1 AND 1800
)
GROUP BY c.user_id
HAVING COUNT(*) >= 5
ORDER BY suspicious_credits DESC;

-- FINDINGS:
-- 30 suspicious users were identified.
-- Users 14630 and 14637 each recorded 15 suspicious
-- credit-to-debit transaction matches.
-- Rapid movement of credited funds may indicate
-- money mule activity or suspicious fund transfers.


-- PATTERN 7: REFUND ABUSE
SELECT user_id,
       COUNT(*) AS total_transactions,
       SUM(CASE
           WHEN txn_type = 'REFUND'
           THEN 1 ELSE 0
       END) AS refund_count,
       ROUND(
           100.0 * SUM(CASE
               WHEN txn_type = 'REFUND'
               THEN 1 ELSE 0
           END) / COUNT(*), 2
       ) AS refund_percentage
FROM transactions
GROUP BY user_id
HAVING total_transactions >= 20
   AND SUM(CASE WHEN txn_type = 'REFUND'
                THEN 1 ELSE 0 END) > 0.40 * COUNT(*)
ORDER BY refund_percentage DESC;

-- FINDINGS:
-- 24 suspicious users were identified.
-- User 14662 recorded 25 refunds out of 39 transactions,
-- representing a refund rate of 64.10%.
-- User 14670 recorded a refund rate of 64.00%.
-- Excessively high refund rates warrant investigation
-- for possible refund policy abuse.

-- PATTERN 8: MERCHANT COLLUSION
WITH user_volume AS (
    SELECT merchant_id,
           user_id,
           SUM(amount) AS total_amount
    FROM transactions
    GROUP BY merchant_id, user_id
),
ranked_users AS (
    SELECT merchant_id,
           user_id,
           total_amount,
           ROW_NUMBER() OVER (
               PARTITION BY merchant_id
               ORDER BY total_amount DESC, user_id
           ) AS user_rank
    FROM user_volume
)
SELECT merchant_id,
       SUM(total_amount) AS merchant_volume,
       SUM(CASE
           WHEN user_rank <= 5
           THEN total_amount ELSE 0
       END) AS top_five_volume,
       ROUND(
           100.0 * SUM(CASE
               WHEN user_rank <= 5
               THEN total_amount ELSE 0
           END) / SUM(total_amount), 2
       ) AS concentration_percentage
FROM ranked_users
GROUP BY merchant_id
HAVING top_five_volume > 0.60 * merchant_volume
ORDER BY concentration_percentage DESC;

-- FINDINGS:
-- 15 suspicious merchants were identified.
-- Merchant 12 received 99.91% of its transaction volume
-- from its top five users.
-- Merchant 8 recorded a concentration of 99.87%.
-- Such extreme transaction concentration may indicate
-- coordinated activity between merchants and users.

-- PATTERN 9: JUST-UNDER-THRESHOLD
SELECT user_id,
       COUNT(*) AS suspicious_transactions,
       SUM(amount) AS total_amount
FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING COUNT(*) >= 10
ORDER BY suspicious_transactions DESC;

-- FINDINGS:
-- 20 suspicious users were identified.
-- Users 14680 and 14690 each performed 25 transactions
-- of Rs.9,999, totalling Rs.249,975 per user.
-- Repeated payments just below a threshold may indicate
-- deliberate transaction structuring.

-- PATTERN 10: DORMANT-THEN-ACTIVE
WITH transaction_history AS (
    SELECT user_id,
           txn_time,
           LAG(txn_time) OVER (
               PARTITION BY user_id
               ORDER BY txn_time, txn_id
           ) AS previous_time,
           COUNT(*) OVER (
               PARTITION BY user_id
               ORDER BY txn_time, txn_id
               ROWS BETWEEN CURRENT ROW
               AND UNBOUNDED FOLLOWING
           ) AS post_gap_transactions
    FROM transactions
)
SELECT user_id,
       MAX(TIMESTAMPDIFF(
           DAY, previous_time, txn_time
       )) AS dormant_days,
       MAX(post_gap_transactions) AS activity_count
FROM transaction_history
WHERE TIMESTAMPDIFF(
          DAY, previous_time, txn_time
      ) >= 90
  AND post_gap_transactions >= 15
GROUP BY user_id
ORDER BY dormant_days DESC;

-- FINDINGS:
-- 26 suspicious users were identified.
-- User 14708 remained inactive for 165 days before
-- recording 28 subsequent transactions.
-- User 14719 recorded a dormancy period of 152 days
-- followed by 24 transactions.
-- Sudden account reactivation may indicate account misuse.

-- PATTERN 11: VELOCITY SPIKE
WITH monthly_counts AS (
    SELECT user_id,
           DATE_FORMAT(txn_time, '%Y-%m') AS txn_month,
           COUNT(*) AS monthly_count
    FROM transactions
    GROUP BY user_id,
             DATE_FORMAT(txn_time, '%Y-%m')
),
user_statistics AS (
    SELECT user_id,
           AVG(monthly_count) AS average_monthly,
           MAX(monthly_count) AS peak_monthly
    FROM monthly_counts
    GROUP BY user_id
)
SELECT user_id,
       ROUND(average_monthly, 2) AS average_transactions,
       peak_monthly,
       ROUND(peak_monthly / average_monthly, 2)
           AS spike_ratio
FROM user_statistics
WHERE peak_monthly >= 20
  AND peak_monthly >= 5 * average_monthly
ORDER BY spike_ratio DESC;

-- FINDINGS:
-- 3 suspicious users were identified using the active-month
-- average as the transaction baseline.
-- User 14517 recorded 41 transactions against an average
-- of 8 transactions, resulting in a 5.13x spike.
-- User 14504 recorded 45 transactions against an average
-- of approximately 8.83 transactions.
-- The detected count differs from the illustrative range
-- in the project brief due to the baseline definition.


-- PATTERN 12: GEOGRAPHIC IMPOSSIBILITY
WITH location_history AS (
    SELECT user_id,
           txn_time,
           city,
           LAG(city) OVER (
               PARTITION BY user_id
               ORDER BY txn_time, txn_id
           ) AS previous_city,
           LAG(txn_time) OVER (
               PARTITION BY user_id
               ORDER BY txn_time, txn_id
           ) AS previous_time
    FROM transactions
)
SELECT user_id,
       COUNT(*) AS suspicious_location_changes,
       MIN(TIMESTAMPDIFF(
           MINUTE, previous_time, txn_time
       )) AS minimum_gap_minutes
FROM location_history
WHERE city <> previous_city
  AND TIMESTAMPDIFF(
          MINUTE, previous_time, txn_time
      ) BETWEEN 0 AND 60
GROUP BY user_id
ORDER BY suspicious_location_changes DESC;

-- FINDINGS:
-- 15 suspicious users were identified.
-- User 14755 recorded 8 rapid city changes, with a
-- minimum transaction gap of 26 minutes.
-- User 14753 recorded 7 rapid city changes, with a
-- minimum gap of 19 minutes.
-- Transactions across different cities within short
-- intervals may indicate compromised account credentials.

-- END OF REDFLAG ANALYSIS