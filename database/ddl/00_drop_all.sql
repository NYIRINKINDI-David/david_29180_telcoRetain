-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 00_drop_all.sql (OPTIONAL - only to start Phase IV again from zero)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Drops all Phase IV objects so the scripts can be re-run cleanly.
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
-- Children first, then parents. Errors "table or view does not exist" are fine.
DROP VIEW vw_subscription_details;
DROP VIEW vw_revenue_by_contract;
DROP VIEW vw_active_subscriptions;
DROP TABLE payment            PURGE;
DROP TABLE invoice            PURGE;
DROP TABLE churn_alert        PURGE;
DROP TABLE subscription_add_on PURGE;
DROP TABLE subscription       PURGE;
DROP TABLE customer           PURGE;
DROP TABLE add_on_service     PURGE;
DROP TABLE service_plan       PURGE;
DROP TABLE payment_method     PURGE;
DROP TABLE contract_type      PURGE;
DROP TABLE audit_log          PURGE;
DROP TABLE stg_telco_raw      PURGE;
