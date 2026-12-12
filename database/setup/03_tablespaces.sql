-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 03_tablespaces.sql  (Phase III - Task 3)
-- Run as  : SYSDBA (the script switches into the PDB itself)
-- Why full paths: OMF (db_create_file_dest) is not set, so every datafile
--           and tempfile needs an explicit file name.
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

-- Safety guard: stop at once if we are not inside the project PDB
WHENEVER SQLERROR EXIT SQL.SQLCODE
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'C_29180_DAVID_TELCORETAIN_DB' THEN
    RAISE_APPLICATION_ERROR(-20001, 'Wrong container - must be C_29180_DAVID_TELCORETAIN_DB');
  END IF;
END;
/
WHENEVER SQLERROR CONTINUE

-- 1. Data tablespace: holds the 11 project tables
CREATE TABLESPACE telcoretain_data
  DATAFILE 'C:\APP\2BLIX\PRODUCT\21C\ORADATA\XE\C_29180_DAVID_TELCORETAIN_DB\TELCORETAIN_DATA01.DBF'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- 2. Index tablespace: indexes kept apart from table data
CREATE TABLESPACE telcoretain_idx
  DATAFILE 'C:\APP\2BLIX\PRODUCT\21C\ORADATA\XE\C_29180_DAVID_TELCORETAIN_DB\TELCORETAIN_IDX01.DBF'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- 3. Temporary tablespace: sorting and hashing work area (TEMPFILE, not DATAFILE)
CREATE TEMPORARY TABLESPACE telcoretain_temp
  TEMPFILE 'C:\APP\2BLIX\PRODUCT\21C\ORADATA\XE\C_29180_DAVID_TELCORETAIN_DB\TELCORETAIN_TEMP01.DBF'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- 4. Defaults and quotas for the admin user
ALTER USER david_admin
  DEFAULT TABLESPACE   telcoretain_data
  TEMPORARY TABLESPACE telcoretain_temp
  QUOTA UNLIMITED ON telcoretain_data
  QUOTA UNLIMITED ON telcoretain_idx;

-- Quick check
COL tablespace_name FORMAT A20
COL contents        FORMAT A10
SELECT tablespace_name, contents, status FROM dba_tablespaces
 WHERE tablespace_name LIKE 'TELCORETAIN%' ORDER BY 1;
