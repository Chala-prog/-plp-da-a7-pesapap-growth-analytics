-- Q3. How many users signed up each month?
SELECT strftime('%Y-%m', signup_date) AS signup_month, COUNT(*) AS new_users,
       MIN(signup_date) AS first_signup, MAX(signup_date) AS last_signup
FROM users GROUP BY 1 ORDER BY 1;
