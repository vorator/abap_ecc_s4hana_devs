# Person Master Data REST API — SAP ECC (Classic ABAP)

A lightweight, pure REST API built on **SAP ECC / NetWeaver (Classic ABAP)** to manage person master data (Tax ID / NIF, first name, last name, address, and contact details).

This project demonstrates how to design and expose a clean, decoupled RESTful service in a classic ABAP environment without relying on SAP Gateway / OData, using standard NetWeaver HTTP capabilities and strict separation of concerns.

---

## 🏗️ Architecture

The solution follows a clean **3-tier architecture**, ensuring that HTTP protocol handling, business rules, and data persistence remain strictly isolated:

1. **Data Layer (DDIC)**
   - Custom Domains and Data Elements enforcing technical typing and semantic consistency.
   - Client-dependent Transparent Table using the Tax ID (NIF) as the primary key.
   - Exclusive Lock Object to prevent concurrent write conflicts on the same record.

2. **Business Logic Layer (ABAP OO)**
   - Dedicated business logic class completely agnostic to HTTP or external transport protocols.
   - Exposes decoupled read and write operations using clean, client-independent data structures (abstracting internal SAP client fields).
   - Manages **pessimistic locking** (`ENQUEUE` / `DEQUEUE`) per Tax ID and explicit **Logical Unit of Work (LUW)** control (`COMMIT WORK AND WAIT` / `ROLLBACK WORK`).
   - Returns structured business error codes (`VALIDATION`, `DUPLICATE`, `LOCKED`, `DB_ERROR`) instead of tightly coupled HTTP responses.

3. **API Exposure Layer (Pure REST via `SICF`)**
   - Custom HTTP Handler implementing the standard `IF_HTTP_EXTENSION` interface and exposed as an active `SICF` service.
   - Routes incoming HTTP methods (`GET`, `POST`) and rejects unsupported verbs (`405 Method Not Allowed`).
   - Handles JSON serialization and deserialization (`/UI2/CL_JSON`) with lowercase property mapping.
   - Translates internal business error codes into standard RESTful HTTP status codes.

---

## ✨ Key Technical Highlights

- **Strict Input Validation (NUMC Edge-Case Protection):** Incoming JSON payloads are validated as raw strings before mapping to ABAP numeric character (`NUMC`) fields. This prevents ABAP's automatic leading-zero padding or truncation from masking invalid Tax IDs (ensuring an exact 9-digit numeric length).
- **Concurrency & Transactional Integrity:** Every creation request acquires an exclusive lock on the target Tax ID, checks for duplicates, commits or rolls back atomically, and guarantees lock release under all execution paths.
- **Security by Design:** No hardcoded credentials in the `SICF` service configuration; authentication is enforced via standard HTTP Basic Auth.

---

## 📡 API Reference

**Base Endpoint:** `/sap/bc/zperson?sap-client=<client>`

### 1. Get Person by NIF
Retrieves an existing person record using the `nif` query parameter.

- **Method:** `GET`
- **Query Parameters:** `nif` *(required, 9 digits)*
- **Success Response (`200 OK`):**
  ```json
  {
    "nif": "123456789",
    "first_name": "Maria",
    "last_name": "Silva",
    "address": "Rua de Teste, 10",
    "contact": "912345678"
  }
  ```

### 2. Post Person
- **Method:** `POST`
```text
curl -i -u <SAP_USER>:<SAP_PASSWORD> \
  -X POST "http://<host>:<port>/sap/bc/zperson?sap-client=001" \
  -H "Content-Type: application/json" \
  -d '{
    "nif": "123456789",
    "first_name": "Maria",
    "last_name": "Silva",
    "address": "Rua de Teste, 10",
    "contact": "912345678"
  }'
```

## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java.
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)

