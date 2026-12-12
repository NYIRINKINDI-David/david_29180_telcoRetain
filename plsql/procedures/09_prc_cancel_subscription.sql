-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 09_prc_cancel_subscription.sql (Phase V - IN and OUT procedure)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Cancels a subscription only when nothing is owed (business rule from Phase 0), closes its open churn alerts, returns a message (OUT). No COMMIT.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PROCEDURE cancel_subscription (
  p_subscription_id IN  subscription.subscription_id%TYPE,
  p_message         OUT VARCHAR2
)
IS
  v_status  subscription.status%TYPE;
  v_balance NUMBER;
BEGIN
  SELECT status INTO v_status FROM subscription WHERE subscription_id = p_subscription_id;

  IF v_status <> 'ACTIVE' THEN
    RAISE pkg_constants.e_not_active;
  END IF;

  v_balance := get_balance(p_subscription_id);
  IF v_balance > 0 THEN
    RAISE pkg_constants.e_unpaid_balance;
  END IF;

  UPDATE subscription
     SET status = 'CANCELLED',
         end_date = GREATEST(TRUNC(SYSDATE), start_date)
   WHERE subscription_id = p_subscription_id;

  UPDATE churn_alert SET status = 'LOST', outcome = 'Subscription cancelled'
   WHERE subscription_id = p_subscription_id AND status = 'OPEN';

  p_message := 'Subscription ' || p_subscription_id || ' cancelled; '
               || SQL%ROWCOUNT || ' open alert(s) closed as LOST';
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Unknown subscription id: ' || p_subscription_id);
  WHEN pkg_constants.e_not_active THEN
    RAISE_APPLICATION_ERROR(-20005, 'Subscription ' || p_subscription_id || ' is already ' || v_status);
  WHEN pkg_constants.e_unpaid_balance THEN
    RAISE_APPLICATION_ERROR(-20004, 'Cannot cancel subscription ' || p_subscription_id
                                     || ': unpaid balance of ' || TO_CHAR(v_balance, 'FM999990.00'));
END cancel_subscription;
/
SHOW ERRORS PROCEDURE cancel_subscription
