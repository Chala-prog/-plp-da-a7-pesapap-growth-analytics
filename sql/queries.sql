-- PesaPap growth analytics: every SQL query (SQLite dialect).
-- Each query starts with a "-- ==== <id> ====" marker and a "-- Business question" comment.
-- validation / validation_detail = Task 2; a-h = Task 3; kpi, kpi_growth = Task 5; exp_* = Task 6 support.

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

-- ==== validation_detail ====
-- Business question: How large and how widespread is the signup-date problem? (transactions, users, value and how far before signup)
WITH early AS (   -- transactions dated before the user's signup date
    SELECT t.txn_id, t.user_id, t.amount,
           CAST(julianday(u.signup_date) - julianday(t.txn_date) AS INTEGER) AS days_before_signup
    FROM transactions t JOIN users u ON u.user_id = t.user_id
    WHERE t.txn_date < u.signup_date
)
SELECT COUNT(*)                                                         AS early_transactions,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM transactions), 1)  AS pct_of_transactions,
       COUNT(DISTINCT user_id)                                          AS users_affected,
       ROUND(100.0 * COUNT(DISTINCT user_id) / (SELECT COUNT(*) FROM users), 1) AS pct_of_users,
       ROUND(SUM(amount))                                               AS value_kes,
       ROUND(100.0 * SUM(amount) / (SELECT SUM(amount) FROM transactions), 1) AS pct_of_value,
       ROUND(AVG(days_before_signup), 1)                                AS avg_days_before,
       MAX(days_before_signup)                                          AS max_days_before,
       SUM(CASE WHEN days_before_signup > 30 THEN 1 ELSE 0 END)         AS over_30_days
FROM early;

-- ==== a ====
-- Business question (a): What is the total transaction value and the number of transactions for each product?
SELECT product,
       COUNT(*)                                                  AS transactions,
       ROUND(SUM(amount))                                        AS total_value_kes,
       ROUND(100.0 * SUM(amount) / SUM(SUM(amount)) OVER (), 1)  AS value_share_pct,
       ROUND(AVG(amount))                                        AS avg_value_kes
FROM transactions
GROUP BY product
ORDER BY total_value_kes DESC;

-- ==== b ====
-- Business question (b): Which are the top five counties by transaction value?
SELECT u.county,
       COUNT(t.txn_id)                                                          AS transactions,
       ROUND(SUM(t.amount))                                                     AS total_value_kes,
       ROUND(100.0 * SUM(t.amount) / (SELECT SUM(amount) FROM transactions), 1) AS value_share_pct,
       RANK() OVER (ORDER BY SUM(t.amount) DESC)                                AS value_rank
FROM transactions t
JOIN users u ON u.user_id = t.user_id
GROUP BY u.county
ORDER BY total_value_kes DESC
LIMIT 5;

-- ==== c ====
-- Business question (c): What is the monthly transaction value, and how does it build up as a running total?
WITH monthly AS (   -- one row per calendar month
    SELECT strftime('%Y-%m', txn_date) AS month, COUNT(*) AS transactions, SUM(amount) AS value
    FROM transactions
    GROUP BY strftime('%Y-%m', txn_date)
)
SELECT month, transactions,
       ROUND(value)                          AS value_kes,
       ROUND(SUM(value) OVER (ORDER BY month)) AS running_total_kes
FROM monthly
ORDER BY month;

-- ==== d ====
-- Business question (d): How much transaction value does each acquisition channel bring, and how active are its users?
SELECT u.acquisition_channel                                              AS channel,
       COUNT(DISTINCT u.user_id)                                          AS users,
       COUNT(t.txn_id)                                                    AS transactions,
       ROUND(SUM(t.amount))                                               AS total_value_kes,
       ROUND(SUM(t.amount) / COUNT(DISTINCT u.user_id))                   AS value_per_user_kes,
       ROUND(100.0 * COUNT(DISTINCT t.user_id) / COUNT(DISTINCT u.user_id), 1) AS activation_pct
FROM users u
LEFT JOIN transactions t ON t.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY total_value_kes DESC;

