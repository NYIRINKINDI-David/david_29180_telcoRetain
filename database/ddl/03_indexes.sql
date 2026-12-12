-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 03_indexes.sql (Phase IV - Task 5)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Indexes every foreign key column plus search columns; all in tablespace telcoretain_idx.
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

-- Foreign-key indexes (Oracle does not create these automatically)
-- customer -> subscriptions join
CREATE INDEX idx_subscription_customer_id       ON subscription (customer_id)       TABLESPACE telcoretain_idx;
-- join to contract_type, avoids table lock on parent delete
CREATE INDEX idx_subscription_contract_type_id  ON subscription (contract_type_id)  TABLESPACE telcoretain_idx;
-- join to payment_method
CREATE INDEX idx_subscription_payment_method_id ON subscription (payment_method_id) TABLESPACE telcoretain_idx;
-- needed for fast ON DELETE SET NULL
CREATE INDEX idx_subscription_service_plan_id   ON subscription (service_plan_id)   TABLESPACE telcoretain_idx;
-- "who has add-on X"; subscription_id is covered by the PK
CREATE INDEX idx_subscription_add_on_add_on_id  ON subscription_add_on (add_on_id)  TABLESPACE telcoretain_idx;
-- sum payments per invoice
CREATE INDEX idx_payment_invoice_id             ON payment (invoice_id)             TABLESPACE telcoretain_idx;
-- join to payment_method
CREATE INDEX idx_payment_payment_method_id      ON payment (payment_method_id)      TABLESPACE telcoretain_idx;
-- needed for fast ON DELETE CASCADE
CREATE INDEX idx_churn_alert_subscription_id    ON churn_alert (subscription_id)    TABLESPACE telcoretain_idx;
-- invoice.subscription_id is already the leading column of uq_invoice_subscription_period

-- Composite index: the monthly billing loop and churn job read ACTIVE subscriptions by contract
CREATE INDEX idx_subscription_status_contract   ON subscription (status, contract_type_id) TABLESPACE telcoretain_idx;
-- Composite index: find UNPAID / OVERDUE invoices by due date
CREATE INDEX idx_invoice_status_due_date        ON invoice (status, due_date)        TABLESPACE telcoretain_idx;
-- Function-based index: case-insensitive search by customer code (used by the app and support staff)
CREATE INDEX idx_customer_code_upper            ON customer (UPPER(customer_code))   TABLESPACE telcoretain_idx;

COL index_name FORMAT A38
COL table_name FORMAT A20
COL tablespace_name FORMAT A16
SELECT index_name, table_name, uniqueness, tablespace_name
  FROM user_indexes ORDER BY table_name, index_name;
