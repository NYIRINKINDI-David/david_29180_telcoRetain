-- ============================================================
-- Name    : David Nyirinkindi | ID: 29180 | Group: C
-- Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
-- File    : 05_staging_load.ctl  (SQL*Loader control file, Phase IV - Task 7)
-- Purpose : Loads the raw CSV (unchanged) into STG_TELCO_RAW as text.
--           SKIP=1 skips the header row. REPLACE(... CHR(13)) removes a Windows
--           carriage return from the last column if the file has CRLF line ends.
-- ============================================================
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE 'data\raw\WA_Fn-UseC_-Telco-Customer-Churn.csv'
BADFILE 'screenshots\phase4\sqlldr_rejected.bad'
TRUNCATE
INTO TABLE stg_telco_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  customerid,
  gender,
  seniorcitizen,
  partner,
  dependents,
  tenure,
  phoneservice,
  multiplelines,
  internetservice,
  onlinesecurity,
  onlinebackup,
  deviceprotection,
  techsupport,
  streamingtv,
  streamingmovies,
  contract,
  paperlessbilling,
  paymentmethod,
  monthlycharges,
  totalcharges,
  churn         "REPLACE(:churn, CHR(13))"
)
