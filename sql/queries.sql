-- PesaPap growth analytics: every SQL query (SQLite dialect).
-- Each query starts with a "-- ==== <id> ====" marker and a "-- Business question" comment.
-- Questions a-h are the core analysis; i-l are the onboarding-experiment extension.

-- ==== validation ====
-- Business question: Can we trust the data? (duplicate keys, orphan rows, missing values, impossible dates)
SELECT 'users: duplicate user_id' AS check_name, COUNT(*) - COUNT(DISTINCT user_id) AS issue_rows FROM users
UNION ALL SELECT 'users: missing values', COUNT(*) FROM users WHERE signup_date IS NULL OR county IS NULL OR acquisition_channel IS NULL
UNION ALL SELECT 'transactions: duplicate txn_id', COUNT(*) - COUNT(DISTINCT txn_id) FROM transactions
UNION ALL SELECT 'transactions: user_id not in users (orphans)', COUNT(*) FROM transactions WHERE user_id NOT IN (SELECT user_id FROM users)
UNION ALL SELECT 'transactions: amount <= 0 or missing', COUNT(*) FROM transactions WHERE amount IS NULL OR amount <= 0
UNION ALL SELECT 'transactions: dated BEFORE the user signed up', COUNT(*) FROM transactions t JOIN users u ON u.user_id = t.user_id WHERE t.txn_date < u.signup_date
UNION ALL SELECT 'experiment: duplicate user_id', COUNT(*) - COUNT(DISTINCT user_id) FROM experiment
UNION ALL SELECT 'experiment: user_id not in users (orphans)', COUNT(*) FROM experiment WHERE user_id NOT IN (SELECT user_id FROM users)
UNION ALL SELECT 'users without an experiment assignment', COUNT(*) FROM users WHERE user_id NOT IN (SELECT user_id FROM experiment);

-- ==== a ====
-- Business question (a): What are the headline KPIs: active users, transactions, GMV and average transaction value? (as recorded and validated against signup date)
WITH base AS (
    SELECT 'As recorded' AS basis, t.user_id, t.amount FROM transactions t
    UNION ALL
    SELECT 'Validated (on/after signup)', t.user_id, t.amount
    FROM transactions t JOIN users u ON u.user_id = t.user_id WHERE t.txn_date >= u.signup_date
)
SELECT basis,
       (SELECT COUNT(*) FROM users)                                              AS registered_users,
       COUNT(DISTINCT user_id)                                                   AS active_users,
       ROUND(100.0 * COUNT(DISTINCT user_id) / (SELECT COUNT(*) FROM users), 1)  AS activation_rate_pct,
       COUNT(*)                                                                  AS transactions,
       ROUND(SUM(amount))                                                        AS gmv_kes,
       ROUND(AVG(amount))                                                        AS avg_txn_value_kes,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2)                        AS txns_per_active_user,
       ROUND(SUM(amount) / COUNT(DISTINCT user_id))                              AS gmv_per_active_user_kes
FROM base GROUP BY basis ORDER BY basis;

-- ==== b ====
-- Business question (b): How do transactions, GMV and monthly active users (MAU) change month by month, and how many users sign up each month?
SELECT m.month, m.transactions, m.gmv_kes, m.mau, m.days_with_data, COALESCE(s.new_users, 0) AS new_users
FROM (SELECT strftime('%Y-%m', txn_date) AS month, COUNT(*) AS transactions, ROUND(SUM(amount)) AS gmv_kes,
             COUNT(DISTINCT user_id) AS mau, COUNT(DISTINCT txn_date) AS days_with_data
      FROM transactions GROUP BY 1) m
LEFT JOIN (SELECT strftime('%Y-%m', signup_date) AS month, COUNT(*) AS new_users FROM users GROUP BY 1) s ON s.month = m.month
ORDER BY m.month;

-- ==== c ====
-- Business question (c): Which counties generate the most GMV, and which have the highest GMV per user?
SELECT u.county,
       COUNT(DISTINCT u.user_id)                                          AS users,
       COUNT(DISTINCT t.user_id)                                          AS active_users,
       COUNT(t.txn_id)                                                    AS transactions,
       ROUND(SUM(t.amount))                                               AS gmv_kes,
       ROUND(100.0 * SUM(t.amount) / (SELECT SUM(amount) FROM transactions), 1) AS gmv_share_pct,
       ROUND(SUM(t.amount) / COUNT(DISTINCT u.user_id))                   AS gmv_per_user_kes,
       RANK() OVER (ORDER BY SUM(t.amount) DESC)                          AS gmv_rank,
       RANK() OVER (ORDER BY SUM(t.amount) * 1.0 / COUNT(DISTINCT u.user_id) DESC) AS per_user_rank
FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.county ORDER BY gmv_kes DESC;

