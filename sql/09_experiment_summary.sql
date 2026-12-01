-- Q9. Onboarding experiment: did group B (simplified sign-up screen) convert better than group A?
SELECT "group" AS grp, COUNT(*) AS users, SUM(converted) AS conversions,
       ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM experiment GROUP BY "group" ORDER BY "group";
