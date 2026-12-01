# PesaPap — Growth Analytics (KPI scorecard, SQL answers, onboarding experiment)

A Kenyan digital-payments start-up wants a clear view of growth and a decision on a new onboarding screen. This repository answers in SQL, scores the KPIs and recommends whether to roll out the simplified sign-up screen.

## Headline results
- **Recommendation: roll out screen B, in stages.** Conversion 13.81% vs 10.46% (+3.34 points, 95% CI +1.0 to +5.7, p = 0.005), positive in 9 of 9 segments. See `recommendation.md`.
- **Growth has plateaued** at about KES 3.3M GMV a month; **no sign-ups after 30 April**.
- **Data warning:** 3,737 of 12,000 transactions (31.1%) pre-date the user's signup date.
- County, channel and product differences are small; the top 10% of users produce 26.3% of GMV.

![KPI scorecard](reports/kpi_scorecard.png)

## How to run
```bash
pip install -r requirements.txt
python generate_data.py       # seed 77 -> users.csv, transactions.csv, experiment.csv
jupyter nbconvert --to notebook --execute --inplace pesapap_growth_analysis.ipynb
```
Do not change the seed. SQL is written for SQLite (run from Python); the queries use standard SQL plus `strftime` for dates, which is `TO_CHAR`/`DATE_TRUNC` in PostgreSQL.

## Files
```
generate_data.py                 the dataset generator, unchanged (seed 77)
users.csv, transactions.csv, experiment.csv   generated data
sql/00_data_quality.sql ... 12_experiment_guardrail.sql   one question per file
pesapap_growth_analysis.ipynb    scorecard, answers to each SQL question, A/B statistics, recommendation
recommendation.md                one-page decision memo for the Head of Growth
reports/kpi_scorecard.png        one-page KPI scorecard
requirements.txt
```

## The SQL questions
| File | Question |
|---|---|
| 00 | Can we trust the data? |
| 01 | KPI scorecard (as recorded and validated) |
| 02 | Monthly volume, GMV and active users, with month-on-month change |
| 03 | Sign-ups by month |
| 04 | County performance |
| 05 | Acquisition-channel performance |
| 06 | Product mix |
| 07 | Cohort retention by signup month |
| 08 | Value concentration by user decile |
| 09-10 | Experiment results and lift |
| 11 | Is the lift consistent across segments? |
| 12 | Guardrail: do B users transact differently? |

## Limitations
GMV is not revenue (no fees). Under five months of data, two partial. The experiment has no dates and no definition of "converted". Cohort retention is unreliable until the signup-date problem is explained.
