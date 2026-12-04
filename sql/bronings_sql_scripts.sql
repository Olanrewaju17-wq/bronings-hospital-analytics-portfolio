/* ============================================================================
   BRONINGS UNIVERSITY HOSPITAL GROUP — PHASE 4: SQL INVESTIGATION
   Database : BroningsAnalytics  (Server BRONINGS-SQL01\SQLEXPRESS)
   Analyst  : Olanrewaju Isawumi
   Date     : 3 December 2026

   ASSUMPTIONS (stated, not hidden)
   - Date columns (Appointment_Date, Admission_Date, Discharge_Date,
     Arrival_Date, Shift_Date, Week_Ending) are DATE type, loaded from the
     CSVs with DD/MM/YYYY parsing (SSMS Import, style 103). If they were
     loaded as VARCHAR, wrap them in CONVERT(DATE, col, 103) first.
   - Waiting_Days is numeric where possible; TRY_CAST is used so the 28
     rows holding the text 'ATT' and any other non-numeric value are
     excluded rather than failing the query.
   - NHS_Number is NOT a reliable patient key in these extracts (Phase 3:
     zero cross-file overlap; the same number maps to different surnames
     and dates of birth). Queries 6 and 7 report what the data says AND
     flag that the key itself is broken — see the findings in the report.
   - Every figure in the accompanying report was verified by running the
     equivalent logic against the five CSVs locally (SQLite/pandas).
   ============================================================================ */


-- ============================================================================
-- Q1 — RTT BREACH BY SPECIALTY  (PRIORITY QUERY — most urgent for NHS England)
-- Business question: Which specialties have patients waiting more than
-- 18 weeks (open pathways only)? Show specialty, total open pathways,
-- patients breaching, and compliance %.
-- Definition: breach = RTT_Weeks > 18. Open pathway = RTT_Status
-- standardised to OPEN (blanks/nulls mapped to OPEN, per the Phase 3
-- standardisation). Cross-checked against Waiting_Days > 126 days:
-- the two definitions agree exactly on every open pathway.
-- ============================================================================
WITH OpenPathways AS (
    -- Standardise RTT_Status first: trim, uppercase, blanks become OPEN
    SELECT
        Specialty_Code,
        RTT_Weeks
    FROM dbo.OutpatientAppointments
    WHERE UPPER(LTRIM(RTRIM(ISNULL(RTT_Status, '')))) = 'OPEN'
       OR LTRIM(RTRIM(ISNULL(RTT_Status, ''))) = ''   -- blank = OPEN
)
SELECT
    Specialty_Code,
    COUNT(*) AS Total_Open_Pathways,
    -- Breaching: RTT_Weeks over 18 (NULL weeks cannot be classified)
    SUM(CASE WHEN RTT_Weeks > 18 THEN 1 ELSE 0 END) AS Patients_Breaching,
    SUM(CASE WHEN RTT_Weeks <= 18 THEN 1 ELSE 0 END) AS Patients_Compliant,
    SUM(CASE WHEN RTT_Weeks IS NULL THEN 1 ELSE 0 END) AS Unclassifiable_Blank_Weeks,
    -- Compliance % uses only classifiable pathways in the numerator,
    -- but the full open-pathway count in the denominator (honest basis)
    CAST(100.0 * SUM(CASE WHEN RTT_Weeks <= 18 THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,2)) AS Compliance_Pct
FROM OpenPathways
GROUP BY Specialty_Code
ORDER BY Compliance_Pct ASC, Patients_Breaching DESC;
-- FINDING: 132 open pathways — 76 breaching, 55 compliant, 1 unclassifiable
-- (APT-100200, blank RTT_Weeks, Waiting_Days -3). Overall compliance
-- 55/132 = 41.67%, 50.33 points below the 92% standard. Worst: RS 0.00%
-- (0/9 compliant), OR 10.53% (2/19), GYN 11.11% (1/9). Only EM (37/37)
-- and GEN (2/2) have no breaching open pathway. Breaches sit in 9
-- specialties, not 10 as the brief's example wording suggests.


