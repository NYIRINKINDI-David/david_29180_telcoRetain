-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : tests/01_setup_billing_data.sql
-- Run as  : david_admin, from the Phase 5 folder
-- Purpose : Generates the simulated billing data the project needs (invoices are not in the dataset): bills Nov and Dec 2026, records payments for most November invoices (full, half or none), marks late invoices OVERDUE and raises churn alerts. Safe to run twice.
-- ============================================================
SET LINESIZE 250
SET PAGESIZE 200
SET SERVEROUTPUT ON SIZE UNLIMITED
SET FEEDBACK ON
SPOOL tests\results\01_setup_billing_data.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS run_by FROM dual;
DECLARE
  v_created PLS_INTEGER; v_skipped PLS_INTEGER; v_failed PLS_INTEGER;
  v_left    invoice.amount%TYPE;
  v_paid    PLS_INTEGER := 0;
  v_overdue PLS_INTEGER;
  v_alerts  PLS_INTEGER;
BEGIN
  pkg_billing.run_monthly_billing(DATE '2026-11-01', v_created, v_skipped, v_failed);
  DBMS_OUTPUT.PUT_LINE('NOV-2026 invoices: created ' || v_created || ', skipped ' || v_skipped || ', failed ' || v_failed);
  pkg_billing.run_monthly_billing(DATE '2026-12-01', v_created, v_skipped, v_failed);
  DBMS_OUTPUT.PUT_LINE('DEC-2026 invoices: created ' || v_created || ', skipped ' || v_skipped || ', failed ' || v_failed);

  -- Simulated payments for November: MOD(id,4)=0 pays nothing, =1 pays half, others pay in full
  FOR r IN (SELECT i.invoice_id, i.amount, i.subscription_id, s.payment_method_id
              FROM invoice i JOIN subscription s ON s.subscription_id = i.subscription_id
             WHERE i.period_start = DATE '2026-11-01'
               AND i.status <> 'PAID'
               AND MOD(i.subscription_id, 4) <> 0
               AND NOT EXISTS (SELECT 1 FROM payment p WHERE p.invoice_id = i.invoice_id))
  LOOP
    record_payment(r.invoice_id,
                   CASE WHEN MOD(r.subscription_id, 4) = 1 THEN ROUND(r.amount / 2, 2) ELSE r.amount END,
                   r.payment_method_id, 'SIM-' || r.invoice_id, v_left);
    v_paid := v_paid + 1;
  END LOOP;
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Payments recorded: ' || v_paid);

  pkg_billing.mark_overdue(TRUNC(SYSDATE), v_overdue);
  DBMS_OUTPUT.PUT_LINE('Invoices marked OVERDUE: ' || v_overdue);

  pkg_churn.flag_high_risk(p_alerts => v_alerts);
  DBMS_OUTPUT.PUT_LINE('Churn alerts created: ' || v_alerts);
END;
/

PROMPT ===== Resulting data =====
COL billing_month FORMAT A13
SELECT TO_CHAR(period_start, 'MON-YYYY') AS billing_month, status, COUNT(*) AS invoices, SUM(amount) AS amount
  FROM invoice GROUP BY period_start, status ORDER BY period_start, status;
SELECT COUNT(*) AS payments, SUM(amount) AS paid_total FROM payment;
SELECT status, COUNT(*) AS alerts, ROUND(AVG(risk_score), 1) AS avg_score FROM churn_alert GROUP BY status;
SPOOL OFF
