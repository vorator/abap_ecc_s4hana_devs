# Background Batch Processing & Application Logging - SAP ECC / NetWeaver 7.52

## 🎯 Overview
Unattended batch processing prototype that executes multi-currency financial conversions against historical exchange rates (`ZTB_FX_RATES`), isolates item-level validation errors without aborting the batch run, persists structured audit trails in the **Business Application Log (`SLG1`)**, and outputs spool-ready OO ALV reports via **Background Jobs (`SM36` / `SM37`)**.

## 🏗️ Architecture (4 Layers)
1. **Application Log Customizing (`SLG0`):** Defines the cross-client Log Object (`ZBATCH_FX`) and Subobject (`ZCONV_RUN`) to categorize, filter, and manage retention periods for batch execution logs.
2. **Application Log OO Wrapper (`ZCL_APP_LOGGER`):** Encapsulates procedural `BAL_*` function modules (`BAL_LOG_CREATE`, `BAL_LOG_MSG_ADD`, `BAL_DB_SAVE`) into a reusable class, mapping severities (`I`/`W`/`E`) to `SLG1` problem classes and formatting free-text messages up to 200 characters via standard message `00(398)`.
3. **Batch Conversion Engine (`ZCL_BATCH_PROCESSOR`):** Processes conversion payloads against `ZTB_FX_RATES`, isolating invalid amounts and missing currency pairs (`Error`), flagging high-value thresholds (`Warning`), and tracking execution metrics (`Total`, `OK`, `Warnings`, `Errors`) under a unique `External ID`.
4. **Execution & Spool Layer (`ZREP_BATCH_PROCESSOR`):** Background-ready executable report (`sy-batch`) that commits log handles explicitly (`COMMIT WORK AND WAIT`) and renders results via `CL_SALV_TABLE` (automatically routed to the job Spool when executed in background).

## Repository Objects (Package `Z_BATCH_APP_LOG`)

| Object | Type | Description |
| :--- | :--- | :--- |
| `ZCL_APP_LOGGER` | ABAP Class | Object-oriented wrapper for `BAL_LOG_CREATE`, `BAL_LOG_MSG_ADD`, and `BAL_DB_SAVE` |
| `ZCL_BATCH_PROCESSOR` | ABAP Class | Multi-currency batch conversion engine with item-level fault isolation |
| `ZREP_BATCH_PROCESSOR` | Executable Report | Selection screen (`P_BATCH`), explicit LUW commit, and `CL_SALV_TABLE` spool output |

## 🛠️ Infrastructure Prerequisites (Manual Setup)
Because `SLG0` object definitions (`BALOBJ` / `BALSUB`) and background job schedules are not transported via `abapGit`, replicate the following configuration when deploying to another NetWeaver 7.52 instance:

1. **Application Log Object (`SLG0`):**
  - Create **Object:** `ZBATCH_FX` (*Batch FX Conversion Processing*)
  - Select `ZBATCH_FX`, open **Sub-objects**, and create **Sub-object:** `ZCONV_RUN` (*Currency Conversion Batch Run*)
2. **Background Job Scheduling (`SM36` / `SM37`):**
  - **Job Name:** `Z_FX_BATCH_CONVERSION` | **Job Class:** `C`
  - **Step 1 (ABAP Program):** `ZREP_BATCH_PROCESSOR`
  - **Start Condition:** `Immediate` (or periodic schedule)
3. **Log Auditing (`SLG1`):**
  - Filter by **Object:** `ZBATCH_FX` and **Subobject:** `ZCONV_RUN` to inspect traffic-light statuses and problem classes grouped by `External ID`.

## 📸 Showcase
<img width="3846" height="1039" alt="image" src="https://github.com/user-attachments/assets/bbf92fb2-2252-4749-8488-c1efc8e50f05" />


## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
