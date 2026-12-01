-- Q6. What is the product mix by transactions and by value?
SELECT product,
       COUNT(*)                                                     AS transactions,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)           AS txn_share_pct,
       ROUND(SUM(amount))                                           AS gmv_kes,
       ROUND(100.0 * SUM(amount) / SUM(SUM(amount)) OVER (), 1)     AS gmv_share_pct,
       ROUND(AVG(amount))                                           AS avg_value_kes
FROM transactions GROUP BY product ORDER BY gmv_kes DESC;
