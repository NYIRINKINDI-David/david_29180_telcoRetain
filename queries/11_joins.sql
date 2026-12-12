-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 11_joins.sql (Phase IV - Task 10)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Join queries across several tables.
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
SPOOL screenshots\phase4\11_joins_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL customer_code FORMAT A12
COL contract_name FORMAT A15
COL method_name FORMAT A18
COL plan FORMAT A12
COL add_on_name FORMAT A18

PROMPT ===== Q1: 10 longest-tenure active fibre customers with their contract and payment method =====
SELECT c.customer_code, ct.contract_name, pm.method_name, sp.plan_name AS plan,
       s.tenure_months, s.monthly_charge
  FROM subscription s
  JOIN customer c        ON c.customer_id = s.customer_id
  JOIN contract_type ct  ON ct.contract_type_id = s.contract_type_id
  JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
  JOIN service_plan sp   ON sp.service_plan_id = s.service_plan_id
 WHERE s.status = 'ACTIVE' AND sp.plan_name = 'Fiber optic'
 ORDER BY s.tenure_months DESC, s.monthly_charge DESC
 FETCH FIRST 10 ROWS ONLY;

PROMPT ===== Q2: add-ons of one customer (many-to-many through the junction table) =====
SELECT c.customer_code, a.add_on_name
  FROM customer c
  JOIN subscription s         ON s.customer_id = c.customer_id
  JOIN subscription_add_on sa ON sa.subscription_id = s.subscription_id
  JOIN add_on_service a       ON a.add_on_id = sa.add_on_id
 WHERE c.customer_code = '5575-GNVDE'
 ORDER BY a.add_on_name;
SPOOL OFF
