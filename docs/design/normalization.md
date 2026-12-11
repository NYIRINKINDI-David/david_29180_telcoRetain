# Phase II – Entities, Normalization and Field Mapping

**Student:** David Nyirinkindi (29180) · **Course:** INSY 8311 · **Instructor:** Eric Maniraguha
**Dataset:** Telco Customer Churn, 7,043 records, 21 columns (`data/raw/WA_Fn-UseC_-Telco-Customer-Churn.csv`)

All sample rows below are real rows from the raw file. The numeric IDs (customer_id, subscription_id, and so on) are sample surrogate keys; the real ones are generated in Phase IV.

---

## 1. Entities identified (Task 3)

The raw file is one wide table: one row per customer, 21 columns. Reading it as a nested record shows these entities:

| Entity | Why it exists | Source |
|---|---|---|
| CUSTOMER | The person: gender, senior, partner, dependents. Depends on the customer, not on a contract. | Dataset |
| SUBSCRIPTION | The customer's service agreement: phone flags, charges, tenure, status (from Churn). | Dataset |
| CONTRACT_TYPE | `Contract` has 3 repeated values (Month-to-month, One year, Two year). | Dataset |
| PAYMENT_METHOD | `PaymentMethod` has 4 repeated values. | Dataset |
| SERVICE_PLAN | `InternetService` has 2 real plans (DSL, Fiber optic) plus "No". | Dataset |
| ADD_ON_SERVICE | The six add-on columns are the same kind of thing (a service) repeated across columns. | Dataset |
| SUBSCRIPTION_ADD_ON | **Junction table.** A subscription has many add-ons and an add-on belongs to many subscriptions (many-to-many). | Dataset |
| INVOICE | Monthly bill per subscription. Not in the dataset. | Generated |
| PAYMENT | Payment against an invoice. Not in the dataset. | Generated |
| CHURN_ALERT | Alert created by the nightly churn-risk job. | Generated |
| AUDIT_LOG | Log of changes written by the audit trigger. | Generated |

That gives **11 tables**: 7 derived from the dataset (at least 5 required) and 4 generated for the business process from Phase I.

---

## 2. Step-by-step normalization (Task 4)

### UNF: one customer record with a repeating group

One record is one customer, but the six add-on columns are a **repeating group**: the same attribute (an add-on and its value) appears six times in one row. Shown as a nested record (customer 3668-QPYBK):

```json
{ "customerID": "3668-QPYBK", "gender": "Male", "SeniorCitizen": 0, "Partner": "No", "Dependents": "No",
  "tenure": 2, "PhoneService": "Yes", "MultipleLines": "No", "InternetService": "DSL",
  "add_ons": [ {"OnlineSecurity": "Yes"}, {"OnlineBackup": "Yes"}, {"DeviceProtection": "No"},
               {"TechSupport": "No"}, {"StreamingTV": "No"}, {"StreamingMovies": "No"} ],
  "Contract": "Month-to-month", "PaperlessBilling": "Yes", "PaymentMethod": "Mailed check",
  "MonthlyCharges": 53.85, "TotalCharges": 108.15, "Churn": "Yes" }
```

Raw rows (abbreviated):

| customerID | gender | tenure | InternetService | OnlineSecurity | OnlineBackup | DeviceProtection | TechSupport | StreamingTV | StreamingMovies | Contract | MonthlyCharges |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 7590-VHVEG | Female | 1 | DSL | No | Yes | No | No | No | No | Month-to-month | 29.85 |
| 5575-GNVDE | Male | 34 | DSL | Yes | No | Yes | No | No | No | One year | 56.95 |
| 3668-QPYBK | Male | 2 | DSL | Yes | Yes | No | No | No | No | Month-to-month | 53.85 |
| 9237-HQITU | Female | 2 | Fiber optic | No | No | No | No | No | No | Month-to-month | 70.70 |

### 1NF: remove the repeating group

**Split:** the six add-on columns become **one row per (customer, add-on)**, so every column holds one value and the key is `(customerID, add_on)`.
**Dependency removed:** the **repeating group** of add-on columns.

