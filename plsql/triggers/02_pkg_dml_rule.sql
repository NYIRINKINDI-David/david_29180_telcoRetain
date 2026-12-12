-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : plsql/triggers/02_pkg_dml_rule.sql (Phase VI - Tasks 2 and 4)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : The rule: no INSERT/UPDATE/DELETE on weekdays or on public holidays of the upcoming month. Contains the checking function, the AUTONOMOUS audit logger and an admin-only test date for testing weekend/holiday behaviour on any day.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_dml_rule AS
  -- Required function: why is this date restricted? Returns 'WEEKDAY', 'HOLIDAY: <name>' or NULL (allowed)
  FUNCTION restriction_reason (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2;

  -- Y if DML is forbidden on that date (usable in SQL)
  FUNCTION is_restricted_day (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2;

  -- Called by every trigger: logs the attempt (ALLOWED or DENIED) and blocks it when forbidden
  PROCEDURE check_dml (p_table IN VARCHAR2, p_action IN VARCHAR2);

  -- Writes one audit row in its OWN transaction, so it survives a rollback
  PROCEDURE log_attempt (p_table IN VARCHAR2, p_action IN VARCHAR2, p_result IN VARCHAR2,
                         p_details IN VARCHAR2 DEFAULT NULL, p_record_id IN VARCHAR2 DEFAULT NULL);

  -- TESTING ONLY (DAVID_ADMIN only): pretend "today" is another date in this session
  PROCEDURE set_test_date (p_date IN DATE);
  PROCEDURE clear_test_date;
  FUNCTION  current_check_date RETURN DATE;
END pkg_dml_rule;
/
SHOW ERRORS PACKAGE pkg_dml_rule

CREATE OR REPLACE PACKAGE BODY pkg_dml_rule AS

  g_test_date DATE;   -- private, per session; NULL = use the real date

  FUNCTION current_check_date RETURN DATE IS
  BEGIN
    RETURN TRUNC(NVL(g_test_date, SYSDATE));
  END current_check_date;

  FUNCTION restriction_reason (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2 IS
    v_day     DATE := TRUNC(NVL(p_date, current_check_date));
    v_holiday holidays.holiday_name%TYPE;
  BEGIN
    -- 1. Public holiday of the upcoming month: a holiday in HOLIDAYS dated between
    --    the check date and the same day next month (ADD_MONTHS works across year ends)
    BEGIN
      SELECT holiday_name INTO v_holiday
        FROM holidays
       WHERE holiday_date = v_day
         AND holiday_date BETWEEN v_day AND ADD_MONTHS(v_day, 1);
      RETURN 'HOLIDAY: ' || v_holiday;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN NULL;
    END;
    -- 2. Weekday (Monday-Friday). NLS_DATE_LANGUAGE fixed so it works in any language setting
    IF TO_CHAR(v_day, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') NOT IN ('SAT', 'SUN') THEN
      RETURN 'WEEKDAY';
    END IF;
    RETURN NULL;
  END restriction_reason;

  FUNCTION is_restricted_day (p_date IN DATE DEFAULT NULL) RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE WHEN restriction_reason(p_date) IS NULL THEN 'N' ELSE 'Y' END;
  END is_restricted_day;

  PROCEDURE log_attempt (p_table IN VARCHAR2, p_action IN VARCHAR2, p_result IN VARCHAR2,
                         p_details IN VARCHAR2 DEFAULT NULL, p_record_id IN VARCHAR2 DEFAULT NULL) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
  BEGIN
    INSERT INTO audit_log (table_name, record_id, action, result, new_values, changed_by, changed_at)
    VALUES (p_table, p_record_id, p_action, p_result, SUBSTR(p_details, 1, 4000),
            SYS_CONTEXT('USERENV', 'SESSION_USER'), SYSTIMESTAMP);
    COMMIT;   -- commits ONLY this audit row, not the caller's work
  END log_attempt;

  PROCEDURE check_dml (p_table IN VARCHAR2, p_action IN VARCHAR2) IS
    v_reason VARCHAR2(100);
    v_day    DATE := current_check_date;
    v_msg    VARCHAR2(400);
  BEGIN
    -- the nightly scheduler job (Phase VII) is not an employee: it may run every night
    IF SYS_CONTEXT('USERENV', 'BG_JOB_ID') IS NOT NULL THEN
      log_attempt(p_table, p_action, 'ALLOWED', 'scheduler job');
      RETURN;
    END IF;

    v_reason := restriction_reason(v_day);
    IF v_reason IS NULL THEN
      log_attempt(p_table, p_action, 'ALLOWED',
                  'check date ' || TO_CHAR(v_day, 'DY DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH'));
    ELSE
      v_msg := p_action || ' on ' || p_table || ' is not allowed on '
               || CASE WHEN v_reason = 'WEEKDAY' THEN 'weekdays (Monday-Friday)'
                       ELSE 'a public holidays (' || SUBSTR(v_reason, 10) || ')' END
               || '. Date: ' || TO_CHAR(v_day, 'DY DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
               || '. Changes are allowed on weekends that are not holidays.';
      v_msg := REPLACE(v_msg, 'a public holidays', 'a public holiday');
      log_attempt(p_table, p_action, 'DENIED', v_msg);
      RAISE_APPLICATION_ERROR(-20100, v_msg);
    END IF;
  END check_dml;

  PROCEDURE set_test_date (p_date IN DATE) IS
  BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'DAVID_ADMIN' THEN
      RAISE_APPLICATION_ERROR(-20101, 'Only DAVID_ADMIN may set a test date');
    END IF;
    g_test_date := TRUNC(p_date);
    DBMS_OUTPUT.PUT_LINE('Test date set to ' || TO_CHAR(g_test_date, 'DY DD-MON-YYYY', 'NLS_DATE_LANGUAGE=ENGLISH'));
  END set_test_date;

  PROCEDURE clear_test_date IS
  BEGIN
    g_test_date := NULL;
    DBMS_OUTPUT.PUT_LINE('Test date cleared: the real date is used again');
  END clear_test_date;

END pkg_dml_rule;
/
SHOW ERRORS PACKAGE BODY pkg_dml_rule

PROMPT Quick check of the function on known dates:
COL reason FORMAT A40
SELECT d AS check_date, TO_CHAR(d, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH') AS day,
       pkg_dml_rule.is_restricted_day(d) AS restricted, pkg_dml_rule.restriction_reason(d) AS reason
  FROM (SELECT DATE '2026-12-14' AS d FROM dual UNION ALL   -- Monday
        SELECT DATE '2026-12-19' FROM dual UNION ALL        -- Saturday
        SELECT DATE '2026-12-26' FROM dual UNION ALL        -- Saturday + Boxing Day
        SELECT DATE '2027-01-01' FROM dual UNION ALL        -- Friday + New Year
        SELECT TRUNC(SYSDATE) FROM dual);                   -- today
