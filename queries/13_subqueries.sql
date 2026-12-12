-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 13_subqueries.sql (Phase IV - Task 10)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Subquery examples (scalar, IN, EXISTS, correlated).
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
SPOOL screenshots\phase4\13_subqueries_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL customer_code FORMAT A12
COL contract_name FORMAT A15

PROMPT ===== Q6: active customers paying more than the overall average monthly charge (count) =====
SELECT COUNT(*) AS above_average_active
  FROM subscription
 WHERE status = 'ACTIVE'
   AND monthly_charge > (SELECT AVG(monthly_charge) FROM subscription);

PROMPT ===== Q7: month-to-month customers with NO add-ons at all (NOT EXISTS), first 10 =====
SELECT c.customer_code, s.tenure_months, s.monthly_charge, s.status
  FROM subscription s JOIN customer c ON c.customer_id = s.customer_id
 WHERE s.contract_type_id IN (SELECT contract_type_id FROM contract_type WHERE contract_name = 'Month-to-month')
   AND NOT EXISTS (SELECT 1 FROM subscription_add_on sa WHERE sa.subscription_id = s.subscription_id)
 ORDER BY s.monthly_charge DESC
 FETCH FIRST 10 ROWS ONLY;

PROMPT ===== Q8: subscriptions charged more than the average of their own contract type (correlated) =====
SELECT ct.contract_name, COUNT(*) AS above_own_contract_avg
  FROM subscription s JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id
 WHERE s.monthly_charge > (SELECT AVG(s2.monthly_charge) FROM subscription s2
                            WHERE s2.contract_type_id = s.contract_type_id)
 GROUP BY ct.contract_name;
SPOOL OFF
