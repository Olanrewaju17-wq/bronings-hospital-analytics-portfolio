# Bronings University Hospital Group — Hospital Analytics Portfolio

**Analyst:** Olanrewaju Isawumi
**Project:** SortNext Data Analyst Project Lab — Bronings University Hospital Group (simulated NHS hospital analytics investigation, 10 phases, completed December 2026)
**Phase scores:** Phase 6 (dashboards) 100/100 · Phase 7 (Python automation) 100/100 · Phase 8 (board presentation) 100/100 · Phase 9 (interview assessment) 100% (15/15)

## Project overview

Bronings University Hospital Group is a simulated NHS hospital group. Over ten phases I investigated five operational datasets (October 2024 – March 2025), audited their data quality, built a KPI framework, loaded the data into Snowflake, built Power BI and Tableau dashboards, automated the analysis in Python, and presented the findings to a simulated executive board.

The headline finding: the Trust's performance is below standard **and** the data behind the headline figures is unreliable. No dataset reaches Green for data quality, and several figures the Board had previously been shown (DNA 12.4% / 9.8%, ED 81.3%, RTT 74.8%) do not reproduce from the source data — so they are not used in this portfolio.

## Tools used

- **Excel** — data quality audit, KPI analysis, investigation workbook
- **SQL** — duplicate detection, RTT and readmission analysis (12 scripts)
- **Snowflake** — cloud data warehouse (`BRONINGS_ANALYTICS.HOSPITAL_OPERATIONS`)
- **Power BI** — executive dashboard (6 pages, DAX measures)
- **Tableau** — dashboard (public profile linked below)
- **Python / Pandas** — automation notebook (DNA, RTT, DQ scoring)

## Key findings (all verified against the source datasets)

| Area | Finding |
|---|---|
| DNA rate | **13.15% (76/578)** — above the <10% NHS standard and the <8% Trust target. Worst specialty: OR **36.17% (17/47)**, concentrated in one clinic, CL-103. GP-referred patients account for 74 of the 76 DNAs. |
| RTT 18-week compliance | **41.67% (55/132)** on open (incomplete) pathways vs the 92% NHS standard. 76 pathways breaching, 1 unclassifiable. Closed pathways only: 92.63%. |
| ED 4-hour performance | **~83.2%** by three independent methods (flag-based 83.23%, time-based 83.30%, stay-based 83.19%) vs the 95% standard. True range **79.9%–83.2%** given 39 blank breach flags. |
| Theatre utilisation | **70.75% (1,538/2,174)** sessions-based; **636 unused sessions** in 12 months. Hours-based utilisation cannot be calculated — no hours data in the file. |
| HRG coding / income | **28 blank HRG codes of 1,206 episodes (2.32%) = £51,800** over six months (28 × £1,850), caused by missing ICD-10/OPCS-4 codes. |
| Agency spend | **£97,020** (252 confirmed agency shifts, excluding 4 ST-99 test records). Agency shifts are 16.57% of shifts with a known flag. |
| Readmission rate | **8.95% (104/1,162)** — under the 10% target. URO (14.1%) and OR (12.9%) breach it. |
| Data quality scores | Outpatient **93.10% Amber** · Inpatient **84.83% Red** · ED **77.50% Red** · Theatre **70.19% Red** · Workforce **94.81% Amber**. No dataset reaches Green (≥95%). |
| Patient identity | NHS Number is **not a usable patient key** in these files: zero overlap between files, and the same number maps to different people. Frequent ED attenders cannot be counted reliably (0 by surname + date of birth). |
| Cannot be calculated | Bed occupancy, cost per patient episode, patient safety incident rate and staff vacancy rate — no source data was provided for these KPIs. |

## Repository contents

```
README.md
excel/bronings_investigation.xlsx        Investigation workbook: summary, DNA by specialty,
                                         DQ scores, and the five source datasets
sql/bronings_sql_scripts.sql            12 SQL investigation scripts (Phase 4)
snowflake/snowflake_setup_queries.sql    Database, schema, table DDL and verification queries
powerbi/bronings-phase6-dashboard.xlsx/.pdf/.png  Executive dashboard (Excel/PDF/PNG evidence)
powerbi/bronings-phase6-measures.md     DAX measures and definitions
tableau/tableau_public_url.txt          Tableau Public profile link
python/bronings_automation.ipynb        Python automation notebook (DNA, RTT, DQ scoring)
presentation/bronings_board_presentation.pptx  12-slide executive board presentation
```

## Dashboard screenshots

![Executive dashboard — Bronings University Hospital Group](powerbi/bronings-phase6-dashboard.png)

The full dashboard is in `powerbi/` (`bronings-phase6-dashboard.xlsx`, `bronings-phase6-dashboard.pdf` and `bronings-phase6-dashboard.png`).

## Notes on file formats

- **Power BI:** the dashboard from Phase 6 is shared here as Excel, PDF and PNG evidence. No `.pbix` file exists for this project — the dashboard was built and evidenced in those formats, so none has been fabricated.
- **Tableau:** no `.twbx` workbook was published during the project. The Tableau Public profile link is in `tableau/tableau_public_url.txt` instead; no workbook file has been fabricated.

## Data

Five source extracts, October 2024 – March 2025 (theatre: April 2024 – March 2025):

| File | Rows |
|---|---|
| Outpatient appointments | 580 |
| Inpatient admissions | 1,206 |
| ED attendances | 969 |
| Theatre utilisation | 208 |
| Workforce staffing | 1,560 |

The datasets are simulated training data supplied by SortNext; figures in this portfolio describe that simulated data only.

## Contact

- GitHub: [github.com/Olanrewaju17-wq](https://github.com/Olanrewaju17-wq) — repository: [bronings-hospital-analytics-portfolio](https://github.com/Olanrewaju17-wq/bronings-hospital-analytics-portfolio)
- Tableau Public: [public.tableau.com/app/profile/olanrewaju.isawumi](https://public.tableau.com/app/profile/olanrewaju.isawumi)
- LinkedIn: [linkedin.com/in/olanrewaju-matthew-isawumi-cdmp-458385391](https://linkedin.com/in/olanrewaju-matthew-isawumi-cdmp-458385391)
