-- Q5. Which acquisition channels bring the most valuable users?
SELECT u.acquisition_channel                                       AS channel,
       COUNT(DISTINCT u.user_id)                                   AS users,
       ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct,
       ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT u.user_id), 2) AS txns_per_user,
       ROUND(SUM(t.amount) / COUNT(DISTINCT u.user_id))            AS gmv_per_user_kes,
       ROUND(AVG(t.amount))                                        AS avg_txn_value_kes,
       ROUND(SUM(t.amount))                                        AS gmv_kes
FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.acquisition_channel ORDER BY gmv_per_user_kes DESC;
