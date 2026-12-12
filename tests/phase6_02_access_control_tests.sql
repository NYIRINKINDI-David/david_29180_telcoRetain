-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/phase6_02_access_control_tests.sql
-- Purpose : A user without privileges is blocked; the clerk can do only what its role allows; the clerk cannot use the admin-only test date. You will be asked for the passwords you chose in 06_access_control.sql.
-- ============================================================
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET VERIFY OFF
ACCEPT viewer_pwd CHAR PROMPT 'Password of TELCO_VIEWER: ' HIDE
ACCEPT clerk_pwd  CHAR PROMPT 'Password of TELCO_CLERK : ' HIDE
ACCEPT admin_pwd  CHAR PROMPT 'Password of DAVID_ADMIN : ' HIDE
SPOOL tests\results\phase6_02_access_control_tests.txt
SELECT TO_CHAR(SYSDATE,'DY DD-MON-YYYY HH24:MI:SS','NLS_DATE_LANGUAGE=ENGLISH') AS run_time,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
WHENEVER SQLERROR CONTINUE
PROMPT ===== As TELCO_VIEWER (reports only) =====
CONNECT telco_viewer/"&viewer_pwd"@//localhost:1521/c_29180_david_telcoretain_db
SHOW USER
PROMPT Allowed - read the report view:
SELECT * FROM david_admin.vw_revenue_by_contract;
PROMPT Blocked - change data (expect ORA-00942 / ORA-01031):
INSERT INTO david_admin.customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9997-VIEWR', 'Male', 'N', 'N', 'N');
PROMPT Blocked - read a base table (expect ORA-00942):
SELECT COUNT(*) FROM david_admin.payment;
PROMPT Blocked - run a procedure (expect PLS-00201):
DECLARE v NUMBER; BEGIN david_admin.record_payment(1, 1, 1, 'X', v); END;
/

PROMPT ===== As TELCO_CLERK (employee) =====
CONNECT telco_clerk/"&clerk_pwd"@//localhost:1521/c_29180_david_telcoretain_db
SHOW USER
PROMPT Allowed - read customers:
SELECT COUNT(*) AS customers FROM david_admin.customer;
PROMPT Blocked - DELETE is not granted (expect ORA-01031):
DELETE FROM david_admin.customer WHERE customer_code = '7590-VHVEG';
PROMPT Blocked - clerk cannot fake the date to bypass the rule (expect PLS-00201 / ORA-06550):
EXEC david_admin.pkg_dml_rule.set_test_date(DATE '2026-12-19')
PROMPT Clerk INSERT: on a REAL weekday this is DENIED by the trigger (ORA-20100) and logged with TELCO_CLERK;
PROMPT on a real weekend it is allowed and rolled back here:
INSERT INTO david_admin.customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9997-CLERK', 'Female', 'N', 'N', 'N');
ROLLBACK;

PROMPT ===== Back to DAVID_ADMIN: the clerk attempt is in the audit log =====
CONNECT david_admin/"&admin_pwd"@//localhost:1521/c_29180_david_telcoretain_db
COL changed_by FORMAT A13
COL details FORMAT A90
SELECT audit_id, TO_CHAR(changed_at, 'DD-MON HH24:MI:SS') AS when_done, changed_by, table_name, action, result,
       SUBSTR(new_values, 1, 90) AS details
  FROM audit_log WHERE changed_by = 'TELCO_CLERK' ORDER BY audit_id;
UNDEFINE viewer_pwd
UNDEFINE clerk_pwd
UNDEFINE admin_pwd
SET VERIFY ON
SPOOL OFF
