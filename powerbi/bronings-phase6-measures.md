# Bronings Phase 6 — 12 DAX Measures: Computed Values

Analyst: Olanrewaju Isawumi. Date: 3 December 2026.
Sources: the five Phase 3 datasets, recomputed locally (script `compute_phase6.py`,
raw output `phase6_measure_values.json`). Workbook: `bronings-phase6-dashboard.xlsx`
(6 dashboard pages + `DAX_Measures` sheet). Snowflake target:
BRONINGS_ANALYTICS.HOSPITAL_OPERATIONS.

## The 12 measures

| # | Measure | Computed value | Basis / limitation |
|---|---------|---------------|--------------------|
| 1 | Cumulative Admissions | **1,206** episodes by 20 Mar 2025 | Running total by Admission_Date. Monthly checkpoints: Oct 219, Nov 408, Dec 641, Jan 883, Feb 1,082, Mar 1,206. |
| 2 | Rolling 12Wk Avg Wait | **81.3 days** at 21 Mar 2025 | 84-day rolling mean of Waiting_Days. Range 76.6–93.9 days; peaked 93.9 in late Jan 2025. Excludes 28 'ATT'-text rows and 1 negative value (-3). |
| 3 | YTD Variance — Budget vs Actual | **NOT CALCULABLE** | No Finance measures table (budget or actual spend) exists in any of the five datasets. No figures invented. Obtain from Priya Chakrabarti. |
| 4 | Occupancy % | **8.16%** (31/380) | PROXY ONLY: counts open episodes (blank Discharge_Date) over 380 beds. True bed occupancy cannot be calculated — no bed-stock data exists (Phase 5 KPI 9 stays Unknown). |
| 5 | DNA Rate % | **13.15%** (76/578) | DNA / (ATT+DNA+CAN+REF). Above the <10% standard and <8% Trust target. |
| 6 | Readmission Rate % | **8.95%** (104/1,162) | Y / (Y+N). 44 blank flags excluded, not treated as "No". |
| 7 | Theatre Util % (Sessions-Based) | **70.75%** (1,538/2,174) | 636 unused sessions in 12 months. Hours-based figure cannot be calculated (no hours columns). |
| 8 | RTT Compliance % | **41.67%** (55/132) | Open pathways only. 76 breaching, 1 unclassifiable (blank RTT_Weeks). RAG: Red. |
| 9 | Average Length of Stay (ALOS) | **3.86 days** (n=1,169) | All episodes with Length_of_Stay >= 0; median 3.0. Phase 3 reported 3.83 days on discharged episodes only — the DAX includes open episodes with a recorded LOS, hence the small difference. |
| 10 | Target Achievement Flag (RAG) | **Red** | RTT compliance 41.67% is below the 80% Amber threshold (Green ≥92%, Amber ≥80%). |
| 11 | Agency Spend % | **16.57%** (256/1,545) | Share of shifts with a known flag, not a share of staff cost (no pay rates provided). Excluding ST-99 test records: 252 shifts, £97,020. |
| 12 | Waiting List Forecast (12 weeks) | **~278 open pathways by 9 Jun 2025** | OLS linear trend on the cumulative open-pathway count (the waiting-list stock), growing ~11.2 a week from 132 at 21 Mar 2025. Indicative only — 11 weeks of a sample extract; no closures can be netted off. The weekly FLOW trend (-1.52/week) is not used: it only reflects the Q1 sample thinning out in March. |

## One key finding per dashboard page

1. **Executive Summary (RAG scorecard):** No headline KPI is Green on its target except readmission (8.95%) and length of stay (3.86 days). RTT open-pathway compliance of 41.67% is the single most urgent figure — it is the measure NHS England uses, and it is 50 points below standard.
2. **Emergency Department:** 4-hour compliance never reaches 90% in any month and falls to 78.29% in January 2025. The figure itself is limited by data quality: 39 breach flags blank, 35 departure times missing, and the seen-by-clinician time is after the departure time in 34.4% of attendances.
3. **Outpatient Waiting:** The waiting list is concentrated in a few specialties — Rheumatology (0/9 compliant on open pathways), Orthopaedics (2/19) and Gynaecology (1/9) carry the longest waits, while Emergency Medicine's 37 open pathways are all within 18 weeks.
4. **Capacity:** Length of stay is stable and inside target every month (3.77–3.98 days), so beds are not blocked by long stays. The capacity problem is that bed occupancy itself cannot be measured — the bed occupancy sheet disappeared in v11 and no bed-stock data exists.
5. **Finance:** Agency use is flat at about 16.4% of shifts in January and February 2025 — double the 8% target — concentrated in W-05 (42 shifts, £16,170). The YTD budget variance cannot be calculated: no budget or actual spend data was provided.
6. **Workforce:** W-07 has 34 agency shifts (£13,090) but only ONE inpatient episode in the whole file — agency spend and patient activity do not line up by ward. W-08 still appears in 2025 data although the ward was decommissioned in February 2024.

## Board Presentation insight (for the Phase 6 submission)

The Board should hear one number first: **41.67%**. That is RTT compliance on open pathways — the measure NHS England will ask about in week 1 of its review — and it is 50 points below the 92% standard, while the closed-pathway figure of 92.63% looks fine and must never be quoted as the RTT figure. Everything else on the dashboard follows from the same discipline: report the figure whose denominator has been agreed, and say plainly where a figure cannot be calculated (bed occupancy, YTD budget variance, vacancy rate) instead of publishing a proxy as if it were real.
