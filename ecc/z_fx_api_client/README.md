# Outbound FX Rates REST Client (`Z_FX_API_CLIENT`) — SAP ECC / NetWeaver 7.52

## 🎯 Overview
Outbound integration prototype that consumes daily foreign exchange rates from the public **Frankfurter API v2** (`https://api.frankfurter.dev/v2/rates`), deserializes the JSON payload, validates the entries, and persists historical rates in a custom transparent table with simulation mode and OO ALV reporting.

## 🏗️ Architecture (4 Layers)
1. **Connectivity & Security (`SM59` / `STRUST` / `RZ10`):** Externalizes host, port, and base path via an HTTP RFC destination (`Type G`) over HTTPS (TLS 1.2 + SNI).
2. **Data Dictionary (`DDIC`):** High-precision decimal domain/element (`DEC 21,9`) to accommodate both high-magnitude fiat currencies and fractional crypto/commodity quotes without overflow or precision loss.
3. **Outbound HTTP Client (`ZCL_FX_API_CLIENT`):** Encapsulates `CL_HTTP_CLIENT=>CREATE_BY_DESTINATION`, query string construction, HTTP status handling, ICM connection cleanup (`close( )`), and JSON deserialization via `/UI2/CL_JSON`.
4. **Business & Execution Layer (`ZCL_FX_RATE_MANAGER` & `ZREP_SYNC_FX_RATES`):** Orchestrates API retrieval, simulation runs (`IV_TEST_RUN`), atomic database upserts (`MODIFY ... FROM TABLE` + explicit LUW `COMMIT WORK AND WAIT`), and OO ALV display (`CL_SALV_TABLE`), ready for background job scheduling (`SM36`).

## Repository Objects (Package `Z_FX_API_CLIENT`)

| Object | Type | Description |
| :--- | :--- | :--- |
| `ZDE_FX_RATE` | Data Element | Built-in `DEC(21,9)` for high-precision exchange rates |
| `ZTB_FX_RATES` | Transparent Table | Historical FX rates (`MANDT`, `BASE_CURR`, `QUOTE_CURR`, `RATE_DATE`, `EXCH_RATE`, `SYNCED_AT`) |
| `ZCL_FX_API_CLIENT` | ABAP Class | Outbound HTTP GET client and JSON-to-ABAP mapper |
| `ZCL_FX_RATE_MANAGER` | ABAP Class | Business orchestration, simulation mode, and DB persistence |
| `ZREP_SYNC_FX_RATES` | Executable Report | Selection screen (`P_BASE`, `P_TEST`) and `CL_SALV_TABLE` output |

## 🛠️ Infrastructure Prerequisites (Manual Setup)
Because `SM59`, `STRUST`, and profile parameters are not transported via `abapGit`, replicate the following configuration when deploying to another NetWeaver 7.52 instance:

1. **Instance Profile (`RZ10`):**
   * `icm/HTTPS/client_sni_enabled = TRUE` (enables Server Name Indication for Cloudflare-fronted endpoints)
   * `ssl/client_ciphersuites = 150:PFS:HIGH::EC_P256:EC_HIGH` (enables TLS 1.2 modern cipher suites)
   * Restart the SAP instance after activating the profile.
2. **Certificate Trust (`STRUST`):**
   * Import the Root CA certificate for `api.frankfurter.dev` into **SSL Client (Anonymous)**.
3. **RFC Destination (`SM59`):**
   * **Destination:** `Z_FRANKFURTER_API` | **Type:** `G` (HTTP Connection to External Server)
   * **Target Host:** `api.frankfurter.dev` | **Service No.:** `443` | **Path Prefix:** `/v2`
   * **Logon & Security:** SSL `Active`, SSL Certificate `ANONYM SSL Client (Anonymous)`

## 📸 Showcase
<img width="3840" height="1056" alt="image" src="https://github.com/user-attachments/assets/3e614a55-0253-4b5c-bf42-1f32d1f73ede" />

## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
