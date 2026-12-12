-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 02_constraints.sql (Phase IV - Tasks 3 and 4)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Adds named PRIMARY KEY, UNIQUE, FOREIGN KEY (with delete rules) and CHECK constraints. Key indexes go to telcoretain_idx.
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

-- ===== PRIMARY KEYS =====
ALTER TABLE contract_type  ADD CONSTRAINT pk_contract_type  PRIMARY KEY (contract_type_id)  USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE payment_method ADD CONSTRAINT pk_payment_method PRIMARY KEY (payment_method_id) USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE service_plan   ADD CONSTRAINT pk_service_plan   PRIMARY KEY (service_plan_id)   USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE add_on_service ADD CONSTRAINT pk_add_on_service PRIMARY KEY (add_on_id)         USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE customer       ADD CONSTRAINT pk_customer       PRIMARY KEY (customer_id)       USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE subscription   ADD CONSTRAINT pk_subscription   PRIMARY KEY (subscription_id)   USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE subscription_add_on ADD CONSTRAINT pk_subscription_add_on PRIMARY KEY (subscription_id, add_on_id) USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE invoice        ADD CONSTRAINT pk_invoice        PRIMARY KEY (invoice_id)        USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE payment        ADD CONSTRAINT pk_payment        PRIMARY KEY (payment_id)        USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE churn_alert    ADD CONSTRAINT pk_churn_alert    PRIMARY KEY (alert_id)          USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE audit_log      ADD CONSTRAINT pk_audit_log      PRIMARY KEY (audit_id)          USING INDEX TABLESPACE telcoretain_idx;

-- ===== UNIQUE =====
ALTER TABLE contract_type  ADD CONSTRAINT uq_contract_type_name  UNIQUE (contract_name)  USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE payment_method ADD CONSTRAINT uq_payment_method_name UNIQUE (method_name)    USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE service_plan   ADD CONSTRAINT uq_service_plan_name   UNIQUE (plan_name)      USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE add_on_service ADD CONSTRAINT uq_add_on_service_name UNIQUE (add_on_name)    USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE customer       ADD CONSTRAINT uq_customer_code       UNIQUE (customer_code)  USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE invoice        ADD CONSTRAINT uq_invoice_number      UNIQUE (invoice_number) USING INDEX TABLESPACE telcoretain_idx;
-- one invoice per subscription per billing period (stops double billing)
ALTER TABLE invoice        ADD CONSTRAINT uq_invoice_subscription_period UNIQUE (subscription_id, period_start) USING INDEX TABLESPACE telcoretain_idx;
ALTER TABLE payment        ADD CONSTRAINT uq_payment_reference   UNIQUE (reference)      USING INDEX TABLESPACE telcoretain_idx;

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

-- ===== CHECK =====
ALTER TABLE contract_type  ADD CONSTRAINT ck_contract_type_duration CHECK (duration_months > 0);
ALTER TABLE payment_method ADD CONSTRAINT ck_payment_method_is_automatic CHECK (is_automatic IN ('Y','N'));
ALTER TABLE customer ADD CONSTRAINT ck_customer_gender     CHECK (gender IN ('Male','Female'));
ALTER TABLE customer ADD CONSTRAINT ck_customer_is_senior  CHECK (is_senior IN ('Y','N'));
ALTER TABLE customer ADD CONSTRAINT ck_customer_has_partner CHECK (has_partner IN ('Y','N'));
ALTER TABLE customer ADD CONSTRAINT ck_customer_has_dependents CHECK (has_dependents IN ('Y','N'));
ALTER TABLE customer ADD CONSTRAINT ck_customer_code_format CHECK (REGEXP_LIKE(customer_code, '^[0-9]{4}-[A-Z]{5}$'));
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_phone_service  CHECK (phone_service IN ('Y','N'));
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_multiple_lines CHECK (multiple_lines IS NULL OR (multiple_lines IN ('Y','N') AND phone_service = 'Y'));
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_paperless      CHECK (paperless_billing IN ('Y','N'));
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_tenure         CHECK (tenure_months >= 0);
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_monthly_charge CHECK (monthly_charge > 0);
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_total_charges  CHECK (total_charges >= 0);
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_status         CHECK (status IN ('ACTIVE','CANCELLED'));
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_dates          CHECK (end_date IS NULL OR end_date >= start_date);
ALTER TABLE subscription ADD CONSTRAINT ck_subscription_status_end     CHECK ((status = 'ACTIVE' AND end_date IS NULL) OR (status = 'CANCELLED' AND end_date IS NOT NULL));
ALTER TABLE invoice ADD CONSTRAINT ck_invoice_amount  CHECK (amount > 0);
ALTER TABLE invoice ADD CONSTRAINT ck_invoice_status  CHECK (status IN ('UNPAID','PAID','OVERDUE'));
ALTER TABLE invoice ADD CONSTRAINT ck_invoice_period  CHECK (period_end >= period_start);
ALTER TABLE invoice ADD CONSTRAINT ck_invoice_due     CHECK (due_date >= issue_date);
ALTER TABLE payment ADD CONSTRAINT ck_payment_amount  CHECK (amount > 0);
ALTER TABLE churn_alert ADD CONSTRAINT ck_churn_alert_risk_score CHECK (risk_score BETWEEN 0 AND 100);
ALTER TABLE churn_alert ADD CONSTRAINT ck_churn_alert_status     CHECK (status IN ('OPEN','RETAINED','LOST'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_action CHECK (action IN ('INSERT','UPDATE','DELETE'));
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_result CHECK (result IN ('ALLOWED','DENIED'));

COL constraint_name FORMAT A40
COL table_name FORMAT A22
SELECT table_name, constraint_type, COUNT(*) AS how_many
  FROM user_constraints WHERE table_name NOT LIKE 'BIN$%'
 GROUP BY table_name, constraint_type ORDER BY table_name, constraint_type;
