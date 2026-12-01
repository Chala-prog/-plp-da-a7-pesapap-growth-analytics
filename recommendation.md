# Recommendation: roll out the simplified onboarding screen
**To:** Head of Growth, PesaPap  **Re:** Onboarding experiment and H1 growth scorecard

## Decision
**Roll out the new (group B) sign-up screen to all new users, in stages, with monitoring.**

## Why
- **It converts better.** 13.8% of group B users converted against 10.5% for group A: **+3.3 percentage points** (95% confidence interval +1.0 to +5.7; p = 0.005). The chance of seeing this gap if the screens were equally good is about 0.5%.
- **It works everywhere.** B beat A in 9 of 9 counties and channels.
- **No sign of harm.** B users transacted at least as much as A users (4.03 vs 3.96 transactions each).
- **Size of the prize.** At about 750 sign-ups a month, about **25 extra converted users a month** (range 8 to 43).

## How
Move to 50% of new users, then to 100% after 2-4 weeks if conversion stays above the old screen and 30-day activity does not fall.

## What to check first
1. **Define "converted".** The data does not say what counts as a conversion.
2. **Check how users were assigned.** The groups are 1,443 vs 1,557, not an even split (p = 0.037).
3. **Expect a smaller effect than 3.3 points.** The test could only reliably detect about 3.1 points, so plan on somewhere between 1 and 6.

## The bigger picture
- **Growth has plateaued:** GMV is about KES 3.28M a month and rose only +6.9%, +2.0%, +3.1% from March to May.
- **No new sign-ups after 30 April.** Confirm whether acquisition stopped or the data is incomplete.
- **Data problem:** 31% of transactions are dated before the user signed up. Fix this before cohort retention or user-level numbers go to the board.
- **No county or channel stands out**, so there is no case for moving budget between them. The top 10% of users produce 26% of GMV.

Full evidence, SQL and charts: `pesapap_growth_analysis.ipynb`.
