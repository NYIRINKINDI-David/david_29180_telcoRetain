-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/phase6_01_rule_tests.sql (run as david_admin)
-- Purpose : Weekday, weekend and holiday tests. A TEST DATE is set so the rule can be tested on any real day (question 7). Each denied statement must show ORA-20100 with a clear message; the allowed insert is rolled back.
-- ============================================================
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SPOOL tests\results\phase6_01_rule_tests.txt
SELECT TO_CHAR(SYSDATE,'DY DD-MON-YYYY HH24:MI:SS','NLS_DATE_LANGUAGE=ENGLISH') AS run_time,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
COL pdb FORMAT A30

PROMPT ================= TEST A: WEEKDAY (Monday 14-DEC-2026) - INSERT, UPDATE, DELETE must be DENIED =================
EXEC pkg_dml_rule.set_test_date(DATE '2026-12-14')
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9998-WKDAY', 'Male', 'N', 'N', 'N');
UPDATE subscription SET monthly_charge = monthly_charge + 1
 WHERE subscription_id = (SELECT MIN(subscription_id) FROM subscription);
DELETE FROM payment WHERE payment_id = (SELECT MIN(payment_id) FROM payment);

PROMPT ================= TEST B: WEEKEND (Saturday 19-DEC-2026) - INSERT must be ALLOWED =================
EXEC pkg_dml_rule.set_test_date(DATE '2026-12-19')
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9998-WKEND', 'Female', 'N', 'N', 'N');
SELECT customer_code FROM customer WHERE customer_code = '9998-WKEND';
ROLLBACK;

PROMPT ================= TEST C: HOLIDAY on a weekend (Saturday 26-DEC-2026, Boxing Day) - INSERT must be DENIED =================
EXEC pkg_dml_rule.set_test_date(DATE '2026-12-26')
INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
VALUES ('9998-HOLID', 'Male', 'N', 'N', 'N');

PROMPT ================= TEST D: the compound trigger writes row details on an allowed UPDATE (Saturday) =================
EXEC pkg_dml_rule.set_test_date(DATE '2026-12-19')
UPDATE subscription SET monthly_charge = monthly_charge
 WHERE subscription_id IN (SELECT subscription_id FROM subscription ORDER BY subscription_id FETCH FIRST 3 ROWS ONLY);
COL record_id FORMAT A8
COL old_values FORMAT A45
COL new_values FORMAT A45
SELECT record_id, action, result, old_values, new_values FROM audit_log
 WHERE table_name = 'SUBSCRIPTION' AND record_id IS NOT NULL ORDER BY audit_id DESC FETCH FIRST 3 ROWS ONLY;
ROLLBACK;

EXEC pkg_dml_rule.clear_test_date

PROMPT ================= AUDIT LOG: every attempt above, ALLOWED or DENIED, with the user name =================
COL table_name FORMAT A13
COL changed_by FORMAT A12
COL when_done FORMAT A19
COL details FORMAT A95
SELECT audit_id, TO_CHAR(changed_at, 'DD-MON-YYYY HH24:MI:SS') AS when_done, changed_by, table_name, action, result,
       SUBSTR(new_values, 1, 95) AS details
  FROM audit_log
 WHERE changed_at > SYSTIMESTAMP - INTERVAL '10' MINUTE AND record_id IS NULL
 ORDER BY audit_id;
SPOOL OFF