-- ==== e ====
-- Business question (e): Who are the top ten users by transaction value?
WITH per_user AS (   -- total value and count per user
    SELECT user_id, COUNT(*) AS transactions, SUM(amount) AS value FROM transactions GROUP BY user_id
), ranked AS (       -- RANK() gives tied users the same rank
    SELECT user_id, transactions, value, RANK() OVER (ORDER BY value DESC) AS value_rank FROM per_user
)
SELECT r.value_rank, r.user_id, u.county, u.acquisition_channel, r.transactions, ROUND(r.value) AS total_value_kes
FROM ranked r
JOIN users u ON u.user_id = r.user_id
WHERE r.value_rank <= 10
ORDER BY r.value_rank;

-- ==== f ====
-- Business question (f): Which products have an average transaction above KES 1,300?
SELECT product, COUNT(*) AS transactions, ROUND(AVG(amount), 1) AS avg_value_kes
FROM transactions
GROUP BY product
HAVING AVG(amount) > 1300
ORDER BY avg_value_kes DESC;

-- ==== g ====
-- Business question (g): How many users are in each value tier (High >= KES 10,000, Medium >= KES 4,000, otherwise Low), and how much of the value do they hold?
WITH user_value AS (   -- step 1: total transaction value per user (0 for users who never transacted)
    SELECT u.user_id, COALESCE(SUM(t.amount), 0) AS value
    FROM users u LEFT JOIN transactions t ON t.user_id = u.user_id
    GROUP BY u.user_id
), tiered AS (         -- step 2: assign each user to a tier
    SELECT user_id, value,
           CASE WHEN value >= 10000 THEN 'High' WHEN value >= 4000 THEN 'Medium' ELSE 'Low' END AS tier
    FROM user_value
), summary AS (        -- step 3: users and value per tier
    SELECT tier, COUNT(*) AS users, SUM(value) AS value FROM tiered GROUP BY tier
)
SELECT tier, users,
       ROUND(100.0 * users / SUM(users) OVER (), 1) AS pct_of_users,
       ROUND(value)                                 AS total_value_kes,
       ROUND(100.0 * value / SUM(value) OVER (), 1) AS pct_of_value,
       users - LAG(users) OVER (ORDER BY CASE tier WHEN 'High' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END) AS users_vs_tier_above
FROM summary
ORDER BY CASE tier WHEN 'High' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END;

-- ==== h ====
-- Business question (h): How does the number of active users (distinct users with a transaction) change from month to month?
WITH monthly AS (   -- step 1: active users and days of data per calendar month
    SELECT strftime('%Y-%m', txn_date) AS month, COUNT(DISTINCT user_id) AS active_users, COUNT(DISTINCT txn_date) AS days_with_data
    FROM transactions
    GROUP BY strftime('%Y-%m', txn_date)
), lagged AS (      -- step 2: bring in the previous month with LAG
    SELECT month, active_users, days_with_data,
           LAG(active_users)   OVER (ORDER BY month) AS prev_active,
           LAG(days_with_data) OVER (ORDER BY month) AS prev_days
    FROM monthly
)
-- step 3: change and a status that flags months that are not comparable (data covers 15 Jan to 13 Jun only)
SELECT month, active_users, prev_active,
       active_users - prev_active                                         AS change,
       ROUND(100.0 * (active_users - prev_active) / prev_active, 1)       AS mom_change_pct,
       CASE WHEN days_with_data < 28        THEN 'partial month: ignore'
            WHEN prev_active IS NULL        THEN 'first month'
            WHEN prev_days < 28             THEN 'compared with a partial month: ignore'
            WHEN active_users > prev_active THEN 'up'
            WHEN active_users < prev_active THEN 'down'
            ELSE 'flat' END                                               AS status
FROM lagged
ORDER BY month;