-- ============================================================================
-- Q2 — CONSULTANT CANCELLATION RATE
-- Business question: Which consultants have the highest Trust-initiated
-- cancellation rate? Rank by cancellation rate within specialty using a
-- window function.
-- CAVEAT: Attendance_Status 'CAN' records that an appointment was
-- cancelled but does NOT record who cancelled it, so CAN is used here
-- as a proxy for cancellations and the rate must not be quoted as
-- "Trust-initiated" without that qualification.
-- ============================================================================
WITH ConsultantStats AS (
    SELECT
        Specialty_Code,
        Consultant_Code,
        COUNT(*) AS Total_Appointments,
        SUM(CASE WHEN Attendance_Status = 'CAN' THEN 1 ELSE 0 END) AS Cancelled
    FROM dbo.OutpatientAppointments
    WHERE Attendance_Status IN ('ATT', 'DNA', 'CAN', 'REF')  -- valid statuses only
      AND Consultant_Code IS NOT NULL
    GROUP BY Specialty_Code, Consultant_Code
)
SELECT
    Specialty_Code,
    Consultant_Code,
    Total_Appointments,
    Cancelled,
    CAST(100.0 * Cancelled / Total_Appointments AS DECIMAL(5,2)) AS Cancellation_Rate_Pct,
    -- Window function: rank consultants by cancellation rate within specialty
    RANK() OVER (PARTITION BY Specialty_Code
                 ORDER BY CAST(100.0 * Cancelled / Total_Appointments AS DECIMAL(5,2)) DESC)
        AS Rank_Within_Specialty
FROM ConsultantStats
ORDER BY Cancellation_Rate_Pct DESC;
-- FINDING: Highest is C-1009 (Emergency Medicine) at 29.69% (19/64) — all
-- 19 cancellations are in clinic CL-106. Next: C-1022 (Urology) 8.62%
-- (5/58). Overall CAN rate 33/578 = 5.71%. IMPORTANT: the ranking is
-- trivial in this extract — each specialty has exactly ONE consultant
-- (GEN has two consultants with 1 appointment each), so every consultant
-- ranks 1st within its own specialty. The window function is correct;
-- the data makes it uninformative.


-- ============================================================================
-- Q3 — CLINIC DNA RATE
-- Business question: Which clinics have the highest DNA rate? Show clinic
-- code, total appointments, DNA count, DNA rate %.
-- Denominator (Phase 2 assessor ruling): ATT + DNA + CAN + REF only.
-- Non-standard status values ('attended', 'N/A') are excluded.
-- ============================================================================
SELECT
    Clinic_Code,
    COUNT(*) AS Total_Appointments,
    SUM(CASE WHEN Attendance_Status = 'DNA' THEN 1 ELSE 0 END) AS DNA_Count,
    CAST(100.0 * SUM(CASE WHEN Attendance_Status = 'DNA' THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,2)) AS DNA_Rate_Pct
FROM dbo.OutpatientAppointments
WHERE Attendance_Status IN ('ATT', 'DNA', 'CAN', 'REF')  -- valid statuses only
GROUP BY Clinic_Code
ORDER BY DNA_Rate_Pct DESC;
-- FINDING: Worst clinic is CL-103 at 35.42% (17/48) — the Orthopaedics
-- clinic; next CL-108 (Urology) 18.97% (11/58) and CL-109 (Ophthalmology)
-- 16.39% (10/61). Best: CL-106 (Emergency Medicine) 0.00% (0/64).
-- CL-DEP has no valid-status appointments (its single row is status 'N/A').


-- ============================================================================
-- Q4 — WARD OCCUPANCY BY WEEK
-- Business question: For each ward, count patients admitted on or before
-- a given date and not yet discharged (blank or future discharge date).
-- Which wards regularly show >10 concurrent patients?
-- Method: weekly snapshot every Monday, 7 Oct 2024 – 24 Mar 2025
-- (25 Mondays). A patient counts as occupying a bed on the snapshot date
-- if admitted on or before that date AND (discharge date is blank OR
-- discharge date is after the snapshot date).
-- ============================================================================
WITH Mondays AS (
    -- Recursive CTE: every Monday in the inpatient data period
    SELECT CAST('2024-10-07' AS DATE) AS SnapshotDate
    UNION ALL
    SELECT DATEADD(DAY, 7, SnapshotDate)
    FROM Mondays
    WHERE SnapshotDate < '2025-03-24'
),
WardOccupancy AS (
    SELECT
        m.SnapshotDate,
        a.Ward_Code,
        COUNT(*) AS Concurrent_Patients
    FROM Mondays m
    JOIN dbo.InpatientAdmissions a
      ON a.Admission_Date <= m.SnapshotDate
     AND (a.Discharge_Date IS NULL OR a.Discharge_Date > m.SnapshotDate)
    GROUP BY m.SnapshotDate, a.Ward_Code
)
SELECT
    SnapshotDate AS Week_Monday,
    Ward_Code,
    Concurrent_Patients,
    CASE WHEN Concurrent_Patients > 10 THEN 'OVER 10' ELSE '' END AS Over_10_Flag
