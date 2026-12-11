# Muallim Group — Node.js Backend

A complete REST API for the Muallim Group business-management domain. It mirrors
the Flutter app's data model (transactions, employees, payroll, vehicles,
containers, documents, settings, backups) and stores everything in a single
atomic JSON database.

The Flutter app is currently offline-first. This backend is ready to be wired in
later; it does not change the app's existing local database behaviour.

## Requirements

- Node.js 20 or newer (tested on Node 22)
- npm 9 or newer

## Quick start

```bash
cd backend
npm install
copy .env.example .env   # Windows (use `cp` on macOS/Linux)
npm start
```

The API listens on `http://localhost:4000` by default.

```bash
curl http://localhost:4000/api/health
```

Use `npm run dev` for automatic restart on file changes.

## Configuration

All settings are optional; defaults work out of the box.

| Variable | Default | Description |
|---|---|---|
| `HOST` | `0.0.0.0` | Bind address |
| `PORT` | `4000` | HTTP port |
| `CORS_ORIGIN` | `*` | Comma-separated allowed origins, or `*` |
| `JWT_SECRET` | generated | Signing secret. If omitted, a secret is generated once in `data/.jwt-secret`. |
| `JWT_EXPIRES_IN` | `30d` | Access-token lifetime |
| `DATA_DIR` | `./data` | Database, uploads, and generated secret |
| `MAX_UPLOAD_MB` | `10` | Maximum document size |
| `LOG_FORMAT` | `dev` | Morgan log format, or `off` |

**Always set `JWT_SECRET` explicitly in production.** Back up
`data/muallim.json` (and the matching `JWT_SECRET`) together.

## Authentication

There is one owner account, matching the app's single-admin model.

1. `POST /api/auth/setup` once, when the workspace is empty.
2. `POST /api/auth/login` to receive a JWT.
3. Send `Authorization: Bearer <token>` on every protected request.
4. Logout, password changes, and recovery resets rotate a token version, which
   invalidates all old tokens.

### First-run setup

```bash
curl -X POST http://localhost:4000/api/auth/setup \
  -H "Content-Type: application/json" \
  -d "{\"businessName\":\"Muallim Group\",\"ownerName\":\"Owner\",\"email\":\"owner@example.com\",\"password\":\"Password123\",\"baseCurrency\":\"USD\"}"
```

The response contains the session token **and a one-time recovery code**. Store
the recovery code securely; it is hashed and never shown again.

### Login

```bash
curl -X POST http://localhost:4000/api/auth/login \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"owner@example.com\",\"password\":\"Password123\"}"
```

### Password recovery

```bash
curl -X POST http://localhost:4000/api/auth/reset-password \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"owner@example.com\",\"recoveryCode\":\"ABCD-EFGH-JKLM-NPQR\",\"newPassword\":\"NewPassword456\"}"
```

A reset returns a replacement recovery code.

## API overview

All routes are prefixed with `/api`. Routes marked **auth** require the bearer
token.

### Auth and account

| Method | Route | Purpose |
|---|---|---|
| GET | `/auth/status` | Public setup status |
| POST | `/auth/setup` | Public first-run setup |
| POST | `/auth/login` | Public login |
| POST | `/auth/reset-password` | Public recovery-code reset |
| GET | `/auth/me` | **auth** Current owner + settings |
| POST | `/auth/logout` | **auth** Revoke all tokens |
| PATCH | `/auth/profile` | **auth** Update owner name/email |
| POST | `/auth/change-password` | **auth** Change password |
| POST | `/auth/regenerate-recovery-code` | **auth** New recovery code |

### Workspace

| Method | Route | Purpose |
|---|---|---|
| GET | `/state` | **auth** Full app-state snapshot |
| PUT | `/state` | **auth** Replace all business data |
| GET | `/settings` | **auth** Read settings |
| PATCH/PUT | `/settings` | **auth** Update settings |
| GET | `/backup` | **auth** Versioned backup export |
| POST | `/backup/restore` | **auth** Restore a backup |
| GET | `/reports/dashboard` | **auth** Dashboard aggregates |
| GET | `/reports/financial` | **auth** Financial report (`from`, `to`, `scope`) |

### Resources

Each resource supports list, get, create, update, and delete:

```text
GET    /api/<resource>?search=&limit=&offset=&sort=&order=
GET    /api/<resource>/:id
POST   /api/<resource>
PATCH  /api/<resource>/:id
PUT    /api/<resource>/:id
DELETE /api/<resource>/:id
```

