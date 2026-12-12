-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : plsql/analytics/16_payment_method_share.sql (RATIO_TO_REPORT + AVG OVER)
-- Business question: Which payment methods bring most revenue, and how does each method's churn compare with the company average?
-- How to read the result: revenue_share_pct is each method's share of all active revenue; churn_vs_avg > 0 means that method's customers leave more than average, so moving them to automatic payment is a retention action.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL tests\results\16_payment_method_share.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL method_name FORMAT A18
SELECT method_name, active_revenue,
       ROUND(100 * RATIO_TO_REPORT(active_revenue) OVER (), 1) AS revenue_share_pct,
       churn_pct,
       ROUND(churn_pct - AVG(churn_pct) OVER (), 1)            AS churn_vs_avg
  FROM (SELECT pm.method_name,
               SUM(CASE WHEN s.status = 'ACTIVE' THEN s.monthly_charge ELSE 0 END) AS active_revenue,
               ROUND(100 * AVG(CASE WHEN s.status = 'CANCELLED' THEN 1 ELSE 0 END), 1) AS churn_pct
          FROM subscription s JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
         GROUP BY pm.method_name)
 ORDER BY active_revenue DESC;
SPOOL OFF
