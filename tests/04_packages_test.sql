-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/04_packages_test.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Tests pkg_billing and pkg_churn, including that a PRIVATE subprogram cannot be called from outside.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\04_packages_test.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  v_created PLS_INTEGER; v_skipped PLS_INTEGER; v_failed PLS_INTEGER;
  v_alerts  PLS_INTEGER;
  v_active  PLS_INTEGER;
  v_txt     VARCHAR2(300);
  PROCEDURE chk (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_id, 6) || RPAD(p_desc, 52) || ' | expected: ' || RPAD(NVL(p_expected, 'NULL'), 20)
      || ' | actual: ' || RPAD(NVL(p_actual, 'NULL'), 20) || ' | '
      || CASE WHEN NVL(p_expected, '~') = NVL(p_actual, '~') THEN 'PASS' ELSE 'FAIL' END);
  END chk;
BEGIN
  SELECT COUNT(*) INTO v_active FROM subscription WHERE status = 'ACTIVE';

  DBMS_OUTPUT.PUT_LINE('--- pkg_billing.run_monthly_billing (explicit cursor) ---');
  pkg_billing.run_monthly_billing(DATE '2026-11-01', v_created, v_skipped, v_failed);
  chk('K1.1', 'edge: re-run Nov -> nothing created', '0', TO_CHAR(v_created));
  chk('K1.2', 'edge: re-run Nov -> every active sub skipped', TO_CHAR(v_active), TO_CHAR(v_skipped));
  BEGIN
    pkg_billing.run_monthly_billing(NULL, v_created, v_skipped, v_failed);
    chk('K1.3', 'invalid: NULL period', 'ORA-20011', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('K1.3', 'invalid: NULL period', 'ORA-20011', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- pkg_churn.flag_high_risk (BULK COLLECT + FORALL) ---');
  pkg_churn.flag_high_risk(p_alerts => v_alerts);
  chk('K2.1', 'edge: re-run -> no duplicate OPEN alerts', '0', TO_CHAR(v_alerts));
  BEGIN
    pkg_churn.flag_high_risk(150, v_alerts);
    chk('K2.2', 'invalid: threshold 150', 'ORA-20012', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('K2.2', 'invalid: threshold 150', 'ORA-20012', 'ORA' || SQLCODE);
  END;

  DBMS_OUTPUT.PUT_LINE('--- pkg_churn.risk_band ---');
  chk('K3.1', 'normal: 85', 'HIGH', pkg_churn.risk_band(85));
  chk('K3.2', 'edge: exactly 70', 'HIGH', pkg_churn.risk_band(70));
  chk('K3.3', 'edge: 69', 'MEDIUM', pkg_churn.risk_band(69));
  chk('K3.4', 'edge: 39', 'LOW', pkg_churn.risk_band(39));
  chk('K3.5', 'invalid: NULL', 'UNKNOWN', pkg_churn.risk_band(NULL));

  DBMS_OUTPUT.PUT_LINE('--- pkg_billing.get_customer_summary ---');
  v_txt := pkg_billing.get_customer_summary('7590-VHVEG');
  chk('K4.1', 'normal: summary starts with code + status', '7590-VHVEG | ACTIVE', SUBSTR(v_txt, 1, 19));
  DBMS_OUTPUT.PUT_LINE('      ' || v_txt);
  BEGIN
    v_txt := pkg_billing.get_customer_summary('0000-XXXXX');
    chk('K4.2', 'invalid: unknown customer', 'ORA-20001', 'no error');
  EXCEPTION WHEN OTHERS THEN chk('K4.2', 'invalid: unknown customer', 'ORA-20001', 'ORA' || SQLCODE);
  END;
END;
/

PROMPT ===== K5 - PRIVATE subprogram: calling pkg_billing.log_line from outside must FAIL (expect PLS-00302) =====
BEGIN
  pkg_billing.log_line('hello');
END;
/
SPOOL OFF
