# Phase V – PL/SQL Development (TelcoRetain)

**Student:** David Nyirinkindi (29180) · **Group:** C · **PDB:** `c_29180_david_telcoretain_db` · **Schema:** `david_admin`

## Objects (run in this order – `plsql/run_all_phase5.sql` does it for you)
| # | Object | Kind | Parameters / returns | Business task |
|---|---|---|---|---|
| 01 | `pkg_constants` | Package (spec only) | constants + named exceptions | One place for values that may change and for error codes |
| 02 | `get_customer_id` | Function – **lookup** | IN code → customer_id | Find a customer from the code staff and the app type |
| 03 | `is_valid_customer` | Function – **validation** | IN code → 'Y'/'N' | Check a code is well-formed and belongs to an ACTIVE customer |
| 04 | `get_balance` | Function – **calculation** | IN subscription → amount owed | Unpaid balance = billed − paid |
| 05 | `calc_churn_risk` | Function – **calculation** | IN subscription → score 0–100 | Churn-risk score (the project's innovation) |
| 06 | `apply_loyalty_discount` | Procedure | IN subscription, **IN OUT** amount | 5 % off from 24 months, 10 % from 48 months |
| 07 | `generate_invoice` | Procedure | IN subscription, IN period, **OUT** invoice_id | Bill one ACTIVE subscription for one month |
| 08 | `record_payment` | Procedure | IN invoice, amount, method, reference, **OUT** balance left | Record money received, mark invoice PAID |
| 09 | `cancel_subscription` | Procedure | IN subscription, **OUT** message | Cancel only when nothing is owed; close open alerts |
| 10 | `pkg_billing` | Package | `run_monthly_billing`, `mark_overdue`, `get_customer_summary`; private `log_line`, `is_already_billed` | Monthly billing cycle (explicit cursor) |
| 11 | `pkg_churn` | Package | `flag_high_risk`, `risk_band`; private `log_line` | Nightly churn flagging (BULK COLLECT + FORALL) |
| 12–16 | `plsql/analytics/*` | Window-function queries | RANK, LAG, running SUM, NTILE, RATIO_TO_REPORT | Business questions written at the top of each file |

Score rules of `calc_churn_risk`: month-to-month +35 / one year +10; tenure <6 +25, <12 +18, <24 +10; manual payment +10; Fiber optic +10; internet without TechSupport or OnlineSecurity +10; paperless +5; unpaid balance +5 (max 100). Checked on the raw data before coding: at the threshold of 70 it flags 972 of 5,174 active customers (19 %) and would have scored 1,266 of the 1,869 customers who really left (68 %) as high risk.

## Design questions

**1. Which business problem does each subprogram solve, and why in the database?**
See the table above. The logic lives in the database because billing amounts, payment rules and churn scores must be identical no matter which tool calls them (SQL*Plus, the Phase VII app, the scheduler). If the rules were in an application, a second tool could skip them. In the database they run next to the data, inside the same transaction, and Phase VI triggers can rely on them (for example `get_balance`).

**2. How will the code keep working if a column type or size changes?**
Every parameter and variable that holds column data is declared with `%TYPE` (for example `p_invoice_id IN invoice.invoice_id%TYPE`). If `invoice.amount` changes from `NUMBER(10,2)` to `NUMBER(12,2)`, the code recompiles with the new type automatically; nothing has to be edited.

**3. Which values might change, and how are they kept out of the code?**
Due days (10), the high-risk threshold (70), the bulk batch size (500) and the loyalty discount steps (24 months 5 %, 48 months 10 %) are constants in `pkg_constants`. Changing a business rule means changing one line in one package. Error codes are also declared there once as named exceptions.

**4. Which Oracle errors can each subprogram raise, and how are they turned into clear messages?**
| Code | Name | Raised by | Message the user sees |
|---|---|---|---|
| -20001 | e_unknown_customer | get_customer_id, get_customer_summary | Unknown customer code: … |
| -20002 | e_overpayment | record_payment | Overpayment: invoice N only has X left to pay |
| -20003 | e_invoice_already_paid | record_payment | Invoice N is already PAID |
| -20004 | e_unpaid_balance | cancel_subscription | Cannot cancel subscription N: unpaid balance of X |
| -20005 | e_not_active | generate_invoice, cancel_subscription | Subscription N is not ACTIVE / is already CANCELLED |
| -20006 | e_invalid_amount | apply_loyalty_discount, record_payment | Amount must be greater than 0 |
| -20007 | e_unknown_subscription | get_balance, calc_churn_risk, procedures | Unknown subscription id: N |
| -20008 | e_duplicate_invoice | generate_invoice (DUP_VAL_ON_INDEX) | Subscription N already has an invoice for MON-YYYY |
| -20009 | e_unknown_invoice | record_payment (NO_DATA_FOUND) | Unknown invoice id: N |
| -20010 | e_duplicate_reference | record_payment (DUP_VAL_ON_INDEX) | Payment reference … was already used |
| -20011/-20012 | – | pkg_billing / pkg_churn | Billing period required / Threshold must be between 0 and 100 |
Predefined exceptions used: `NO_DATA_FOUND`, `DUP_VAL_ON_INDEX`, `VALUE_ERROR`, `OTHERS`. Oracle's technical errors are caught and re-raised with `RAISE_APPLICATION_ERROR` and a sentence a billing officer understands.

**5. Where does each COMMIT happen, and why?**
Single-action procedures (`generate_invoice`, `record_payment`, `cancel_subscription`, `apply_loyalty_discount`) **never commit**: the caller decides, so they can be combined into one larger unit (for example "create invoice and take payment" must succeed or fail together – test T1). `record_payment` uses `SAVEPOINT sp_record_payment` and rolls back only its own work on error. Batch jobs (`pkg_billing.run_monthly_billing`, `mark_overdue`, `pkg_churn.flag_high_risk`) own their transaction and **commit at the end**; in the billing loop each row has a savepoint, so one bad subscription is skipped and logged instead of stopping the whole run.

**6. What does each window-function result tell the business?** See the comment block at the top of each file in `plsql/analytics/` and the saved results in `tests/results/12–16`:
RANK → which high-value customers to protect first; LAG → whether billed revenue and collections rise or fall month to month; running SUM → how early in a customer's life churn happens (focus on new customers); NTILE → how much monthly revenue sits in the riskiest 25 %; RATIO_TO_REPORT + AVG OVER → which payment methods carry revenue and churn more than average (move them to automatic payment).

**7. How do I prove every object compiled?**
Each script ends with `SHOW ERRORS`, and `tests/00_compile_check.sql` lists every function, procedure and package with `STATUS = VALID` and shows `COMPILE_ERRORS = 0` from `USER_ERRORS` (result in `tests/results/00_compile_check.txt`).

**8. Naming convention**
| Item | Convention | Example |
|---|---|---|
| Procedures | verb_noun | `generate_invoice`, `record_payment` |
| Functions | get_ / is_ / calc_ | `get_balance`, `is_valid_customer`, `calc_churn_risk` |
| Packages | pkg_ | `pkg_billing` |
| Cursors | cur_ | `cur_active_subs`, `cur_risky` |
| Exceptions | e_ | `e_overpayment` |
| Parameters / cursor parameters | p_ / cp_ | `p_invoice_id`, `cp_threshold` |
| Variables / constants / types | v_ / c_ / t_ | `v_balance`, `c_due_days`, `t_sub_ids` |
| Savepoints | sp_ | `sp_record_payment` |
A convention lets anyone (and the instructor) tell at a glance what an identifier is and where it comes from, and avoids clashes between a parameter and a column with the same name. The procedure and function names keep the names planned in Phase 0.

**Explicit cursor vs bulk:** `pkg_billing.run_monthly_billing` uses an explicit cursor one row at a time, because each row calls `generate_invoice` and needs its own savepoint and error handling. `pkg_churn.flag_high_risk` uses `BULK COLLECT … LIMIT 500` and `FORALL`, because it only inserts alerts: fetching and inserting 500 rows per round trip is much faster than one at a time and keeps memory bounded.

## Testing questions
1. **Normal inputs** – every subprogram has at least one normal test (F1.1, F2.1, F3.1, F4.1, P1.1, P2.1, P3.1, P4.4, K1, K3.1, K4.1); all must show PASS.
2. **Edge cases** – boundaries of the business rules: tenure exactly 24 and 48 vs 23 (P1.2–P1.4), mid-month date (P2.2), paying the exact remaining amount (P3.4), score exactly 70 vs 69 (K3.2–K3.3), lower-case code with spaces (F1.2), re-running billing and churn jobs without duplicates (K1.1, K2.1).
3. **Invalid inputs** – unknown ids/codes, NULLs, amount 0, overpayment, paid invoice, duplicate reference, unknown payment method, cancel with balance; each shows the ORA- code it raises.
4. **Recording** – every test prints one line: id, description, expected, actual, PASS/FAIL. Output is spooled to `tests/results/*.txt` and shown in screenshots.
5. **Failed transaction leaves data unchanged** – `tests/05_transaction_test.sql`: invoice + payment as one unit, payment fails, ROLLBACK → invoice and payment counts are the same as before (T1); SAVEPOINT keeps the good step only (T2).

## Results (my reading) – from my run on 12-DEC-2026 (`tests/results/12–16`)
| Analysis | What my data shows | Decision it supports |
|---|---|---|
| 12 RANK top payers | The top payers on two-year contracts pay up to 118.75 per month. The top 5 month-to-month payers still pay 112.90–116.50, and some of them have been customers for 55–72 months (e.g. 8016-NCFVO: 116.50, 55 months). There is a tie at rank 5 in "One year" (two customers at 116.25), which RANK shows by giving both rank 5. | Offer the high-paying month-to-month customers a one- or two-year contract: they bring the most revenue but can leave in any month. |
| 13 LAG month over month | NOV-2026 billed 298,154.89 and collected 186,414.44 (62.5 %). DEC-2026 billed the same amount (change 0, because the simulation adds no new customers or cancellations), and nothing is collected yet because December invoices are only issued on 01-JAN-2027. | Follow up the 37.5 % of November billing that is still unpaid (the OVERDUE invoices) before it becomes bad debt. |
| 14 Running total of churn by tenure | Among customers who left within their first 24 months (1,331), 380 left after only 1 month (28.5 %), half had left by month 4 (51.1 %), and three quarters by month 11 (75.1 %). | Put retention effort on new customers: welcome calls and offers in the first 3–4 months. |
| 15 NTILE risk quartiles | The riskiest quarter of active customers (1,293 customers, scores 65–100) brings 79,300.55 per month, about 25 % of all active monthly revenue (316,985.75). The safest quarter scores only 5–20. | The retention team should work the quartile-4 list first: that is the revenue the churn alerts can save. |
| 16 Payment method share | Electronic check brings the most revenue (30.3 %) but has the highest churn (45.3 %), 21.2 points above the average of the four methods. Automatic methods (bank transfer 16.7 %, credit card 15.2 %) are well below the average. | Encourage electronic-check customers to switch to automatic payment; this is also why manual payment adds +10 to the churn score. |
