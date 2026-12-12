-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 10_validation.sql (Phase IV - Task 10)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Compares row counts staging vs tables, checks for orphans, and confirms constraints are still ENABLED and VALIDATED.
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
SPOOL screenshots\phase4\10_validation_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL pdb FORMAT A30
COL run_time FORMAT A20
COL check_name FORMAT A45

PROMPT ===== 1. Row counts: staging vs final tables =====
SELECT 'stg_telco_raw'       AS table_name, COUNT(*) AS row_count, 7043  AS expected FROM stg_telco_raw UNION ALL
SELECT 'contract_type',        COUNT(*), 3     FROM contract_type  UNION ALL
SELECT 'payment_method',       COUNT(*), 4     FROM payment_method UNION ALL
SELECT 'service_plan',         COUNT(*), 2     FROM service_plan   UNION ALL
SELECT 'add_on_service',       COUNT(*), 6     FROM add_on_service UNION ALL
SELECT 'customer',             COUNT(*), 7043  FROM customer       UNION ALL
SELECT 'subscription',         COUNT(*), 7043  FROM subscription   UNION ALL
SELECT 'subscription_add_on',  COUNT(*), 14353 FROM subscription_add_on;

PROMPT ===== 2. Add-on rows must equal the number of "Y" add-on cells in staging =====
SELECT (SELECT COUNT(*) FROM subscription_add_on) AS junction_rows,
       (SELECT SUM(DECODE(onlinesecurity,'Y',1,0) + DECODE(onlinebackup,'Y',1,0) + DECODE(deviceprotection,'Y',1,0)
              + DECODE(techsupport,'Y',1,0) + DECODE(streamingtv,'Y',1,0) + DECODE(streamingmovies,'Y',1,0))
          FROM stg_telco_raw) AS staging_y_cells
  FROM dual;

PROMPT ===== 3. Status from Churn: ACTIVE should be 5174, CANCELLED 1869 =====
SELECT status, COUNT(*) FROM subscription GROUP BY status ORDER BY status;

PROMPT ===== 4. Orphan checks (every count must be 0) =====
SELECT 'subscription without customer' AS check_name, COUNT(*) AS orphans
  FROM subscription s LEFT JOIN customer c ON c.customer_id = s.customer_id WHERE c.customer_id IS NULL
UNION ALL
SELECT 'subscription without contract type', COUNT(*)
  FROM subscription s LEFT JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id WHERE ct.contract_type_id IS NULL
UNION ALL
SELECT 'subscription without payment method', COUNT(*)
  FROM subscription s LEFT JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id WHERE pm.payment_method_id IS NULL
UNION ALL
SELECT 'subscription with unknown plan', COUNT(*)
  FROM subscription s LEFT JOIN service_plan sp ON sp.service_plan_id = s.service_plan_id
 WHERE s.service_plan_id IS NOT NULL AND sp.service_plan_id IS NULL
UNION ALL
SELECT 'add-on row without subscription', COUNT(*)
  FROM subscription_add_on sa LEFT JOIN subscription s ON s.subscription_id = sa.subscription_id WHERE s.subscription_id IS NULL
UNION ALL
SELECT 'customer without subscription', COUNT(*)
  FROM customer c WHERE NOT EXISTS (SELECT 1 FROM subscription s WHERE s.customer_id = c.customer_id);

PROMPT ===== 5. Constraints still ENABLED and VALIDATED (expect 0 problems) =====
SELECT COUNT(*) AS total_constraints,
       SUM(CASE WHEN status <> 'ENABLED' OR validated <> 'VALIDATED' THEN 1 ELSE 0 END) AS problems
  FROM user_constraints WHERE table_name NOT LIKE 'BIN$%' AND constraint_type IN ('P','U','R','C');

PROMPT ===== 6. Cleaning results visible in the final tables =====
SELECT SUM(CASE WHEN multiple_lines IS NULL THEN 1 ELSE 0 END)  AS no_phone_rows_682,
       SUM(CASE WHEN service_plan_id IS NULL THEN 1 ELSE 0 END) AS no_internet_rows_1526,
       SUM(CASE WHEN total_charges = 0 THEN 1 ELSE 0 END)       AS zero_total_rows_11
  FROM subscription;
SPOOL OFF
