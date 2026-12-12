-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : innovation/sql/01_app_user.sql (Phase VII)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Least-privilege account for the dashboard. It can READ the data and EXECUTE the PL/SQL API, but has NO direct INSERT/UPDATE/DELETE grant: every change must go through record_payment, so the Phase VI triggers always apply. Password is typed at run time.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
SET VERIFY OFF
ACCEPT app_pwd CHAR PROMPT 'New password for TELCO_APP: ' HIDE

CREATE ROLE telco_app_role;
GRANT SELECT ON customer        TO telco_app_role;
GRANT SELECT ON subscription    TO telco_app_role;
GRANT SELECT ON contract_type   TO telco_app_role;
GRANT SELECT ON payment_method  TO telco_app_role;
GRANT SELECT ON service_plan    TO telco_app_role;
GRANT SELECT ON invoice         TO telco_app_role;
GRANT SELECT ON payment         TO telco_app_role;
GRANT SELECT ON churn_alert     TO telco_app_role;
GRANT SELECT ON audit_log       TO telco_app_role;
GRANT SELECT ON holidays        TO telco_app_role;
GRANT SELECT ON vw_revenue_by_contract  TO telco_app_role;
GRANT SELECT ON vw_subscription_details TO telco_app_role;
GRANT EXECUTE ON calc_churn_risk   TO telco_app_role;
GRANT EXECUTE ON get_balance       TO telco_app_role;
GRANT EXECUTE ON is_valid_customer TO telco_app_role;
GRANT EXECUTE ON record_payment    TO telco_app_role;
GRANT EXECUTE ON pkg_billing       TO telco_app_role;
GRANT EXECUTE ON pkg_churn         TO telco_app_role;

CREATE USER telco_app IDENTIFIED BY "&app_pwd";
GRANT CREATE SESSION TO telco_app;
GRANT telco_app_role TO telco_app;
UNDEFINE app_pwd
SET VERIFY ON

COL table_name FORMAT A26
COL privilege FORMAT A10
SELECT table_name, privilege FROM user_tab_privs_made WHERE grantee = 'TELCO_APP_ROLE' ORDER BY privilege, table_name;
