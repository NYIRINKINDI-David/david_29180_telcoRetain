-- ============================================================
-- Name: David Nyirinkindi | ID: 29180 | Group: C
-- Project: TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script : plsql/triggers/run_all_phase6.sql - creates the Phase VI objects in order (except 06, run it separately)
-- ============================================================
@plsql\triggers\01_holidays_table.sql
@plsql\triggers\02_pkg_dml_rule.sql
@plsql\triggers\03_simple_triggers.sql
@plsql\triggers\04_compound_trigger.sql
@plsql\triggers\05_pkg_security.sql
