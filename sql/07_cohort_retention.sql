-- Q7. Do users keep transacting after signup? Share of each signup-month cohort active in month 0..3.
-- Uses only transactions dated on/after signup. Months after the last complete month (2026-05) are NULL, not zero.
WITH v AS (
    SELECT u.user_id, strftime('%Y-%m', u.signup_date) AS cohort,
           (CAST(strftime('%Y', t.txn_date) AS INTEGER) * 12 + CAST(strftime('%m', t.txn_date) AS INTEGER))
         - (CAST(strftime('%Y', u.signup_date) AS INTEGER) * 12 + CAST(strftime('%m', u.signup_date) AS INTEGER)) AS k
    FROM users u JOIN transactions t ON t.user_id = u.user_id
    WHERE t.txn_date >= u.signup_date
), c AS (
    SELECT strftime('%Y-%m', signup_date) AS cohort, COUNT(*) AS users,
           2026 * 12 + 5 - (CAST(strftime('%Y', MIN(signup_date)) AS INTEGER) * 12 + CAST(strftime('%m', MIN(signup_date)) AS INTEGER)) AS max_k
    FROM users GROUP BY 1
)
SELECT c.cohort, c.users,
       CASE WHEN 0 <= c.max_k THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN v.k = 0 THEN v.user_id END) / c.users, 1) END AS month_0_pct,
       CASE WHEN 1 <= c.max_k THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN v.k = 1 THEN v.user_id END) / c.users, 1) END AS month_1_pct,
       CASE WHEN 2 <= c.max_k THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN v.k = 2 THEN v.user_id END) / c.users, 1) END AS month_2_pct,
       CASE WHEN 3 <= c.max_k THEN ROUND(100.0 * COUNT(DISTINCT CASE WHEN v.k = 3 THEN v.user_id END) / c.users, 1) END AS month_3_pct
FROM c LEFT JOIN v ON v.cohort = c.cohort GROUP BY c.cohort, c.users, c.max_k ORDER BY c.cohort;
