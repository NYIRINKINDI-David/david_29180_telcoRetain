# ============================================================
# Name    : David Nyirinkindi | ID: 29180 | Group: C
# Project : TelcoRetain - Subscription Billing and Churn-Risk Monitor
# File    : innovation/app/telcoretain_dashboard.py  (Phase VII - innovation)
# Purpose : Live churn-risk dashboard on the Oracle PDB c_29180_david_telcoretain_db.
#           Reads the data, calls the PL/SQL functions/packages, and records payments
#           ONLY through the record_payment procedure, so the Phase VI triggers
#           (weekday/holiday rule + audit log) always apply.
# Run     : python -m streamlit run innovation\app\telcoretain_dashboard.py
# Security: password typed in the sidebar (never stored); every query uses bind variables.
# ============================================================
import oracledb
import pandas as pd
import streamlit as st

SCHEMA = "DAVID_ADMIN"
DEFAULT_DSN = "localhost:1521/c_29180_david_telcoretain_db"

st.set_page_config(page_title="TelcoRetain – Churn Risk Monitor", layout="wide")


# ---------------------------------------------------------------- connection
def connect(user, password, dsn):
    conn = oracledb.connect(user=user, password=password, dsn=dsn)
    conn.current_schema = SCHEMA          # read DAVID_ADMIN objects without a prefix
    return conn


def query(sql, params=None):
    """Run a SELECT with bind variables and return a DataFrame."""
    with st.session_state.conn.cursor() as cur:
        cur.execute(sql, params or {})
        cols = [d[0] for d in cur.description]
        return pd.DataFrame(cur.fetchall(), columns=cols)


def scalar(sql, params=None):
    with st.session_state.conn.cursor() as cur:
        cur.execute(sql, params or {})
        return cur.fetchone()[0]


def ora_message(exc):
    err = exc.args[0]
    return getattr(err, "message", str(err)).split("\n")[0]


with st.sidebar:
    st.header("Connect to Oracle")
    user = st.text_input("User", value="telco_app")
    password = st.text_input("Password", type="password")
    dsn = st.text_input("DSN (host:port/PDB)", value=DEFAULT_DSN)
    if st.button("Connect", type="primary"):
        try:
            st.session_state.conn = connect(user, password, dsn)
            st.success("Connected")
        except oracledb.Error as e:
            st.error(ora_message(e))
    if "conn" in st.session_state:
        if st.button("Disconnect"):
            st.session_state.conn.close()
            del st.session_state["conn"]
            st.rerun()

st.title("TelcoRetain – Subscription Billing and Churn-Risk Monitor")
st.caption("David Nyirinkindi · 29180 · Group C · INSY 8311 · live data from Oracle Database 21c XE")

if "conn" not in st.session_state:
    st.info("Enter the password in the sidebar and press **Connect**.")
    st.stop()

info = query("SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS db_user, "
             "TO_CHAR(SYSDATE,'DY DD-MON-YYYY HH24:MI','NLS_DATE_LANGUAGE=ENGLISH') AS db_time FROM dual")
st.markdown(f"**PDB:** `{info.PDB[0]}` · **Database user:** `{info.DB_USER[0]}` · **Database time:** {info.DB_TIME[0]}")

tab_overview, tab_risk, tab_customer, tab_payment, tab_audit = st.tabs(
    ["Overview", "Churn risk", "Customer lookup", "Record payment", "Audit log"])

