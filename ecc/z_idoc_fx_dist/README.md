# ALE / IDoc Asynchronous FX Rates Distribution - SAP ECC (Classic ABAP)

## 🎯 Overview
End-to-end asynchronous ALE/IDoc integration prototype that distributes multi-currency foreign exchange rates from a headquarters system (`ZTB_FX_RATES`) to a subsidiary (`ZTB_FX_SUBSIDIAR`). 
Covers custom IDoc design (`WE31` / `WE30` / `WE81` / `WE82`), outbound dispatching via XML File Port (`MASTER_IDOC_DISTRIBUTE` / `WE21` / `AL11`), inbound ALE processing (`BD51` / `WE57` / `WE42` / `WE20`) with atomic validation and idempotent persistence, and full operational error recovery (`WE19` / `WE02` / `BD87`, Status `51` → `69` → `53`).

## 🏗️ Architecture (4 Layers)
1. **Custom IDoc Design & Persistence Model (`WE31` / `WE30` / `WE81` / `WE82` / `SE11`):** Defines custom header (`Z1FX_HDR`) and item (`Z1FX_ITEM`) segments, Basic Type `ZFX_RATES_01`, Message Type `ZFX_RATES_MSG`, and the subsidiary transparent table `ZTB_FX_SUBSIDIAR` storing exchange rates with full audit metadata (`IDOC_NUM`, `SENDER_SYS`, `RECEIVED_AT`).
2. **Outbound Distribution Layer (`ZCL_IDOC_FX_SENDER` / `ZREP_SEND_FX_IDOC`):** Automatically resolves the latest exchange rate date in `ZTB_FX_RATES`, populates `Z1FX_HDR` and `Z1FX_ITEM` segments, and dispatches IDocs asynchronously via `MASTER_IDOC_DISTRIBUTE` to Logical System `ZEXT_SUB01` through XML port `ZFX_XML` (Status `03`).
3. **Inbound ALE Adapter (`ZFG_IDOC_FX` / `Z_IDOC_INPUT_FX_RATES`):** Implements the mandatory procedural ALE inbound function module signature (`EDIDC`, `EDIDD`, `BDIDOCSTAT`, `BDWFRETVAR`), validates the incoming Message Type (`WRONG_FUNCTION_CALLED`), and delegates business execution to the OO receiver.
4. **Inbound Validation & Persistence Engine (`ZCL_IDOC_FX_RECEIVER`):** Parses and validates all header and item segments—rejecting missing keys, non-numeric strings, or non-positive rates (`<= 0`) with segment-level pinpointing (`SEGNUM`) and Status `51`. Performs atomic, idempotent updates (`MODIFY`) to `ZTB_FX_SUBSIDIAR` without explicit `COMMIT WORK` (preserving ALE LUW control) and returns Status `53` on success.

### Repository Objects (Package `Z_IDOC_FX_DIST`)

| Object | Type | Description |
| :--- | :--- | :--- |
| `ZTB_FX_SUBSIDIAR` | Transparent Table | Subsidiary FX rates persistence table with `IDOC_NUM`, `SENDER_SYS`, and `RECEIVED_AT` audit fields |
| `Z1FX_HDR` | IDoc Segment | Header segment containing `BASE_CURR`, `REF_DATE`, and `SOURCE_SYS` |
| `Z1FX_ITEM` | IDoc Segment | Item segment containing `QUOTE_CURR`, `RATE_DATE`, `EXCH_RATE`, and `SYNCED_AT` |
| `ZFX_RATES_01` | IDoc Basic Type | Hierarchical IDoc structure pairing `Z1FX_HDR` with repeating `Z1FX_ITEM` segments |
| `ZFX_RATES_MSG` | Message Type | Logical message type assigned to `ZFX_RATES_01` (release `752`) |
| `ZCL_IDOC_FX_SENDER` | ABAP Class | Outbound controller querying `ZTB_FX_RATES`, building IDoc payloads, and calling `MASTER_IDOC_DISTRIBUTE` |
| `ZREP_SEND_FX_IDOC` | Executable Report | Outbound trigger report invoking `ZCL_IDOC_FX_SENDER` |
| `ZFG_IDOC_FX` | Function Group | Container for inbound ALE function module processing |
| `Z_IDOC_INPUT_FX_RATES` | Function Module | Thin ALE-compliant inbound adapter delegating execution to `ZCL_IDOC_FX_RECEIVER` |
| `ZCL_IDOC_FX_RECEIVER` | ABAP Class | Inbound processor performing segment parsing, atomic validation, idempotent persistence, and `BDIDOCSTAT` reporting |

