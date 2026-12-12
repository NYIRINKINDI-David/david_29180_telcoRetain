-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 08_constraint_tests.sql (Phase IV - Task 3)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Shows one rejected statement per constraint type (each ORA- error is EXPECTED), a DEFAULT in action, and the status of every constraint. Ends with ROLLBACK so no data changes.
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
SPOOL screenshots\phase4\08_constraint_tests_output.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL pdb FORMAT A30
COL run_time FORMAT A20

PROMPT ===== TEST 1 - PRIMARY KEY: duplicate contract_type_id (expect ORA-00001 PK_CONTRACT_TYPE) =====
INSERT INTO contract_type (contract_type_id, contract_name, duration_months)
VALUES ((SELECT MIN(contract_type_id) FROM contract_type), 'Test contract', 6);

PROMPT ===== TEST 2 - UNIQUE: existing customer code (expect ORA-00001 UQ_CUSTOMER_CODE) =====
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('7590-VHVEG', 'Female', 'N', 'N', 'N');

PROMPT ===== TEST 3 - NOT NULL: customer without gender (expect ORA-01400) =====
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('0000-TESTA', NULL, 'N', 'N', 'N');

PROMPT ===== TEST 4 - FOREIGN KEY: subscription for a customer that does not exist (expect ORA-02291) =====
INSERT INTO subscription (customer_id, contract_type_id, payment_method_id, phone_service,
                          paperless_billing, tenure_months, monthly_charge, status, start_date)
VALUES (999999, (SELECT MIN(contract_type_id) FROM contract_type),
        (SELECT MIN(payment_method_id) FROM payment_method), 'Y', 'Y', 1, 50, 'ACTIVE', SYSDATE);

PROMPT ===== TEST 5 - CHECK: negative monthly charge (expect ORA-02290 CK_SUBSCRIPTION_MONTHLY_CHARGE) =====
UPDATE subscription SET monthly_charge = -5
 WHERE subscription_id = (SELECT MIN(subscription_id) FROM subscription);

PROMPT ===== TEST 6 - CHECK (project rule): end date before start date (expect ORA-02290 CK_SUBSCRIPTION_DATES) =====
UPDATE subscription SET end_date = start_date - 30
 WHERE subscription_id = (SELECT MIN(subscription_id) FROM subscription WHERE status = 'CANCELLED');

PROMPT ===== TEST 7 - CHECK (project rule): multiple lines without phone service (expect ORA-02290 CK_SUBSCRIPTION_MULTIPLE_LINES) =====
UPDATE subscription SET multiple_lines = 'Y'
 WHERE subscription_id = (SELECT MIN(subscription_id) FROM subscription WHERE phone_service = 'N');

PROMPT ===== TEST 8 - CHECK (project rule): badly formatted customer code (expect ORA-02290 CK_CUSTOMER_CODE_FORMAT) =====
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('ABC', 'Male', 'N', 'N', 'N');

PROMPT ===== TEST 9 - DEFAULT: new payment method without is_automatic gets 'N' (should SUCCEED) =====
INSERT INTO payment_method (method_name) VALUES ('Mobile money');
SELECT method_name, is_automatic FROM payment_method WHERE method_name = 'Mobile money';

PROMPT ===== Undo test 9 (and anything else) =====
ROLLBACK;

PROMPT ===== Status of every constraint (all must be ENABLED and VALIDATED) =====
COL constraint_name FORMAT A40
COL table_name FORMAT A20
COL type FORMAT A4
SELECT constraint_name, constraint_type AS type, table_name, status, validated
  FROM user_constraints
 WHERE table_name NOT LIKE 'BIN$%'
 ORDER BY table_name, constraint_type, constraint_name;

PROMPT ===== Summary: constraints NOT enabled/validated (expect 0) and system-named SYS_C (expect 0) =====
SELECT SUM(CASE WHEN status <> 'ENABLED' OR validated <> 'VALIDATED' THEN 1 ELSE 0 END) AS not_ok,
       SUM(CASE WHEN constraint_name LIKE 'SYS_C%' THEN 1 ELSE 0 END)                  AS system_named
  FROM user_constraints WHERE table_name NOT LIKE 'BIN$%' AND constraint_type IN ('P','U','R','C');
SPOOL OFF
