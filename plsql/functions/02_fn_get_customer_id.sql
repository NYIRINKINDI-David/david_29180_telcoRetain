-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 02_fn_get_customer_id.sql (Phase V - LOOKUP function)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Returns the customer_id for a customer code. Called by procedures and by the app (Phase VII). Unknown code -> ORA-20001.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE FUNCTION get_customer_id (
  p_customer_code IN customer.customer_code%TYPE
) RETURN customer.customer_id%TYPE
IS
  v_customer_id customer.customer_id%TYPE;
BEGIN
  SELECT customer_id
    INTO v_customer_id
    FROM customer
   WHERE UPPER(customer_code) = UPPER(TRIM(p_customer_code));   -- uses idx_customer_code_upper
  RETURN v_customer_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001, 'Unknown customer code: ' || p_customer_code);
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20999, 'get_customer_id failed: ' || SQLERRM);
END get_customer_id;
/
SHOW ERRORS FUNCTION get_customer_id