-- ==== kpi ====
-- Business question (Task 5): What are the headline KPIs: total value, transactions, active users, average transaction value and transactions per active user? (as recorded and validated against signup date)
WITH base AS (
    SELECT 'As recorded' AS basis, t.user_id, t.amount FROM transactions t
    UNION ALL
    SELECT 'Validated (on/after signup)', t.user_id, t.amount
    FROM transactions t JOIN users u ON u.user_id = t.user_id WHERE t.txn_date >= u.signup_date
)
SELECT basis,
       ROUND(SUM(amount))                                  AS total_value_kes,
       COUNT(*)                                            AS transactions,
       COUNT(DISTINCT user_id)                             AS active_users,
       ROUND(AVG(amount))                                  AS avg_txn_value_kes,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT user_id), 2)  AS txns_per_active_user,
       ROUND(SUM(amount) / COUNT(DISTINCT user_id))        AS value_per_active_user_kes
FROM base
GROUP BY basis
ORDER BY basis;

-- ==== kpi_growth ====
-- Business question (Task 5): What is the month-over-month growth in total transaction value, and which months are comparable?
WITH monthly AS (
    SELECT strftime('%Y-%m', txn_date) AS month, COUNT(DISTINCT txn_date) AS days_with_data, SUM(amount) AS value
    FROM transactions GROUP BY strftime('%Y-%m', txn_date)
), lagged AS (
    SELECT month, days_with_data, value, LAG(value) OVER (ORDER BY month) AS prev_value, LAG(days_with_data) OVER (ORDER BY month) AS prev_days
    FROM monthly
)
SELECT month, days_with_data, ROUND(value) AS value_kes, ROUND(prev_value) AS prev_value_kes,
       ROUND(100.0 * (value - prev_value) / prev_value, 1) AS mom_growth_pct,
       CASE WHEN days_with_data < 28 THEN 'partial month: ignore'
            WHEN prev_value IS NULL THEN 'first month'
            WHEN prev_days < 28 THEN 'compared with a partial month: ignore'
            WHEN value >= prev_value * 1.05 THEN 'strong growth (5% or more)'
            WHEN value >= prev_value THEN 'slow growth (under 5%)'
            ELSE 'decline' END AS status
FROM lagged ORDER BY month;

-- ==== exp_results ====
-- Business question (Task 6): How many users are in each experiment group, and what share converted?
SELECT "group" AS grp, COUNT(*) AS users, SUM(converted) AS conversions, ROUND(100.0 * AVG(converted), 2) AS conversion_pct
FROM experiment GROUP BY "group" ORDER BY "group";

-- ==== exp_balance ====
-- Business question (Task 6): Were users spread evenly across counties and channels in the two groups (group-balance check)?
SELECT 'county' AS dimension, u.county AS segment,
       SUM(CASE WHEN e."group" = 'A' THEN 1 ELSE 0 END) AS group_a, SUM(CASE WHEN e."group" = 'B' THEN 1 ELSE 0 END) AS group_b
FROM experiment e JOIN users u ON u.user_id = e.user_id GROUP BY u.county
UNION ALL
SELECT 'channel', u.acquisition_channel,
       SUM(CASE WHEN e."group" = 'A' THEN 1 ELSE 0 END), SUM(CASE WHEN e."group" = 'B' THEN 1 ELSE 0 END)
FROM experiment e JOIN users u ON u.user_id = e.user_id GROUP BY u.acquisition_channel
ORDER BY 1, 2;

-- ==== exp_segments ====
-- Business question (Task 6): Is the lift of group B over A consistent across counties and channels?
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

-- ==== exp_guardrail ====
-- Business question (Task 6): Guardrail: do users who saw the simplified screen transact differently?
SELECT e."group" AS grp, COUNT(DISTINCT e.user_id) AS users,
       ROUND(1.0 * COUNT(t.txn_id) / COUNT(DISTINCT e.user_id), 2) AS txns_per_user,
       ROUND(SUM(t.amount) / COUNT(DISTINCT e.user_id))            AS value_per_user_kes,
       ROUND(AVG(t.amount))                                        AS avg_txn_value_kes
FROM experiment e LEFT JOIN transactions t ON t.user_id = e.user_id
GROUP BY e."group" ORDER BY e."group";
