# Master-Detail Transactional Engine (Locks, SNRO & SAP LUW) 
@SAP ECC/NetWeaver 7.52

## 🎯 Overview
Classic transactional Master-Detail engine for Purchase Orders built on SAP ECC / NetWeaver 7.52, implementing the core concurrency and persistence safeguards required in enterprise ERP environments—serving as the classic ABAP architectural counterpart to an S/4HANA RAP Business Object (Early/Late Numbering, Lock Master, and Save Sequence). It combines concurrency-safe document numbering (`SNRO`), pessimistic Write Locks (`SE11` Lock Objects / `SM12`), and atomic multi-table persistence via SAP LUW (`IN UPDATE TASK` / `SM13`) with verified `COMMIT WORK AND WAIT` and `ROLLBACK WORK` handling.

## 🏗️ Architecture (4 Layers)
1. **Master-Detail DDIC Persistence Layer (`ZTB_ORD_HDR` / `ZTB_ORD_ITM` / `ZTT_ORD_ITM`):** Models a relational header-item schema linked by an enforced `1:CN` Foreign Key (`ZTB_ORD_ITM-ORDER_ID` → `ZTB_ORD_HDR-ORDER_ID`), backed by a dedicated `NUMC 10` domain (`ZDOM_ORDER_ID`) and data element (`ZDE_ORDER_ID`), currency/quantity field references, and a table type (`ZTT_ORD_ITM`) enabling pass-by-value serialization into the Update Work Process.
2. **Concurrency & Numbering Infrastructure (`EZ_ORD_HDR` / `ZORD_NR`):**
   - **Pessimistic Locking (`EZ_ORD_HDR`):** Exclusive Write Lock (`E`) covering both `ZTB_ORD_HDR` (primary) and `ZTB_ORD_ITM` (secondary via Foreign Key), generating `ENQUEUE_EZ_ORD_HDR` and `DEQUEUE_EZ_ORD_HDR` with `_scope = '2'` so locks transfer seamlessly from the Dialog Work Process to the Update Task until commit completion.
   - **Safe Numbering (`ZORD_NR`):** Unbuffered `SNRO` Number Range Object consumed via `NUMBER_GET_NEXT` (independent DB LUW) to prevent key collisions under concurrent creation.
3. **Atomic SAP LUW Update Layer (`ZFG_ORDER_LUW` / `Z_ORD_SAVE_UPDATE`):** V1 Update Function Module (`Start Immed.`) receiving `IS_HEADER` and `IT_ITEMS` by value. Deferred via `CALL FUNCTION ... IN UPDATE TASK` and executed atomically upon `COMMIT WORK AND WAIT`, raising an abort message (`TYPE 'A'`) on database failure to roll back the entire LUW and log diagnostics in `SM13`.
4. **OO Business Controller & Test Console (`ZCL_ORDER_MANAGER` / `ZREP_ORDER_MANAGER`):**
   - **`ZCL_ORDER_MANAGER`:** Encapsulates validation, item/header total calculation, `SNRO` allocation, lock-before-read updates (preventing stale reads and reporting `FOREIGN_LOCK` owners via `sy-msgv1`), simulated `ROLLBACK WORK` cancellation, and bounded retrieval (`UP TO @iv_max_rows ROWS`).
   - **`ZREP_ORDER_MANAGER`:** Interactive 4-mode selection-screen console allowing live end-to-end validation of atomic creation, `ROLLBACK WORK`, concurrent lock collisions (via a controlled `POPUP_TO_CONFIRM` pause for `SM12` inspection and dual-session testing), and `CL_SALV_TABLE` listing.

### Repository Objects (Package `Z_ORDER_LUW`)

