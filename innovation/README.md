# Innovation – Live Churn-Risk Dashboard + Nightly Smart Automation

**Project:** TelcoRetain – Subscription Billing and Churn-Risk Monitor · **Student:** David Nyirinkindi (29180), Group C · **PDB:** `c_29180_david_telcoretain_db`

The Phase 0 innovation was *"a churn-risk score shown live from the Oracle database"*. It is delivered as two connected parts:

| Part | Option (Phase VII table) | Tool and version | What it does |
|---|---|---|---|
| 1. Live dashboard | User interface + advanced analytics | Python 3.14, Streamlit 1.68, python-oracledb 26.2 (thin mode, no Oracle client needed), pandas 3.1 | KPIs, churn % per contract, risk bands calculated live by `calc_churn_risk`, open churn alerts ranked for the Retention Agent, customer lookup (`is_valid_customer`, `pkg_billing.get_customer_summary`, `get_balance`), a payment form that calls `record_payment`, and the audit log |
| 2. Nightly job | Smart automation | Oracle `DBMS_SCHEDULER` (in the database) | Every night at 02:00: `pkg_billing.mark_overdue` and `pkg_churn.flag_high_risk` (Phase 0 objective 4) |

## Business rules stay in PL/SQL
- The dashboard connects as **`telco_app`**, which has **SELECT** on the tables and **EXECUTE** on the PL/SQL API, but **no INSERT/UPDATE/DELETE**. The only way it can change data is by calling `record_payment`.
- When the app records a payment, the Phase VI triggers still fire. On a weekday or holiday Oracle refuses it with **ORA-20100**, the app shows the message, and the DENIED attempt is saved in `AUDIT_LOG` under `TELCO_APP`.
- Every query in the app uses **bind variables** (`:c`, `:n`), so text typed into the lookup box cannot inject SQL.
- The password is typed in the app's sidebar and is **never stored** in the code or in GitHub.
- The nightly job is a database background job. `pkg_dml_rule` recognises scheduler sessions (`BG_JOB_ID`), allows them and logs them as `scheduler job`, so automation runs every night while employees stay restricted.

## How to connect it to the PDB
1. As `david_admin` in SQL*Plus, from the repository root:
   ```
   @innovation\sql\01_app_user.sql        -- asks for a new password for TELCO_APP
   @innovation\sql\02_scheduler_job.sql   -- creates the nightly job and runs it once
   ```
2. Install Python 3.14 (tick "Add python.exe to PATH"), then:
   ```
   pip install streamlit oracledb pandas
   ```
3. Make sure the listener is running (`lsnrctl status`).

## How to run
```
python -m streamlit run innovation\app\telcoretain_dashboard.py
```
or double-click `innovation\run_dashboard.bat`. The browser opens at http://localhost:8501.
In the sidebar: user `telco_app`, password `<your_password>`, DSN `localhost:1521/c_29180_david_telcoretain_db` → **Connect**.

## Screenshots
See `innovation/screenshots/`: overview KPIs, risk bands, alerts list, customer lookup, payment refused on a weekday (ORA-20100), and the audit log row created by `TELCO_APP`.
