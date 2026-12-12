-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 05_staging_load.sql (Phase IV - Task 7)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Creates the staging table. All columns are text so no row is rejected; the CSV is then loaded with SQL*Loader (05_staging_load.ctl).
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET ECHO ON
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY';
SHOW USER
SHOW CON_NAME

CREATE TABLE stg_telco_raw (
  customerid        VARCHAR2(50),
  gender            VARCHAR2(50),
  seniorcitizen     VARCHAR2(50),
  partner           VARCHAR2(50),
  dependents        VARCHAR2(50),
  tenure            VARCHAR2(50),
  phoneservice      VARCHAR2(50),
  multiplelines     VARCHAR2(50),
  internetservice   VARCHAR2(50),
  onlinesecurity    VARCHAR2(50),
  onlinebackup      VARCHAR2(50),
  deviceprotection  VARCHAR2(50),
  techsupport       VARCHAR2(50),
  streamingtv       VARCHAR2(50),
  streamingmovies   VARCHAR2(50),
  contract          VARCHAR2(50),
  paperlessbilling  VARCHAR2(50),
  paymentmethod     VARCHAR2(50),
  monthlycharges    VARCHAR2(50),
  totalcharges      VARCHAR2(50),
  churn             VARCHAR2(50)
) TABLESPACE telcoretain_data;

-- NEXT: EXIT SQL*Plus and run this in CMD (from the Phase 4 folder):
--   sqlldr userid=david_admin/david@//localhost:1521/c_29180_david_telcoretain_db control=database\dml\05_staging_load.ctl log=screenshots\phase4\sqlldr_load.log
-- Then check:
--   SELECT COUNT(*) FROM stg_telco_raw;   -- expected 7043