# ---------------------------------------------------------------- overview
with tab_overview:
    k = query("""
        SELECT (SELECT COUNT(*) FROM subscription WHERE status = 'ACTIVE')                         AS active_subs,
               (SELECT SUM(monthly_charge) FROM subscription WHERE status = 'ACTIVE')              AS active_revenue,
               (SELECT COUNT(*) FROM churn_alert WHERE status = 'OPEN')                            AS open_alerts,
               (SELECT COUNT(*) FROM invoice WHERE status = 'OVERDUE')                             AS overdue_invoices,
               (SELECT ROUND(100 * NVL(SUM(p.amount), 0) / SUM(i.amount), 1)
                  FROM invoice i LEFT JOIN payment p ON p.invoice_id = i.invoice_id
                 WHERE i.period_start = (SELECT MIN(period_start) FROM invoice))                   AS collected_pct
          FROM dual""")
    c1, c2, c3, c4, c5 = st.columns(5)
    c1.metric("Active subscriptions", f"{int(k.ACTIVE_SUBS[0]):,}")
    c2.metric("Active monthly revenue", f"{float(k.ACTIVE_REVENUE[0]):,.2f}")
    c3.metric("Open churn alerts", f"{int(k.OPEN_ALERTS[0]):,}")
    c4.metric("Overdue invoices", f"{int(k.OVERDUE_INVOICES[0]):,}")
    c5.metric("First month collected", f"{k.COLLECTED_PCT[0]} %")

    st.subheader("Churn and revenue per contract type (view vw_revenue_by_contract)")
    rev = query("SELECT contract_name, subscriptions, churn_pct, active_monthly_revenue, avg_tenure_months "
                "FROM vw_revenue_by_contract ORDER BY churn_pct DESC")
    left, right = st.columns(2)
    left.bar_chart(rev.set_index("CONTRACT_NAME")["CHURN_PCT"], y_label="Churn %")
    right.dataframe(rev, hide_index=True)

# ---------------------------------------------------------------- churn risk
with tab_risk:
    st.subheader("Risk bands of all ACTIVE subscriptions (calc_churn_risk + pkg_churn.risk_band)")
    st.caption("Scores are calculated live by the PL/SQL function for every active subscription (a few seconds).")
    if st.button("Calculate risk bands now"):
        with st.spinner("Scoring every active subscription in Oracle..."):
            st.session_state.bands = query("""
                SELECT pkg_churn.risk_band(score) AS band, COUNT(*) AS customers,
                       SUM(monthly_charge) AS monthly_revenue
                  FROM (SELECT s.monthly_charge, calc_churn_risk(s.subscription_id) AS score
                          FROM subscription s WHERE s.status = 'ACTIVE')
                 GROUP BY pkg_churn.risk_band(score) ORDER BY 1""")
    if "bands" in st.session_state:
        b = st.session_state.bands
        l, r = st.columns(2)
        l.bar_chart(b.set_index("BAND")["CUSTOMERS"], y_label="Customers")
        r.bar_chart(b.set_index("BAND")["MONTHLY_REVENUE"], y_label="Monthly revenue")

    st.subheader("Open churn alerts – who should the Retention Agent call first?")
    top_n = st.slider("Show the top N alerts", 10, 200, 25)
    alerts = query("""
        SELECT a.alert_id, c.customer_code, ct.contract_name, s.tenure_months, s.monthly_charge,
               a.risk_score, get_balance(s.subscription_id) AS balance, a.alert_date
          FROM churn_alert a
          JOIN subscription s   ON s.subscription_id = a.subscription_id
          JOIN customer c       ON c.customer_id = s.customer_id
          JOIN contract_type ct ON ct.contract_type_id = s.contract_type_id
         WHERE a.status = 'OPEN'
         ORDER BY a.risk_score DESC, s.monthly_charge DESC
         FETCH FIRST :n ROWS ONLY""", {"n": top_n})
    st.dataframe(alerts, hide_index=True)

