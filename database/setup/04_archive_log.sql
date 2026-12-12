-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 04_archive_log.sql  (Phase III - Task 4)
-- Run as  : SYSDBA in CDB$ROOT  (NOT inside the PDB)
--
-- WHY ARCHIVE LOGGING CANNOT BE ENABLED FOR A SINGLE PDB:
--   All PDBs in a container share ONE set of online redo logs, which belong
--   to the CDB. Archiving copies those shared redo logs, so it can only be
--   switched on or off for the whole CDB. That is why running the command
--   inside the PDB gave ORA-65040 (operation not allowed from within a PDB),
--   and why it needs SYSDBA plus a restart of the whole CDB (MOUNT state).
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SET ECHO ON
COL con_name   FORMAT A32
COL name       FORMAT A32
COL open_mode  FORMAT A12
COL run_time   FORMAT A20
COL dest_name FORMAT A30
COL value     FORMAT A70

-- Make sure we are in the root, not in the PDB
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME

WHENEVER SQLERROR EXIT SQL.SQLCODE
BEGIN
  IF SYS_CONTEXT('USERENV','CON_NAME') <> 'CDB$ROOT' THEN
    RAISE_APPLICATION_ERROR(-20002, 'Must run in CDB$ROOT as SYSDBA');
  END IF;
END;
/
WHENEVER SQLERROR CONTINUE

-- PART A - show the current mode (before)
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;
SHOW PARAMETER db_recovery_file_dest

-- PART B - enable ARCHIVELOG (LOCAL INSTALLATION ONLY - never on the lab server)
-- This restarts the whole CDB: every PDB closes for about 1-2 minutes.
SHUTDOWN IMMEDIATE
STARTUP MOUNT
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;

-- PDBs with a saved OPEN state reopen automatically; open ours anyway to be sure
ALTER PLUGGABLE DATABASE c_29180_david_telcoretain_db OPEN;

-- PART C - show the mode again (after)
ARCHIVE LOG LIST
SELECT name, log_mode FROM v$database;
SELECT name, open_mode FROM v$pdbs;

-- To undo later:  SHUTDOWN IMMEDIATE; STARTUP MOUNT;
--                 ALTER DATABASE NOARCHIVELOG; ALTER DATABASE OPEN;