Real rows for customer 5575-GNVDE (the customer has six such rows; five are shown):

| customerID | add_on | add_on_value | gender | tenure | InternetService | Contract | MonthlyCharges |
|---|---|---|---|---|---|---|---|
| 5575-GNVDE | OnlineSecurity | Yes | Male | 34 | DSL | One year | 56.95 |
| 5575-GNVDE | OnlineBackup | No | Male | 34 | DSL | One year | 56.95 |
| 5575-GNVDE | DeviceProtection | Yes | Male | 34 | DSL | One year | 56.95 |
| 5575-GNVDE | TechSupport | No | Male | 34 | DSL | One year | 56.95 |
| 5575-GNVDE | StreamingTV | No | Male | 34 | DSL | One year | 56.95 |

Problem left: the customer columns (gender, tenure, ...) are repeated on every row.

### 2NF: remove partial dependencies

**Split:** `gender`, `tenure`, `InternetService`, `Contract`, `MonthlyCharges` and every other customer-level column depend only on `customerID`, which is **part** of the key `(customerID, add_on)`. They move to their own table (SUBSCRIPTION_PROFILE below); only the add-on value stays with the full key.
**Dependency removed:** **partial dependency** (customer columns depend on only part of the composite key).

SUBSCRIPTION_PROFILE (key: customerID), real rows:

| customerID | gender | Partner | tenure | PhoneService | MultipleLines | InternetService | Contract | PaymentMethod | MonthlyCharges | TotalCharges | Churn |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 7590-VHVEG | Female | Yes | 1 | No | No phone service | DSL | Month-to-month | Electronic check | 29.85 | 29.85 | No |
| 5575-GNVDE | Male | No | 34 | Yes | No | DSL | One year | Mailed check | 56.95 | 1889.5 | No |
| 3668-QPYBK | Male | No | 2 | Yes | No | DSL | Month-to-month | Mailed check | 53.85 | 108.15 | Yes |
| 9237-HQITU | Female | No | 2 | Yes | No | Fiber optic | Month-to-month | Electronic check | 70.70 | 151.65 | Yes |

CUSTOMER_ADD_ON (key: customerID + add_on), real rows:

| customerID | add_on | add_on_value |
|---|---|---|
| 5575-GNVDE | OnlineSecurity | Yes |
| 5575-GNVDE | OnlineBackup | No |
| 3668-QPYBK | OnlineSecurity | Yes |
| 3668-QPYBK | OnlineBackup | Yes |
| 7590-VHVEG | OnlineBackup | Yes |

### 3NF: remove transitive dependencies

Each split below removes a non-key column that depends on another non-key column.

| # | Split | Dependency removed (one sentence) |
|---|---|---|
| 1 | Customer columns (`gender`, `SeniorCitizen`, `Partner`, `Dependents`) move to **CUSTOMER** | **Transitive:** subscription → customer → gender, so the person's attributes depend on the customer, not on the subscription. |
| 2 | `Contract` moves to **CONTRACT_TYPE** (with `duration_months`) | **Transitive:** the contract name determines its duration (1, 12 or 24 months), and the name repeats 7,043 times in the file. |
| 3 | `PaymentMethod` moves to **PAYMENT_METHOD** (with `is_automatic`) | **Transitive:** the method name determines whether it is automatic, and today this fact is hidden inside the text "Bank transfer (automatic)". |
| 4 | `InternetService` moves to **SERVICE_PLAN** | **Transitive:** the plan name repeats on every row, and the value "No" means no plan, which becomes an empty foreign key. |
| 5 | Add-on columns move to **ADD_ON_SERVICE** and **SUBSCRIPTION_ADD_ON** | **Repeating group and many-to-many:** a row exists only where the value is "Yes". "No" and "No internet service" create no row, which removes 9,156 redundant cells. |
| 6 | `MultipleLines` = "No phone service" becomes empty | **Redundant value:** it repeats `PhoneService` = No (682 of 682 records), so it is stored as empty instead. |

Final 3NF tables with real rows:

**CUSTOMER**

