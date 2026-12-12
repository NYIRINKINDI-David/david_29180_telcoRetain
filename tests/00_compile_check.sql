-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/00_compile_check.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Proves every Phase V object compiled: all VALID and no rows in USER_ERRORS.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\00_compile_check.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
COL object_name FORMAT A28
COL object_type FORMAT A14
SELECT object_name, object_type, status, TO_CHAR(last_ddl_time, 'DD-MON HH24:MI') AS compiled
  FROM user_objects
 WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
 ORDER BY object_type, object_name;

PROMPT Number of compile errors (expected 0):
SELECT COUNT(*) AS compile_errors FROM user_errors;
COL name FORMAT A25
COL text FORMAT A90
SELECT name, type, line, position, text FROM user_errors ORDER BY name, sequence;
SPOOL OFF
