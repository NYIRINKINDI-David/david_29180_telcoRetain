-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : queries/15_audit_log_queries.sql (Phase VI)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Audit log reports: latest attempts, denied attempts per user per day, and attempts per table and result.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
SPOOL tests\results\15_audit_log_queries.txt
COL changed_by FORMAT A13
COL table_name FORMAT A20
COL details FORMAT A80

PROMPT ===== 1. Latest 20 attempts =====
SELECT audit_id, TO_CHAR(changed_at, 'DD-MON-YYYY HH24:MI:SS') AS when_done, changed_by, table_name, action, result,
       SUBSTR(new_values, 1, 80) AS details
  FROM audit_log ORDER BY audit_id DESC FETCH FIRST 20 ROWS ONLY;

PROMPT ===== 2. Denied attempts per user per day =====
SELECT TRUNC(changed_at) AS day, changed_by, COUNT(*) AS denied
  FROM audit_log WHERE result = 'DENIED'
 GROUP BY TRUNC(changed_at), changed_by ORDER BY day, changed_by;

PROMPT ===== 3. Attempts per table, operation and result (statement level) =====
SELECT table_name, action, result, COUNT(*) AS attempts
  FROM audit_log WHERE record_id IS NULL
 GROUP BY table_name, action, result ORDER BY table_name, action, result;
SPOOL OFF