## 🛠️ Infrastructure Prerequisites (Manual Setup)
Because ALE Customizing and Master Data (Logical Systems, Ports, Partner Profiles, and Process Codes) are not transported via `abapGit`, replicate the following configuration when deploying to another NetWeaver 7.52 instance:

1. **Logical Systems (`BD54` / `SCC4`):**
   - Confirm local client Logical System in `SCC4`: `NPLCLNT001`
   - Create partner Logical System in `BD54`: `ZEXT_SUB01` (External Subsidiary)
2. **XML File Port (`WE21`):**
   - Under **XML File**, create Port: `ZFX_XML`
   - Directory: `/tmp/` | Function Module: `EDI_PATH_CREATE_CLIENT_DOCNUM`
3. **Inbound ALE Registration (`BD51` / `WE57` / `WE42`):**
   - **`BD51`:** Register `Z_IDOC_INPUT_FX_RATES` with Input Type `1` (*Individual input*) and *Dialog allowed* unchecked.
   - **`WE57`:** Link Function Module `Z_IDOC_INPUT_FX_RATES` (Type `F`) to Basic Type `ZFX_RATES_01`, Message Type `ZFX_RATES_MSG`, Direction `2` (*Inbound*).
   - **`WE42`:** Create Inbound Process Code `ZFX_IN` (*Inbound FX Rates Distribution*) with *Processing with ALE service*, *Processing by function module*, Identification `Z_IDOC_INPUT_FX_RATES`, and assign Logical Message `ZFX_RATES_MSG`.
4. **Partner Profiles (`WE20`):**
   - **Outbound (`LS` / `ZEXT_SUB01`):** Add Outbound Parameter for `ZFX_RATES_MSG` → Receiver Port `ZFX_XML`, Basic Type `ZFX_RATES_01`, Output Mode: *Pass IDoc Immediately*.
   - **Inbound (`LS` / `NPLCLNT001`):** Add Inbound Parameter for `ZFX_RATES_MSG` → Process Code `ZFX_IN`, Processing: *Trigger immediately*.
5. **Testing, Monitoring & Error Recovery (`WE19` / `WE02` / `BD87` / `AL11`):**
   - Run `ZREP_SEND_FX_IDOC` to verify Outbound Status `03` in `WE02` and the generated XML file in `AL11` (`/tmp/`).
   - Inject an inbound test via `WE19` (*Standard Inbound*, setting Receiver/Sender Port `SAPNPL` and Partner `NPLCLNT001`) to verify Status `53` and persisted rows in `ZTB_FX_SUBSIDIAR` (`SE16N`).
   - Simulate a business error (e.g., negative `EXCH_RATE`) in `WE19` to trigger Status `51` with segment-level highlighting in `WE02`, edit the segment directly in `WE02` (Status `69`, audit backup `70`), and reprocess via `BD87` to Status `53`.

## 📸 Showcase
 - Outbound Setup
<img width="3838" height="1059" alt="image" src="https://github.com/user-attachments/assets/d14997ae-8f20-471d-8884-478f9f290e79" />

 - Inbound Setup
<img width="3840" height="1061" alt="image" src="https://github.com/user-attachments/assets/a0b2e33f-aae8-464e-a488-b57b119c54ae" />

 - Control classes and functions
<img width="3836" height="1059" alt="image" src="https://github.com/user-attachments/assets/cf5673e5-b0fb-4433-b4b0-b081dc4bf88b" />

- Inbound & Outbound results
<img width="3840" height="1060" alt="image" src="https://github.com/user-attachments/assets/94c50507-db8e-495c-ae88-9fff139ed392" />


## 👨‍💻 About the Developer
I am an IT Engineer and Software Developer specializing in SAP ABAP, S/4HANA architecture, and Java. 
With a robust background integrating cross-border financial systems and ERPs (SAP, Navision, SAGE), I build resilient technical solutions grounded in deep business process understanding.
[🔗 Connect with me on LinkedIn](https://linkedin.com/in/luispinto82/) | 💻 **GitHub:** [@vorator](https://github.com/vorator)
