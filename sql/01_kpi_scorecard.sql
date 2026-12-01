-- Q1. KPI scorecard. Two bases: every transaction as recorded, and only transactions dated on/after the user's signup.
WITH base AS (
    SELECT 'As recorded' AS basis, t.user_id, t.amount FROM transactions t
    UNION ALL
    SELECT 'Validated (on/after signup)', t.user_id, t.amount
    FROM transactions t JOIN users u ON u.user_id = t.user_id WHERE t.txn_date >= u.signup_date
)
SELECT basis,
       COUNT(DISTINCT user_id)                                              AS active_users,
       ROUND(100.0 * COUNT(DISTINCT user_id) / (SELECT COUNT(*) FROM users), 1) AS activation_rate_pct,
       COUNT(*)                                                             AS transactions,
       ROUND(SUM(amount))                                                   AS gmv_kes,
       ROUND(AVG(amount))                                                   AS avg_txn_value_kes,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2)                   AS txns_per_active_user,
       ROUND(SUM(amount) / COUNT(DISTINCT user_id))                         AS gmv_per_active_user_kes
FROM base GROUP BY basis ORDER BY basis;
