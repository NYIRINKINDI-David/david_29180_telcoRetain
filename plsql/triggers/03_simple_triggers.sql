-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : plsql/triggers/03_simple_triggers.sql (Phase VI - Task 3)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : One simple BEFORE statement trigger per protected table. Each calls pkg_dml_rule.check_dml once per statement: it logs the attempt and blocks it on weekdays and holidays.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME

CREATE OR REPLACE TRIGGER trg_customer_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON customer
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('CUSTOMER', v_action);
END trg_customer_dml_rule;
/
SHOW ERRORS TRIGGER trg_customer_dml_rule

CREATE OR REPLACE TRIGGER trg_invoice_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON invoice
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('INVOICE', v_action);
END trg_invoice_dml_rule;
/
SHOW ERRORS TRIGGER trg_invoice_dml_rule

CREATE OR REPLACE TRIGGER trg_payment_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON payment
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('PAYMENT', v_action);
END trg_payment_dml_rule;
/
SHOW ERRORS TRIGGER trg_payment_dml_rule

CREATE OR REPLACE TRIGGER trg_churn_alert_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON churn_alert
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('CHURN_ALERT', v_action);
END trg_churn_alert_dml_rule;
/
SHOW ERRORS TRIGGER trg_churn_alert_dml_rule

CREATE OR REPLACE TRIGGER trg_subscription_add_on_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON subscription_add_on
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('SUBSCRIPTION_ADD_ON', v_action);
END trg_subscription_add_on_dml_rule;
/
SHOW ERRORS TRIGGER trg_subscription_add_on_dml_rule

CREATE OR REPLACE TRIGGER trg_contract_type_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON contract_type
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('CONTRACT_TYPE', v_action);
END trg_contract_type_dml_rule;
/
SHOW ERRORS TRIGGER trg_contract_type_dml_rule

CREATE OR REPLACE TRIGGER trg_payment_method_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON payment_method
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('PAYMENT_METHOD', v_action);
END trg_payment_method_dml_rule;
/
SHOW ERRORS TRIGGER trg_payment_method_dml_rule

CREATE OR REPLACE TRIGGER trg_service_plan_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON service_plan
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('SERVICE_PLAN', v_action);
END trg_service_plan_dml_rule;
/
SHOW ERRORS TRIGGER trg_service_plan_dml_rule

CREATE OR REPLACE TRIGGER trg_add_on_service_dml_rule
  BEFORE INSERT OR UPDATE OR DELETE ON add_on_service
DECLARE
  v_action VARCHAR2(10);
BEGIN
  v_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
  pkg_dml_rule.check_dml('ADD_ON_SERVICE', v_action);
END trg_add_on_service_dml_rule;
/
SHOW ERRORS TRIGGER trg_add_on_service_dml_rule
