-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/03_procedures_test.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Normal, edge and invalid tests for the 4 procedures (IN, OUT, IN OUT). Ends with ROLLBACK so the data is unchanged.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\03_procedures_test.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  v_amt        invoice.amount%TYPE;
  v_inv        invoice.invoice_id%TYPE;
  v_inv_amt    invoice.amount%TYPE;
  v_dec_inv    invoice.invoice_id%TYPE;
  v_left       invoice.amount%TYPE;
  v_msg        VARCHAR2(200);
  v_status     VARCHAR2(20);
  v_sub72 subscription.subscription_id%TYPE; v_sub48 subscription.subscription_id%TYPE;
  v_sub24 subscription.subscription_id%TYPE; v_sub23 subscription.subscription_id%TYPE;
  v_active     subscription.subscription_id%TYPE;
  v_active2    subscription.subscription_id%TYPE;
  v_cancelled  subscription.subscription_id%TYPE;
  v_method     payment_method.payment_method_id%TYPE;
  PROCEDURE chk (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(p_desc, 52) || ' | expected: ' || RPAD(NVL(p_expected, 'NULL'), 20)
      || ' | actual: ' || RPAD(NVL(p_actual, 'NULL'), 20) || ' | '
      || CASE WHEN NVL(p_expected, '~') = NVL(p_actual, '~') THEN 'PASS' ELSE 'FAIL' END);
  END chk;
