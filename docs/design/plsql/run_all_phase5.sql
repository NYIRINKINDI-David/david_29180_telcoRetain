-- ============================================================
-- Name: David Nyirinkindi | ID: 29180 | Group: C
-- Project: TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Script : plsql/run_all_phase5.sql - creates every Phase V object in the right order
-- Run as : david_admin, from the Phase 5 folder:  @plsql\run_all_phase5.sql
-- ============================================================
SET ECHO OFF
@plsql\packages\01_pkg_constants.sql
@plsql\functions\02_fn_get_customer_id.sql
@plsql\functions\03_fn_is_valid_customer.sql
@plsql\functions\04_fn_get_balance.sql
@plsql\functions\05_fn_calc_churn_risk.sql
@plsql\procedures\06_prc_apply_loyalty_discount.sql
@plsql\procedures\07_prc_generate_invoice.sql
@plsql\procedures\08_prc_record_payment.sql
@plsql\procedures\09_prc_cancel_subscription.sql
@plsql\packages\10_pkg_billing.sql
@plsql\packages\11_pkg_churn.sql
