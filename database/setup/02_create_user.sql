-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 02_create_user.sql  (Phase III - Task 2)
-- Run as  : SYSDBA (the script switches into the PDB itself)
-- STATUS  : user already created. The CREATE USER line will give ORA-01920
--           (user already exists) if re-run - that is expected and harmless.
-- Note    : password = first name is the lab-only convention required by the
--           assignment. Never use a weak password on a real system.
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

CREATE USER david_admin IDENTIFIED BY david;
GRANT DBA TO david_admin;
GRANT CREATE SESSION TO david_admin;

-- Default/temporary tablespaces and quotas are set in 03_tablespaces.sql,
-- because the tablespaces must exist first.
