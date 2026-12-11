# Memo, test design and resume bullets

## Memo: where the lending funnel leaks

**Headline:** Lending Club funded only 7.6% of 29.9M applications from 2007 to 2018. The clearest recoverable gap is applicants who meet the credit-score cutoff but are turned down on debt-to-income (DTI) ratio. A counter-offer test for that group is the recommended next step.

### What the data shows
1. **The funded rate collapsed as applications exploded.** It peaked at 15.1% in 2013 and fell to 5.0% in 2018. Rejected applications grew 12.5x (760,942 to 9,496,782) while funded loans grew 3.7x (134,814 to 495,242).
2. **A hard credit-score cutoff explains most rejections.** In 2013 to 2014, no applicant below a 660 FICO score was funded (score bands 580 to 659, about 1.0M rejected). At 660+, 29.4% were funded (370,443 of 1,259,164).
3. **Among applicants at 660+, DTI is the next wall.** Funded rate: 46.8% at DTI 10 to 19, 43.2% at DTI 20 to 29, only 6.6% at DTI 30+ (25,659 funded vs 363,420 rejected).
4. **Higher DTI carries more risk, but not prohibitively.** On matured 36-month loans issued 2011 to 2014, 660+ FICO borrowers with DTI 30+ charged off at 18.6% vs 12.8% for lower DTI. By grade, charge-off rises from 5.6% (A) to 33.8% (G).

### Recommendation
Test a DTI-compliant counter-offer: when an applicant at 660+ FICO fails on DTI, offer a smaller loan instead of a rejection. The segment is large (about 3,700 applications a week), the baseline funded rate is low (6.6%), and the extra risk is measurable.

### Caveats
- Recent vintages look safer than they are: only 12.0% of 2018 and 40.1% of 2017 36-month loans had finished.
- The rejected file holds rejected applications only; it cannot show abandoned forms.
- DTI under 10 may include placeholder zeros; 2018 employment length looks like a default value and was not used.
- Public data cannot prove the intervention works. The test below is a design, not a result.

## A/B test design: DTI-compliant counter-offer
- **Hypothesis:** A counter-offer sized to pass the DTI limit raises the funded rate among applicants at 660+ FICO and DTI 30+.
- **Population / split:** Applicants at 660+ FICO and DTI 30+ who would otherwise be rejected; 50/50 at applicant level.
- **Primary metric:** Funded rate, baseline 6.6%. Minimum detectable effect +1.5 points (6.6% to 8.1%).
- **Guardrail:** Charge-off rate among funded loans, baseline 18.6%, tolerance +3 points. Early proxy: 90-day delinquency.
- **Statistics:** Two-sided, 5% significance, 80% power.
- **Sample size:** 4,750 per arm (9,500 total), about 3 weeks at roughly 3,700 applications a week. The full guardrail needs about 2,800 funded loans per arm, roughly 18 weeks of traffic.
- **Decision rule:** Check sample ratio mismatch first. Ship if funded rate rises at least 1.5 points with the 95% interval above zero and the delinquency proxy stays within tolerance. Iterate if funded rate rises but delinquency exceeds tolerance. Stop if funded rate does not rise.

## Resume bullets (personal project; test designed, not run)
- Analyzed 29.9M consumer loan applications (2.26M funded, 27.6M rejected) in SQL with DuckDB to build an application-to-repayment funnel; found only 7.6% of applications were funded, and the funded rate fell from 15.1% (2013) to 5.0% (2018) as rejected volume grew 12.5x.
- Isolated the funnel's main leak: no applicant below a 660 FICO score was funded, and among applicants at 660+ the funded rate was 43% to 47% at DTI 10 to 29 but only 6.6% at DTI 30+, a segment whose matured loans charged off at 18.6% vs. 12.8% for lower-DTI borrowers.
- Designed an A/B test for a DTI-compliant counter-offer (6.6% baseline, +1.5pp minimum detectable effect, 4,750 users per arm, about 3 weeks) with an 18.6% charge-off guardrail, a 90-day delinquency proxy, and explicit ship, iterate and stop rules.
- Built window-function analyses (RANK, LAG) on matured 36-month cohorts showing charge-off rising from 5.6% (grade A) to 33.8% (grade G), and flagged right-censoring that makes 2016 to 2018 vintages look safer than they are.
