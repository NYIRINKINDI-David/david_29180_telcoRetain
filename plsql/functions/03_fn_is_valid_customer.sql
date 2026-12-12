-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 03_fn_is_valid_customer.sql (Phase V - VALIDATION function)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Returns 'Y' if the code has the right format AND exists with an ACTIVE subscription, else 'N'. Returns Y/N (not BOOLEAN) so it can be used in SQL.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE FUNCTION is_valid_customer (
  p_customer_code IN customer.customer_code%TYPE
) RETURN VARCHAR2
IS
  v_count PLS_INTEGER;
BEGIN
  IF p_customer_code IS NULL
     OR NOT REGEXP_LIKE(UPPER(TRIM(p_customer_code)), '^[0-9]{4}-[A-Z]{5}$') THEN
    RETURN 'N';
  END IF;

  SELECT COUNT(*)
    INTO v_count
    FROM customer c
    JOIN subscription s ON s.customer_id = c.customer_id
   WHERE UPPER(c.customer_code) = UPPER(TRIM(p_customer_code))
     AND s.status = 'ACTIVE';

  RETURN CASE WHEN v_count > 0 THEN 'Y' ELSE 'N' END;
EXCEPTION
  WHEN VALUE_ERROR THEN          -- e.g. a code longer than the column
    RETURN 'N';
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20999, 'is_valid_customer failed: ' || SQLERRM);
END is_valid_customer;
/
SHOW ERRORS FUNCTION is_valid_customer
