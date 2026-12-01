-- Q4. Which counties perform best? Users, activity and value per user.
SELECT u.county,
       COUNT(DISTINCT u.user_id)                                   AS users,
       COUNT(DISTINCT t.user_id)                                   AS active_users,
       COUNT(t.txn_id)                                             AS transactions,
       ROUND(SUM(t.amount))                                        AS gmv_kes,
       ROUND(100.0 * SUM(t.amount) / (SELECT SUM(amount) FROM transactions), 1) AS gmv_share_pct,
       ROUND(SUM(t.amount) / COUNT(DISTINCT u.user_id))            AS gmv_per_user_kes,
       RANK() OVER (ORDER BY SUM(t.amount) DESC)                   AS gmv_rank,
       RANK() OVER (ORDER BY SUM(t.amount) * 1.0 / COUNT(DISTINCT u.user_id) DESC) AS per_user_rank
FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.county ORDER BY gmv_kes DESC;
