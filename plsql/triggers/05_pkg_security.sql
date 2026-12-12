-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : plsql/triggers/05_pkg_security.sql (Phase VI - Task 6)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Dynamic SQL written safely: user input is passed as a BIND VARIABLE (never glued into the SQL text), and table names are checked with DBMS_ASSERT plus a whitelist.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_security AS
  -- How many customers have a code starting with p_prefix (search box in the app)
  FUNCTION count_customers_by_prefix (p_prefix IN VARCHAR2) RETURN NUMBER;
  -- Row count of one project table (admin report); only whitelisted names accepted
  FUNCTION count_rows (p_table_name IN VARCHAR2) RETURN NUMBER;
END pkg_security;
/
SHOW ERRORS PACKAGE pkg_security

CREATE OR REPLACE PACKAGE BODY pkg_security AS

  FUNCTION count_customers_by_prefix (p_prefix IN VARCHAR2) RETURN NUMBER IS
    v_count NUMBER;
  BEGIN
    -- :prefix is a bind variable: whatever the user types is treated as DATA, never as SQL
    EXECUTE IMMEDIATE
      'SELECT COUNT(*) FROM customer WHERE customer_code LIKE :prefix || ''%'''
      INTO v_count
      USING p_prefix;
    RETURN v_count;
  END count_customers_by_prefix;

  FUNCTION count_rows (p_table_name IN VARCHAR2) RETURN NUMBER IS
    v_name  VARCHAR2(128);
    v_count NUMBER;
  BEGIN
    -- 1. must be a simple SQL name (no spaces, quotes, semicolons): else ORA-44003
    v_name := UPPER(DBMS_ASSERT.SIMPLE_SQL_NAME(p_table_name));
    -- 2. must be one of OUR tables (whitelist)
    IF v_name NOT IN ('CUSTOMER','SUBSCRIPTION','SUBSCRIPTION_ADD_ON','INVOICE','PAYMENT',
                      'CHURN_ALERT','AUDIT_LOG','HOLIDAYS','CONTRACT_TYPE','PAYMENT_METHOD',
                      'SERVICE_PLAN','ADD_ON_SERVICE') THEN
      RAISE_APPLICATION_ERROR(-20102, 'Table ' || v_name || ' is not allowed in this report');
    END IF;
    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || DBMS_ASSERT.ENQUOTE_NAME(v_name) INTO v_count;
    RETURN v_count;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE = -44003 THEN
        RAISE_APPLICATION_ERROR(-20103, 'Rejected: "' || p_table_name || '" is not a valid table name');
      END IF;
      RAISE;
  END count_rows;

END pkg_security;
/
SHOW ERRORS PACKAGE BODY pkg_security
