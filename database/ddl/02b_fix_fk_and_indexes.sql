-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 02b_fix_fk_and_indexes.sql (ONE-TIME FIX, Phase IV)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Adds the foreign keys and FK indexes that failed in the first run of 02/03 (comment after ";" made SQL*Plus join statements). Existing objects give ORA-02275 / ORA-00955: harmless.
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

ROLLBACK;
-- ===== FOREIGN KEYS (delete rules: see data_dictionary.md) =====
-- NO ACTION
ALTER TABLE subscription ADD CONSTRAINT fk_subscription_customer
  FOREIGN KEY (customer_id) REFERENCES customer (customer_id);
-- NO ACTION
ALTER TABLE subscription ADD CONSTRAINT fk_subscription_contract_type
  FOREIGN KEY (contract_type_id) REFERENCES contract_type (contract_type_id);
-- NO ACTION
ALTER TABLE subscription ADD CONSTRAINT fk_subscription_payment_method
  FOREIGN KEY (payment_method_id) REFERENCES payment_method (payment_method_id);
ALTER TABLE subscription ADD CONSTRAINT fk_subscription_service_plan
  FOREIGN KEY (service_plan_id) REFERENCES service_plan (service_plan_id) ON DELETE SET NULL;
ALTER TABLE subscription_add_on ADD CONSTRAINT fk_subscription_add_on_subscription
  FOREIGN KEY (subscription_id) REFERENCES subscription (subscription_id) ON DELETE CASCADE;
-- NO ACTION
ALTER TABLE subscription_add_on ADD CONSTRAINT fk_subscription_add_on_add_on_service
  FOREIGN KEY (add_on_id) REFERENCES add_on_service (add_on_id);
-- NO ACTION
ALTER TABLE invoice ADD CONSTRAINT fk_invoice_subscription
  FOREIGN KEY (subscription_id) REFERENCES subscription (subscription_id);
-- NO ACTION
ALTER TABLE payment ADD CONSTRAINT fk_payment_invoice
  FOREIGN KEY (invoice_id) REFERENCES invoice (invoice_id);
-- NO ACTION
ALTER TABLE payment ADD CONSTRAINT fk_payment_payment_method
  FOREIGN KEY (payment_method_id) REFERENCES payment_method (payment_method_id);
ALTER TABLE churn_alert ADD CONSTRAINT fk_churn_alert_subscription
  FOREIGN KEY (subscription_id) REFERENCES subscription (subscription_id) ON DELETE CASCADE;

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

PROMPT ===== Check: 10 foreign keys, all ENABLED / VALIDATED =====
COL constraint_name FORMAT A40
COL table_name FORMAT A22
SELECT constraint_name, table_name, status, validated
  FROM user_constraints WHERE constraint_type = 'R' ORDER BY table_name, constraint_name;
