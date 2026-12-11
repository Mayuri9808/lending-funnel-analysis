-- ============================================================
-- Project 1: Consumer Lending Funnel Analysis (Lending Club 2007-2018Q4)
-- Tables: accepted (funded loans), rejected (rejected applications)
-- Notes: rejected is loaded as text columns, so we cast with TRY_CAST.
--        "Finished" loans = status ends in 'Fully Paid' or 'Charged Off'.
--        'Current' and 'Late' loans have no final outcome yet.
-- ============================================================

-- Q1: Loan status mix (explore before analyzing)
SELECT loan_status, COUNT(*) AS loans
FROM accepted
GROUP BY loan_status
ORDER BY loans DESC;

-- Q2: Overall funnel: applications -> funded -> fully paid / charged off
SELECT 1 AS step, 'applications' AS stage,
       (SELECT COUNT(*) FROM accepted) + (SELECT COUNT(*) FROM rejected) AS n
UNION ALL
SELECT 2, 'loans_funded', COUNT(*) FROM accepted
UNION ALL
SELECT 3, 'fully_paid', COUNT(*) FROM accepted WHERE loan_status LIKE '%Fully Paid'
UNION ALL
SELECT 4, 'charged_off', COUNT(*) FROM accepted WHERE loan_status LIKE '%Charged Off'
ORDER BY step;

-- Q3: Headline rates: % of applications funded, % of FINISHED loans charged off
SELECT
  ROUND(100.0 * (SELECT COUNT(*) FROM accepted)
        / ((SELECT COUNT(*) FROM accepted) + (SELECT COUNT(*) FROM rejected)), 2) AS pct_applications_funded,
  ROUND(100.0 * SUM(CASE WHEN loan_status LIKE '%Charged Off' THEN 1 ELSE 0 END)
        / COUNT(*), 1) AS pct_finished_loans_charged_off
FROM accepted
WHERE loan_status LIKE '%Fully Paid' OR loan_status LIKE '%Charged Off';

-- Q4: Funded rate by application year, with year-over-year change (LAG window function)
WITH a AS (
  SELECT CAST(RIGHT(issue_d, 4) AS INT) AS yr, COUNT(*) AS funded
  FROM accepted WHERE issue_d IS NOT NULL GROUP BY yr),
r AS (
  SELECT CAST(LEFT(CAST("Application Date" AS VARCHAR), 4) AS INT) AS yr, COUNT(*) AS rejected
  FROM rejected GROUP BY yr),
y AS (
  SELECT a.yr, a.funded, r.rejected,
         ROUND(100.0 * a.funded / (a.funded + r.rejected), 2) AS pct_funded
  FROM a JOIN r USING (yr))
SELECT yr, funded, rejected, pct_funded,
       ROUND(pct_funded - LAG(pct_funded) OVER (ORDER BY yr), 2) AS change_vs_prior_year_pp
FROM y
ORDER BY yr;

-- Q5: Funded rate by FICO band, 2013-2014 (score is available for ~97% of rejected apps)
WITH a AS (
  SELECT (FLOOR(fico_range_low / 20) * 20)::INT AS fico_band, COUNT(*) AS funded
  FROM accepted
  WHERE CAST(RIGHT(issue_d, 4) AS INT) BETWEEN 2013 AND 2014 AND fico_range_low IS NOT NULL
  GROUP BY fico_band),
r AS (
  SELECT (FLOOR(TRY_CAST("Risk_Score" AS DOUBLE) / 20) * 20)::INT AS fico_band, COUNT(*) AS rejected
  FROM rejected
  WHERE CAST(LEFT(CAST("Application Date" AS VARCHAR), 4) AS INT) BETWEEN 2013 AND 2014
    AND TRY_CAST("Risk_Score" AS DOUBLE) IS NOT NULL
  GROUP BY fico_band)
SELECT COALESCE(a.fico_band, r.fico_band) AS fico_band,
       COALESCE(a.funded, 0) AS funded,
       COALESCE(r.rejected, 0) AS rejected,
       ROUND(100.0 * COALESCE(a.funded, 0) / (COALESCE(a.funded, 0) + COALESCE(r.rejected, 0)), 1) AS pct_funded
