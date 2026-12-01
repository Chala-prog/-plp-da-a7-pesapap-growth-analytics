-- Q11. Is the lift consistent across segments? Conversion by group within each county and channel.
WITH s AS (
    SELECT 'county' AS dimension, u.county AS segment, e."group" AS grp, e.converted FROM experiment e JOIN users u ON u.user_id = e.user_id
    UNION ALL
    SELECT 'channel', u.acquisition_channel, e."group", e.converted FROM experiment e JOIN users u ON u.user_id = e.user_id
)
SELECT dimension, segment,
       SUM(CASE WHEN grp = 'A' THEN 1 ELSE 0 END)                                   AS n_a,
       ROUND(100.0 * AVG(CASE WHEN grp = 'A' THEN converted END), 1)                AS conv_a_pct,
       SUM(CASE WHEN grp = 'B' THEN 1 ELSE 0 END)                                   AS n_b,
       ROUND(100.0 * AVG(CASE WHEN grp = 'B' THEN converted END), 1)                AS conv_b_pct,
       ROUND(100.0 * (AVG(CASE WHEN grp = 'B' THEN converted END) - AVG(CASE WHEN grp = 'A' THEN converted END)), 1) AS lift_pp
FROM s GROUP BY dimension, segment ORDER BY dimension, lift_pp DESC;
