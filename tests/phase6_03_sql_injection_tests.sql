-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/phase6_03_sql_injection_tests.sql (run as david_admin)
-- Purpose : Shows an UNSAFE concatenated query being tricked, then the SAFE bind-variable version returning the correct result, and DBMS_ASSERT rejecting an injected table name.
-- ============================================================
SET LINESIZE 220
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SPOOL tests\results\phase6_03_sql_injection_tests.txt
SELECT TO_CHAR(SYSDATE,'DY DD-MON-YYYY HH24:MI:SS','NLS_DATE_LANGUAGE=ENGLISH') AS run_time,
       SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  c_attack CONSTANT VARCHAR2(100) := 'X'' OR ''1''=''1'' --';  -- what an attacker types: X' OR '1'='1' --
  v_unsafe NUMBER;
  v_safe   NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('Input typed by the attacker : ' || c_attack);

  -- UNSAFE (demo only, never used in the system): input glued into the SQL text
  EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM customer WHERE customer_code LIKE ''' || c_attack || '%'''
    INTO v_unsafe;
  DBMS_OUTPUT.PUT_LINE('UNSAFE concatenation returns: ' || v_unsafe || ' rows  <-- injection worked: every customer leaked');

  -- SAFE: the real function uses a bind variable
  v_safe := pkg_security.count_customers_by_prefix(c_attack);
  DBMS_OUTPUT.PUT_LINE('SAFE bind variable returns : ' || v_safe || ' rows  <-- input treated as text, attack failed');

  DBMS_OUTPUT.PUT_LINE('Normal use, prefix 7590    : ' || pkg_security.count_customers_by_prefix('7590') || ' row(s)');
END;
/

PROMPT ===== Injected table name must be rejected (expect ORA-20103) =====
SELECT pkg_security.count_rows('customer; DROP TABLE payment') FROM dual;
PROMPT ===== Valid but not whitelisted table (expect ORA-20102) =====
SELECT pkg_security.count_rows('STG_TELCO_RAW') FROM dual;
PROMPT ===== Normal use =====
SELECT pkg_security.count_rows('customer') AS customer_rows FROM dual;
SPOOL OFF
