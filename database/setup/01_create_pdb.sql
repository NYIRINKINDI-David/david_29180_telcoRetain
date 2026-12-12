-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 01_create_pdb.sql  (Phase III - Task 1)
-- Run as  : SYSDBA in CDB$ROOT   (set ORACLE_SID=XE  then  sqlplus / as sysdba)
-- STATUS  : ALREADY EXECUTED. Kept as the record of how the PDB was built.
--           Do NOT run it again (it would fail with ORA-65012: PDB already exists).
-- Why FILE_NAME_CONVERT: db_create_file_dest (OMF) is empty on this XE install,
--           so Oracle must be told where to copy the seed datafiles.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SET ECHO ON
COL con_name   FORMAT A32
COL name       FORMAT A32
COL open_mode  FORMAT A12
COL run_time   FORMAT A20

SHOW CON_NAME
-- must print CDB$ROOT before continuing

CREATE PLUGGABLE DATABASE c_29180_david_telcoretain_db
  ADMIN USER pdb_admin IDENTIFIED BY david
  FILE_NAME_CONVERT = (
    'C:\APP\2BLIX\PRODUCT\21C\ORADATA\XE\PDBSEED\',
    'C:\APP\2BLIX\PRODUCT\21C\ORADATA\XE\C_29180_DAVID_TELCORETAIN_DB\'
  );

ALTER PLUGGABLE DATABASE c_29180_david_telcoretain_db OPEN;

-- Save the OPEN state so the PDB opens by itself after a CDB restart
ALTER PLUGGABLE DATABASE c_29180_david_telcoretain_db SAVE STATE;

SELECT name, open_mode FROM v$pdbs;
