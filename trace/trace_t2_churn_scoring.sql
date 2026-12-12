-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : trace/trace_t2_churn_scoring.sql (Phase VI - Task 5)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : TRANSACTION 2 traced: the churn scoring report - calc_churn_risk for every ACTIVE subscription in one SQL statement (read-heavy, function called once per row).
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SHOW USER
SHOW CON_NAME
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'TELCO_T2';
ALTER SESSION SET TIMED_STATISTICS = TRUE;
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)

SELECT pkg_churn.risk_band(score) AS band, COUNT(*) AS customers, SUM(monthly_charge) AS monthly_revenue
  FROM (SELECT s.monthly_charge, calc_churn_risk(s.subscription_id) AS score
          FROM subscription s WHERE s.status = 'ACTIVE')
 GROUP BY pkg_churn.risk_band(score)
 ORDER BY 1;

EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
PROMPT ===== Trace file of this session (copy this path for TKPROF) =====
COL value FORMAT A120
SELECT value FROM v$diag_info WHERE name = 'Default Trace File';