BEGIN
  SELECT MIN(subscription_id) INTO v_sub72 FROM subscription WHERE tenure_months = 72;
  SELECT MIN(subscription_id) INTO v_sub48 FROM subscription WHERE tenure_months = 48;
  SELECT MIN(subscription_id) INTO v_sub24 FROM subscription WHERE tenure_months = 24;
  SELECT MIN(subscription_id) INTO v_sub23 FROM subscription WHERE tenure_months = 23;
  SELECT MIN(subscription_id) INTO v_active FROM subscription WHERE status = 'ACTIVE';
  SELECT MAX(subscription_id) INTO v_active2 FROM subscription WHERE status = 'ACTIVE';
  SELECT MIN(subscription_id) INTO v_cancelled FROM subscription WHERE status = 'CANCELLED';
  SELECT MIN(payment_method_id) INTO v_method FROM payment_method;

  DBMS_OUTPUT.PUT_LINE('--- apply_loyalty_discount (IN OUT) ---');
  v_amt := 100; apply_loyalty_discount(v_sub72, v_amt); chk('P1.1', 'normal: tenure 72 -> 10% off 100', '90', TO_CHAR(v_amt));
  v_amt := 100; apply_loyalty_discount(v_sub48, v_amt); chk('P1.2', 'edge: tenure exactly 48 -> 10%', '90', TO_CHAR(v_amt));
  v_amt := 100; apply_loyalty_discount(v_sub24, v_amt); chk('P1.3', 'edge: tenure exactly 24 -> 5%', '95', TO_CHAR(v_amt));
  v_amt := 100; apply_loyalty_discount(v_sub23, v_amt); chk('P1.4', 'edge: tenure 23 -> no discount', '100', TO_CHAR(v_amt));
  BEGIN
    v_amt := 0; apply_loyalty_discount(v_sub72, v_amt);
    chk('P1.5', 'invalid: amount 0', 'ORA-20006', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P1.5', 'invalid: amount 0', 'ORA-20006', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- generate_invoice (IN, OUT) ---');
  generate_invoice(v_active, DATE '2027-01-15', v_inv);
  chk('P2.1', 'normal: invoice created, OUT id returned', 'Y', CASE WHEN v_inv IS NOT NULL THEN 'Y' ELSE 'N' END);
  SELECT amount, TO_CHAR(period_start, 'DD-MON-YYYY') INTO v_inv_amt, v_msg FROM invoice WHERE invoice_id = v_inv;
  chk('P2.2', 'edge: mid-month date -> period starts on the 1st', '01-JAN-2027', v_msg);
  BEGIN
    generate_invoice(v_active, DATE '2027-01-01', v_inv);
    chk('P2.3', 'invalid: same month twice', 'ORA-20008', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P2.3', 'invalid: same month twice', 'ORA-20008', 'ORA' || SQLCODE);
  END;
  BEGIN
    generate_invoice(v_cancelled, DATE '2027-01-01', v_dec_inv);
    chk('P2.4', 'invalid: CANCELLED subscription', 'ORA-20005', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P2.4', 'invalid: CANCELLED subscription', 'ORA-20005', 'ORA' || SQLCODE);
  END;
  BEGIN
    generate_invoice(999999, DATE '2027-01-01', v_dec_inv);
    chk('P2.5', 'invalid: unknown subscription', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P2.5', 'invalid: unknown subscription', 'ORA-20007', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- record_payment (IN, OUT, SAVEPOINT) on the new invoice ---');
  record_payment(v_inv, 10, v_method, 'TEST-P3-1', v_left);
  chk('P3.1', 'normal: part payment of 10, balance OUT', TO_CHAR(v_inv_amt - 10), TO_CHAR(v_left));
  BEGIN
    record_payment(v_inv, v_inv_amt, v_method, 'TEST-P3-2', v_left);
    chk('P3.2', 'invalid: overpayment', 'ORA-20002', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.2', 'invalid: overpayment', 'ORA-20002', 'ORA' || SQLCODE);
  END;
  BEGIN
    record_payment(v_inv, 0, v_method, 'TEST-P3-3', v_left);
    chk('P3.3', 'invalid: amount 0', 'ORA-20006', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.3', 'invalid: amount 0', 'ORA-20006', 'ORA' || SQLCODE);
  END;
  record_payment(v_inv, v_inv_amt - 10, v_method, 'TEST-P3-4', v_left);
  SELECT status INTO v_status FROM invoice WHERE invoice_id = v_inv;
  chk('P3.4', 'edge: pay exact rest -> balance 0, PAID', '0 PAID', TO_CHAR(v_left) || ' ' || v_status);
  BEGIN
    record_payment(v_inv, 1, v_method, 'TEST-P3-5', v_left);
    chk('P3.5', 'invalid: invoice already PAID', 'ORA-20003', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.5', 'invalid: invoice already PAID', 'ORA-20003', 'ORA' || SQLCODE);
  END;
  BEGIN
    record_payment(999999, 1, v_method, 'TEST-P3-6', v_left);
    chk('P3.6', 'invalid: unknown invoice', 'ORA-20009', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.6', 'invalid: unknown invoice', 'ORA-20009', 'ORA' || SQLCODE);
  END;
  SELECT MIN(invoice_id) INTO v_dec_inv FROM invoice WHERE status <> 'PAID' AND period_start = DATE '2026-12-01';
  record_payment(v_dec_inv, 1, v_method, 'TEST-P3-7', v_left);
  BEGIN
    record_payment(v_dec_inv, 1, v_method, 'TEST-P3-7', v_left);
    chk('P3.7', 'invalid: payment reference used twice', 'ORA-20010', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.7', 'invalid: payment reference used twice', 'ORA-20010', 'ORA' || SQLCODE);
  END;
  BEGIN
    record_payment(v_dec_inv, 1, 999, 'TEST-P3-8', v_left);
    chk('P3.8', 'invalid: unknown payment method (FK)', 'ORA-2291', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P3.8', 'invalid: unknown payment method (FK)', 'ORA-2291', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- cancel_subscription (IN, OUT) ---');
  BEGIN
    cancel_subscription(v_active2, v_msg);
    chk('P4.1', 'invalid: unpaid balance blocks cancel', 'ORA-20004', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P4.1', 'invalid: unpaid balance blocks cancel', 'ORA-20004', 'ORA' || SQLCODE);
  END;
  BEGIN
    cancel_subscription(v_cancelled, v_msg);
    chk('P4.2', 'invalid: already CANCELLED', 'ORA-20005', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P4.2', 'invalid: already CANCELLED', 'ORA-20005', 'ORA' || SQLCODE);
  END;
  BEGIN
    cancel_subscription(999999, v_msg);
    chk('P4.3', 'invalid: unknown subscription', 'ORA-20007', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('P4.3', 'invalid: unknown subscription', 'ORA-20007', 'ORA' || SQLCODE);
  END;
  -- normal case: pay off everything v_active2 owes, then cancel
  FOR r IN (SELECT i.invoice_id,
                   i.amount - NVL((SELECT SUM(p.amount) FROM payment p WHERE p.invoice_id = i.invoice_id), 0) AS owed
              FROM invoice i WHERE i.subscription_id = v_active2 AND i.status <> 'PAID') LOOP
    record_payment(r.invoice_id, r.owed, v_method, 'TEST-P4-' || r.invoice_id, v_left);
  END LOOP;
  cancel_subscription(v_active2, v_msg);
  SELECT status INTO v_status FROM subscription WHERE subscription_id = v_active2;
  chk('P4.4', 'normal: balance 0 -> CANCELLED', 'CANCELLED', v_status);
  DBMS_OUTPUT.PUT_LINE('      OUT message: ' || v_msg);

  ROLLBACK;
  DBMS_OUTPUT.PUT_LINE('All procedure test changes rolled back.');
END;
/
SPOOL OFF
