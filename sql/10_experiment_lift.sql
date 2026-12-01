-- Q10. Absolute and relative lift of B over A (one row).
WITH g AS (SELECT "group" AS grp, AVG(converted) AS rate FROM experiment GROUP BY "group")
SELECT ROUND(100.0 * a.rate, 2) AS rate_a_pct, ROUND(100.0 * b.rate, 2) AS rate_b_pct,
       ROUND(100.0 * (b.rate - a.rate), 2) AS abs_lift_pp,
       ROUND(100.0 * (b.rate / a.rate - 1), 1) AS rel_lift_pct
FROM g a, g b WHERE a.grp = 'A' AND b.grp = 'B';