# ---------------------------------------------------------------- customer lookup
with tab_customer:
    st.subheader("Customer lookup")
    code = st.text_input("Customer code (e.g. 7590-VHVEG)").strip()
    if code:
        try:
            valid = scalar("SELECT is_valid_customer(:c) FROM dual", {"c": code})
            summary = scalar("SELECT pkg_billing.get_customer_summary(:c) FROM dual", {"c": code})
            st.write(f"**Active customer:** {'Yes' if valid == 'Y' else 'No'}")
            st.code(summary)
            detail = query("""
                SELECT s.subscription_id, ct.contract_name, pm.method_name, NVL(sp.plan_name, 'No internet') AS plan,
                       s.tenure_months, s.monthly_charge, s.status,
                       calc_churn_risk(s.subscription_id) AS risk_score,
                       pkg_churn.risk_band(calc_churn_risk(s.subscription_id)) AS band,
                       get_balance(s.subscription_id) AS balance
                  FROM subscription s
                  JOIN customer c        ON c.customer_id = s.customer_id
                  JOIN contract_type ct  ON ct.contract_type_id = s.contract_type_id
                  JOIN payment_method pm ON pm.payment_method_id = s.payment_method_id
                  LEFT JOIN service_plan sp ON sp.service_plan_id = s.service_plan_id
                 WHERE UPPER(c.customer_code) = UPPER(:c)""", {"c": code})
            st.dataframe(detail, hide_index=True)
            inv = query("""
                SELECT i.invoice_id, i.invoice_number, i.period_start, i.due_date, i.amount, i.status,
                       NVL((SELECT SUM(p.amount) FROM payment p WHERE p.invoice_id = i.invoice_id), 0) AS paid
                  FROM invoice i JOIN subscription s ON s.subscription_id = i.subscription_id
                  JOIN customer c ON c.customer_id = s.customer_id
                 WHERE UPPER(c.customer_code) = UPPER(:c) ORDER BY i.period_start""", {"c": code})
            st.write("**Invoices**")
            st.dataframe(inv, hide_index=True)
        except oracledb.Error as e:
            st.error(ora_message(e))

# ---------------------------------------------------------------- record payment
with tab_payment:
    st.subheader("Record a payment (calls the PL/SQL procedure record_payment)")
    st.caption("The app has no INSERT privilege: the payment is created by the procedure, and the "
               "weekday/holiday trigger decides whether it is allowed. On a weekday Oracle refuses it (ORA-20100) "
               "and the attempt still appears in the audit log.")
    methods = query("SELECT payment_method_id, method_name FROM payment_method ORDER BY 1")
    with st.form("payment"):
        inv_id = st.number_input("Invoice id", min_value=1, step=1)
        amount = st.number_input("Amount", min_value=0.0, step=1.0, format="%.2f")
        method = st.selectbox("Payment method", methods.METHOD_NAME.tolist())
        reference = st.text_input("Provider reference (unique)")
        submitted = st.form_submit_button("Record payment", type="primary")
    if submitted:
        method_id = int(methods.loc[methods.METHOD_NAME == method, "PAYMENT_METHOD_ID"].iloc[0])
        conn = st.session_state.conn
        try:
            with conn.cursor() as cur:
                left_var = cur.var(oracledb.DB_TYPE_NUMBER)
                cur.callproc("record_payment", [int(inv_id), amount, method_id, reference or None, left_var])
            conn.commit()
            st.success(f"Payment recorded. Balance left on invoice {int(inv_id)}: {left_var.getvalue():,.2f}")
        except oracledb.Error as e:
            conn.rollback()
            st.error("Oracle refused the payment: " + ora_message(e))

# ---------------------------------------------------------------- audit log
with tab_audit:
    st.subheader("Audit log – every attempt, ALLOWED or DENIED")
    denied = query("""
        SELECT TO_CHAR(TRUNC(changed_at), 'YYYY-MM-DD') AS day, COUNT(*) AS denied
          FROM audit_log WHERE result = 'DENIED' GROUP BY TRUNC(changed_at) ORDER BY 1""")
    if not denied.empty:
        st.bar_chart(denied.set_index("DAY")["DENIED"], y_label="Denied attempts")
    st.dataframe(query("""
        SELECT audit_id, TO_CHAR(changed_at, 'DD-MON-YYYY HH24:MI:SS') AS when_done, changed_by,
               table_name, action, result, SUBSTR(new_values, 1, 120) AS details
          FROM audit_log WHERE record_id IS NULL
         ORDER BY audit_id DESC FETCH FIRST 30 ROWS ONLY"""), hide_index=True)
