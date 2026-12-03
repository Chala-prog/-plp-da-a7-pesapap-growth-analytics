# PesaPap: Growth Analytics (KPI scorecard, SQL answers, onboarding experiment)

## Project summary
PesaPap, a Kenyan digital-payments start-up, wants a clear view of growth and a decision on a new onboarding flow. This project builds a SQLite database (`pesapap.db`) from three CSV tables, answers the growth team's questions in SQL, scores the KPIs, builds RFM segments and cohort retention in pandas, analyses the onboarding experiment (group B saw a simplified sign-up screen) and recommends whether to roll it out.

## Headline recommendation
**Roll out the simplified onboarding screen (B) in stages.** Conversion 13.81% vs 10.46% (+3.34 points, 95% CI +1.0 to +5.7, chi-square p = 0.005); B won in 9 of 9 segments with no sign of harm, worth about 25 extra converted users and KES 136K of transaction value per month's sign-ups. Separately, growth has plateaued (about KES 3.28M a month), there are no sign-ups after 2026-04, and 31% of transactions pre-date the user's signup, which must be fixed before cohort numbers are trusted. See `reports/growth_memo.md`.

![KPI scorecard](reports/kpi_scorecard.png)

## Tables
| Table | One row per | Primary key | Foreign key | Columns |
|---|---|---|---|---|
| `users` (3,000 rows) | user | `user_id` | none | `signup_date`, `county`, `acquisition_channel` |
| `transactions` (12,000 rows) | transaction | `txn_id` | `user_id` references `users.user_id` | `txn_date`, `product`, `amount` (KES) |
| `experiment` (3,000 rows) | user in the experiment | `user_id` | `user_id` references `users.user_id` (one-to-one) | `group` (A or B), `converted` (0 or 1) |

Relationships: one user has many transactions (one-to-many) and one experiment assignment (one-to-one).

## How to run
```bash
pip install -r requirements.txt
python generate_data.py        # seed 77 -> users.csv, transactions.csv, experiment.csv (git-ignored)
jupyter nbconvert --to notebook --execute --inplace pesapap_analysis.ipynb
```
The notebook builds `pesapap.db` (git-ignored) from the CSVs, runs every query in `sql/queries.sql` through `pd.read_sql`, and rewrites `reports/kpi_scorecard.png`. If the CSVs are missing, the notebook runs `generate_data.py` itself. Do not change the seed. SQL is written for SQLite.

## Required files and the `.gitignore`
`README.md`, `generate_data.py`, `sql/queries.sql`, `pesapap_analysis.ipynb`, `reports/growth_memo.md`, `.gitignore` and `requirements.txt` are all in the repository. The `.gitignore` is a hidden file (its name starts with a dot) and contains:
```
*.db
users.csv
transactions.csv
experiment.csv
.ipynb_checkpoints/
__pycache__/
```
The CSVs and `pesapap.db` are generated, so they are excluded; run `python generate_data.py` to recreate them.

## Files
```
README.md                       this file
generate_data.py                the PesaPap generator, unchanged (seed 77)
sql/queries.sql                 every query: validation, questions a-h, KPI and experiment support queries
pesapap_analysis.ipynb          Tasks 1-8: database build, validation, SQL answers, RFM and cohorts (pandas), KPI scorecard, experiment, impact
reports/growth_memo.md          one-page memo: Result, Impact, Recommendation, Caveats
reports/kpi_scorecard.png       one-page KPI scorecard
requirements.txt, .gitignore
```

## SQL questions
| Id | Business question |
|---|---|
| validation, validation_detail | Task 2: transactions dated before signup, and how widespread the problem is |
| a | Total transaction value and count by product |
| b | Top five counties by value |
| c | Monthly value with a running total (strftime, window function) |
| d | Value by acquisition channel (JOIN) |
| e | Top ten users by value (RANK) |
| f | Products whose average transaction exceeds KES 1,300 (HAVING) |
| g | Users per value tier: High, Medium, Low (CTE, CASE WHEN, LAG) |
| h | Month-over-month change in active users (CTE, CASE WHEN, LAG) |
| kpi, kpi_growth | Task 5: KPI scorecard and month-over-month growth |
| exp_results, exp_balance, exp_segments, exp_guardrail | Task 6: experiment support queries |
