-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 09_cascade_tests.sql (Phase IV - Task 4)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Demonstrates ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION on test rows, then ROLLBACK so the real data is unchanged.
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
SPOOL screenshots\phase4\09_cascade_tests_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL pdb FORMAT A30
COL run_time FORMAT A20
COL plan_name FORMAT A15

PROMPT ===== Setup: one test customer + subscription + 2 add-ons + 1 churn alert + a test plan =====
INSERT INTO service_plan (plan_name) VALUES ('Test plan 5G');
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9999-TESTX', 'Male', 'N', 'N', 'N');
INSERT INTO subscription (customer_id, contract_type_id, payment_method_id, service_plan_id,
       phone_service, paperless_billing, tenure_months, monthly_charge, status, start_date)
SELECT c.customer_id, (SELECT MIN(contract_type_id) FROM contract_type),
       (SELECT MIN(payment_method_id) FROM payment_method), sp.service_plan_id,
       'Y', 'Y', 3, 45, 'ACTIVE', ADD_MONTHS(TRUNC(SYSDATE), -3)
  FROM customer c, service_plan sp
 WHERE c.customer_code = '9999-TESTX' AND sp.plan_name = 'Test plan 5G';
INSERT INTO subscription_add_on (subscription_id, add_on_id)
SELECT s.subscription_id, a.add_on_id
  FROM subscription s JOIN customer c ON c.customer_id = s.customer_id, add_on_service a
 WHERE c.customer_code = '9999-TESTX' AND a.add_on_name IN ('TechSupport','StreamingTV');
INSERT INTO churn_alert (subscription_id, risk_score)
SELECT s.subscription_id, 80 FROM subscription s JOIN customer c ON c.customer_id = s.customer_id
 WHERE c.customer_code = '9999-TESTX';
SAVEPOINT test_rows_ready;

PROMPT ===== RULE 1 - ON DELETE SET NULL: delete the test plan =====
PROMPT Before:
SELECT s.subscription_id, s.service_plan_id FROM subscription s JOIN customer c ON c.customer_id = s.customer_id WHERE c.customer_code = '9999-TESTX';
DELETE FROM service_plan WHERE plan_name = 'Test plan 5G';
PROMPT After (service_plan_id is now NULL, the subscription still exists):
SELECT s.subscription_id, s.service_plan_id FROM subscription s JOIN customer c ON c.customer_id = s.customer_id WHERE c.customer_code = '9999-TESTX';

PROMPT ===== RULE 2 - ON DELETE CASCADE: delete the test subscription =====
PROMPT Before (child rows):
SELECT (SELECT COUNT(*) FROM subscription_add_on sa WHERE sa.subscription_id = s.subscription_id) AS add_on_rows,
       (SELECT COUNT(*) FROM churn_alert ca WHERE ca.subscription_id = s.subscription_id)         AS alert_rows
  FROM subscription s JOIN customer c ON c.customer_id = s.customer_id WHERE c.customer_code = '9999-TESTX';
VARIABLE v_sub NUMBER
BEGIN
  SELECT s.subscription_id INTO :v_sub FROM subscription s JOIN customer c ON c.customer_id = s.customer_id
   WHERE c.customer_code = '9999-TESTX';
END;
/
DELETE FROM subscription WHERE subscription_id = :v_sub;
PROMPT After (add-on rows and alert rows were deleted automatically):
SELECT (SELECT COUNT(*) FROM subscription_add_on WHERE subscription_id = :v_sub) AS add_on_rows,
       (SELECT COUNT(*) FROM churn_alert WHERE subscription_id = :v_sub)         AS alert_rows
  FROM dual;

PROMPT ===== RULE 3 - NO ACTION: delete a contract type still used by subscriptions (expect ORA-02292) =====
DELETE FROM contract_type WHERE contract_name = 'Month-to-month';

PROMPT ===== RULE 3b - NO ACTION: delete a real customer who has a subscription (expect ORA-02292) =====
DELETE FROM customer WHERE customer_code = '7590-VHVEG';

PROMPT ===== Undo all test changes =====
ROLLBACK;
SELECT COUNT(*) AS test_rows_left FROM customer WHERE customer_code = '9999-TESTX';
SPOOL OFF
