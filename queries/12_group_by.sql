-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 12_group_by.sql (Phase IV - Task 10)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Aggregate (GROUP BY / HAVING) queries.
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
SPOOL screenshots\phase4\12_group_by_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL method_name FORMAT A18
COL add_on_name FORMAT A18
COL plan FORMAT A12

PROMPT ===== Q3: churn rate per payment method =====
SELECT pm.method_name, COUNT(*) AS subs,
       SUM(CASE WHEN s.status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled,
       ROUND(100 * AVG(CASE WHEN s.status = 'CANCELLED' THEN 1 ELSE 0 END), 2) AS churn_pct
  FROM subscription s JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
 GROUP BY pm.method_name
 ORDER BY churn_pct DESC;

PROMPT ===== Q4: how many subscribers take each add-on =====
SELECT a.add_on_name, COUNT(*) AS subscribers
  FROM subscription_add_on sa JOIN add_on_service a ON a.add_on_id = sa.add_on_id
 GROUP BY a.add_on_name ORDER BY subscribers DESC;

PROMPT ===== Q5: internet plans with average monthly charge above 60 (HAVING) =====
SELECT NVL(sp.plan_name, 'No internet') AS plan, COUNT(*) AS subs, ROUND(AVG(s.monthly_charge), 2) AS avg_charge
  FROM subscription s LEFT JOIN service_plan sp ON sp.service_plan_id = s.service_plan_id
 GROUP BY sp.plan_name
HAVING AVG(s.monthly_charge) > 60;
SPOOL OFF
