-- ============================================================
-- Name    : David Nyirinkindi
-- ID      : 29180
-- Group   : C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- Course  : INSY 8311 - Database Development with PL/SQL (AUCA)
-- Script  : 06_clean.sql (Phase IV - Task 8)
-- Run as  : david_admin in PDB c_29180_david_telcoretain_db
--           sqlplus david_admin/david@//localhost:1521/c_29180_david_telcoretain_db
-- Purpose : Cleans STG_TELCO_RAW step by step and prints how many rows each step changed. Decisions match data/dataset_card.md.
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
SET ECHO OFF

PROMPT ===== Rows in staging before cleaning (expected 7043) =====
SELECT COUNT(*) AS staging_rows FROM stg_telco_raw;

DECLARE
  v_rows NUMBER;
  PROCEDURE log_step(p_step VARCHAR2, p_rows NUMBER) IS
  BEGIN
    DBMS_OUTPUT.PUT_LINE(RPAD(p_step, 62, '.') || LPAD(p_rows, 6) || ' rows changed');
  END;
BEGIN
  -- Step 1: trim leading/trailing spaces in every column
  UPDATE stg_telco_raw SET
    customerid = TRIM(customerid), gender = TRIM(gender), seniorcitizen = TRIM(seniorcitizen),
    partner = TRIM(partner), dependents = TRIM(dependents), tenure = TRIM(tenure),
    phoneservice = TRIM(phoneservice), multiplelines = TRIM(multiplelines),
    internetservice = TRIM(internetservice), onlinesecurity = TRIM(onlinesecurity),
    onlinebackup = TRIM(onlinebackup), deviceprotection = TRIM(deviceprotection),
    techsupport = TRIM(techsupport), streamingtv = TRIM(streamingtv),
    streamingmovies = TRIM(streamingmovies), contract = TRIM(contract),
    paperlessbilling = TRIM(paperlessbilling), paymentmethod = TRIM(paymentmethod),
    monthlycharges = TRIM(monthlycharges), totalcharges = TRIM(totalcharges), churn = TRIM(churn)
  WHERE customerid <> TRIM(customerid) OR gender <> TRIM(gender) OR tenure <> TRIM(tenure)
     OR multiplelines <> TRIM(multiplelines) OR internetservice <> TRIM(internetservice)
     OR contract <> TRIM(contract) OR paymentmethod <> TRIM(paymentmethod)
     OR monthlycharges <> TRIM(monthlycharges)
     OR NVL(totalcharges,'~') <> NVL(TRIM(totalcharges),'~')
     OR churn <> TRIM(churn);
  log_step('1. Trim spaces (11, or 0 if SQL*Loader already trimmed)', SQL%ROWCOUNT);

  -- Step 2: blank TotalCharges (customers with tenure 0) -> 0
  UPDATE stg_telco_raw SET totalcharges = '0' WHERE TRIM(totalcharges) IS NULL;
  log_step('2. Blank TotalCharges set to 0 (expected 11)', SQL%ROWCOUNT);

  -- Step 3: SeniorCitizen 0/1 -> N/Y (one coding style for all yes/no columns)
  UPDATE stg_telco_raw SET seniorcitizen = DECODE(seniorcitizen, '1', 'Y', '0', 'N', seniorcitizen);
  log_step('3. SeniorCitizen 0/1 converted to N/Y', SQL%ROWCOUNT);

  -- Step 4: Yes/No -> Y/N in the simple yes/no columns
  UPDATE stg_telco_raw SET
    partner          = DECODE(partner, 'Yes', 'Y', 'No', 'N', partner),
    dependents       = DECODE(dependents, 'Yes', 'Y', 'No', 'N', dependents),
    phoneservice     = DECODE(phoneservice, 'Yes', 'Y', 'No', 'N', phoneservice),
    paperlessbilling = DECODE(paperlessbilling, 'Yes', 'Y', 'No', 'N', paperlessbilling);
  log_step('4. Partner/Dependents/Phone/Paperless Yes/No -> Y/N', SQL%ROWCOUNT);

  -- Step 5: "No phone service" -> NULL, then Yes/No -> Y/N
  UPDATE stg_telco_raw SET multiplelines = NULL WHERE multiplelines = 'No phone service';
  log_step('5. MultipleLines "No phone service" -> NULL (expected 682)', SQL%ROWCOUNT);
  UPDATE stg_telco_raw SET multiplelines = DECODE(multiplelines, 'Yes', 'Y', 'No', 'N')
   WHERE multiplelines IS NOT NULL;
  log_step('   MultipleLines Yes/No -> Y/N', SQL%ROWCOUNT);

  -- Step 6: InternetService "No" -> NULL (no plan)
  UPDATE stg_telco_raw SET internetservice = NULL WHERE internetservice = 'No';
  log_step('6. InternetService "No" -> NULL plan (expected 1526)', SQL%ROWCOUNT);

  -- Step 7: merge spelling variants of payment methods
  UPDATE stg_telco_raw SET paymentmethod = REPLACE(paymentmethod, ' (automatic)')
   WHERE paymentmethod LIKE '%(automatic)';
  log_step('7. Remove " (automatic)" from PaymentMethod (expected 3066)', SQL%ROWCOUNT);

  -- Step 8: add-on columns: "No internet service" -> N, Yes/No -> Y/N
  UPDATE stg_telco_raw SET
    onlinesecurity   = DECODE(onlinesecurity, 'Yes', 'Y', 'N'),
    onlinebackup     = DECODE(onlinebackup, 'Yes', 'Y', 'N'),
    deviceprotection = DECODE(deviceprotection, 'Yes', 'Y', 'N'),
    techsupport      = DECODE(techsupport, 'Yes', 'Y', 'N'),
    streamingtv      = DECODE(streamingtv, 'Yes', 'Y', 'N'),
    streamingmovies  = DECODE(streamingmovies, 'Yes', 'Y', 'N');
  log_step('8. Six add-on columns -> Y/N (No internet service = N)', SQL%ROWCOUNT);

  -- Step 9: remove exact duplicate customer codes (keep the first one)
  DELETE FROM stg_telco_raw a
   WHERE a.ROWID > (SELECT MIN(b.ROWID) FROM stg_telco_raw b WHERE b.customerid = a.customerid);
  log_step('9. Duplicate customerID rows removed (expected 0)', SQL%ROWCOUNT);

  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Cleaning committed.');
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Cleaning FAILED and was rolled back: ' || SQLERRM);
    RAISE;