FROM WardOccupancy
ORDER BY SnapshotDate, Ward_Code
OPTION (MAXRECURSION 0);
-- FINDING (summary of the 25 Monday snapshots): W-01 exceeds 10 concurrent
-- patients in 15 of 25 weeks (max 18, mean 11.6); W-02 in 11 of 25 weeks
-- (max 15); W-03 in 10 of 25 weeks (max 16). W-04, W-05 and W-06 never
-- exceed 10 (max 7, 8 and 7). W-07 is 0 in every week — it has only ONE
-- inpatient episode in the whole file (a same-day Orthopaedics admission,
-- 18 Jan 2025) despite 221 workforce shifts. W-08 peaks at 1 (3 episodes).
-- NOTE: counts are episodes, not beds — no bed-stock data exists, so this
-- is concurrent patients, not bed occupancy %.


-- ============================================================================
-- Q5 — DEPARTMENTAL WAITING TIMES
-- Business question: For each specialty, calculate average, median
-- (approximate) and maximum waiting days for open RTT pathways.
-- Order by average descending.
-- Exclusions (stated): the 28 rows where Waiting_Days holds the text
-- 'ATT' (all closed pathways, so none are in this open-pathway set) and
-- the 1 negative Waiting_Days value (-3, APT-100200), which is an
-- impossible value, not a real wait.
-- ============================================================================
WITH OpenWaits AS (
    SELECT
        Specialty_Code,
        TRY_CAST(Waiting_Days AS INT) AS Waiting_Days_Num
    FROM dbo.OutpatientAppointments
    WHERE (UPPER(LTRIM(RTRIM(ISNULL(RTT_Status, '')))) = 'OPEN'
        OR LTRIM(RTRIM(ISNULL(RTT_Status, ''))) = '')
      AND TRY_CAST(Waiting_Days AS INT) IS NOT NULL
      AND TRY_CAST(Waiting_Days AS INT) >= 0
)
SELECT
    Specialty_Code,
    COUNT(*) AS Open_Pathways,
    CAST(AVG(CAST(Waiting_Days_Num AS FLOAT)) AS DECIMAL(6,1)) AS Avg_Waiting_Days,
    -- Approximate median via PERCENTILE_CONT (SQL Server 2012+)
    CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY Waiting_Days_Num)
         OVER (PARTITION BY Specialty_Code) AS DECIMAL(6,1)) AS Median_Waiting_Days,
    MAX(Waiting_Days_Num) AS Max_Waiting_Days
FROM OpenWaits
GROUP BY Specialty_Code
ORDER BY Avg_Waiting_Days DESC;
-- FINDING (n = 131 open pathways after exclusions): longest waits are
-- Orthopaedics — avg 253.2 days, median 268.0, max 423; then Rheumatology
-- avg 190.0 (median 184.5, max 355) and General Medicine avg 186.5
-- (median 245.5, max 312). Shortest: Emergency Medicine avg 23.4 days
-- (median 18.0, max 99). Overall: mean 138.1, median 156.0, max 423.
-- NOTE: General Medicine's average differs from the Phase 3 report
-- (159.4) because Phase 3 included the -3 invalid value; Q5 excludes it
-- as instructed, giving 186.5 on n = 6.


-- ============================================================================
-- Q6 — DUPLICATE PATIENT RECORDS  (PRIORITY QUERY)
-- Business question: Find NHS Numbers appearing more than once in
-- OutpatientAppointments. Show NHS Number, surname, count of
-- appointments, and whether the duplicates have consistent
-- demographic data.
-- WARNING: NHS_Number is not a usable patient key in this extract
-- (Phase 3: the same number maps to different surnames and dates of
-- birth). The query reports the duplicates it finds; the finding below
-- states plainly that the key itself is broken.
-- ============================================================================
SELECT
    NHS_Number,
    COUNT(*) AS Appointment_Count,
    COUNT(DISTINCT Patient_Surname) AS Distinct_Surnames,
    COUNT(DISTINCT Patient_DOB) AS Distinct_DOBs,
    STRING_AGG(DISTINCT Patient_Surname, ', ') AS Surnames_Seen,
    CASE
        WHEN COUNT(DISTINCT Patient_Surname) = 1
         AND COUNT(DISTINCT Patient_DOB) = 1 THEN 'Consistent'
        ELSE 'INCONSISTENT — same NHS Number, different person'
    END AS Demographics_Consistent
