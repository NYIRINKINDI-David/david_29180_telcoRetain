-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 06_em_express.sql  (Phase III - Task 5)
-- Run as  : SYSDBA (the script switches into the PDB itself)
-- Port    : 5580 = 55 + last two digits of student ID 29180
-- Run this BEFORE 05_verify.sql so the verify output shows the port.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SET ECHO ON
COL con_name   FORMAT A32
COL name       FORMAT A32
COL open_mode  FORMAT A12
COL run_time   FORMAT A20

ALTER SESSION SET CONTAINER = c_29180_david_telcoretain_db;
SHOW CON_NAME

-- Give THIS PDB its own HTTPS port for EM Express
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5580);

-- Tell the listener about the new port
ALTER SYSTEM REGISTER;

-- Confirm
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS pdb_https_port FROM dual;

-- Then open in a browser:  https://localhost:5580/em
--   Username: david_admin   Password: david   Container name: leave EMPTY
--   (the port already belongs to the PDB). Accept the certificate warning.
