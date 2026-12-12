-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 10_pkg_billing.sql (Phase V - PACKAGE with explicit cursor)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Groups the monthly billing tasks. Public: run_monthly_billing, mark_overdue, get_customer_summary. Private (hidden in the body): log_line, is_already_billed.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
CREATE OR REPLACE PACKAGE pkg_billing AS
  -- Bills every ACTIVE subscription for one month, one row at a time (explicit cursor)
  PROCEDURE run_monthly_billing (
    p_period_start IN  DATE,
    p_created      OUT PLS_INTEGER,
    p_skipped      OUT PLS_INTEGER,
    p_failed       OUT PLS_INTEGER);

  -- Marks UNPAID invoices whose due date has passed as OVERDUE
  PROCEDURE mark_overdue (
    p_as_of   IN  DATE DEFAULT TRUNC(SYSDATE),
    p_updated OUT PLS_INTEGER);

  -- Short text summary of a customer, used by the app (Phase VII)
  FUNCTION get_customer_summary (
    p_customer_code IN customer.customer_code%TYPE) RETURN VARCHAR2;
END pkg_billing;
/
SHOW ERRORS PACKAGE pkg_billing

CREATE OR REPLACE PACKAGE BODY pkg_billing AS

  -- PRIVATE: not in the spec, so other users cannot call it
  PROCEDURE log_line (p_text IN VARCHAR2) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' [pkg_billing] ' || p_text);
  END log_line;

  -- PRIVATE: has this subscription already been billed for this month?
  FUNCTION is_already_billed (
    p_subscription_id IN subscription.subscription_id%TYPE,
    p_period_start    IN DATE) RETURN BOOLEAN
  IS
    v_count PLS_INTEGER;
  BEGIN
    SELECT COUNT(*) INTO v_count FROM invoice
     WHERE subscription_id = p_subscription_id
       AND period_start = TRUNC(p_period_start, 'MM');
    RETURN v_count > 0;
  END is_already_billed;

  PROCEDURE run_monthly_billing (
    p_period_start IN  DATE,
    p_created      OUT PLS_INTEGER,
    p_skipped      OUT PLS_INTEGER,
    p_failed       OUT PLS_INTEGER)
  IS
    CURSOR cur_active_subs IS
      SELECT subscription_id
        FROM subscription
       WHERE status = 'ACTIVE'
       ORDER BY subscription_id;
    v_sub_id     subscription.subscription_id%TYPE;
    v_invoice_id invoice.invoice_id%TYPE;
  BEGIN
    IF p_period_start IS NULL THEN
      RAISE_APPLICATION_ERROR(-20011, 'Billing period start date is required');
    END IF;
    p_created := 0; p_skipped := 0; p_failed := 0;

    OPEN cur_active_subs;
    LOOP
      FETCH cur_active_subs INTO v_sub_id;
      EXIT WHEN cur_active_subs%NOTFOUND;

      IF is_already_billed(v_sub_id, p_period_start) THEN
        p_skipped := p_skipped + 1;          -- running twice does not double-bill
      ELSE
        SAVEPOINT sp_one_invoice;
        BEGIN
          generate_invoice(v_sub_id, p_period_start, v_invoice_id);
          p_created := p_created + 1;
        EXCEPTION
          WHEN OTHERS THEN                    -- one bad row must not stop the whole run
            ROLLBACK TO sp_one_invoice;
            p_failed := p_failed + 1;
            log_line('Subscription ' || v_sub_id || ' failed: ' || SQLERRM);
        END;
      END IF;
    END LOOP;
    CLOSE cur_active_subs;

    COMMIT;   -- a batch job owns its own transaction
    log_line(TO_CHAR(p_period_start, 'MON-YYYY') || ': created ' || p_created
             || ', skipped ' || p_skipped || ', failed ' || p_failed);
  EXCEPTION
    WHEN OTHERS THEN
      IF cur_active_subs%ISOPEN THEN CLOSE cur_active_subs; END IF;
      ROLLBACK;
      log_line('Billing run stopped and rolled back: ' || SQLERRM);
      RAISE;
  END run_monthly_billing;

  PROCEDURE mark_overdue (
    p_as_of   IN  DATE DEFAULT TRUNC(SYSDATE),
    p_updated OUT PLS_INTEGER)
  IS
  BEGIN
    UPDATE invoice
       SET status = 'OVERDUE'
     WHERE status = 'UNPAID'
       AND due_date < p_as_of;
    p_updated := SQL%ROWCOUNT;
    COMMIT;
    log_line(p_updated || ' invoice(s) marked OVERDUE as of ' || TO_CHAR(p_as_of, 'DD-MON-YYYY'));
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      log_line('mark_overdue failed: ' || SQLERRM);
      RAISE;
  END mark_overdue;

  FUNCTION get_customer_summary (
    p_customer_code IN customer.customer_code%TYPE) RETURN VARCHAR2
  IS
    v_customer_id customer.customer_id%TYPE;
    v_sub_id      subscription.subscription_id%TYPE;
    v_status      subscription.status%TYPE;
    v_contract    contract_type.contract_name%TYPE;
  BEGIN
    v_customer_id := get_customer_id(p_customer_code);   -- raises -20001 if unknown
    SELECT s.subscription_id, s.status, ct.contract_name
      INTO v_sub_id, v_status, v_contract
      FROM subscription s JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id
     WHERE s.customer_id = v_customer_id
     ORDER BY s.subscription_id DESC
     FETCH FIRST 1 ROW ONLY;
    RETURN UPPER(p_customer_code) || ' | ' || v_status || ' | ' || v_contract
           || ' | balance ' || TO_CHAR(get_balance(v_sub_id), 'FM999990.00')
           || ' | risk ' || calc_churn_risk(v_sub_id);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RETURN UPPER(p_customer_code) || ' | no subscription';
  END get_customer_summary;

END pkg_billing;
/
SHOW ERRORS PACKAGE BODY pkg_billing
