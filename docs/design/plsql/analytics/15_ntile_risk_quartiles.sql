-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : plsql/analytics/15_ntile_risk_quartiles.sql (NTILE)
-- Business question: If we split ACTIVE customers into 4 equal groups by churn-risk score, how much monthly revenue sits in the riskiest group?
-- How to read the result: Quartile 4 = the 25% most at-risk customers. Its revenue is the money the retention team can save by acting on alerts.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL tests\results\15_ntile_risk_quartiles.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
SELECT risk_quartile, COUNT(*) AS customers, MIN(score) AS min_score, MAX(score) AS max_score,
       SUM(monthly_charge) AS monthly_revenue
  FROM (SELECT monthly_charge, score,
               NTILE(4) OVER (ORDER BY score) AS risk_quartile
          FROM (SELECT s.monthly_charge, calc_churn_risk(s.subscription_id) AS score
                  FROM subscription s WHERE s.status = 'ACTIVE'))
 GROUP BY risk_quartile
 ORDER BY risk_quartile;
SPOOL OFF
