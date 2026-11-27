# Prior Auth Desk

A HIPAA-conscious prior authorization workspace for small outpatient clinics. Staff enter a CPT code, the
insurer and a short clinical justification; the app strips identifiers, drafts a medical-necessity letter,
and tracks each request through to a decision.

> **Demo data only.** `npm run seed` creates synthetic requests. Do not load real patient data until the
> items under [Before real use](#before-real-use) are done. This software supports a compliance programme;
> it does not make a clinic HIPAA compliant on its own.

## Features

1. **Intake form** – CPT/HCPCS code, insurer, plan type, optional ICD-10 codes and a clinical
   justification. There is no field for name, date of birth or member ID. Each request gets a random
   reference (`PA-7F3K2Q`) for staff to note in the chart.
2. **De-identification layer** – every free-text field passes through it on the server before anything is
   stored or sent to the AI. The form runs the same rules in the browser so staff see what will be removed
   before they submit.
3. **AI draft, checked on the way back** – Claude drafts the letter from the de-identified request, using
   placeholders such as `[PATIENT NAME]`. The response is scrubbed again on the server, and staff can edit
   it (edits are scrubbed too).
4. **Status tracker** – pending → approved / denied → appealed → approved / denied, with a timestamped
   history and optional notes. A denial records the payer's reason.
5. **Dashboard** – request volume over time, approval rate, open requests, median decision time, and
   breakdowns by status, insurer, code and denial reason.
6. **Appeal letters** – for a denied request, Claude drafts an appeal that answers the recorded denial
   reason, with the same de-identification on the way in and out.
7. **Follow-up flags** – open requests that have waited past a threshold are flagged in the tracker and
   counted on the dashboard.
8. **Fill in & print** – staff complete the `[PLACEHOLDERS]` (patient name, date of birth, member ID) in
   the browser and print or save as PDF. Those values are merged client-side only and are never sent to
   the server. Provider name, NPI and clinic name are remembered in that browser for convenience.
9. **Account and admin** – change password; admins add or remove staff, reset passwords and read the
   audit log.
10. **CSV export** – the tracker's current filter as a de-identified spreadsheet (no justification text).
11. **Multiple clinics** – one deployment serves many clinics. Every user, request, provider and audit
    entry belongs to one clinic, and every query is scoped to the signed-in user's clinic.
12. **Two-factor sign-in** – authenticator-app codes (TOTP). A clinic admin can require it for everyone
    and reset it for a lost phone.
13. **Corrections** – the last status change can be undone with a reason; the original stays in the history.
14. **Clinic profile** – clinic name and a provider list (name, NPI) that prefill letters.

## Run it

Requires Node 22.13 or newer.

```bash
cd prior-auth
npm install
npm run seed          # synthetic demo data + a "demo" user (password is printed once)
npm start             # http://127.0.0.1:3000
npm test
```

Without demo data, onboard a clinic and its first admin:

```bash
npm run add-clinic -- "Riverside Family Practice" jsmith   # prints a temporary password once
npm run add-clinic -- --list
npm run add-user -- <username> [--admin] [--clinic <id>]   # usually done in the app instead
npm run backup -- /path/to/encrypted/backups              # consistent snapshot, safe while running
```

### Docker

```bash
docker compose up -d --build
docker compose exec app node scripts/add-clinic.js "Riverside Family Practice" jsmith
```

The container listens on port 3000, stores its database in the `/data` volume and exposes `GET /healthz`.
Put it behind an HTTPS reverse proxy. The Dockerfile and compose file were written but not built in the
environment this was developed in, so build and smoke-test them before relying on them.

### Configuration

| Variable | Default | Purpose |
|---|---|---|
| `ANTHROPIC_API_KEY` | unset | Enables AI drafting. Without it the app produces a plain template draft. |
| `ANTHROPIC_MODEL` | `claude-opus-5-5` | Model used for drafting. |
| `ANTHROPIC_REFUSAL_FALLBACK` | on | Uses the API's server-side fallback (a beta feature) if a request is declined. Set to `0` to turn off. |
| `DEID_PROVIDER` | `rules` | `rules`, `presidio` or `comprehend` (see below). |
| `PRESIDIO_ANALYZER_URL` | – | Base URL of a self-hosted Presidio analyzer. |
| `DEID_MIN_SCORE` | `0.5` | Minimum confidence for provider findings. |
| `DB_PATH` | `data/prior-auth.db` | SQLite file. |
| `PORT` / `HOST` | `3000` / `127.0.0.1` | Listen address. |
| `SESSION_IDLE_MINUTES` | `15` | Automatic sign-out after inactivity. |
| `AI_DAILY_LIMIT_PER_CLINIC` | `200` | AI drafts per clinic per day; beyond it, drafts use the template. |
| `FOLLOWUP_DAYS_STANDARD` / `_EXPEDITED` / `_APPEAL` | `7` / `3` / `30` | Days an open request waits before it is flagged for follow-up. |
| `NODE_ENV=production` | – | Secure cookies and HSTS. Serve behind HTTPS; set `TRUST_PROXY=1` behind a reverse proxy. |

## How de-identification works

```
browser form ──► server ──► de-identify ──► SQLite (de-identified text only)
 (live preview)                  │
                                 └──► Claude ──► de-identify again ──► draft
```

The built-in rules (`src/deid/rules.js`) follow the HIPAA Safe Harbor identifier list: names (titles,
labelled names, common given names), dates of birth, full dates (years and durations are kept), ages 90+,
phone/fax, email, SSN, labelled record/plan/account numbers, long bare numbers, street addresses, ZIP
codes, URLs and IP addresses. Matches become tokens like `[NAME]`. Only counts by type are recorded,
never the removed values.

Regex rules cannot recognise every name (an unusual surname with no title or label will get through).
For production, add a named-entity model on top. The rules always run as well, and a provider can only
add redactions:

- **Microsoft Presidio** (open source, self-hosted): run the analyzer container and set
  `DEID_PROVIDER=presidio` and `PRESIDIO_ANALYZER_URL`.
- **AWS Comprehend Medical** `DetectPHI`: `npm install @aws-sdk/client-comprehendmedical`, set
  `DEID_PROVIDER=comprehend` and standard AWS credentials. Raw text is sent to AWS, so this needs a BAA
  with AWS.

The pipeline fails closed: if a configured provider is unreachable, the request is rejected and nothing is
stored or sent.

**Tested:** the built-in rules and the fail-closed path have automated tests. The Presidio and Comprehend
adapters and the live Claude call are written against their documented APIs but were not exercised against
the real services here.

## Other safeguards

- Sign-in required; passwords hashed with scrypt; login throttling; 15-minute idle sign-out; optional or
  clinic-required two-factor; temporary passwords must be replaced at first sign-in; changing a password
  signs out other devices.
- Sessions live in the database (only a hash of the cookie token is stored), so they survive restarts.
- Clinic isolation is enforced in the data layer and covered by tests: another clinic's request or user
  is indistinguishable from one that does not exist.
- `HttpOnly`, `SameSite=Strict` session cookie; state-changing calls need a custom header; strict
  Content-Security-Policy with no inline script or third-party assets.
- Audit log of sign-ins, views, creations, edits, exports, status and user changes (metadata only),
  readable by admins on the Account page.
- Request bodies are never written to logs.

## Before real use

- Sign a BAA with every vendor that could touch PHI (hosting, Anthropic, AWS if used). De-identification
  lowers the risk of a leak; it does not replace a BAA.
- Deploy behind HTTPS on an encrypted disk, with backups and a retention policy.
- Turn on "Require two-factor sign-in" for each clinic.
- Schedule `npm run backup` (for example nightly) to encrypted storage and test a restore.
- Have your privacy officer review the de-identification rules against sample notes from your own clinic.

## Scaling

What is in place: per-clinic data isolation, database-backed sessions, indexed and paged queries, a daily
AI cap per clinic, a health check and graceful shutdown.

What a single node with SQLite handles: hundreds of small clinics. Writes are serialized, but each is a
few milliseconds and a clinic makes tens of requests a day. The slow step, AI drafting, runs outside the
database.

When to move on, and to what:

- **More than one app server, or managed backups/failover** – move the store to Postgres. All SQL lives in
  `src/store.js` behind a small interface, so that is the only file to port (its methods would become
  async). The login throttle is in memory per process and would move to the database at the same time.
- **Onboarding without the command line** – add a platform-operator console for creating clinics; today
  that is `npm run add-clinic`.
- **Larger organisations** – SSO (SAML/OIDC), and billing or plan limits per clinic.

## Layout

```
server.js            entry point
src/app.js           routes, auth, validation
src/deid/            rules + provider pipeline
src/ai.js            Claude drafting + template fallback
src/store.js         SQLite schema and queries
src/stats.js         dashboard aggregation
src/followup.js      follow-up thresholds
src/totp.js          two-factor codes (RFC 6238)
public/              front end (vanilla JS, no build step)
scripts/             seed data, add-clinic, add-user, backup
Dockerfile, docker-compose.yml
test/                node:test suites
```
