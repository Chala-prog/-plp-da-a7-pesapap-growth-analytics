-- Q8. How concentrated is value? GMV share of each user decile (1 = highest-value 10% of users).
WITH per_user AS (
    SELECT u.user_id, COALESCE(SUM(t.amount), 0) AS gmv
    FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id GROUP BY u.user_id
), ranked AS (SELECT gmv, NTILE(10) OVER (ORDER BY gmv DESC) AS decile FROM per_user)
SELECT decile, COUNT(*) AS users, ROUND(SUM(gmv)) AS gmv_kes,
       ROUND(100.0 * SUM(gmv) / SUM(SUM(gmv)) OVER (), 1) AS gmv_share_pct,
       ROUND(100.0 * SUM(SUM(gmv)) OVER (ORDER BY decile) / SUM(SUM(gmv)) OVER (), 1) AS cumulative_share_pct
FROM ranked GROUP BY decile ORDER BY decile;
