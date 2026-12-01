-- Q2. How are volume, value and monthly active users trending? (as-recorded transactions)
-- January starts on 15 Jan and June ends on 13 Jun, so those two months are partial.
WITH m AS (
    SELECT strftime('%Y-%m', txn_date)  AS month,
           COUNT(*)                     AS transactions,
           ROUND(SUM(amount))           AS gmv_kes,
           COUNT(DISTINCT user_id)      AS mau,
           COUNT(DISTINCT txn_date)     AS days_with_data
    FROM transactions GROUP BY 1
)
SELECT month, transactions, gmv_kes, mau, days_with_data,
       ROUND(100.0 * (gmv_kes - LAG(gmv_kes) OVER (ORDER BY month)) / LAG(gmv_kes) OVER (ORDER BY month), 1) AS gmv_mom_pct,
       ROUND(100.0 * (mau - LAG(mau) OVER (ORDER BY month)) / LAG(mau) OVER (ORDER BY month), 1)             AS mau_mom_pct
FROM m ORDER BY month;
