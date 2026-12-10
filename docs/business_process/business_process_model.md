# Phase I – Business Process Model: TelcoRetain

**Student:** David Nyirinkindi (29180) · **Course:** INSY 8311 · **Instructor:** Eric Maniraguha
**Modeling tool:** diagrams.net (draw.io) · **Published diagram link:** <PASTE LINK HERE>

## 1. Business process

**Monthly Billing, Payment Collection and Churn-Risk Flagging**

| Item | Description |
|---|---|
| Purpose | Bill each active subscriber every cycle, record what they pay, and detect subscribers likely to leave. |
| Objectives | Invoice every active subscription; match every payment to an invoice; alert retention staff about high-risk customers before they churn. |
| Expected outcome | Every active subscription has an invoice, every payment is linked to an invoice, and high-risk customers have an open churn alert. |
| Problem addressed | Subscribers leave unnoticed, and unpaid balances are not tracked per customer. |
| Why it is important | It protects recurring revenue (the core income of a telecom) and gives management a live view of receivables and churn. |

## 2. Actors and responsibilities

| Actor | Type | Responsibility |
|---|---|---|
| Customer | External user | Receives the invoice, pays, may request cancellation. |
| Billing Officer | Employee (Billing Department) | Monitors billing runs, resolves overpayments and disputes. |
| Retention Agent | Employee (Customer Care) | Reviews churn alerts, contacts at-risk customers, offers a plan change or discount, records the outcome. |
| Retention Manager | Management | Consults receivables and churn reports to make retention and revenue decisions. |
| Payment Provider | External system (mobile money / bank) | Processes the payment and confirms success or failure. |
| Oracle DB / Scheduler | System | Runs `generate_invoice`, `record_payment`, `calc_churn_risk`, the triggers and the nightly job. |

## 3. Process flow (summary of the diagram)

**Flow A: billing and payment**
1. Start: billing cycle date reached (System).
2. Cursor loop over active subscriptions; `generate_invoice` creates one invoice each.
3. System sends the invoice notification; Customer receives it.
4. Decision: pay now? **No** → end, invoice stays UNPAID. **Yes** → choose payment method and pay.
5. Payment Provider processes the payment. Decision: successful? **No** → failure notice, invoice stays UNPAID.
6. **Yes** → `record_payment` creates the payment and updates the invoice.
7. Decision: amount greater than balance? **Yes** → overpayment exception; Billing Officer resolves. **No** → invoice marked PAID. End A.

**Flow B: churn risk, retention and cancellation**
1. Start: nightly scheduler job (timer).
2. `calc_churn_risk` scores every subscriber. Decision: score at or above threshold? **No** → End B (no action).
3. **Yes** → system creates a CHURN_ALERT; Retention Agent reviews, contacts the customer, offers a deal.
4. Decision: retained? **Yes** → alert closed as RETAINED, End C.
5. **No** → customer requests cancellation; the cancellation trigger checks for an unpaid balance.
6. Decision: unpaid balance? **Yes** → cancellation blocked until settled. **No** → subscription set to CANCELLED (archived, not deleted), End D.
7. Audit trigger writes every insert, update and delete to AUDIT_LOG.

## 4. Data-generating activities (CRUD table)

| # | Activity | Type | Table(s) | Information created or used |
|---|---|---|---|---|
| 1 | Billing cursor loop | **R**etrieve | SUBSCRIPTION, SERVICE_PLAN, CONTRACT_TYPE | Active subscriptions, monthly price |
| 2 | `generate_invoice` | **C**reate | INVOICE | Invoice number, customer, billing period, amount, due date, status |
| 3 | Customer chooses payment method | **R**etrieve | PAYMENT_METHOD | Available payment methods |
| 4 | `record_payment` | **C**reate / **U**pdate | PAYMENT, INVOICE | Payment amount, date, method, reference; invoice status and balance |
| 5 | Overpayment check and resolution | **R**etrieve / **U**pdate | INVOICE | Outstanding balance; adjusted or refunded amount |
| 6 | `calc_churn_risk` | **R**etrieve | CUSTOMER, INVOICE, PAYMENT, CONTRACT_TYPE | Tenure, late payments, contract type |
| 7 | Flag high-risk customer | **C**reate | CHURN_ALERT | Customer, score, alert date, status |
| 8 | Retention Agent handles alert | **U**pdate | CHURN_ALERT | Status, notes, outcome |
| 9 | Cancellation trigger check | **R**etrieve | INVOICE | Unpaid balance |
| 10 | Cancel subscription | **U**pdate / **D** (archive) | SUBSCRIPTION | Status = CANCELLED, end date; record kept, not deleted |
| 11 | Audit trigger | **C**reate | AUDIT_LOG | Table, action, old and new values, user, timestamp |
| 12 | Management reports | **R**etrieve | INVOICE, CHURN_ALERT | Receivables, number of at-risk customers |

**Delete/archive note:** subscriptions are archived (status change) rather than physically deleted, so billing and churn history is preserved.

## 5. Decision points

| Decision | Outcome rule |
|---|---|
| Pay now? | Yes → payment path; No → invoice stays UNPAID |
| Payment successful? | Provider confirmation decides; failure leaves invoice UNPAID |
| Amount greater than balance? | Yes → overpayment exception to Billing Officer; No → mark PAID |
| Score at or above threshold? | Threshold set in `pkg_churn`; Yes → create alert |
| Customer retained? | Yes → close alert; No → cancellation request |
| Unpaid balance? | Yes → trigger blocks cancellation; No → archive as CANCELLED |
