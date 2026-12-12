-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 11_pkg_churn.sql (Phase V - PACKAGE with BULK COLLECT and FORALL)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Groups the churn tasks. Public: flag_high_risk (nightly job), risk_band. Private: log_line.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_churn AS
  -- Scores all ACTIVE subscriptions and creates an OPEN alert for each one at or above the threshold
  PROCEDURE flag_high_risk (
    p_threshold IN  NUMBER DEFAULT pkg_constants.c_high_risk_threshold,
    p_alerts    OUT PLS_INTEGER);

  -- LOW / MEDIUM / HIGH label for a score (usable in SQL)
  FUNCTION risk_band (p_score IN NUMBER) RETURN VARCHAR2;
END pkg_churn;
/
SHOW ERRORS PACKAGE pkg_churn

CREATE OR REPLACE PACKAGE BODY pkg_churn AS

  -- PRIVATE helper
  PROCEDURE log_line (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' [pkg_churn] ' || p_text);
  END log_line;

  FUNCTION risk_band (p_score IN NUMBER) RETURN VARCHAR2 IS
  BEGIN
    RETURN CASE
             WHEN p_score IS NULL                               THEN 'UNKNOWN'
             WHEN p_score >= pkg_constants.c_high_risk_threshold THEN 'HIGH'
             WHEN p_score >= 40                                 THEN 'MEDIUM'
             ELSE 'LOW'
           END;
  END risk_band;

  PROCEDURE flag_high_risk (
    p_threshold IN  NUMBER DEFAULT pkg_constants.c_high_risk_threshold,
    p_alerts    OUT PLS_INTEGER)
  IS
    -- explicit, parameterised cursor; skips subscriptions that already have an OPEN alert
    CURSOR cur_risky (cp_threshold NUMBER) IS
      SELECT subscription_id, score
        FROM (SELECT s.subscription_id, calc_churn_risk(s.subscription_id) AS score
                FROM subscription s
               WHERE s.status = 'ACTIVE'
                 AND NOT EXISTS (SELECT 1 FROM churn_alert ca
                                  WHERE ca.subscription_id = s.subscription_id
                                    AND ca.status = 'OPEN'))
       WHERE score >= cp_threshold;

    TYPE t_sub_ids IS TABLE OF subscription.subscription_id%TYPE;
    TYPE t_scores  IS TABLE OF churn_alert.risk_score%TYPE;
    v_sub_ids t_sub_ids;
    v_scores  t_scores;
  BEGIN
    IF p_threshold IS NULL OR p_threshold NOT BETWEEN 0 AND 100 THEN
      RAISE_APPLICATION_ERROR(-20012, 'Threshold must be between 0 and 100');
    END IF;
    p_alerts := 0;

    OPEN cur_risky(p_threshold);
    LOOP
      -- fetch 500 rows at a time instead of one: far fewer context switches
      FETCH cur_risky BULK COLLECT INTO v_sub_ids, v_scores LIMIT pkg_constants.c_batch_size;
      EXIT WHEN v_sub_ids.COUNT = 0;

      -- one bulk INSERT for the whole batch
      FORALL i IN 1 .. v_sub_ids.COUNT
        INSERT INTO churn_alert (subscription_id, risk_score, alert_date, status, notes)
        VALUES (v_sub_ids(i), v_scores(i), TRUNC(SYSDATE), 'OPEN', 'Raised by pkg_churn.flag_high_risk');

      p_alerts := p_alerts + SQL%ROWCOUNT;
    END LOOP;
    CLOSE cur_risky;

    COMMIT;
    log_line(p_alerts || ' alert(s) created at threshold ' || p_threshold);
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_risky%ISOPEN THEN CLOSE cur_risky; END IF;
      ROLLBACK;
      log_line('flag_high_risk failed and was rolled back: ' || SQLERRM);
      RAISE;
  END flag_high_risk;

END pkg_churn;
/
SHOW ERRORS PACKAGE BODY pkg_churn
