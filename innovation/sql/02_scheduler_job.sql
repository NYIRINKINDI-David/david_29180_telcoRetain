-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : innovation/sql/02_scheduler_job.sql (Phase VII - smart automation)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Nightly DBMS_SCHEDULER job (02:00): marks late invoices OVERDUE and raises churn alerts with pkg_churn.flag_high_risk - Phase 0 objective 4. Scheduler sessions are recognised by pkg_dml_rule (BG_JOB_ID) and allowed, and logged as 'scheduler job'.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
BEGIN
  DBMS_SCHEDULER.CREATE_JOB(
    job_name        => 'TELCO_NIGHTLY_CHURN_JOB',
    job_type        => 'PLSQL_BLOCK',
    job_action      => q'[DECLARE
                             v_n PLS_INTEGER;
                           BEGIN
                             pkg_billing.mark_overdue(TRUNC(SYSDATE), v_n);
                             pkg_churn.flag_high_risk(p_alerts => v_n);
                           END;]',
    start_date      => SYSTIMESTAMP,
    repeat_interval => 'FREQ=DAILY;BYHOUR=2;BYMINUTE=0;BYSECOND=0',
    enabled         => TRUE,
    comments        => 'TelcoRetain: nightly overdue marking and churn-risk alerts');
END;
/

PROMPT ===== Run it once now, in the background, like the real nightly run =====
EXEC DBMS_SCHEDULER.RUN_JOB('TELCO_NIGHTLY_CHURN_JOB', use_current_session => FALSE)
EXEC DBMS_SESSION.SLEEP(15)

COL job_name FORMAT A26
COL repeat_interval FORMAT A45
COL next_run FORMAT A22
SELECT job_name, enabled, state, repeat_interval,
       TO_CHAR(next_run_date, 'DD-MON-YYYY HH24:MI') AS next_run, run_count, failure_count
  FROM user_scheduler_jobs WHERE job_name = 'TELCO_NIGHTLY_CHURN_JOB';

COL status FORMAT A10
COL started FORMAT A20
COL errors FORMAT A50
SELECT log_id, TO_CHAR(actual_start_date, 'DD-MON HH24:MI:SS') AS started, status,
       run_duration, SUBSTR(errors, 1, 50) AS errors
  FROM user_scheduler_job_run_details WHERE job_name = 'TELCO_NIGHTLY_CHURN_JOB'
 ORDER BY log_id DESC FETCH FIRST 5 ROWS ONLY;

PROMPT ===== The job's changes in the audit log (logged as 'scheduler job', allowed even on weekdays) =====
COL details FORMAT A20
SELECT audit_id, TO_CHAR(changed_at, 'DD-MON HH24:MI:SS') AS when_done, changed_by, table_name, action, result,
       new_values AS details
  FROM audit_log WHERE new_values = 'scheduler job' ORDER BY audit_id DESC FETCH FIRST 10 ROWS ONLY;
