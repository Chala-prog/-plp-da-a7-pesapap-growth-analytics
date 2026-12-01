-- Q0. Can we trust the data? One row per check; issue_rows should be 0 unless it is a finding.
SELECT 'users: duplicate user_id' AS check_name, COUNT(*) - COUNT(DISTINCT user_id) AS issue_rows FROM users
UNION ALL SELECT 'users: missing values', COUNT(*) FROM users WHERE signup_date IS NULL OR county IS NULL OR acquisition_channel IS NULL
UNION ALL SELECT 'transactions: duplicate txn_id', COUNT(*) - COUNT(DISTINCT txn_id) FROM transactions
UNION ALL SELECT 'transactions: user_id not in users', COUNT(*) FROM transactions WHERE user_id NOT IN (SELECT user_id FROM users)
UNION ALL SELECT 'transactions: amount <= 0 or missing', COUNT(*) FROM transactions WHERE amount IS NULL OR amount <= 0
UNION ALL SELECT 'transactions: dated BEFORE the user signed up', COUNT(*) FROM transactions t JOIN users u ON u.user_id = t.user_id WHERE t.txn_date < u.signup_date
UNION ALL SELECT 'experiment: duplicate user_id', COUNT(*) - COUNT(DISTINCT user_id) FROM experiment
UNION ALL SELECT 'experiment: user_id not in users', COUNT(*) FROM experiment WHERE user_id NOT IN (SELECT user_id FROM users)
UNION ALL SELECT 'users without an experiment assignment', COUNT(*) FROM users WHERE user_id NOT IN (SELECT user_id FROM experiment);