FROM dbo.OutpatientAppointments
WHERE NHS_Number IS NOT NULL
GROUP BY NHS_Number
HAVING COUNT(*) > 1
ORDER BY Appointment_Count DESC, NHS_Number;
-- FINDING: 131 NHS Numbers appear more than once, covering 324 of 580
-- appointments. 115 of the 131 are demographically consistent (same
-- surname and date of birth — genuine repeat appointments). 16 are
-- INCONSISTENT: the same NHS Number belongs to different people
-- (e.g. 6374829105: 5 appointments for FLORES, NELSON and NICHOLS;
-- 4938271560: 4 appointments for ELLIS and HENRY). Maximum 5 appointments
-- under one number. 3 rows have a blank NHS_Number and cannot be checked.
-- Do NOT quote "131 duplicate patients" — 16 of the 131 are identifier
-- collisions, not duplicate patients.


-- ============================================================================
-- Q7 — LOST REFERRALS
-- Business question: Find patients who have an open RTT pathway in
-- OutpatientAppointments but no corresponding inpatient admission or
-- ED attendance in the same period. These may represent referrals
-- that never progressed.
-- LIMITATION (read before using the result): the join is on NHS_Number,
-- and NHS_Number has ZERO overlap between any two files in this extract.
-- A "no match" is therefore expected for nearly everyone and is an
-- artefact of the broken identifier, not evidence of a lost referral.
-- The surname + date-of-birth cross-check is reported alongside it.
-- ============================================================================
SELECT
    o.Appointment_ID,
    o.NHS_Number,
    o.Patient_Surname,
    o.Patient_DOB,
    o.Specialty_Code,
    o.RTT_Weeks,
    CASE
        WHEN i.Episode_ID IS NOT NULL THEN 'Has inpatient admission'
        WHEN e.Attendance_ID IS NOT NULL THEN 'Has ED attendance'
        ELSE 'NO MATCH in inpatient or ED'
    END AS Match_Status
FROM dbo.OutpatientAppointments o
LEFT JOIN dbo.InpatientAdmissions i
       ON i.NHS_Number = o.NHS_Number
LEFT JOIN dbo.EDAttendances e
       ON e.NHS_Number = o.NHS_Number
WHERE (UPPER(LTRIM(RTRIM(ISNULL(o.RTT_Status, '')))) = 'OPEN'
    OR LTRIM(RTRIM(ISNULL(o.RTT_Status, ''))) = '')
ORDER BY o.Specialty_Code, o.RTT_Weeks DESC;
-- FINDING: All 132 open-pathway rows (84 distinct NHS Numbers) have NO
-- match in either InpatientAdmissions or EDAttendances — 100% no-match.
-- The same result holds on surname + date of birth (0 of 87 open-pathway
-- patients match). This does NOT mean 132 referrals were lost: with zero
-- NHS Number overlap between files, the join cannot work at all. The
-- honest answer is that lost referrals CANNOT be determined from this
-- data until patient identity is fixed. Do not report "132 lost referrals".


-- ============================================================================
-- Q8 — REVENUE LEAKAGE (HRG)  (PRIORITY QUERY)
-- Business question: How many inpatient episodes have a blank HRG_Code?
-- By specialty. Calculate estimated revenue at risk at £1,850 per episode.
-- ============================================================================
SELECT
    Specialty_Code,
    COUNT(*) AS Total_Episodes,
    SUM(CASE WHEN HRG_Code IS NULL OR LTRIM(RTRIM(HRG_Code)) = ''
             THEN 1 ELSE 0 END) AS Blank_HRG_Episodes,
    CAST(100.0 * SUM(CASE WHEN HRG_Code IS NULL OR LTRIM(RTRIM(HRG_Code)) = ''
                          THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2))
        AS Blank_HRG_Pct,
    SUM(CASE WHEN HRG_Code IS NULL OR LTRIM(RTRIM(HRG_Code)) = ''
             THEN 1850 ELSE 0 END) AS Revenue_At_Risk_GBP