| customer_id | customer_code | gender | is_senior | has_partner | has_dependents |
|---|---|---|---|---|---|
| 1 | 7590-VHVEG | Female | N | Y | N |
| 2 | 5575-GNVDE | Male | N | N | N |
| 3 | 3668-QPYBK | Male | N | N | N |
| 4 | 9237-HQITU | Female | N | N | N |

**CONTRACT_TYPE**

| contract_type_id | contract_name | duration_months |
|---|---|---|
| 1 | Month-to-month | 1 |
| 2 | One year | 12 |
| 3 | Two year | 24 |

**PAYMENT_METHOD**

| payment_method_id | method_name | is_automatic |
|---|---|---|
| 1 | Electronic check | N |
| 2 | Mailed check | N |
| 3 | Bank transfer | Y |
| 4 | Credit card | Y |

**SERVICE_PLAN**

| service_plan_id | plan_name |
|---|---|
| 1 | DSL |
| 2 | Fiber optic |

**ADD_ON_SERVICE**

| add_on_id | add_on_name |
|---|---|
| 1 | OnlineSecurity |
| 2 | OnlineBackup |
| 3 | DeviceProtection |
| 4 | TechSupport |
| 5 | StreamingTV |
| 6 | StreamingMovies |

**SUBSCRIPTION**

| subscription_id | customer_id | contract_type_id | payment_method_id | service_plan_id | phone_service | multiple_lines | paperless_billing | tenure_months | monthly_charge | total_charges | status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 | 1 | 1 | N | (empty) | Y | 1 | 29.85 | 29.85 | ACTIVE |
| 2 | 2 | 2 | 2 | 1 | Y | N | N | 34 | 56.95 | 1889.50 | ACTIVE |
| 3 | 3 | 1 | 2 | 1 | Y | N | Y | 2 | 53.85 | 108.15 | CANCELLED |
| 4 | 4 | 1 | 1 | 2 | Y | N | Y | 2 | 70.70 | 151.65 | CANCELLED |

(`status` comes from `Churn`: No → ACTIVE, Yes → CANCELLED.)

**SUBSCRIPTION_ADD_ON** (junction; one row per "Yes")

| subscription_id | add_on_id | Meaning |
|---|---|---|
| 1 | 2 | 7590-VHVEG has OnlineBackup |
| 2 | 1 | 5575-GNVDE has OnlineSecurity |
| 2 | 3 | 5575-GNVDE has DeviceProtection |
| 3 | 1 | 3668-QPYBK has OnlineSecurity |
| 3 | 2 | 3668-QPYBK has OnlineBackup |

Customer 9237-HQITU has no add-ons, so it has no rows here.

**Generated tables** (INVOICE, PAYMENT, CHURN_ALERT, AUDIT_LOG) are not in the dataset. They are filled by `generate_invoice`, `record_payment`, `calc_churn_risk` and the audit trigger. Their columns are in `data_dictionary.md`.

**3NF check:** every non-key column depends on the key, the whole key, and nothing but the key. Each lookup table (CONTRACT_TYPE, PAYMENT_METHOD, SERVICE_PLAN, ADD_ON_SERVICE) holds one fact once, and the junction table has only its two foreign keys.

---

## 3. Raw field mapping (Task 5)

Every one of the 21 raw columns is used. Nothing is dropped, but two redundant *values* are (see rows 8 and 10 to 15).

