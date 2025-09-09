# MpesaMatch – Offline Payments Reconciler (Lazarus/FreePascal)

A native Windows app skeleton to reconcile M-PESA transactions with orders/invoices.
Built with Lazarus (FreePascal) using SQLite. This is an MVP starter you can extend.

## Features in this skeleton
- Import **M-PESA CSV** and **Orders CSV** (simple columns).
- Run a **basic matching engine** (amount ± tolerance; optional phone match).
- View recent matches and **export unmatched payments** to CSV.
- SQLite database and auto-creation via `/db/schema.sql`.

## Prerequisites
- **Lazarus/FreePascal** (2.0+ recommended).
- Windows 10/11.
- SQLite3 (DLL usually bundled with Lazarus; if not, place `sqlite3.dll` next to the EXE).

## How to run
1. Open `src/MpesaMatch.lpr` in Lazarus and build (Win32/Win64).
2. Ensure the `db/schema.sql` and the `samples/*.csv` files are present relative to the EXE for first run.
3. Run the app; it will create `data/mpesamatch.db` next to the EXE.

## CSV formats
**M-PESA CSV** (header + rows):
```
ref,amount,phone,name,tx_time
QF34X7...,1200.00,0712345678,John Doe,2025-08-30T11:34:00
```
**Orders CSV**:
```
source,order_no,phone,amount_due,order_time
Shopify,1001,0712345678,1200.00,2025-08-30T11:30:00
```

> Adjust mappings inside `uImporters.pas` to your actual CSVs.

## Project structure
- `src/`
  - `MpesaMatch.lpr` – program file
  - `uMainForm.pas` – UI built in code (no .lfm)
  - `uData.pas` – SQLite connection & helpers
  - `uUtils.pas` – CSV parsing, phone normalization
  - `uModels.pas` – simple record types
  - `uImporters.pas` – CSV import (M-PESA & orders)
  - `uMatcher.pas` – simple matching engine
- `db/schema.sql` – database schema
- `samples/` – example CSVs
- `installer/MpesaMatch.iss` – Inno Setup template

## Next steps (suggested)
- Add **Shopify API** importer (REST) and store `last_sync` in `settings`.
- Add robust CSV mapping wizard & presets per merchant.
- Add printable **Daily Summary** (FastReport/LazReport).
- Build Windows service or tray app for scheduled sync.
- Add licensing (key file) and auto-update.

## Inno Setup
The `installer/MpesaMatch.iss` is a template; set `MyAppVersion` and point to your EXE build output.

---

Happy shipping! 🎯