| Object | Type | Description |
| :--- | :--- | :--- |
| `ZDOM_ORDER_ID` | Domain | Numeric 10-character domain (`NUMC 10`) powering the order key and `SNRO` definition |
| `ZDE_ORDER_ID` | Data Element | Purchase Order ID data element linked to `ZDOM_ORDER_ID` |
| `ZTB_ORD_HDR` | Transparent Table | Purchase Order header table (`ORDER_ID`, `VENDOR_ID`, `ORDER_DATE`, `TOTAL_AMOUNT`, `CURRENCY`, `STATUS`, `CREATED_BY`, `CHANGED_AT`) |
| `ZTB_ORD_ITM` | Transparent Table | Purchase Order item table with `1:CN` Foreign Key to `ZTB_ORD_HDR` and quantity/currency references |
| `ZTT_ORD_ITM` | Table Type | Standard table type of `ZTB_ORD_ITM` for pass-by-value transfer to the Update Module |
| `EZ_ORD_HDR` | Lock Object | Exclusive Write Lock (`E`) across header and items, generating `ENQUEUE_EZ_ORD_HDR` / `DEQUEUE_EZ_ORD_HDR` |
| `ZORD_NR` | Number Range Object | `SNRO` numbering definition (`ZDOM_ORDER_ID`, no buffering, 10% warning threshold) |
| `ZFG_ORDER_LUW` | Function Group | Container for SAP LUW update processing (`Z_ORD_SAVE_UPDATE`, V1 Update Module — Start Immed.) |
| `ZCL_ORDER_MANAGER` | ABAP Class | OO controller orchestrating `SNRO`, `_scope = '2'` locking, `IN UPDATE TASK`, `COMMIT`/`ROLLBACK`, and bounded queries |
| `ZREP_ORDER_MANAGER` | Executable Report | 4-mode transactional test console with `SM12` lock-hold pause and `CL_SALV_TABLE` order overview |

## 🛠️ Infrastructure Prerequisites (Manual Setup)
While the Number Range Object definition (`ZORD_NR`) is versioned via `abapGit`, its active numeric intervals (`NRIV`) are instance-local by SAP design and are not automatically transported. After importing the package into a NetWeaver 7.52 system, perform the following steps:

1. **Create Number Range Interval (`SNRO`):**
   - Open transaction `SNRO`, enter object `ZORD_NR`, and click **Interval Editing** → **Change Intervals**.
   - Insert interval `01`: **From No.** `4500000001`, **To Number** `4599999999`, **NR Status** `0`, **Ext** unchecked, and save.
2. **Verify Lock Modules & Update Module (`SE11` / `SE37`):**
   - Confirm `EZ_ORD_HDR` is active and has generated `ENQUEUE_EZ_ORD_HDR` / `DEQUEUE_EZ_ORD_HDR`.
   - Confirm `Z_ORD_SAVE_UPDATE` is active with processing type **Update Module (Start Immed.)**.
3. **Run 4-Stage Transactional Validation (`SE38` → `ZREP_ORDER_MANAGER`):**
   - **Mode 1 (Create):** Persists header (`ZTB_ORD_HDR`) and 3 items (`ZTB_ORD_ITM`) atomically via `SNRO` + `IN UPDATE TASK`.
   - **Mode 3 (Simulate Rollback):** Schedules the update task and triggers `ROLLBACK WORK`, proving zero database persistence despite independent `SNRO` counter advancement.
   - **Mode 2 (Update + Hold Lock):** Pauses with an active exclusive lock (`_scope = '2'`). Open a second SAP GUI session to inspect `ZTB_ORD_HDR` / `ZTB_ORD_ITM` lock entries in **`SM12`** and execute Mode 2 against the same `Order ID` to trigger a real `FOREIGN_LOCK` error. Confirm **Save & Release** in Session 1 and verify automatic lock release in `SM12`.
   - **Mode 4 (List Orders):** Displays persisted orders in an ALV grid (`CL_SALV_TABLE`) with optional status filtering and row capping.

## 📸 Showcase
Base Structure
<img width="3837" height="1057" alt="image" src="https://github.com/user-attachments/assets/09ddbcda-448c-4c75-b5fc-d07ac54e25fa" />

Concurrency & Numbering
<img width="3839" height="1059" alt="image" src="https://github.com/user-attachments/assets/36eb9ea0-04be-4656-93cc-19570c2af425" />

Function Group, Update Module, Managing Class, Report & Tests
<img width="3838" height="1063" alt="image" src="https://github.com/user-attachments/assets/d3a276ac-8595-4ae9-b4e3-ec814cc192a0" />

## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
