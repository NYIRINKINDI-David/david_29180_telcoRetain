-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 05_verify.sql  (Phase III - Task 6)
-- Run as  : SYSDBA from the REPOSITORY ROOT folder, so the spool file lands in
--           screenshots\phase3_verify_output.txt
-- Output is spooled to a text file (accepted as evidence by Task 6).
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SET ECHO ON
SET TRIMSPOOL ON
COL con_name             FORMAT A32
COL name                 FORMAT A32
COL open_mode            FORMAT A12
COL state                FORMAT A10
COL run_time             FORMAT A20
COL username             FORMAT A14
COL default_tablespace   FORMAT A18
COL temporary_tablespace FORMAT A18
COL account_status       FORMAT A14
COL granted_role         FORMAT A10
COL tablespace_name      FORMAT A18
COL file_name            FORMAT A80
COL autoextensible       FORMAT A6 HEADING AUTOEXT
COL quota                FORMAT A12

SPOOL screenshots\phase3_verify_output.txt

PROMPT ===== Run by David Nyirinkindi (29180, Group C) - TelcoRetain =====
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time FROM dual;

PROMPT ===== 1. PDB exists, is open, and its state is saved (from CDB$ROOT) =====
ALTER SESSION SET CONTAINER = CDB$ROOT;
SHOW CON_NAME
SELECT con_id, name, open_mode FROM v$pdbs ORDER BY con_id;
SELECT con_name, state FROM dba_pdb_saved_states;

PROMPT ===== 4. Archive log mode of the database (CDB-level) =====
SELECT name, log_mode FROM v$database;
ARCHIVE LOG LIST

PROMPT ===== Switching into the project PDB =====
ALTER SESSION SET CONTAINER = c_29180_david_telcoretain_db;
SHOW CON_NAME

PROMPT ===== 2. Admin user: default and temporary tablespaces =====
SELECT username, default_tablespace, temporary_tablespace, account_status
  FROM dba_users WHERE username = 'DAVID_ADMIN';
SELECT grantee AS username, granted_role FROM dba_role_privs WHERE grantee = 'DAVID_ADMIN';
SELECT username, tablespace_name,
       CASE max_bytes WHEN -1 THEN 'UNLIMITED' ELSE TO_CHAR(max_bytes) END AS quota
  FROM dba_ts_quotas WHERE username = 'DAVID_ADMIN' ORDER BY tablespace_name;

PROMPT ===== 3. Each tablespace: size, autoextend, next, max size =====
SELECT d.tablespace_name, d.file_name,
       d.bytes/1024/1024                         AS size_mb,
       d.autoextensible,
       d.increment_by * t.block_size/1024/1024   AS next_mb,
       d.maxbytes/1024/1024                      AS max_mb
  FROM dba_data_files d JOIN dba_tablespaces t ON t.tablespace_name = d.tablespace_name
 WHERE d.tablespace_name LIKE 'TELCORETAIN%'
UNION ALL
SELECT f.tablespace_name, f.file_name,
       f.bytes/1024/1024, f.autoextensible,
       f.increment_by * t.block_size/1024/1024,
       f.maxbytes/1024/1024
  FROM dba_temp_files f JOIN dba_tablespaces t ON t.tablespace_name = f.tablespace_name
 WHERE f.tablespace_name LIKE 'TELCORETAIN%'
ORDER BY 1;

PROMPT ===== 5. EM Express HTTPS port of this PDB =====
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS pdb_https_port FROM dual;

PROMPT ===== Task 2 proof: connect AS david_admin through the listener =====
CONNECT david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
SHOW USER
SHOW CON_NAME
SELECT username, default_tablespace, temporary_tablespace FROM user_users;
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time FROM dual;

SPOOL OFF
