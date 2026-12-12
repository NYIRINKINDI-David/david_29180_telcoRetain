-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script  : plsql/analytics/12_rank_top_payers.sql (RANK / DENSE_RANK)
-- Business question: Who are the 5 highest-paying ACTIVE customers in each contract type?
-- How to read the result: Rank 1 = biggest monthly charge in that contract. Retention staff protect these customers first because losing them costs the most revenue.
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET FEEDBACK ON
SPOOL tests\results\12_rank_top_payers.txt
SELECT TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS') AS run_time, SYS_CONTEXT('USERENV','CON_NAME') AS pdb FROM dual;
COL contract_name FORMAT A15
COL customer_code FORMAT A12
SELECT contract_name, customer_code, monthly_charge, tenure_months, rnk
  FROM (SELECT ct.contract_name, c.customer_code, s.monthly_charge, s.tenure_months,
               RANK() OVER (PARTITION BY ct.contract_name ORDER BY s.monthly_charge DESC) AS rnk
          FROM subscription s
          JOIN customer c       ON c.customer_id = s.customer_id
          JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id
         WHERE s.status = 'ACTIVE')
 WHERE rnk <= 5
 ORDER BY contract_name, rnk;
SPOOL OFF
