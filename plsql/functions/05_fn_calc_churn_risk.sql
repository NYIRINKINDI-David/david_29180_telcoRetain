-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 05_fn_calc_churn_risk.sql (Phase V - CALCULATION function)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
-- Purpose : Churn-risk score 0-100 for one subscription, from the factors that drive churn in the dataset. Used by pkg_churn, the analytics and the innovation.
-- ============================================================
SET SERVEROUTPUT ON
SET FEEDBACK ON
SHOW USER
SHOW CON_NAME
-- Score rules (points add up, maximum 100):
--   Contract      : month-to-month +35, one year +10, two year 0
--   Tenure        : < 6 months +25, < 12 +18, < 24 +10, otherwise 0
--   Payment       : manual (not automatic) +10
--   Internet plan : Fiber optic +10
--   Protection    : has internet but neither TechSupport nor OnlineSecurity +10
--   Billing       : paperless +5
--   Money         : unpaid balance > 0 +5
CREATE OR REPLACE FUNCTION calc_churn_risk (
  p_subscription_id IN subscription.subscription_id%TYPE
) RETURN NUMBER
IS
  v_duration   contract_type.duration_months%TYPE;
  v_tenure     subscription.tenure_months%TYPE;
  v_automatic  payment_method.is_automatic%TYPE;
  v_plan       service_plan.plan_name%TYPE;
  v_paperless  subscription.paperless_billing%TYPE;
  v_protect    PLS_INTEGER;
  v_score      NUMBER := 0;
BEGIN
  SELECT ct.duration_months, s.tenure_months, pm.is_automatic, sp.plan_name, s.paperless_billing,
         (SELECT COUNT(*) FROM subscription_add_on sa JOIN add_on_service a ON a.add_on_id = sa.add_on_id
           WHERE sa.subscription_id = s.subscription_id
             AND a.add_on_name IN ('TechSupport','OnlineSecurity'))
    INTO v_duration, v_tenure, v_automatic, v_plan, v_paperless, v_protect
    FROM subscription s
    JOIN contract_type  ct ON ct.contract_type_id  = s.contract_type_id
    JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
    LEFT JOIN service_plan sp ON sp.service_plan_id = s.service_plan_id
   WHERE s.subscription_id = p_subscription_id;

  v_score := v_score + CASE WHEN v_duration <= 1 THEN 35 WHEN v_duration <= 12 THEN 10 ELSE 0 END;
  v_score := v_score + CASE WHEN v_tenure < 6 THEN 25 WHEN v_tenure < 12 THEN 18
                            WHEN v_tenure < 24 THEN 10 ELSE 0 END;
  IF v_automatic = 'N'           THEN v_score := v_score + 10; END IF;
  IF v_plan = 'Fiber optic'      THEN v_score := v_score + 10; END IF;
  IF v_plan IS NOT NULL AND v_protect = 0 THEN v_score := v_score + 10; END IF;
  IF v_paperless = 'Y'           THEN v_score := v_score + 5;  END IF;
  IF get_balance(p_subscription_id) > 0 THEN v_score := v_score + 5; END IF;

  RETURN LEAST(v_score, 100);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20007, 'Unknown subscription id: ' || p_subscription_id);
END calc_churn_risk;
/
SHOW ERRORS FUNCTION calc_churn_risk
