# Project 1: Consumer Lending Funnel Analysis (Lending Club, 2007 to 2018Q4)

Personal project. Tools: SQL (DuckDB), dashboard, A/B test design.

## Question
Where does a consumer-lending funnel leak, which segments convert or default differently, and what test could raise funded conversion without raising defaults?

## Files
- `sql/day1_3_analysis.sql`: 9 queries (funnel, rates, window functions RANK and LAG, FICO and DTI cuts, vintages)
- `results/`: query results used by the dashboard
- Dashboard: https://claude.ai/artifact/AVva8Gda19rABVz5Jv8NuQ (private to the owner until shared; screenshots can go in docs/)
- Memo, test design, resume bullets: docs/memo_and_test_design.md

## How to reproduce
1. Download the two Lending Club files from Kaggle and put them in one folder.
2. Open Terminal in that folder and run `duckdb lending.db`.
3. Load the data (use your exact file names):
   ```sql
   CREATE OR REPLACE TABLE accepted AS
   SELECT * FROM read_csv('accepted_2007_to_2018Q4.csv.gz', sample_size=-1, ignore_errors=true);
   CREATE OR REPLACE TABLE rejected AS
   SELECT * FROM read_csv('rejected_2007_to_2018Q4.csv.gz', all_varchar=true, ignore_errors=true);
   ```
4. Run the queries in `day1_3_analysis.sql` one at a time.
5. To export a result: `COPY (SELECT ...) TO 'result.csv' (HEADER, DELIMITER ',');`

## Headline results
- 29,909,442 applications; 2,260,701 funded (7.56%).
- Funded rate: 15.05% in 2013 down to 4.96% in 2018; rejected applications grew 12.5x.
- No funding below 660 FICO (2013 to 2014); 29.4% funded at 660+.
- At 660+ FICO, funded rate was 6.6% at DTI 30+ vs 43% to 47% at DTI 10 to 29.
- 36-month loans issued 2011 to 2014: charge-off 5.6% (grade A) to 33.8% (grade G).
- Matured loans with DTI 30+ and FICO 660+: 18.6% charged off vs 12.8% for lower DTI.

## Checks done
- Table row counts equal raw file line counts minus the header (2,260,701 and 27,648,741).
- Funnel recomputed directly from the raw files: fully paid 1,078,739, charged off 269,320.

## Caveats
- Recent cohorts are unfinished; charge-off for 2016 to 2018 issue years is understated.
- The rejected file has rejected applications only (no abandoned applications).
- DTI under 10 may include placeholder zeros; employment length in the 2018 rejected data looks like a default value and was not used.
- The A/B test is a design. It was not run.