FROM dbo.InpatientAdmissions
GROUP BY Specialty_Code
ORDER BY Blank_HRG_Episodes DESC, Revenue_At_Risk_GBP DESC;
-- FINDING: 28 of 1,206 episodes (2.32%) have a blank HRG_Code — revenue
-- at risk £51,800 (28 x £1,850) for the six months in the file. Worst by
-- count: Emergency Medicine 8 blanks (£14,800, 6.20% of its 129 episodes);
-- then Clinical Support 4 (£7,400) and Ophthalmology 4 (£7,400).
-- Only GEN has zero blanks (0/10). The Brief's "~28 per month" is wrong:
-- 28 is the six-month total (average 4.7 per month).


-- ============================================================================
-- Q9 — SERVICES EXCEEDING TARGET
-- Business question: Which specialties have a DNA rate BELOW the 8%
-- Trust target? These are the high-performing services — what can
-- others learn from them?
-- ============================================================================
SELECT
    Specialty_Code,
    COUNT(*) AS Total_Appointments,
    SUM(CASE WHEN Attendance_Status = 'DNA' THEN 1 ELSE 0 END) AS DNA_Count,
    CAST(100.0 * SUM(CASE WHEN Attendance_Status = 'DNA' THEN 1 ELSE 0 END)
         / COUNT(*) AS DECIMAL(5,2)) AS DNA_Rate_Pct
FROM dbo.OutpatientAppointments
WHERE Attendance_Status IN ('ATT', 'DNA', 'CAN', 'REF')  -- valid statuses only
GROUP BY Specialty_Code
HAVING CAST(100.0 * SUM(CASE WHEN Attendance_Status = 'DNA' THEN 1 ELSE 0 END)
            / COUNT(*) AS DECIMAL(5,2)) < 8.00
ORDER BY DNA_Rate_Pct ASC;
-- FINDING: Five specialties are below the 8% target — Emergency Medicine
-- 0.00% (0/64), GEN 0.00% (0/2 — only 2 appointments, unreliable),
-- General Medicine 7.27% (4/55), General Surgery 7.41% (4/54) and
-- Rheumatology 7.69% (5/65). Learning point: Emergency Medicine's 0% DNA
-- sits alongside the Trust's HIGHEST cancellation rate (29.69%, Q2) —
-- its patients do not DNA, they cancel. The other four are genuinely
-- low-DNA services worth studying for reminder and booking practice.


-- ============================================================================
-- Q10 — READMISSION PATTERN
-- Business question: Among episodes flagged as readmissions
-- (Readmission_Flag = 'Y'), which admission types and specialties have
-- the highest readmission counts? Use a CTE.
-- NOTE: 'Elective' (9 rows) is a non-standard case variant of 'ELEC'
-- and 'emergency' (4 rows) of 'EMER'; they are reported separately
-- here so the data quality issue stays visible, but 'Elective' should
-- be read as ELEC. 44 rows have a blank Readmission_Flag and are
-- excluded — they are NOT treated as "No".
-- ============================================================================
WITH Readmissions AS (
    -- CTE: readmitted episodes only
    SELECT
        Episode_ID,
        Admission_Type,
        Specialty_Code
    FROM dbo.InpatientAdmissions
    WHERE Readmission_Flag = 'Y'
)
SELECT
    Admission_Type,
    Specialty_Code,
    COUNT(*) AS Readmission_Count
FROM Readmissions
GROUP BY Admission_Type, Specialty_Code
ORDER BY Readmission_Count DESC;
-- FINDING: 104 readmissions of 1,206 episodes (8.95% of the 1,162 flagged
-- rows). By admission type: EMER 55, ELEC 42, TRANSFER 6, 'Elective' 1
-- (really ELEC, so ELEC is 43). By specialty: Orthopaedics 15 (12.61% of
-- its 119 episodes), Urology 14 (13.46% of 104), Rheumatology 13,
-- Emergency Medicine 11, Gynaecology 11. Highest single combination:
-- EMER/General Surgery 9 and EMER/Urology 9, then ELEC/Orthopaedics 8.


