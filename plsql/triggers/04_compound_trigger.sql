-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : plsql/triggers/04_compound_trigger.sql (Phase VI - Task 3)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Compound trigger on SUBSCRIPTION: checks the rule ONCE before the statement, collects every changed row in memory, and writes one detailed audit row per changed subscription AFTER the statement (no mutating-table error, one rule check per statement).
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE TRIGGER trg_subscription_compound
  FOR INSERT OR UPDATE OR DELETE ON subscription
  COMPOUND TRIGGER

  TYPE t_audit_rows IS TABLE OF audit_log%ROWTYPE INDEX BY PLS_INTEGER;
  g_rows   t_audit_rows;
  g_action VARCHAR2(10);

  BEFORE STATEMENT IS
  BEGIN
    g_rows.DELETE;
    g_action := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    pkg_dml_rule.check_dml('SUBSCRIPTION', g_action);   -- denied -> error, nothing below runs
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
    i PLS_INTEGER := g_rows.COUNT + 1;
  BEGIN
    g_rows(i).table_name := 'SUBSCRIPTION';
    g_rows(i).record_id  := TO_CHAR(NVL(:NEW.subscription_id, :OLD.subscription_id));
    g_rows(i).action     := g_action;
    g_rows(i).result     := 'ALLOWED';
    g_rows(i).old_values := CASE WHEN NOT INSERTING THEN
                              'status=' || :OLD.status || '; charge=' || :OLD.monthly_charge
                              || '; end_date=' || TO_CHAR(:OLD.end_date, 'DD-MON-YYYY') END;
    g_rows(i).new_values := CASE WHEN NOT DELETING THEN
                              'status=' || :NEW.status || '; charge=' || :NEW.monthly_charge
                              || '; end_date=' || TO_CHAR(:NEW.end_date, 'DD-MON-YYYY') END;
    g_rows(i).changed_by := SYS_CONTEXT('USERENV', 'SESSION_USER');
    g_rows(i).changed_at := SYSTIMESTAMP;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
  BEGIN
    -- one bulk insert of all row details (part of the same transaction as the change)
    FORALL i IN 1 .. g_rows.COUNT
      INSERT INTO audit_log (table_name, record_id, action, result, old_values, new_values, changed_by, changed_at)
      VALUES (g_rows(i).table_name, g_rows(i).record_id, g_rows(i).action, g_rows(i).result,
              g_rows(i).old_values, g_rows(i).new_values, g_rows(i).changed_by, g_rows(i).changed_at);
    g_rows.DELETE;
  END AFTER STATEMENT;

END trg_subscription_compound;
/
SHOW ERRORS TRIGGER trg_subscription_compound

COL trigger_name FORMAT A36
COL table_name FORMAT A20
COL trigger_type FORMAT A20
SELECT trigger_name, table_name, trigger_type, status FROM user_triggers ORDER BY table_name;
