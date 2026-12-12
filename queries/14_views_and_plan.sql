-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 14_views_and_plan.sql (Phase IV - Tasks 5 and 6)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Queries each view, tests READ ONLY and CHECK OPTION, and compares the execution plan before and after the function-based index.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET ECHO ON
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY';
SHOW USER
SHOW CON_NAME
SPOOL screenshots\phase4\14_views_and_plan_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL customer_code FORMAT A12
COL contract_name FORMAT A15
COL payment_method FORMAT A18
COL internet_plan FORMAT A12
COL plan_table_output FORMAT A120

PROMPT ===== VIEW 1 - vw_subscription_details (reporting, READ ONLY), first 10 rows =====
SELECT subscription_id, customer_code, contract_name, payment_method, internet_plan,
       tenure_months, monthly_charge, status, add_on_count
  FROM vw_subscription_details ORDER BY subscription_id FETCH FIRST 10 ROWS ONLY;
PROMPT Try to delete through the read-only view (expect ORA-42399):
DELETE FROM vw_subscription_details WHERE subscription_id = 1;

PROMPT ===== VIEW 2 - vw_revenue_by_contract (GROUP BY summary) =====
SELECT * FROM vw_revenue_by_contract ORDER BY churn_pct DESC;

PROMPT ===== VIEW 3 - vw_active_subscriptions (WITH CHECK OPTION) =====
SELECT COUNT(*) AS active_rows FROM vw_active_subscriptions;
PROMPT Try to cancel a subscription through the view (expect ORA-01402 view WITH CHECK OPTION violation):
UPDATE vw_active_subscriptions SET status = 'CANCELLED', end_date = start_date
 WHERE subscription_id = (SELECT MIN(subscription_id) FROM vw_active_subscriptions);
ROLLBACK;

PROMPT ===== EXECUTION PLAN - BEFORE the function-based index (expect TABLE ACCESS FULL) =====
DROP INDEX idx_customer_code_upper;
EXPLAIN PLAN FOR SELECT * FROM customer WHERE UPPER(customer_code) = '7590-VHVEG';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC ROWS COST'));

PROMPT ===== EXECUTION PLAN - AFTER the function-based index (expect INDEX RANGE SCAN) =====
CREATE INDEX idx_customer_code_upper ON customer (UPPER(customer_code)) TABLESPACE telcoretain_idx;
EXEC DBMS_STATS.GATHER_TABLE_STATS(USER, 'CUSTOMER', cascade => TRUE);
EXPLAIN PLAN FOR SELECT * FROM customer WHERE UPPER(customer_code) = '7590-VHVEG';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, NULL, 'BASIC ROWS COST'));
SPOOL OFF
