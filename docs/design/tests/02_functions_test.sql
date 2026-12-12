-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/02_functions_test.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Normal, edge and invalid tests for the 4 functions. Each line prints expected vs actual and PASS/FAIL.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\02_functions_test.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  v_num         NUMBER;
  v_exp         NUMBER;
  v_cancel_code customer.customer_code%TYPE;
  v_cancel_sub  subscription.subscription_id%TYPE;
  v_sub_7590    subscription.subscription_id%TYPE;
  v_min         NUMBER;
  v_max         NUMBER;
  PROCEDURE chk (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(p_desc, 52) || ' | expected: ' || RPAD(NVL(p_expected, 'NULL'), 20)
      || ' | actual: ' || RPAD(NVL(p_actual, 'NULL'), 20) || ' | '
      || CASE WHEN NVL(p_expected, '~') = NVL(p_actual, '~') THEN 'PASS' ELSE 'FAIL' END);
  END chk;
BEGIN
  SELECT c.customer_code, s.subscription_id INTO v_cancel_code, v_cancel_sub
    FROM customer c JOIN subscription s ON s.customer_id = c.customer_id
   WHERE s.status = 'CANCELLED' ORDER BY s.subscription_id FETCH FIRST 1 ROW ONLY;
  SELECT s.subscription_id INTO v_sub_7590
    FROM subscription s JOIN customer c ON c.customer_id = s.customer_id WHERE c.customer_code = '7590-VHVEG';

  DBMS_OUTPUT.PUT_LINE('--- get_customer_id (lookup) ---');
  SELECT customer_id INTO v_exp FROM customer WHERE customer_code = '7590-VHVEG';
  chk('F1.1', 'normal: existing code 7590-VHVEG', TO_CHAR(v_exp), TO_CHAR(get_customer_id('7590-VHVEG')));
  chk('F1.2', 'edge: lower case with spaces', TO_CHAR(v_exp), TO_CHAR(get_customer_id('  7590-vhveg ')));
  BEGIN
    v_num := get_customer_id('0000-XXXXX');
    chk('F1.3', 'invalid: unknown code', 'ORA-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('F1.3', 'invalid: unknown code', 'ORA-20001', 'ORA' || SQLCODE);
  END;
  BEGIN
    v_num := get_customer_id(NULL);
    chk('F1.4', 'invalid: NULL code', 'ORA-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('F1.4', 'invalid: NULL code', 'ORA-20001', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- is_valid_customer (validation) ---');
  chk('F2.1', 'normal: active customer', 'Y', is_valid_customer('7590-VHVEG'));
  chk('F2.2', 'edge: customer exists but CANCELLED', 'N', is_valid_customer(v_cancel_code));
  chk('F2.3', 'invalid: wrong format ABC', 'N', is_valid_customer('ABC'));
  chk('F2.4', 'invalid: NULL', 'N', is_valid_customer(NULL));
  chk('F2.5', 'invalid: right format, not in database', 'N', is_valid_customer('0000-XXXXX'));

  DBMS_OUTPUT.PUT_LINE('--- get_balance (calculation) ---');
  SELECT (SELECT NVL(SUM(amount), 0) FROM invoice WHERE subscription_id = v_sub_7590)
       - (SELECT NVL(SUM(p.amount), 0) FROM payment p JOIN invoice i ON i.invoice_id = p.invoice_id
           WHERE i.subscription_id = v_sub_7590)
    INTO v_exp FROM dual;
  chk('F3.1', 'normal: billed minus paid for 7590-VHVEG', TO_CHAR(v_exp), TO_CHAR(get_balance(v_sub_7590)));
  chk('F3.2', 'edge: cancelled subscription, no invoices = 0', '0', TO_CHAR(get_balance(v_cancel_sub)));
  BEGIN
    v_num := get_balance(999999);
    chk('F3.3', 'invalid: unknown subscription', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('F3.3', 'invalid: unknown subscription', 'ORA-20007', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- calc_churn_risk (calculation) ---');
  -- 7590-VHVEG: month-to-month 35 + tenure 1 25 + manual payment 10 + DSL 0
  --             + no TechSupport/OnlineSecurity 10 + paperless 5 = 85, +5 if balance > 0
  v_exp := 85 + CASE WHEN get_balance(v_sub_7590) > 0 THEN 5 ELSE 0 END;
  chk('F4.1', 'normal: score of 7590-VHVEG (rule by rule)', TO_CHAR(v_exp), TO_CHAR(calc_churn_risk(v_sub_7590)));
  SELECT MIN(calc_churn_risk(subscription_id)), MAX(calc_churn_risk(subscription_id)) INTO v_min, v_max FROM subscription;
  chk('F4.2', 'edge: every score between 0 and 100',
      'Y', CASE WHEN v_min >= 0 AND v_max <= 100 THEN 'Y' ELSE 'N' END);
  BEGIN
    v_num := calc_churn_risk(999999);
    chk('F4.3', 'invalid: unknown subscription', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('F4.3', 'invalid: unknown subscription', 'ORA-20007', 'ORA' || SQLCODE);
  END;
END;
/
SPOOL OFF
