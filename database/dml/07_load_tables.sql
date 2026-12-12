-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 07_load_tables.sql (Phase IV - Task 9)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Moves cleaned staging data into the final tables: lookup (parent) tables first, then CUSTOMER, SUBSCRIPTION, SUBSCRIPTION_ADD_ON. One transaction: all or nothing.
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
SET ECHO OFF

DECLARE
  -- Snapshot date of the dataset: start_date = snapshot - tenure months
  c_snapshot CONSTANT DATE := DATE '2026-12-01';
BEGIN
  -- 1. Lookup tables (parents)
  INSERT INTO contract_type (contract_name, duration_months)
  SELECT DISTINCT contract,
         CASE contract WHEN 'Month-to-month' THEN 1 WHEN 'One year' THEN 12 WHEN 'Two year' THEN 24 END
    FROM stg_telco_raw;
  DBMS_OUTPUT.PUT_LINE('contract_type       : ' || SQL%ROWCOUNT);

  INSERT INTO payment_method (method_name, is_automatic)
  SELECT DISTINCT paymentmethod,
         CASE WHEN paymentmethod IN ('Bank transfer','Credit card') THEN 'Y' ELSE 'N' END
    FROM stg_telco_raw;
  DBMS_OUTPUT.PUT_LINE('payment_method      : ' || SQL%ROWCOUNT);

  INSERT INTO service_plan (plan_name)
  SELECT DISTINCT internetservice FROM stg_telco_raw WHERE internetservice IS NOT NULL;
  DBMS_OUTPUT.PUT_LINE('service_plan        : ' || SQL%ROWCOUNT);

  INSERT INTO add_on_service (add_on_name)
  SELECT 'OnlineSecurity'   FROM dual UNION ALL
  SELECT 'OnlineBackup'     FROM dual UNION ALL
  SELECT 'DeviceProtection' FROM dual UNION ALL
  SELECT 'TechSupport'      FROM dual UNION ALL
  SELECT 'StreamingTV'      FROM dual UNION ALL
  SELECT 'StreamingMovies'  FROM dual;
  DBMS_OUTPUT.PUT_LINE('add_on_service      : ' || SQL%ROWCOUNT);

  -- 2. CUSTOMER
  INSERT INTO customer (customer_code, gender, is_senior, has_partner, has_dependents)
  SELECT customerid, gender, seniorcitizen, partner, dependents FROM stg_telco_raw;
  DBMS_OUTPUT.PUT_LINE('customer            : ' || SQL%ROWCOUNT);

  -- 3. SUBSCRIPTION (one per customer; FKs found by joining the lookups by name)
  INSERT INTO subscription (customer_id, contract_type_id, payment_method_id, service_plan_id,
         phone_service, multiple_lines, paperless_billing, tenure_months, monthly_charge,
         total_charges, status, start_date, end_date)
  SELECT c.customer_id, ct.contract_type_id, pm.payment_method_id, sp.service_plan_id,
         st.phoneservice, st.multiplelines, st.paperlessbilling,
         TO_NUMBER(st.tenure), TO_NUMBER(st.monthlycharges), TO_NUMBER(st.totalcharges),
         CASE st.churn WHEN 'Yes' THEN 'CANCELLED' ELSE 'ACTIVE' END,
         ADD_MONTHS(c_snapshot, -TO_NUMBER(st.tenure)),
         CASE st.churn WHEN 'Yes' THEN c_snapshot END
    FROM stg_telco_raw st
    JOIN customer       c  ON c.customer_code  = st.customerid
    JOIN contract_type  ct ON ct.contract_name = st.contract
    JOIN payment_method pm ON pm.method_name   = st.paymentmethod
    LEFT JOIN service_plan sp ON sp.plan_name  = st.internetservice;
  DBMS_OUTPUT.PUT_LINE('subscription        : ' || SQL%ROWCOUNT);

  -- 4. SUBSCRIPTION_ADD_ON: one row per add-on the customer has ("Y" only)
  INSERT INTO subscription_add_on (subscription_id, add_on_id)
  SELECT s.subscription_id, a.add_on_id
    FROM (SELECT customerid, add_on_name, has_it
            FROM stg_telco_raw
         UNPIVOT (has_it FOR add_on_name IN (
                  onlinesecurity   AS 'OnlineSecurity',
                  onlinebackup     AS 'OnlineBackup',
                  deviceprotection AS 'DeviceProtection',
                  techsupport      AS 'TechSupport',
                  streamingtv      AS 'StreamingTV',
                  streamingmovies  AS 'StreamingMovies'))) u
    JOIN customer       c ON c.customer_code = u.customerid
    JOIN subscription   s ON s.customer_id   = c.customer_id
    JOIN add_on_service a ON a.add_on_name   = u.add_on_name
   WHERE u.has_it = 'Y';
  DBMS_OUTPUT.PUT_LINE('subscription_add_on : ' || SQL%ROWCOUNT);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Load committed.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Load FAILED and was rolled back: ' || SQLERRM);
    RAISE;
END;
/

-- Fresh statistics so the optimizer uses the indexes well
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(USER);

PROMPT Expected: contract_type 3, payment_method 4, service_plan 2, add_on_service 6,
PROMPT           customer 7043, subscription 7043, subscription_add_on 14353
SET ECHO ON