-- ==== d ====
-- Business question (d): Which acquisition channels bring the most valuable users?
SELECT u.acquisition_channel                                              AS channel,
       COUNT(DISTINCT u.user_id)                                          AS users,
       ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct,
       ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT u.user_id), 2)        AS txns_per_user,
       ROUND(SUM(t.amount) / COUNT(DISTINCT u.user_id))                   AS gmv_per_user_kes,
       ROUND(AVG(t.amount))                                               AS avg_txn_value_kes,
       ROUND(SUM(t.amount))                                               AS gmv_kes
FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.acquisition_channel ORDER BY gmv_per_user_kes DESC;

-- ==== e ====
-- Business question (e): What is the product mix, by number of transactions and by value?
SELECT product,
       COUNT(*)                                                  AS transactions,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)        AS txn_share_pct,
       ROUND(SUM(amount))                                        AS gmv_kes,
       ROUND(100.0 * SUM(amount) / SUM(SUM(amount)) OVER (), 1)  AS gmv_share_pct,
       ROUND(AVG(amount))                                        AS avg_value_kes
FROM transactions GROUP BY product ORDER BY gmv_kes DESC;

-- ==== f ====
-- Business question (f): How many users fall into each RFM segment (recency, frequency, monetary value), so we know who to protect, win back or nurture?
-- Recency = days since last transaction (reference day = day after the last transaction in the data); R, F scored 1-5 with fixed bands; M scored 1-5 by quintile.
WITH ref AS (SELECT DATE(MAX(txn_date), '+1 day') AS ref_day FROM transactions),
rfm AS (
    SELECT u.user_id,
           CAST(julianday((SELECT ref_day FROM ref)) - julianday(MAX(t.txn_date)) AS INTEGER) AS recency_days,
           COUNT(t.txn_id)       AS frequency,
           COALESCE(SUM(t.amount), 0) AS monetary
    FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id GROUP BY u.user_id
),
scored AS (
    SELECT *,
           CASE WHEN frequency = 0 THEN 0 WHEN recency_days <= 7 THEN 5 WHEN recency_days <= 14 THEN 4
                WHEN recency_days <= 30 THEN 3 WHEN recency_days <= 60 THEN 2 ELSE 1 END AS r_score,
           CASE WHEN frequency = 0 THEN 0 WHEN frequency >= 8 THEN 5 WHEN frequency >= 6 THEN 4
                WHEN frequency >= 4 THEN 3 WHEN frequency >= 2 THEN 2 ELSE 1 END AS f_score,
           NTILE(5) OVER (ORDER BY monetary) AS m_score
    FROM rfm
),
segmented AS (
    SELECT *,
           CASE WHEN frequency = 0 THEN '6 No transactions'
                WHEN r_score >= 4 AND f_score >= 4 THEN '1 Champions'
                WHEN f_score >= 4 THEN '2 Loyal'
                WHEN r_score >= 4 THEN '3 Recent, lighter use'
                WHEN r_score <= 2 AND f_score >= 3 THEN '4 At risk (was active)'
                ELSE '5 Needs attention' END AS segment
    FROM scored
)
SELECT SUBSTR(segment, 3) AS segment, COUNT(*) AS users,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM users), 1) AS pct_users,
       ROUND(AVG(recency_days), 1) AS avg_recency_days, ROUND(AVG(frequency), 1) AS avg_txns,
       ROUND(AVG(monetary)) AS avg_gmv_kes, ROUND(100.0 * SUM(monetary) / (SELECT SUM(amount) FROM transactions), 1) AS pct_gmv
FROM segmented GROUP BY segment ORDER BY segment;

-- ==== g ====
-- Business question (g): Is GMV growing month on month, and is each month's change reliable (full month) or an artefact of a partial month?
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month, COUNT(DISTINCT txn_date) AS days_with_data, SUM(amount) AS gmv
    FROM transactions GROUP BY 1
), lagged AS (
    SELECT month, days_with_data, gmv,
           LAG(gmv)            OVER (ORDER BY month) AS prev_gmv,
           LAG(days_with_data) OVER (ORDER BY month) AS prev_days
    FROM monthly
)
SELECT month, days_with_data, ROUND(gmv) AS gmv_kes, ROUND(prev_gmv) AS prev_gmv_kes,
       ROUND(100.0 * (gmv - prev_gmv) / prev_gmv, 1) AS mom_growth_pct,
       CASE WHEN days_with_data < 28                       THEN 'partial month: ignore'
            WHEN prev_gmv IS NULL                          THEN 'first month'
            WHEN prev_days < 28                            THEN 'compared with a partial month: ignore'
            WHEN gmv >= prev_gmv * 1.05                    THEN 'strong growth (5% or more)'
            WHEN gmv >= prev_gmv                           THEN 'slow growth (under 5%)'
            ELSE 'decline' END AS status
FROM lagged ORDER BY month;