| # | Raw field | Target table.column | Conversion needed in Phase IV |
|---|---|---|---|
| 1 | customerID | CUSTOMER.customer_code (unique) | None. A new numeric `customer_id` is generated as the primary key. |
| 2 | gender | CUSTOMER.gender | None (Male / Female). |
| 3 | SeniorCitizen | CUSTOMER.is_senior | Number 0/1 → Y/N. |
| 4 | Partner | CUSTOMER.has_partner | Text Yes/No → Y/N. |
| 5 | Dependents | CUSTOMER.has_dependents | Text Yes/No → Y/N. |
| 6 | tenure | SUBSCRIPTION.tenure_months | Text → NUMBER. Also used to estimate `start_date`. |
| 7 | PhoneService | SUBSCRIPTION.phone_service | Yes/No → Y/N. |
| 8 | MultipleLines | SUBSCRIPTION.multiple_lines | "No phone service" → empty (NULL, 682 rows); Yes/No → Y/N. |
| 9 | InternetService | SUBSCRIPTION.service_plan_id → SERVICE_PLAN.plan_name | Lookup the plan ID; "No" → empty FK (1,526 rows). |
| 10 | OnlineSecurity | ADD_ON_SERVICE row + SUBSCRIPTION_ADD_ON | Column name becomes a row; insert a junction row only when value = "Yes". "No" and "No internet service" create no row. |
| 11 | OnlineBackup | same as 10 | same as 10 |
| 12 | DeviceProtection | same as 10 | same as 10 |
| 13 | TechSupport | same as 10 | same as 10 |
| 14 | StreamingTV | same as 10 | same as 10 |
| 15 | StreamingMovies | same as 10 | same as 10 |
| 16 | Contract | SUBSCRIPTION.contract_type_id → CONTRACT_TYPE.contract_name | Lookup ID. `duration_months` (1, 12, 24) is added by us. |
| 17 | PaperlessBilling | SUBSCRIPTION.paperless_billing | Yes/No → Y/N. |
| 18 | PaymentMethod | SUBSCRIPTION.payment_method_id → PAYMENT_METHOD.method_name | Split "(automatic)" into the `is_automatic` flag (Y for bank transfer and credit card) and keep a clean method name. |
| 19 | MonthlyCharges | SUBSCRIPTION.monthly_charge | Text → NUMBER with 2 decimals. |
| 20 | TotalCharges | SUBSCRIPTION.total_charges | Text → NUMBER. **11 blank values** must be handled (decision documented in Phase IV). |
| 21 | Churn | SUBSCRIPTION.status | Yes → CANCELLED, No → ACTIVE. |

**Columns that do not come from the raw file:** `start_date` and `end_date` (estimated from `tenure`), the INVOICE and PAYMENT rows, CHURN_ALERT and AUDIT_LOG.

**Cleaning checklist for Phase IV (from this mapping):**
1. Convert the 11 blank `TotalCharges` and the other text numbers to NUMBER.
2. Convert Yes/No and 0/1 flags to one style (Y/N).
3. Replace "No phone service" with empty and "No internet service" with no junction row.
4. Split "(automatic)" out of PaymentMethod.
5. Build the lookup tables first, then CUSTOMER, SUBSCRIPTION and SUBSCRIPTION_ADD_ON.
6. Generate dates, invoices and payments with procedures.

---

## 4. In-class demo (5 minutes): record 3668-QPYBK

| Raw value | Ends up in |
|---|---|
| customerID 3668-QPYBK | CUSTOMER.customer_code (customer_id 3) |
| gender Male, SeniorCitizen 0, Partner No, Dependents No | CUSTOMER.gender = Male, is_senior = N, has_partner = N, has_dependents = N |
| tenure 2 | SUBSCRIPTION.tenure_months = 2 |
| PhoneService Yes, MultipleLines No | SUBSCRIPTION.phone_service = Y, multiple_lines = N |
| InternetService DSL | SUBSCRIPTION.service_plan_id = 1 (SERVICE_PLAN: DSL) |
| OnlineSecurity Yes, OnlineBackup Yes | 2 rows in SUBSCRIPTION_ADD_ON: (3, 1) and (3, 2) |
| DeviceProtection, TechSupport, StreamingTV, StreamingMovies = No | No rows |
| Contract Month-to-month | SUBSCRIPTION.contract_type_id = 1 (CONTRACT_TYPE) |
| PaperlessBilling Yes | SUBSCRIPTION.paperless_billing = Y |
| PaymentMethod Mailed check | SUBSCRIPTION.payment_method_id = 2 (PAYMENT_METHOD, not automatic) |
| MonthlyCharges 53.85, TotalCharges 108.15 | SUBSCRIPTION.monthly_charge, total_charges |
| Churn Yes | SUBSCRIPTION.status = CANCELLED |