| Resource | Notes |
|---|---|
| `/transactions` | `scope=personal\|company`, `archived=true`, `type`, `from`, `to` |
| `/categories` | Unique name per transaction type; reassign before delete |
| `/budgets` | Budget periods and categories |
| `/employees` | Unique employee ID |
| `/attendance` | One record per employee per day |
| `/leave-requests` | Pending/approved/rejected workflow |
| `/payroll` | Draft/approved/paid workflow with items |
| `/vehicles` | Costs, sale details, container assignment |
| `/vehicle-expenses` | Expenses linked to a vehicle |
| `/containers` | Shipping containers and linked vehicles |
| `/documents` | Metadata + base64 file contents |
| `/notifications` | In-app notifications |
| `/exchange-rates` | Effective-dated currency rates |
| `/audit-logs` | Read-only mutation history |

Resource mutations already supported by the app:

```text
POST   /api/payroll/generate
POST   /api/payroll/:id/approve
POST   /api/payroll/:id/pay
POST   /api/payroll/:id/cancel
PATCH  /api/payroll/:id/items/:itemId
POST   /api/vehicles/:id/sell
POST   /api/containers/:id/assign
POST   /api/containers/:id/arrive
PATCH  /api/notifications/:id/read
POST   /api/notifications/read-all
```

`POST /api/payroll/generate` creates a draft payroll for active employees,
optionally filtered by `employeeIds`. Payroll actions enforce the
draft/approved/paid workflow. Container assignment validates that vehicles
exist and are not already linked to another container, then syncs
`vehicle.containerNumber` and vehicle status. Marking a container arrived sets
its status to `Delivered`.

Transactions and vehicle expenses use soft deletion. Pass `?hard=true` to
delete permanently, or `?includeDeleted=true` to list deleted records.

### Documents

```text
POST   /api/documents                  JSON with bytesBase64, or multipart field "file"
GET    /api/documents                  Metadata only (no base64)
GET    /api/documents/:id?includeBytes=true
GET    /api/documents/:id/download
DELETE /api/documents/:id
```

## Business rules enforced by the server

- A transaction needs a title, a category, and an amount greater than zero.
- Every monetary record stores its original currency, the exchange rate used,
  the base currency, and the normalized base amount.
- A non-base currency requires an effective-dated exchange rate. Direct,
  inverse, and one-hop cross rates are supported.
- Vehicle costs cannot be negative; a selling price must be positive.
- A fully paid payroll becomes `Paid`; partial payments become
  `Partially Paid`; draft payroll cannot be paid.
- Category names are unique per type, employee IDs are unique, chassis numbers
  and container numbers are unique.
- Exchange rates are unique per currency pair per calendar day.
- Every mutation writes an audit entry (latest 2,000 retained).

## Storage and backups

Data lives in `data/muallim.json`. Mutations are serialized, cloned, written to a
temporary file, and atomically renamed, so an interrupted write cannot leave a
half-written database. The previous file is kept as `muallim.json.bak`.

`GET /api/backup` returns:

```json
{
  "format": "muallim-backup",
  "version": 1,
  "exportedAt": "2026-12-11T...",
  "appState": { "...": "same shape as the Flutter AppState JSON" }
}
```

Restore it with `POST /api/backup/restore` (body can be the full backup object
or just the `appState`). Restoring does **not** replace the owner account or
password.

## Security notes

- Passwords and recovery codes are hashed with scrypt (N=16384, r=8, p=1) and a
  random 16-byte salt. Plaintext secrets are never stored.
- JWTs are signed with HMAC and carry a token version. Password changes,
  recovery resets, and logout invalidate old tokens.
- Login and recovery endpoints are rate-limited separately from the rest of the
  API.
- Helmet, CORS, request size limits, and request logging are enabled.
- The API is intended for a single owner. It is not a multi-tenant service.

## Tests

```bash
cd backend
npm test
```

The test suite starts a real HTTP server against a temporary database and covers
setup, login, token rotation, category/transaction validation, currency rates,
payroll generation and payments, vehicle sales, container assignment and
arrival, notification read state, soft deletion, audit logs, documents,
settings, and backup round-trips.

## Connecting the Flutter app

Point the app at the API (for Android emulators use `http://10.0.2.2:4000`).
The most useful endpoints for an initial integration are:

- `POST /api/auth/login` → store the returned token securely
- `GET /api/state` → hydrate the Riverpod `AppState`
- `PUT /api/state` → push a complete snapshot after local mutations
- Resource endpoints → incremental sync if preferred

The current Flutter code remains local-first and works without this server.