FROM a FULL JOIN r ON a.fico_band = r.fico_band
WHERE COALESCE(a.fico_band, r.fico_band) BETWEEN 580 AND 820
ORDER BY fico_band;

-- Q6: Among applicants with FICO >= 660, funded rate by debt-to-income (DTI) band, 2013-2014
WITH a AS (
  SELECT LEAST(FLOOR(dti / 10) * 10, 30)::INT AS dti_band, COUNT(*) AS funded
  FROM accepted
  WHERE CAST(RIGHT(issue_d, 4) AS INT) BETWEEN 2013 AND 2014
    AND fico_range_low >= 660 AND dti >= 0
  GROUP BY dti_band),
r AS (
  SELECT LEAST(FLOOR(TRY_CAST(REPLACE(CAST("Debt-To-Income Ratio" AS VARCHAR), '%', '') AS DOUBLE) / 10) * 10, 30)::INT AS dti_band,
         COUNT(*) AS rejected
  FROM rejected
  WHERE CAST(LEFT(CAST("Application Date" AS VARCHAR), 4) AS INT) BETWEEN 2013 AND 2014
    AND TRY_CAST("Risk_Score" AS DOUBLE) >= 660
    AND TRY_CAST(REPLACE(CAST("Debt-To-Income Ratio" AS VARCHAR), '%', '') AS DOUBLE) >= 0
  GROUP BY dti_band)
SELECT a.dti_band, a.funded, r.rejected,
       ROUND(100.0 * a.funded / (a.funded + r.rejected), 1) AS pct_funded
FROM a JOIN r USING (dti_band)
ORDER BY dti_band;

-- Q7: Charge-off rate and risk rank by grade (RANK window function)
-- Only 36-month loans issued 2011-2014: these have fully played out by end of 2018.
WITH g AS (
  SELECT grade,
         COUNT(*) AS loans,
         ROUND(100.0 * SUM(CASE WHEN loan_status LIKE '%Charged Off' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_charged_off
  FROM accepted
  WHERE term LIKE '%36%'
    AND CAST(RIGHT(issue_d, 4) AS INT) BETWEEN 2011 AND 2014
  GROUP BY grade)
SELECT grade, loans, pct_charged_off,
       RANK() OVER (ORDER BY pct_charged_off DESC) AS risk_rank
FROM g
ORDER BY grade;

-- Q8: Vintage view: charge-off rate by issue year (36-month loans) + how complete each cohort is
SELECT CAST(RIGHT(issue_d, 4) AS INT) AS issue_year,
       COUNT(*) AS loans,
       ROUND(100.0 * SUM(CASE WHEN loan_status LIKE '%Fully Paid' OR loan_status LIKE '%Charged Off' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_resolved,
       ROUND(100.0 * SUM(CASE WHEN loan_status LIKE '%Charged Off' THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_charged_off_of_all
FROM accepted
WHERE term LIKE '%36%' AND issue_d IS NOT NULL
GROUP BY issue_year
ORDER BY issue_year;

-- Q9 (bonus): Funded rate by state in 2018 with rank (RANK window function)
WITH a AS (
  SELECT addr_state AS st, COUNT(*) AS funded FROM accepted WHERE RIGHT(issue_d, 4) = '2018' GROUP BY st),
r AS (
  SELECT "State" AS st, COUNT(*) AS rejected
  FROM rejected WHERE LEFT(CAST("Application Date" AS VARCHAR), 4) = '2018' GROUP BY st)
SELECT a.st, a.funded, r.rejected,
       ROUND(100.0 * a.funded / (a.funded + r.rejected), 2) AS pct_funded,
       RANK() OVER (ORDER BY 1.0 * a.funded / (a.funded + r.rejected) DESC) AS funded_rank
FROM a JOIN r USING (st)
WHERE a.funded + r.rejected > 20000
ORDER BY funded_rank;
