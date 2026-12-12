-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 07_prc_generate_invoice.sql (Phase V - IN and OUT procedure)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Creates the invoice of one ACTIVE subscription for one month and returns the new invoice_id (OUT). No COMMIT: the caller decides.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE generate_invoice (
  p_subscription_id IN  subscription.subscription_id%TYPE,
  p_period_start    IN  DATE,
  p_invoice_id      OUT invoice.invoice_id%TYPE
)
IS
  v_status  subscription.status%TYPE;
  v_amount  invoice.amount%TYPE;
  v_start   DATE := TRUNC(p_period_start, 'MM');
  v_end     DATE := LAST_DAY(TRUNC(p_period_start, 'MM'));
  v_issue   DATE := LAST_DAY(TRUNC(p_period_start, 'MM')) + 1;   -- issued on the 1st of next month
BEGIN
  SELECT status, monthly_charge INTO v_status, v_amount
    FROM subscription WHERE subscription_id = p_subscription_id;

  IF v_status <> 'ACTIVE' THEN
    RAISE pkg_constants.e_not_active;
  END IF;

  apply_loyalty_discount(p_subscription_id, v_amount);   -- IN OUT call

  INSERT INTO invoice (subscription_id, invoice_number, period_start, period_end,
                       issue_date, due_date, amount, status)
  VALUES (p_subscription_id,
          'INV-' || TO_CHAR(v_start, 'YYYYMM') || '-' || LPAD(p_subscription_id, 6, '0'),
          v_start, v_end, v_issue, v_issue + pkg_constants.c_due_days, v_amount, 'UNPAID')
  RETURNING invoice_id INTO p_invoice_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Unknown subscription id: ' || p_subscription_id);
  WHEN pkg_constants.e_not_active THEN
    RAISE_APPLICATION_ERROR(-20005, 'Subscription ' || p_subscription_id || ' is not ACTIVE; no invoice created');
  WHEN DUP_VAL_ON_INDEX THEN
    RAISE_APPLICATION_ERROR(-20008, 'Subscription ' || p_subscription_id || ' already has an invoice for '
                                     || TO_CHAR(v_start, 'MON-YYYY'));
END generate_invoice;
/
SHOW ERRORS PROCEDURE generate_invoice
