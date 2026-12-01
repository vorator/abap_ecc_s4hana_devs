# SAP S/4HANA Track — ABAP Cloud & RAP Implementations

This branch contains the **SAP S/4HANA / ABAP Cloud (RAP)** implementations of the business requirements showcased in this repository. Each project here has a corresponding classic counterpart in the `ecc` branch, allowing a direct side-by-side comparison of both paradigms.

## 🎯 Architectural Focus

Projects in this branch follow modern **Clean Core** and **ABAP RESTful Application Programming Model (RAP)** best practices, leveraging SAP HANA capabilities and cloud-ready development standards:

- **Data Modeling (CDS & VDM):** Core Data Services (CDS) View Entities, Projection Views, and Virtual Data Models pushing data-intensive logic down to the SAP HANA database.
- **Business Logic (ABAP RAP):** Behavior Definitions (BDEF) and Behavior Implementations (BIMP) using Entity Manipulation Language (EML), validations, determinations, and actions.
- **Transactional Integrity:** Managed and Unmanaged RAP transactional lifecycles, optimistic concurrency control (ETags), lock master definitions, and optional Draft handling.
- **Integration & Exposure:** Protocol-agnostic Service Definitions and Service Bindings exposing **OData V4** (Web APIs and Fiori Elements UIs) without manual HTTP/JSON parsing.

## 📂 Directory Structure

All developments are organized as independent sub-packages and versioned via `abapGit` using `FULL` folder logic:

hana/
| # | Project Name | Description | Readme | Folder |
|---|--------------|-------------|--------|--------|           
| 1 | person_api/ | Person Master Data REST API (...) | [`README`](...) | [`go ->`](...) |         
| 2 | <next_project>/ | ... | [`README`](...) | [`go ->`](...) |
| 3 | <next_project>/ | ... | [`README`](...) | [`go ->`](...) |

## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
