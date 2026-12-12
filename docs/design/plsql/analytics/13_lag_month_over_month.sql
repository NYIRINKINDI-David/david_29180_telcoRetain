-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : plsql/analytics/13_lag_month_over_month.sql (LAG)
-- Business question: How did total billed and total collected change from one month to the next?
-- How to read the result: change_vs_prev compares each month with the previous one (LAG). A drop in billed revenue means active customers are being lost; a low collected share means payment follow-up is needed.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL tests\results\13_lag_month_over_month.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL billing_month FORMAT A13
SELECT billing_month, invoices, total_billed, total_collected,
       LAG(total_billed) OVER (ORDER BY period_start)                 AS prev_billed,
       total_billed - LAG(total_billed) OVER (ORDER BY period_start)  AS change_vs_prev,
       ROUND(100 * total_collected / NULLIF(total_billed, 0), 1)      AS collected_pct
  FROM (SELECT i.period_start, TO_CHAR(i.period_start, 'MON-YYYY') AS billing_month,
               COUNT(*) AS invoices, SUM(i.amount) AS total_billed,
               NVL(SUM(p.paid), 0) AS total_collected
          FROM invoice i
          LEFT JOIN (SELECT invoice_id, SUM(amount) AS paid FROM payment GROUP BY invoice_id) p
                 ON p.invoice_id = i.invoice_id
         GROUP BY i.period_start)
 ORDER BY period_start;
SPOOL OFF
