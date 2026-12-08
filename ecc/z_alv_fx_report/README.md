# Classic ALV Reporting & Multi-Currency FX Aggregation
# @SAP ECC/NetWeaver 7.52

## 🎯 Overview
Analytical reporting prototype built with Classic OO ALV (`CL_SALV_TABLE`) that aggregates multi-currency Accounts Payable invoices (`ZTB_AP_INVOICES`) at the database level, converts total exposure into `EUR` against historical exchange rates (`ZTB_FX_RATES`), flags overdue open items with traffic-light icons and cell-level conditional coloring, and provides vendor-level subtotals, persistent layout variants (`F4`), an executive `TOP_OF_LIST` KPI header, and interactive hotspot drill-down to granular invoice popups.

## 🏗️ Architecture (4 Layers)
1. **Persistence & Seed Data Layer (`ZTB_AP_INVOICES` / `ZREP_SEED_AP_INVOICES`):** Defines a self-contained transparent table for multi-currency vendor invoices with currency-key referencing (`AMOUNT` → `CURRENCY`), paired with an idempotent seed program generating 12 sample invoices across 4 vendors, 4 currencies (`EUR`, `USD`, `GBP`, `CHF`), 3 statuses (`O` Open, `P` Paid, `B` Blocked), and relative due dates.
2. **SQL Aggregation & FX Conversion Engine (`ZCL_ALV_FX_REPORT->fetch_data`):** Performs Open SQL 7.52 database-level aggregation (`GROUP BY`, `SUM`, `COUNT`) per vendor and document currency, isolates overdue open invoices (`STATUS = 'O'` and `DUE_DATE < sy-datum`), resolves the latest exchange rates from `ZTB_FX_RATES` (`BASE_CURR = 'EUR'`), calculates converted EUR exposure, and populates status icons (`@08@` / `@09@` / `@0A@`) alongside cell-level colors (`LVC_T_SCOL`).
3. **OO ALV Presentation & Interactivity Layer (`ZCL_ALV_FX_REPORT` / `CL_SALV_TABLE`):** Configures full ALV toolbar functions, explicit currency-column binding (`set_currency_column`), grand totals (`get_aggregations`), vendor subtotals (`get_sorts`), layout variant saving (`CL_SALV_LAYOUT`), an executive KPI header (`CL_SALV_FORM_LAYOUT_GRID`), and a `LINK_CLICK` event handler on `VENDOR_ID` hotspots that opens a secondary popup ALV with individual invoice details.
4. **Selection & Execution Layer (`ZREP_ALV_FX_REPORT`):** Thin executable report providing dynamic `SELECT-OPTIONS` filters (`Vendor ID`, `Document Currency`, `Invoice Status`) and `F4` layout variant value help (`AT SELECTION-SCREEN ON VALUE-REQUEST`) wired statically to `zcl_alv_fx_report=>f4_layout( )`.

### Repository Objects (Package `Z_ALV_FX_REPORT`)

| Object | Type | Description |
| :--- | :--- | :--- |
| `ZTB_AP_INVOICES` | Transparent Table | Multi-currency Accounts Payable invoices table (`INVOICE_ID`, `VENDOR_ID`, `DUE_DATE`, `AMOUNT`, `CURRENCY`, `STATUS`) |
| `ZREP_SEED_AP_INVOICES` | Executable Report | Idempotent seed program loading 12 multi-currency test invoices into `ZTB_AP_INVOICES` |
| `ZCL_ALV_FX_REPORT` | ABAP Class | Controller handling SQL aggregation, FX conversion, `CL_SALV_TABLE` formatting, subtotals, `TOP_OF_LIST`, `F4` layout help, and popup drill-down |
| `ZREP_ALV_FX_REPORT` | Executable Report | Selection screen report with dynamic filters, `F4` layout variant lookup, and delegation to `ZCL_ALV_FX_REPORT` |

## 🛠️ Infrastructure Prerequisites (Manual Setup)
Unlike `SLG1` or ALE/IDoc scenarios, this package requires no external SAP Customizing. When deploying via `abapGit` to another NetWeaver 7.52 instance, ensure the following data prerequisites are in place:

1. **FX Rates Dependency (`ZTB_FX_RATES` / `ZDE_FX_RATE`):**
   - Confirm that `ZTB_FX_RATES` and data element `ZDE_FX_RATE` (from the Outbound FX REST API package) exist and contain exchange rates for `BASE_CURR = 'EUR'` covering `USD`, `GBP`, and `CHF`.
2. **Populate Sample Invoices (`SE38`):**
   - Execute `ZREP_SEED_AP_INVOICES` once to insert the 12 test invoices into `ZTB_AP_INVOICES` (verifiable via `SE16N`).
3. **Run & Verify (`SE38`):**
   - Execute `ZREP_ALV_FX_REPORT` to inspect vendor subtotals, EUR totals, overdue cell highlights, and `TOP_OF_LIST` KPIs.
   - Click any `Vendor ID` hotspot to trigger the granular invoice popup ALV, and save a custom ALV layout to test the `F4` variant selector on the selection screen.

## 📸 Showcase
<img width="3837" height="1058" alt="image" src="https://github.com/user-attachments/assets/3d67b5ac-20fe-432f-87ca-6cb1d6780565" />


## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