END;
/

PROMPT ===== Checks after cleaning (every count should be 0) =====
SELECT
  SUM(CASE WHEN VALIDATE_CONVERSION(tenure AS NUMBER) = 0 THEN 1 ELSE 0 END)         AS bad_tenure,
  SUM(CASE WHEN VALIDATE_CONVERSION(monthlycharges AS NUMBER) = 0 THEN 1 ELSE 0 END) AS bad_monthly,
  SUM(CASE WHEN VALIDATE_CONVERSION(totalcharges AS NUMBER) = 0 THEN 1 ELSE 0 END)   AS bad_total,
  SUM(CASE WHEN churn NOT IN ('Yes','No') THEN 1 ELSE 0 END)                         AS bad_churn
FROM stg_telco_raw;

PROMPT ===== Distinct values after cleaning =====
COL paymentmethod FORMAT A20
SELECT paymentmethod, COUNT(*) FROM stg_telco_raw GROUP BY paymentmethod ORDER BY 1;
COL internetservice FORMAT A15
SELECT NVL(internetservice,'(no plan)') AS internetservice, COUNT(*) FROM stg_telco_raw GROUP BY internetservice ORDER BY 1;

PROMPT ===== 22 look-alike records (same 20 attributes, different ID): flagged, KEPT =====
SELECT COUNT(*) AS lookalike_rows FROM (
  SELECT COUNT(*) OVER (PARTITION BY gender, seniorcitizen, partner, dependents, tenure, phoneservice,
           multiplelines, internetservice, onlinesecurity, onlinebackup, deviceprotection, techsupport,
           streamingtv, streamingmovies, contract, paperlessbilling, paymentmethod, monthlycharges,
           totalcharges, churn) AS same_profile
    FROM stg_telco_raw)
 WHERE same_profile > 1;
SET ECHO ON
