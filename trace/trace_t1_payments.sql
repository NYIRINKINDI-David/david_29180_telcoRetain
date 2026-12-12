-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : trace/trace_t1_payments.sql (Phase VI - Task 5)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : TRANSACTION 1 traced: an employee records 100 payments one at a time with record_payment (row-by-row DML, triggers fire for every statement). Rolled back at the end so the data is unchanged.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
-- Use a weekend test date so the trace also works if run on a weekday (rule would deny the payments)
EXEC pkg_dml_rule.set_test_date(DATE '2026-12-19')
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TELCO_T1';
ALTER SESSION SET TIMED_STATISTICS = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

DECLARE
  v_left invoice.amount%TYPE;
  v_n    PLS_INTEGER := 0;
BEGIN
  FOR r IN (SELECT i.invoice_id, i.amount, s.payment_method_id
              FROM invoice i JOIN subscription s ON s.subscription_id = i.subscription_id
             WHERE i.status IN ('UNPAID', 'OVERDUE')
               AND NOT EXISTS (SELECT 1 FROM payment p WHERE p.invoice_id = i.invoice_id)
             ORDER BY i.invoice_id FETCH FIRST 100 ROWS ONLY) LOOP
    record_payment(r.invoice_id, r.amount, r.payment_method_id, 'TRACE-T1-' || r.invoice_id, v_left);
    v_n := v_n + 1;
  END LOOP;
  DBMS_OUTPUT.PUT_LINE('T1 payments recorded: ' || v_n);
  ROLLBACK;
END;
/

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
EXEC pkg_dml_rule.clear_test_date
PROMPT ===== Trace file of this session (copy this path for TKPROF) =====
COL value FORMAT A120
SELECT value FROM v$diag_info WHERE name = 'Default Trace File';
