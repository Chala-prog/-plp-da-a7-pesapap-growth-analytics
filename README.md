# PesaPap: Growth Analytics (KPI scorecard, SQL answers, onboarding experiment)

## Project summary
PesaPap, a Kenyan digital-payments start-up, wants a clear view of growth and a decision on a new onboarding flow. This project builds a SQLite database from three CSV tables, answers the growth team's questions in SQL, scores the KPIs, analyses the onboarding experiment (group B saw a simplified sign-up screen) and recommends whether to roll it out.

## Headline recommendation
**Roll out the simplified onboarding screen (B) in stages.** Conversion 13.81% vs 10.46% (+3.34 points, 95% CI +1.0 to +5.7, chi-square p = 0.005); B won in 9 of 9 segments with no sign of harm. Separately, growth has plateaued (about KES 3.28M GMV a month), there are no sign-ups after 2026-04, and 31% of transactions pre-date the user's signup, which must be fixed before cohort numbers are trusted. See `reports/growth_memo.md`.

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
The notebook builds `pesapap.db` (git-ignored) from the CSVs, runs every query in `sql/queries.sql` through `pd.read_sql`, and rewrites `reports/kpi_scorecard.png`. If the CSVs are missing, the notebook runs `generate_data.py` itself. Do not change the seed. SQL is for SQLite.

## Files
```
README.md                       this file
generate_data.py                the PesaPap generator, unchanged (seed 77)
sql/queries.sql                 every query: validation, questions a-h, experiment extension i-l
pesapap_analysis.ipynb          database build, KPI scorecard and metric dictionary, RFM, cohort retention, experiment analysis
reports/growth_memo.md          one-page memo: Result, Impact, Recommendation, Caveats
reports/kpi_scorecard.png       one-page KPI scorecard
requirements.txt, .gitignore
```

## SQL questions
| Id | Business question |
|---|---|
| validation | Can we trust the data? |
| validation_detail | How large and widespread is the signup-date problem? |
| a | Headline KPIs (as recorded and validated) |
| b | Monthly transactions, GMV, MAU and sign-ups |
| c | County performance |
| d | Acquisition-channel performance |
| e | Product mix |
| f | RFM segments |
| g | Month-on-month GMV growth (CTE, CASE WHEN, LAG) |
| h | Cohort retention with incomplete cells flagged (CTE, CASE WHEN, LAG) |
| i-l | Experiment: results, group balance, segment lift, guardrail |
