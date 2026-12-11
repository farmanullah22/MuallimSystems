# Muallim Group — Technical Architecture

## 1. Context

The existing app is a Flutter UI prototype. Business data lived only in an in-memory
`StateNotifier` seeded with demo records. Authentication, payroll extraction, reports,
exports, settings, backups, and document preview/download were simulated.

This document records the architecture used to turn it into a functional,
single-business, offline-first business management system.

## 2. Architecture decision

**Chosen model: single-device, offline-first, local database.**

The requirements describe one business owner/admin who manages personal finance,
employees, payroll, vehicle trading, and containers. There is no requirement for
multiple devices, remote teams, or real-time collaboration. A backend service would add
hosting cost, operational complexity, and an internet dependency without solving a
stated problem. Therefore:

- All business data is stored locally in a versioned embedded database.
- No network API is required. No secrets or API keys are needed.
- The data can be exported/backed up to a single portable JSON file and restored later.
- If multi-device access becomes a requirement, the repository layer is the seam where a
  remote data source can be added later without rewriting the UI.

## 3. Technology choices

| Concern | Choice | Reason |
|---|---|---|
| Local database | `sembast` (+ `sembast_web`) | Pure Dart, works on Android, iOS, Windows, macOS, Linux and web; atomic transactions; no native toolchain or code generation. |
| File location | `path_provider` on IO, IndexedDB on web | Platform-appropriate durable storage. |
| State management | Existing Riverpod `StateNotifier` | Preserves the existing app structure and screen API. |
| Routing | Existing `go_router`, with an auth redirect guard | Native to the current app. |
| Password storage | PBKDF2-HMAC-SHA256, random 16-byte salt, 120k iterations | Never store plaintext passwords. Constant-time verification. |
| Session | Opaque random token in `flutter_secure_storage`, 30-day expiry | Real session restore, expiration, and logout. |
| Biometrics | `local_auth` | Uses the device's real biometric/Windows Hello prompt; gracefully unavailable where unsupported. |
| PDF text extraction | `syncfusion_flutter_pdf` text extractor | Real PDF text extraction across platforms. **Licensing note:** Syncfusion requires a valid Community or Commercial license for distribution; see `README` section "Third-party licenses". |
| PDF generation | `pdf` + `printing` | Generate salary slips/reports and share/print them on every platform. |
| Excel export | `excel` | Real `.xlsx` generation. |
| Backup | Versioned JSON snapshot incl. base64 attachments | Portable, inspectable, restorable, survives restart. |

No backend, API keys, payment gateway, or cloud OCR is used. Nothing in the app claims
that such a service exists.

## 4. Data flow

```
UI (ConsumerWidget / ConsumerStatefulWidget)
        │  read / watch
        ▼
AppStateNotifier (business rules, validation, audit entries)
        │  await save
        ▼
AppRepository  ←→  SembastAppDatabase (versioned snapshot + migrations)
        │
        └── AuthRepository (owner account, password hashes, recovery)
                └── SecureStorage (session token only)
```

- UI never writes to the database directly.
- Every mutation builds a new immutable `AppState`, updates the UI, writes the snapshot
  in a single database transaction, and rolls the state back if the write fails.
- Financial writes append an `AuditLog` entry with actor, action, entity, and timestamp.
- A write failure is surfaced to the caller (forms restore the button state and show an
  error) rather than being silently ignored.

## 5. Persistence format and migrations

- Database: `<app support>/muallim_group/muallim.db` (IO) or `muallim_group` (IndexedDB).
- `meta` store: `schemaVersion`.
- `app` store: a single snapshot record containing settings, all domain collections and
  audit logs.
- `auth` store: owner account record (email, PBKDF2 hash, salt, recovery hash, flags).
- Migrations are incremental functions selected by `schemaVersion`. Current version: **1**.
  The migration framework is in `LocalDatabase.migrate`.
- Writes use Sembast transactions, so a crash cannot leave a half-written snapshot.
- Attachments are stored as base64 inside the snapshot with a size limit, so backup,
  restore, and export include the actual bytes.

## 6. Security model

- First launch requires initial setup: business profile, owner email, password, base
  currency, and generation of a one-time recovery code.
- Login requires the exact registered email and matching password. No wildcard login.
- Password reset requires the recovery code (offline app, no email server). The recovery
  code can be regenerated from Security settings after entering the current password.
- Protected routes are enforced by a `go_router` redirect; authenticated pages cannot be
  deep-linked while signed out.
- Sessions expire after 30 days and can be revoked with Logout.
- Biometric login is opt-in and delegates verification to the operating system
  (`local_auth`); it is never simulated.
- Passwords, recovery codes, and session tokens are never logged.

## 7. Currency rules

- Every financial record stores its original currency and the exchange rate used when it
  was entered (`exchangeRate`, `baseCurrency`, `baseAmount`).
- A rate must exist before a non-base-currency record can be saved; the app does not
  invent rates.
- Dashboards and reports use the stored normalized amount. If the configured base
  currency later changes, records are re-normalized for display using their original
  entry date, never by silently adding mixed currencies.
- Exchange rate history is stored with effective dates.

## 8. Module boundaries

- `lib/data/models` — immutable domain models + JSON serialization.
- `lib/data/local` — database, migrations, repository implementation.
- `lib/data/services` — auth, currency, exports, payroll PDF extraction, documents, backup.
- `lib/data/mock/app_state.dart` — replaced by the persisted `AppState` + notifier (kept at
  the same import path to avoid churn across screens).
- `lib/features/*` — UI; screens are wired to real operations.

## 9. Out of scope (documented honestly)

- Multi-user/multi-tenant authorization. The current product is a single owner/admin.
- Cloud sync, remote backup, email delivery, and payment processing. These require
  external infrastructure and credentials and are not claimed to work.
- OCR for image-only/scanned PDFs. Text-based PDFs are parsed for real. A scanned PDF
  produces an explicit, actionable error instead of fabricated rows. Enabling OCR
  requires a platform OCR integration (e.g. ML Kit) or a server; it is documented as a
  follow-up rather than silently faked.
