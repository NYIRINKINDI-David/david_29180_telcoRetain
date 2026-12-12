-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 08_prc_record_payment.sql (Phase V - IN and OUT procedure, SAVEPOINT)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Records a payment against an invoice, marks it PAID when fully paid, returns the balance left (OUT). Overpayment and paid invoices are rejected; on any error everything is rolled back to the savepoint.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE record_payment (
  p_invoice_id        IN  invoice.invoice_id%TYPE,
  p_amount            IN  payment.amount%TYPE,
  p_payment_method_id IN  payment.payment_method_id%TYPE,
  p_reference         IN  payment.reference%TYPE,
  p_balance_left      OUT invoice.amount%TYPE
)
IS
  v_invoice_amount invoice.amount%TYPE;
  v_status         invoice.status%TYPE;
  v_already_paid   payment.amount%TYPE;
BEGIN
  SAVEPOINT sp_record_payment;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE pkg_constants.e_invalid_amount;
  END IF;

  -- lock the invoice row so two payments cannot pass the check at the same time
  SELECT amount, status INTO v_invoice_amount, v_status
    FROM invoice WHERE invoice_id = p_invoice_id
     FOR UPDATE;

  IF v_status = 'PAID' THEN
    RAISE pkg_constants.e_invoice_already_paid;
  END IF;

  SELECT NVL(SUM(amount), 0) INTO v_already_paid FROM payment WHERE invoice_id = p_invoice_id;

  IF v_already_paid + p_amount > v_invoice_amount THEN
    RAISE pkg_constants.e_overpayment;
  END IF;

  INSERT INTO payment (invoice_id, payment_method_id, amount, payment_date, reference)
  VALUES (p_invoice_id, p_payment_method_id, p_amount, TRUNC(SYSDATE), p_reference);

  p_balance_left := v_invoice_amount - v_already_paid - p_amount;

  IF p_balance_left = 0 THEN
    UPDATE invoice SET status = 'PAID' WHERE invoice_id = p_invoice_id;
  END IF;
EXCEPTION
  WHEN pkg_constants.e_invalid_amount THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(-20006, 'Payment amount must be greater than 0');
  WHEN NO_DATA_FOUND THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(-20009, 'Unknown invoice id: ' || p_invoice_id);
  WHEN pkg_constants.e_invoice_already_paid THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(-20003, 'Invoice ' || p_invoice_id || ' is already PAID');
  WHEN pkg_constants.e_overpayment THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(-20002, 'Overpayment: invoice ' || p_invoice_id || ' only has '
                                     || TO_CHAR(v_invoice_amount - v_already_paid, 'FM999990.00') || ' left to pay');
  WHEN DUP_VAL_ON_INDEX THEN
    ROLLBACK TO sp_record_payment;
    RAISE_APPLICATION_ERROR(-20010, 'Payment reference ' || p_reference || ' was already used');
  WHEN OTHERS THEN
    ROLLBACK TO sp_record_payment;
    RAISE;    -- e.g. ORA-02291 unknown payment method: keep Oracle's message
END record_payment;
/
SHOW ERRORS PROCEDURE record_payment