-- ==== h ====
-- Business question (h): Do users keep transacting after signup? Share of each signup-month cohort active in months 0-3, with incomplete cells flagged and the change from the previous month.
-- Uses only transactions dated on/after signup. A cell is complete only if its calendar month is fully observed (Feb-May 2026).
WITH signup AS (
    SELECT user_id, strftime('%Y-%m', signup_date) AS cohort,
           CAST(strftime('%Y', signup_date) AS INTEGER) * 12 + CAST(strftime('%m', signup_date) AS INTEGER) AS s_idx
    FROM users
), activity AS (
    SELECT DISTINCT s.cohort, s.user_id,
           (CAST(strftime('%Y', t.txn_date) AS INTEGER) * 12 + CAST(strftime('%m', t.txn_date) AS INTEGER)) - s.s_idx AS k
    FROM signup s JOIN users u ON u.user_id = s.user_id JOIN transactions t ON t.user_id = s.user_id
    WHERE t.txn_date >= u.signup_date
), cohort_size AS (
    SELECT cohort, MIN(s_idx) AS s_idx, COUNT(*) AS users FROM signup GROUP BY cohort
), grid AS (
    SELECT c.cohort, c.s_idx, c.users, k.k FROM cohort_size c CROSS JOIN (SELECT 0 AS k UNION SELECT 1 UNION SELECT 2 UNION SELECT 3) k
), retention AS (
    SELECT g.cohort, g.k, g.users, COUNT(DISTINCT a.user_id) AS active,
           CASE WHEN g.s_idx + g.k BETWEEN 2026 * 12 + 2 AND 2026 * 12 + 5 THEN 1 ELSE 0 END AS is_complete
    FROM grid g LEFT JOIN activity a ON a.cohort = g.cohort AND a.k = g.k
    GROUP BY g.cohort, g.k, g.users, g.s_idx
)
SELECT cohort, k AS months_since_signup, users, active,
       ROUND(100.0 * active / users, 1) AS retention_pct, is_complete,
       ROUND(100.0 * active / users - LAG(100.0 * active / users) OVER (PARTITION BY cohort ORDER BY k), 1) AS change_vs_prev_month_pp,
       CASE WHEN is_complete = 1 THEN 'complete' ELSE 'INCOMPLETE: month not fully observed' END AS cell_status
FROM retention ORDER BY cohort, k;

-- ==== i ====
-- Business question (i, extension): How many users are in each experiment group, and what share converted?
SELECT "group" AS grp, COUNT(*) AS users, SUM(converted) AS conversions, ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM experiment GROUP BY "group" ORDER BY "group";

-- ==== j ====
-- Business question (j, extension): Were users spread evenly across counties and channels in the two groups (group-balance check)?
SELECT 'county' AS dimension, u.county AS segment,
       SUM(CASE WHEN e."group" = 'A' THEN 1 ELSE 0 END) AS group_a, SUM(CASE WHEN e."group" = 'B' THEN 1 ELSE 0 END) AS group_b
FROM experiment e JOIN users u ON u.user_id = e.user_id GROUP BY u.county
UNION ALL
SELECT 'channel', u.acquisition_channel,
       SUM(CASE WHEN e."group" = 'A' THEN 1 ELSE 0 END), SUM(CASE WHEN e."group" = 'B' THEN 1 ELSE 0 END)
FROM experiment e JOIN users u ON u.user_id = e.user_id GROUP BY u.acquisition_channel
ORDER BY 1, 2;

-- ==== k ====
-- Business question (k, extension): Is the lift of group B over A consistent across counties and channels?
WITH s AS (
    SELECT 'county' AS dimension, u.county AS segment, e."group" AS grp, e.converted FROM experiment e JOIN users u ON u.user_id = e.user_id
    UNION ALL
    SELECT 'channel', u.acquisition_channel, e."group", e.converted FROM experiment e JOIN users u ON u.user_id = e.user_id
)
SELECT dimension, segment,
       SUM(CASE WHEN grp = 'A' THEN 1 ELSE 0 END) AS n_a, ROUND(100.0 * AVG(CASE WHEN grp = 'A' THEN converted END), 1) AS conv_a_pct,
       SUM(CASE WHEN grp = 'B' THEN 1 ELSE 0 END) AS n_b, ROUND(100.0 * AVG(CASE WHEN grp = 'B' THEN converted END), 1) AS conv_b_pct,
       ROUND(100.0 * (AVG(CASE WHEN grp = 'B' THEN converted END) - AVG(CASE WHEN grp = 'A' THEN converted END)), 1) AS lift_pp
FROM s GROUP BY dimension, segment ORDER BY dimension, lift_pp DESC;

-- ==== l ====
-- Business question (l, extension): Guardrail: do users who saw the simplified screen transact differently?
SELECT e."group" AS grp, COUNT(DISTINCT e.user_id) AS users,
       ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT e.user_id), 2) AS txns_per_user,
       ROUND(SUM(t.amount) / COUNT(DISTINCT e.user_id))            AS gmv_per_user_kes,
       ROUND(AVG(t.amount))                                        AS avg_txn_value_kes
FROM experiment e LEFT JOIN transactions t ON t.user_id = e.user_id
GROUP BY e."group" ORDER BY e."group";
