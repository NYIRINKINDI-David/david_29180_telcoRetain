-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : plsql/triggers/06_access_control.sql (Phase VI - Task 6)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Least-privilege roles. CLERK = an employee who records customers and payments (DML through the rules). VIEWER = a manager who may only read reports. Passwords are typed at run time, so none are stored in GitHub.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
SET VERIFY OFF
ACCEPT clerk_pwd  CHAR PROMPT 'New password for TELCO_CLERK : ' HIDE
ACCEPT viewer_pwd CHAR PROMPT 'New password for TELCO_VIEWER: ' HIDE

-- Roles
CREATE ROLE telco_clerk_role;
CREATE ROLE telco_viewer_role;

-- CLERK: read everything it works with, change customers / payments, use the payment procedure
GRANT SELECT ON customer       TO telco_clerk_role;
GRANT SELECT ON subscription   TO telco_clerk_role;
GRANT SELECT ON invoice        TO telco_clerk_role;
GRANT SELECT ON payment        TO telco_clerk_role;
GRANT SELECT ON payment_method TO telco_clerk_role;
GRANT INSERT, UPDATE ON customer TO telco_clerk_role;
GRANT INSERT ON payment          TO telco_clerk_role;
GRANT EXECUTE ON record_payment  TO telco_clerk_role;
GRANT EXECUTE ON get_balance     TO telco_clerk_role;
GRANT SELECT ON vw_subscription_details TO telco_clerk_role;
-- (no DELETE anywhere, no access to AUDIT_LOG, no EXECUTE on pkg_dml_rule -> cannot set a test date)

-- VIEWER: reports only
GRANT SELECT ON vw_subscription_details TO telco_viewer_role;
GRANT SELECT ON vw_revenue_by_contract  TO telco_viewer_role;

-- Users
CREATE USER telco_clerk  IDENTIFIED BY "&clerk_pwd";
CREATE USER telco_viewer IDENTIFIED BY "&viewer_pwd";
GRANT CREATE SESSION TO telco_clerk, telco_viewer;
GRANT telco_clerk_role  TO telco_clerk;
GRANT telco_viewer_role TO telco_viewer;

UNDEFINE clerk_pwd
UNDEFINE viewer_pwd
SET VERIFY ON

COL grantee FORMAT A18
COL privilege FORMAT A10
COL table_name FORMAT A26
SELECT grantee, table_name, privilege FROM user_tab_privs_made
 WHERE grantee IN ('TELCO_CLERK_ROLE','TELCO_VIEWER_ROLE') ORDER BY grantee, table_name, privilege;
