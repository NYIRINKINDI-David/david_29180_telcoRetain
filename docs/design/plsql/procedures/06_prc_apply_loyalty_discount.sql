-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 06_prc_apply_loyalty_discount.sql (Phase V - IN OUT procedure)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Takes an amount IN, returns the discounted amount OUT in the same parameter (IN OUT): 5% from 24 months tenure, 10% from 48 months.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE apply_loyalty_discount (
  p_subscription_id IN     subscription.subscription_id%TYPE,
  p_amount          IN OUT invoice.amount%TYPE
)
IS
  v_tenure subscription.tenure_months%TYPE;
  v_pct    NUMBER := 0;
BEGIN
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE pkg_constants.e_invalid_amount;
  END IF;

  SELECT tenure_months INTO v_tenure FROM subscription WHERE subscription_id = p_subscription_id;

  IF v_tenure >= pkg_constants.c_loyalty_months_2 THEN
    v_pct := pkg_constants.c_loyalty_pct_2;
  ELSIF v_tenure >= pkg_constants.c_loyalty_months_1 THEN
    v_pct := pkg_constants.c_loyalty_pct_1;
  END IF;

  p_amount := ROUND(p_amount * (1 - v_pct / 100), 2);
EXCEPTION
  WHEN pkg_constants.e_invalid_amount THEN
    RAISE_APPLICATION_ERROR(-20006, 'Amount must be greater than 0 (got ' || NVL(TO_CHAR(p_amount), 'NULL') || ')');
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Unknown subscription id: ' || p_subscription_id);
END apply_loyalty_discount;
/
SHOW ERRORS PROCEDURE apply_loyalty_discount
