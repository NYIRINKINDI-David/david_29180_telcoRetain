-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 04_fn_get_balance.sql (Phase V - CALCULATION function)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Unpaid balance of a subscription = total invoiced - total paid. Used by cancel_subscription, calc_churn_risk and the trigger in Phase VI.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE FUNCTION get_balance (
  p_subscription_id IN subscription.subscription_id%TYPE
) RETURN NUMBER
IS
  v_exists  PLS_INTEGER;
  v_billed  invoice.amount%TYPE;
  v_paid    payment.amount%TYPE;
BEGIN
  SELECT COUNT(*) INTO v_exists FROM subscription WHERE subscription_id = p_subscription_id;
  IF v_exists = 0 THEN
    RAISE pkg_constants.e_unknown_subscription;
  END IF;

  SELECT NVL(SUM(amount), 0) INTO v_billed
    FROM invoice WHERE subscription_id = p_subscription_id;

  SELECT NVL(SUM(p.amount), 0) INTO v_paid
    FROM payment p JOIN invoice i ON i.invoice_id = p.invoice_id
   WHERE i.subscription_id = p_subscription_id;

  RETURN v_billed - v_paid;
EXCEPTION
  WHEN pkg_constants.e_unknown_subscription THEN
    RAISE_APPLICATION_ERROR(-20007, 'Unknown subscription id: ' || p_subscription_id);
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20999, 'get_balance failed: ' || SQLERRM);
END get_balance;
/
SHOW ERRORS FUNCTION get_balance
