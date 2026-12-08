# SAP ECC Track — Classic ABAP Implementations

This branch contains the **SAP ECC / NetWeaver (Classic ABAP)** implementations of the business requirements showcased in this repository. Each project here has a corresponding modern counterpart in the `s4hana` branch, allowing a direct side-by-side comparison of both paradigms.

## 🎯 Architectural Focus

Projects in this branch follow classic enterprise ABAP best practices, emphasizing clean separation of concerns, explicit transactional integrity, and standard NetWeaver capabilities:

- **Data Dictionary (DDIC):** Custom Domains, Data Elements, Transparent Tables, and Lock Objects (`ENQUEUE`/`DEQUEUE`).
- **Business Logic (ABAP OO):** Encapsulated global classes separating core business rules and database persistence from the presentation or exposure layer.
- **Transactional Integrity:** Explicit Logical Unit of Work (LUW) handling with `COMMIT WORK` / `ROLLBACK WORK` and pessimistic locking.
- **Integration & Exposure:** Pure REST APIs via `SICF` HTTP Handlers (`IF_HTTP_EXTENSION`), JSON serialization (`/UI2/CL_JSON`), RFCs, and BAPIs.

## 📂 Directory Structure

All developments are organized as independent sub-packages and versioned via `abapGit` using `FULL` folder logic:
ecc/
| # | Project Name | Description | Readme | Folder |
|---|--------------|-------------|--------|--------|           
| 1 | z_person_api/   | Person Master Data REST API (DDIC + ABAP OO + SICF)         | [`README`](ecc/z_person_api/README.md)     | [`go ->`](ecc/z_person_api)    |         
| 2 | z_fx_api_client | Outbound FX Rates REST Client                               | [`README`](ecc/z_fx_api_client/README.md)  | [`go ->`](ecc/z_fx_api_client) |
| 3 | z_batch_app_log | Background Batch Processing & Application Logging           | [`README`](ecc/z_batch_app_log/README.md)  | [`go ->`](ecc/z_batch_app_log) |
| 4 | z_idoc_fx_dist  | ALE / IDoc Asynchronous FX Rates Distribution               | [`README`](ecc/z_idoc_fx_dist/README.md)   | [`go ->`](ecc/z_idoc_fx_dist)  |
| 5 | z_alv_fx_report | ALV Reporting & Multi-Currency FX Aggregation               | [`README`](ecc/z_alv_fx_report/README.md)  | [`go ->`](ecc/z_alv_fx_report) |
| 6 | z_order_luw     | Master-Detail Transactional Engine (Locks, SNRO & SAP LUW)  | [`README`](ecc/z_order_luw/README.md)      | [`go ->`](ecc/z_order_luw)     |


## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
