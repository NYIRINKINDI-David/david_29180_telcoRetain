# Dataset Card: Telco Customer Churn

## 1. Description

| Item | Value |
|---|---|
| Dataset name | Telco Customer Churn (IBM sample data) |
| Source link | https://www.kaggle.com/datasets/blastchar/telco-customer-churn |
| Licence | <Data files © Original Authors> |
| Format | CSV (comma-separated, ASCII text, one header row) |
| File name | `WA_Fn-UseC_-Telco-Customer-Churn.csv` |
| Location in repo | `data/raw/WA_Fn-UseC_-Telco-Customer-Churn.csv` |
| Size | 7,043 records, 21 columns, 977,501 bytes |
| MD5 checksum | `0f9de68e012bd3aed5fa7cdc9fc421af` (proves the raw file was not edited) |
| Date collected | <10 December 2026> |
| One record represents | One telecom customer: their profile, the services they subscribe to, their contract and billing settings, their monthly and total charges, and whether they left (churned). |

**Raw file rule:** the file in `data/raw/` is stored exactly as downloaded and is never edited. All cleaning is done later (Phase IV) on a copy.

## 2. Personal data (anonymisation check)

| Check | Result |
|---|---|
| Names | None. No name column. |
| Phone numbers | None. `PhoneService` only says Yes or No. |
| ID numbers | None. `customerID` is a coded identifier (pattern `0000-AAAAA`) and not a national ID. 7,043 of 7,043 values match this pattern. |
| Addresses, emails | None. |

The dataset is already anonymous, so no changes were needed. Demographic fields (`gender`, `SeniorCitizen`, `Partner`, `Dependents`) are kept as they are in the source.

## 3. Columns (21)

| # | Column | Meaning | Type as stored |
|---|---|---|---|
| 1 | customerID | Coded customer identifier | text |
| 2 | gender | Male or Female | text |
| 3 | SeniorCitizen | 1 if senior citizen, else 0 | number (0/1) |
| 4 | Partner | Has a partner | text (Yes/No) |
| 5 | Dependents | Has dependents | text (Yes/No) |
| 6 | tenure | Months as a customer | number |
| 7 | PhoneService | Has phone service | text (Yes/No) |
| 8 | MultipleLines | Has multiple phone lines | text (3 values) |
| 9 | InternetService | DSL, Fiber optic or No | text |
| 10 | OnlineSecurity | Online security add-on | text (3 values) |
| 11 | OnlineBackup | Online backup add-on | text (3 values) |
| 12 | DeviceProtection | Device protection add-on | text (3 values) |
| 13 | TechSupport | Tech support add-on | text (3 values) |
| 14 | StreamingTV | Streaming TV add-on | text (3 values) |
| 15 | StreamingMovies | Streaming movies add-on | text (3 values) |
| 16 | Contract | Month-to-month, One year or Two year | text |
| 17 | PaperlessBilling | Receives paperless bill | text (Yes/No) |
| 18 | PaymentMethod | How the customer pays | text (4 values) |
| 19 | MonthlyCharges | Monthly charge | decimal number |
| 20 | TotalCharges | Total charged to date | **text** (see quality issues) |
| 21 | Churn | Whether the customer left | text (Yes/No) |

## 4. Data quality report (counts only, nothing fixed yet)

All counts were computed on the raw file of 7,043 records.

| # | Check | Count | Detail |
|---|---|---|---|
| 1 | Total records | 7,043 | Meets the minimum of 500 records |
| 2 | Missing values in `TotalCharges` | **11** | The cells contain a blank space instead of a number. All 11 are customers with `tenure` = 0 and `Churn` = No. |
| 3 | Missing values in the other 20 columns | 0 | No blanks, and no placeholder text such as NA, NULL or ? |
| 4 | `TotalCharges` stored as text | **7,043** | The whole column is read as text because of the 11 blanks. It must be converted to NUMBER. |
| 5 | Leading or trailing spaces | 11 | The same 11 `TotalCharges` cells |
| 6 | Duplicate rows (all 21 columns) | 0 | |
| 7 | Duplicate `customerID` values | 0 | `customerID` is unique and can be a primary key |
| 8 | Records identical in all 20 non-ID columns | 22 | Different `customerID` but identical attributes. Possible duplicates, but they may also be genuine customers with the same profile, so they are only flagged. |
| 9 | `tenure` = 0 | 11 | Customers in their first month, the same 11 as the blank `TotalCharges` |
| 10 | Negative values | 0 | In `tenure`, `MonthlyCharges` and `TotalCharges` |
| 11 | Values outside the expected range | 0 | `tenure` runs 0 to 72, `MonthlyCharges` 18.25 to 118.75, `TotalCharges` 18.80 to 8,684.80 |
| 12 | `MultipleLines` = "No phone service" | 682 | A third value that repeats `PhoneService` = No (682 of 682 match) |
| 13 | "No internet service" in the 6 add-on columns | 1,526 per column | Repeats `InternetService` = No in each of `OnlineSecurity`, `OnlineBackup`, `DeviceProtection`, `TechSupport`, `StreamingTV` and `StreamingMovies` (9,156 cells in total) |
| 14 | Mixed coding styles | 1 column | `SeniorCitizen` uses 0/1, while the other yes/no columns use the words Yes/No |
| 15 | Different spellings of the same category | 0 | Every category column has only its expected values. `PaymentMethod` has 4 values. |
| 16 | Dates | 0 columns | The file has no date columns, so invoice dates and payment dates must be generated in Phase IV |

### Class balance (for information)
`Churn` = No: 5,174 records (73.46%). `Churn` = Yes: 1,869 records (26.54%).

## 5. Gaps relevant to TelcoRetain

- No invoice, payment, invoice date or due-date data exists in the file, so `INVOICE` and `PAYMENT` will be generated by procedures (simulated).
- No customer start date exists. It can be estimated from `tenure` when subscriptions are built.

## 6. Cleaning checklist for Phase IV (not done yet)

1. Convert `TotalCharges` from text to NUMBER and decide how to treat the 11 blanks (for example, set to 0 or to the first month's charge, and document the choice).
2. Decide whether to keep "No phone service" and "No internet service" as values or store them as absence of a row in a child table.
3. Convert `SeniorCitizen` 0/1 to the same Yes/No style, or convert the Yes/No columns to 0/1.
4. Review the 22 look-alike records before deciding to keep or remove them.
5. Generate invoices, payments and date columns.