-- ============================================================================
-- Q11 — AGENCY SPEND BY WARD  (PRIORITY QUERY)
-- Business question: Which wards have the highest confirmed agency shift
-- count? Calculate estimated cost per ward at £385 per agency shift.
-- Exclude blank Agency_Flag rows and ST-99 test records.
-- NOTE: ST-99 test records are Staff_IDs starting 'ST-99' (24 rows,
-- e.g. ST-99016) — the exclusion is Staff_ID NOT LIKE 'ST-99%', not
-- an exact match on 'ST-99', which matches nothing.
-- ============================================================================
SELECT
    Ward_Code,
    COUNT(*) AS Confirmed_Agency_Shifts,
    COUNT(*) * 385 AS Estimated_Cost_GBP
FROM dbo.WorkforceStaffing
WHERE Agency_Flag = 'Y'              -- confirmed agency only
  AND Staff_ID NOT LIKE 'ST-99%'     -- exclude test-environment records
GROUP BY Ward_Code
ORDER BY Confirmed_Agency_Shifts DESC;
-- FINDING: 252 confirmed agency shifts, £97,020 in total (252 x £385).
-- Highest: W-05 with 42 shifts (£16,170), then W-06 with 38 (£14,630),
-- W-04 and W-03 with 36 each (£13,860). W-07 has 34 agency shifts
-- (£13,090) despite having only ONE inpatient admission in the file —
-- agency staff are being paid for on a ward with almost no patients.
-- W-08 has 1 shift (£385). NOTE: the Phase 3 best-case figure of
-- £98,560 counted 256 agency shifts including 4 ST-99 test records;
-- excluding them, as this question requires, gives £97,020.


-- ============================================================================
-- Q12 — THEATRE CANCELLATION PATTERN
-- Business question: Is there a day-of-week or specialty pattern in
-- theatre cancellations? (Use Week_Ending and Specialty_Code from
-- TheatreUtilisation.) Which combinations of week and specialty show
-- the most cancellations?
-- LIMITATION: Week_Ending is a week-ending date only — there is no
-- session-level date, so a day-of-week pattern CANNOT be tested. In
-- fact 206 of 208 Week_Ending values fall on a Sunday and 2 on a Monday
-- (17/06/2024 and 31/03/2025 — the week-boundary labelling errors
-- found in Phase 3). The query therefore tests week + specialty.
-- Blank cancellation counts are treated as 0 (ISNULL) and stated.
-- ============================================================================
-- (a) Cancellations by specialty
SELECT
    Specialty_Code,
    COUNT(*) AS Weeks_Reported,
    SUM(ISNULL(Cancellations_Trust, 0)) AS Trust_Cancellations,
    SUM(ISNULL(Cancellations_Patient, 0)) AS Patient_Cancellations,
    SUM(ISNULL(Cancellations_Trust, 0) + ISNULL(Cancellations_Patient, 0))
        AS Total_Cancellations,
    SUM(Cases_Planned) AS Cases_Planned,
    CAST(100.0 * SUM(ISNULL(Cancellations_Trust, 0) + ISNULL(Cancellations_Patient, 0))
         / NULLIF(SUM(Cases_Planned), 0) AS DECIMAL(5,2)) AS Cancellation_Rate_Pct
FROM dbo.TheatreUtilisation
GROUP BY Specialty_Code
ORDER BY Total_Cancellations DESC;

-- (b) Top week + specialty combinations
SELECT TOP 12
    Week_Ending,
    Specialty_Code,
    Theatre_ID,
    ISNULL(Cancellations_Trust, 0) AS Trust_Cancellations,
    ISNULL(Cancellations_Patient, 0) AS Patient_Cancellations,
    ISNULL(Cancellations_Trust, 0) + ISNULL(Cancellations_Patient, 0)
        AS Total_Cancellations
FROM dbo.TheatreUtilisation
ORDER BY Total_Cancellations DESC, Week_Ending DESC;
-- FINDING: 642 cancellations in total = 12.06% of 5,324 cases planned
-- (Trust 359, Patient 283). By specialty: General Surgery is worst with
-- 158 cancellations (12.48% of its 1,266 planned cases), then
-- Orthopaedics 102 and Urology 96. Worst single weeks: w/e 16/02/2025
-- General Surgery 11 (Trust 6, Patient 5), w/e 16/03/2025 Orthopaedics
-- 11 (6/5), w/e 30/03/2025 Orthopaedics 10 and w/e 18/08/2024 Urology 10.
-- No day-of-week pattern can be tested from this file — every week ends
-- on a Sunday.
