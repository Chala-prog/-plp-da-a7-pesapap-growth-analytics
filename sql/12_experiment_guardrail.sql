-- Q12. Guardrail: does the simplified screen change how users transact? (as-recorded transactions, per user)
SELECT e."group" AS grp, COUNT(DISTINCT e.user_id) AS users,
       ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT e.user_id), 2) AS txns_per_user,
       ROUND(SUM(t.amount) / COUNT(DISTINCT e.user_id))            AS gmv_per_user_kes,
       ROUND(AVG(t.amount))                                        AS avg_txn_value_kes
FROM experiment e LEFT JOIN transactions t ON t.user_id = e.user_id
GROUP BY e."group" ORDER BY e."group";
