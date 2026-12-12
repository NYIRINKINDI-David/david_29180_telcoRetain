-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 01_pkg_constants.sql (Phase V)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : One place for values that may change (days, thresholds, discounts) and for the project's named exceptions and error codes. Spec only: no body needed.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_constants AS
  -- Business values (change here, not inside the code)
  c_due_days              CONSTANT PLS_INTEGER := 10;   -- invoice due N days after issue
  c_high_risk_threshold   CONSTANT NUMBER      := 70;   -- churn score that raises an alert
  c_batch_size            CONSTANT PLS_INTEGER := 500;  -- rows per BULK COLLECT fetch
  c_loyalty_months_1      CONSTANT PLS_INTEGER := 24;   -- 5% discount from 24 months
  c_loyalty_pct_1         CONSTANT NUMBER      := 5;
  c_loyalty_months_2      CONSTANT PLS_INTEGER := 48;   -- 10% discount from 48 months
  c_loyalty_pct_2         CONSTANT NUMBER      := 10;

  -- Named user-defined exceptions (codes -20001 .. -20010)
  e_unknown_customer      EXCEPTION;  PRAGMA EXCEPTION_INIT(e_unknown_customer,     -20001);
  e_overpayment           EXCEPTION;  PRAGMA EXCEPTION_INIT(e_overpayment,          -20002);
  e_invoice_already_paid  EXCEPTION;  PRAGMA EXCEPTION_INIT(e_invoice_already_paid, -20003);
  e_unpaid_balance        EXCEPTION;  PRAGMA EXCEPTION_INIT(e_unpaid_balance,       -20004);
  e_not_active            EXCEPTION;  PRAGMA EXCEPTION_INIT(e_not_active,           -20005);
  e_invalid_amount        EXCEPTION;  PRAGMA EXCEPTION_INIT(e_invalid_amount,       -20006);
  e_unknown_subscription  EXCEPTION;  PRAGMA EXCEPTION_INIT(e_unknown_subscription, -20007);
  e_duplicate_invoice     EXCEPTION;  PRAGMA EXCEPTION_INIT(e_duplicate_invoice,    -20008);
  e_unknown_invoice       EXCEPTION;  PRAGMA EXCEPTION_INIT(e_unknown_invoice,      -20009);
  e_duplicate_reference   EXCEPTION;  PRAGMA EXCEPTION_INIT(e_duplicate_reference,  -20010);
END pkg_constants;
/
SHOW ERRORS PACKAGE pkg_constants
