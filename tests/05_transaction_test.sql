-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/05_transaction_test.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Proves that a unit of work that fails part-way leaves the data unchanged (ROLLBACK), and how SAVEPOINT keeps earlier good work.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\05_transaction_test.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  v_inv_before  PLS_INTEGER; v_pay_before PLS_INTEGER;
  v_inv_after   PLS_INTEGER; v_pay_after  PLS_INTEGER;
  v_sub         subscription.subscription_id%TYPE;
  v_inv         invoice.invoice_id%TYPE;
  v_amt         invoice.amount%TYPE;
  v_left        invoice.amount%TYPE;
  v_method      payment_method.payment_method_id%TYPE;
  PROCEDURE chk (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(p_desc, 52) || ' | expected: ' || RPAD(NVL(p_expected, 'NULL'), 20)
      || ' | actual: ' || RPAD(NVL(p_actual, 'NULL'), 20) || ' | '
      || CASE WHEN NVL(p_expected, '~') = NVL(p_actual, '~') THEN 'PASS' ELSE 'FAIL' END);
  END chk;
BEGIN
  SELECT MIN(subscription_id) INTO v_sub FROM subscription WHERE status = 'ACTIVE';
  SELECT MIN(payment_method_id) INTO v_method FROM payment_method;
  SELECT COUNT(*) INTO v_inv_before FROM invoice;
  SELECT COUNT(*) INTO v_pay_before FROM payment;

  DBMS_OUTPUT.PUT_LINE('--- T1: "bill and pay" as ONE unit; the payment step fails -> whole unit rolled back ---');
  BEGIN
    generate_invoice(v_sub, DATE '2027-02-01', v_inv);              -- step 1 succeeds
    SELECT amount INTO v_amt FROM invoice WHERE invoice_id = v_inv;
    record_payment(v_inv, v_amt + 100, v_method, 'TEST-T1', v_left); -- step 2 fails: overpayment
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE('      step 2 failed: ' || SQLERRM);
      ROLLBACK;                                                     -- undo step 1 as well
  END;
  SELECT COUNT(*) INTO v_inv_after FROM invoice;
  SELECT COUNT(*) INTO v_pay_after FROM payment;
  chk('T1.1', 'invoice count unchanged after failed unit', TO_CHAR(v_inv_before), TO_CHAR(v_inv_after));
  chk('T1.2', 'payment count unchanged after failed unit', TO_CHAR(v_pay_before), TO_CHAR(v_pay_after));

  DBMS_OUTPUT.PUT_LINE('--- T2: SAVEPOINT keeps the good step, undoes only the bad one ---');
  generate_invoice(v_sub, DATE '2027-02-01', v_inv);                -- good step
  SAVEPOINT sp_after_invoice;
  BEGIN
    SELECT amount INTO v_amt FROM invoice WHERE invoice_id = v_inv;
    record_payment(v_inv, v_amt + 100, v_method, 'TEST-T2', v_left); -- bad step
  EXCEPTION
    WHEN OTHERS THEN ROLLBACK TO sp_after_invoice;
  END;
  SELECT COUNT(*) INTO v_inv_after FROM invoice;
  SELECT COUNT(*) INTO v_pay_after FROM payment;
  chk('T2.1', 'invoice kept (one more than before)', TO_CHAR(v_inv_before + 1), TO_CHAR(v_inv_after));
  chk('T2.2', 'no payment saved', TO_CHAR(v_pay_before), TO_CHAR(v_pay_after));

  ROLLBACK;
  SELECT COUNT(*) INTO v_inv_after FROM invoice;
  chk('T3.1', 'full ROLLBACK -> back to the start', TO_CHAR(v_inv_before), TO_CHAR(v_inv_after));
END;
/
SPOOL OFF
