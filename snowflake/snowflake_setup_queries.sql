-- Bronings University Hospital Group - Snowflake setup
-- Analyst: Olanrewaju Isawumi. Created 3 December 2026.
-- Account: https://edjiydf-yj87638.snowflakecomputing.com (username OISAWUMI, role ACCOUNTADMIN)
-- No password is stored in this file.
-- Column types are inferred from the five source CSV extracts; dates are DD/MM/YYYY in the extracts.

CREATE DATABASE IF NOT EXISTS BRONINGS_ANALYTICS;
USE DATABASE BRONINGS_ANALYTICS;
CREATE SCHEMA IF NOT EXISTS HOSPITAL_OPERATIONS;
USE SCHEMA HOSPITAL_OPERATIONS;

CREATE OR REPLACE TABLE OutpatientAppointments (
    Appointment_ID VARCHAR,
    NHS_Number VARCHAR,
    Patient_Surname VARCHAR,
    Patient_DOB DATE,
    Specialty_Code VARCHAR,
    Consultant_Code VARCHAR,
    Clinic_Code VARCHAR,
    Appointment_Date DATE,
    Appointment_Time VARCHAR,
    Attendance_Status VARCHAR,
    Waiting_Days NUMBER,
    RTT_Status VARCHAR,
    RTT_Weeks NUMBER,
    Referral_Source VARCHAR,
    Postcode VARCHAR
);

CREATE OR REPLACE TABLE InpatientAdmissions (
    Episode_ID VARCHAR,
    NHS_Number VARCHAR,
    Patient_Surname VARCHAR,
    Patient_DOB DATE,
    Admission_Date DATE,
    Admission_Type VARCHAR,
    Ward_Code VARCHAR,
    Specialty_Code VARCHAR,
    Discharge_Date DATE,
    Discharge_Method VARCHAR,
    Length_of_Stay NUMBER,
    Readmission_Flag VARCHAR,
    HRG_Code VARCHAR,
    Bed_Days NUMBER,
    Consultant_Code VARCHAR,
    ICD10_Code VARCHAR,
    OPCS4_Code VARCHAR
);

CREATE OR REPLACE TABLE EDAttendances (
    Attendance_ID VARCHAR,
    NHS_Number VARCHAR,
    Patient_Surname VARCHAR,
    Patient_DOB DATE,
    Arrival_Date DATE,
    Arrival_Time VARCHAR,
    Triage_Category NUMBER,
    Seen_by_Clinician_Time VARCHAR,
    Departure_Time VARCHAR,
    Departure_Code VARCHAR,
    Four_Hour_Breach VARCHAR,
    Total_ED_Time_Minutes NUMBER,
    Chief_Complaint VARCHAR,
    Specialty_Referred VARCHAR
);

CREATE OR REPLACE TABLE TheatreUtilisation (
    Week_Ending DATE,
    Theatre_ID VARCHAR,
    Sessions_Available NUMBER,
    Sessions_Used NUMBER,
    Utilisation_Pct NUMBER,
    Cases_Planned NUMBER,
    Cases_Completed NUMBER,
    Cancellations_Trust NUMBER,
    Cancellations_Patient NUMBER,
    Overrun_Minutes NUMBER,
    Specialty_Code VARCHAR
);

CREATE OR REPLACE TABLE WorkforceStaffing (
    Shift_ID VARCHAR,
    Staff_ID VARCHAR,
    Staff_Grade VARCHAR,
    Ward_Code VARCHAR,
    Shift_Date DATE,
    Shift_Type VARCHAR,
    Hours_Rostered NUMBER,
    Hours_Worked NUMBER,
    Agency_Flag VARCHAR,
    Absence_Flag VARCHAR,
    Overtime_Hours NUMBER,
    Specialty_Code VARCHAR
);

-- Load each CSV into its table (first row is the header).
-- In the Snowflake worksheet this was done with the Data > Load Data wizard;
-- the equivalent SQL load uses a staged file, e.g.:
--   PUT file://03_outpatient_appointments.csv @%OutpatientAppointments;
--   COPY INTO OutpatientAppointments FROM @%OutpatientAppointments
--     FILE_FORMAT = (TYPE = CSV SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"');

-- Verification - row counts must match the expected counts exactly:
SELECT COUNT(*) AS OutpatientAppointments_rows FROM OutpatientAppointments;  -- expected: 580
SELECT COUNT(*) AS InpatientAdmissions_rows FROM InpatientAdmissions;  -- expected: 1206
SELECT COUNT(*) AS EDAttendances_rows FROM EDAttendances;  -- expected: 969
SELECT COUNT(*) AS TheatreUtilisation_rows FROM TheatreUtilisation;  -- expected: 208
SELECT COUNT(*) AS WorkforceStaffing_rows FROM WorkforceStaffing;  -- expected: 1560

SHOW TABLES IN SCHEMA HOSPITAL_OPERATIONS;
