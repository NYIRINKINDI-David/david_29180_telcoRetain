-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : plsql/analytics/14_running_total_churn_by_tenure.sql (SUM OVER running total)
-- Business question: In which months of a customer's life do most cancellations happen?
-- How to read the result: running_cancelled adds up cancellations month by month (running total); running_pct shows what share of all churn has happened by that tenure. If half of churn is reached in the first months, retention effort must focus on new customers.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL tests\results\14_running_total_churn.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
SELECT tenure_months, cancelled,
       SUM(cancelled) OVER (ORDER BY tenure_months ROWS UNBOUNDED PRECEDING) AS running_cancelled,
       ROUND(100 * SUM(cancelled) OVER (ORDER BY tenure_months ROWS UNBOUNDED PRECEDING)
                 / SUM(cancelled) OVER (), 1)                                 AS running_pct
  FROM (SELECT tenure_months, COUNT(*) AS cancelled
          FROM subscription WHERE status = 'CANCELLED'
         GROUP BY tenure_months)
 WHERE tenure_months <= 24
 ORDER BY tenure_months;
SPOOL OFF
