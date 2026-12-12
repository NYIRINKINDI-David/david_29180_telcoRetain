-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 04_views.sql (Phase IV - Task 6)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Reporting view (READ ONLY), summary view (GROUP BY) and protected view (WITH CHECK OPTION).
-- ============================================================
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET ECHO ON
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';
ALTER SESSION SET NLS_DATE_FORMAT = 'DD-MON-YYYY';
SHOW USER
SHOW CON_NAME

-- 1. Reporting view: one readable row per subscription, joining 6 tables.
--    WITH READ ONLY: staff use it to look, never to change data through it.
CREATE OR REPLACE VIEW vw_subscription_details AS
SELECT s.subscription_id,
       c.customer_code,
       c.gender,
       c.is_senior,
       ct.contract_name,
       pm.method_name                    AS payment_method,
       NVL(sp.plan_name, 'No internet')  AS internet_plan,
       s.phone_service,
       s.tenure_months,
       s.monthly_charge,
       s.total_charges,
       s.status,
       (SELECT COUNT(*) FROM subscription_add_on sa
         WHERE sa.subscription_id = s.subscription_id) AS add_on_count
  FROM subscription s
  JOIN customer       c  ON c.customer_id        = s.customer_id
  JOIN contract_type  ct ON ct.contract_type_id  = s.contract_type_id
  JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
  LEFT JOIN service_plan sp ON sp.service_plan_id = s.service_plan_id
WITH READ ONLY CONSTRAINT ro_vw_subscription_details;

-- 2. Summary view: revenue and churn per contract type (GROUP BY)
CREATE OR REPLACE VIEW vw_revenue_by_contract AS
SELECT ct.contract_name,
       COUNT(*)                                              AS subscriptions,
       SUM(CASE WHEN s.status = 'ACTIVE'    THEN 1 ELSE 0 END) AS active_subs,
       SUM(CASE WHEN s.status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_subs,
       ROUND(100 * SUM(CASE WHEN s.status = 'CANCELLED' THEN 1 ELSE 0 END) / COUNT(*), 2) AS churn_pct,
       SUM(CASE WHEN s.status = 'ACTIVE' THEN s.monthly_charge ELSE 0 END) AS active_monthly_revenue,
       ROUND(AVG(s.tenure_months), 1)                        AS avg_tenure_months
  FROM subscription s
  JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id
 GROUP BY ct.contract_name;

-- 3. Protected view: only ACTIVE subscriptions, used by the billing process.
--    WITH CHECK OPTION: a change made through the view cannot create a row the
--    view would no longer show (e.g. setting status = 'CANCELLED' is rejected).
CREATE OR REPLACE VIEW vw_active_subscriptions AS
SELECT subscription_id, customer_id, contract_type_id, payment_method_id,
       service_plan_id, monthly_charge, tenure_months, status, start_date, end_date
  FROM subscription
 WHERE status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_subscriptions;

COL view_name FORMAT A30
SELECT view_name FROM user_views ORDER BY view_name;
