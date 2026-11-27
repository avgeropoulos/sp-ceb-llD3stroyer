# Prior Auth Desk

A HIPAA-conscious prior authorization workspace for small outpatient clinics, built to be sold as a
monthly subscription. Staff enter a CPT code, the insurer and a short clinical justification; the app
strips identifiers, drafts a medical-necessity letter, and tracks each request through to a decision.
Clinics sign themselves up for a free trial, pay through Stripe, and invite their own staff.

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
   the server. Provider name, NPI and clinic name come from the clinic profile.
9. **Account and admin** – change password; admins add or remove staff, reset passwords and read the
   audit log.
10. **CSV export** – the tracker's current filter as a de-identified spreadsheet (no justification text).
11. **Multiple clinics** – one deployment serves many clinics. Every user, request, provider and audit
    entry belongs to one clinic, and every query is scoped to the signed-in user's clinic.
12. **Two-factor sign-in** – authenticator-app codes (TOTP). A clinic admin can require it for everyone
    and reset it for a lost phone.
13. **Corrections** – the last status change can be undone with a reason; the original stays in the history.
14. **Clinic profile** – clinic name, provider list (name, NPI) that prefills letters, and the clinic's own
    follow-up reminder days.
15. **Self-serve signup** – a public landing page with live pricing; a clinic signs up, accepts the terms
    and Business Associate Agreement, and starts a free trial with no card.
16. **Plans and billing** – Starter, Practice and Group plans with seat, monthly-request and daily-AI
    limits; Stripe Checkout to subscribe and the Stripe Customer Portal to change plan, update a card or
    cancel. When a trial ends or a subscription lapses the clinic becomes read-only: it can still sign in,
    view, print and export everything.
17. **Email** – staff invitations, password reset and email confirmation. No request content or patient
    details are ever put in an email.
18. **Getting started** – a checklist for new clinic admins, trial and payment banners, an in-app help
    page, and "Start a similar request" for repeat services.
19. **Operator console** – for your company: every customer clinic with plan, status, seats, request
    counts, last sign-in and revenue, plus plan changes, trial extensions and clinic deletion. Operators
    never see request content, and every change appears in the customer's own activity log.
20. **Full data export** – admins download everything their clinic stored as JSON, and the full activity
    log as CSV, at any time.
21. **Daily follow-up email** – opt-in per person: each morning, the requests that have waited too long,
    listed by reference number, insurer and days waiting (no clinical text).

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
npm run add-clinic -- "Riverside Family Practice" admin@riverside.example   # a free trial; prints a temporary password once
npm run add-clinic -- "Riverside Family Practice" admin@riverside.example --active group   # a clinic you invoice yourself
npm run add-clinic -- --list
npm run add-user -- <email-or-username> [--admin] [--clinic <id>]  # usually done in the app instead
npm run add-user -- <email> --reset-password [--reset-mfa]          # support: recover a locked-out admin
npm run backup -- /path/to/encrypted/backups              # consistent snapshot, safe while running
```

### Docker

```bash
docker compose up -d --build
docker compose exec app node scripts/add-clinic.js "Your Company" you@yourcompany.example
docker compose exec app node scripts/add-operator.js you@yourcompany.example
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
| `AI_DAILY_LIMIT_PER_CLINIC` | plan limit | Overrides every plan's AI drafts per day; beyond it, drafts use the template. |
| `APP_URL` | `http://localhost:PORT` | Public address of the app, used in email links and Stripe redirects. Required in production. |
| `SIGNUP_ENABLED` | `1` | `0` turns off self-serve signup (clinics are then created with `add-clinic`). |
| `LANDING_PAGE` | `1` | `0` sends `/` straight to the app instead of the marketing page. |
| `TRIAL_DAYS` | `14` | Length of the free trial. |
| `PRICE_STARTER` / `_PRACTICE` / `_GROUP` | `99` / `249` / `599` | Monthly prices shown on the landing and billing pages (dollars). |
| `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET` | unset | Turn on online billing. |
| `STRIPE_PRICE_STARTER` / `_PRACTICE` / `_GROUP` | unset | Stripe Price IDs for each plan. |
| `SMTP_URL`, `MAIL_FROM` | unset | Turn on email. `SMTP_URL=console` prints emails to the log (development only). |
| `SUPPORT_EMAIL` | unset | Shown to customers for help and plan changes. |
| `DIGEST_HOUR_UTC` | `13` | Hour (UTC) after which the daily follow-up emails go out. |
| `TERMS_URL`, `PRIVACY_URL`, `BAA_URL` | built-in placeholders | Your legal documents. |
| `AI_REQUIRE_NER` | `1` in production | AI drafting needs a second de-identification detector (Presidio or Comprehend). `0` allows the built-in rules alone. |
| `OPERATOR_MFA_OPTIONAL` | `0` | `1` lets operators open the console without two-factor (development only). |
| `FOLLOWUP_DAYS_STANDARD` / `_EXPEDITED` / `_APPEAL` | `7` / `3` / `30` | Days an open request waits before it is flagged for follow-up. |
| `NODE_ENV=production` | – | Secure cookies and HSTS. Serve behind HTTPS; set `TRUST_PROXY=1` behind a reverse proxy. |

## Running it as a subscription business

### Plans

Plans live in `src/plans.js`. The defaults are a starting point, not a pricing recommendation:

| Plan | Price shown | Staff accounts | Requests a month | AI drafts a day |
|---|---|---|---|---|
| Starter | $99 | 3 | 100 | 50 |
| Practice | $249 | 10 | 500 | 200 |
| Group | $599 | 40 | 2,500 | 1,000 |

Trials get the Practice plan's features and staff accounts, with smaller allowances (30 AI drafts a day,
150 requests a month; `TRIAL_AI_PER_DAY`, `TRIAL_REQUESTS_PER_MONTH`), and all trials together share a
daily AI cap (`TRIAL_AI_DAILY_CAP`, default 2,000) so free sign-ups cannot run up the AI bill. Change the
paid numbers in `src/plans.js`; change the displayed prices with `PRICE_<PLAN>`. What customers are actually charged is whatever the Stripe Price says, so keep the two in
step.

### Stripe

1. In Stripe, create one product per plan with a monthly recurring price. Put the price IDs in
   `STRIPE_PRICE_STARTER`, `STRIPE_PRICE_PRACTICE` and `STRIPE_PRICE_GROUP`.
2. Add a webhook endpoint at `https://<your domain>/webhooks/stripe` for the events
   `checkout.session.completed`, `customer.subscription.created`, `customer.subscription.updated` and
   `customer.subscription.deleted`. Put its signing secret in `STRIPE_WEBHOOK_SECRET`.
3. Turn on the Customer Portal (Settings › Billing › Customer portal) and allow plan switching between
   your three prices, card updates and cancellation.
4. Set `STRIPE_SECRET_KEY` and `APP_URL`.

How it stays in sync:

- Each clinic gets one Stripe customer. A new checkout is refused while the clinic has a live subscription
  or another checkout is being prepared, so a clinic cannot be charged twice by double-clicking.
- Subscribing during the free trial keeps the remaining trial days: the card is saved and first charged
  when the trial ends.
- Webhooks are only a signal. The app fetches the subscription's current state from Stripe, so retried or
  out-of-order events cannot revive a canceled subscription or set the wrong plan. If a clinic somehow has
  two live subscriptions, the operator console flags it.
- Operator actions are kept apart from Stripe: pausing a clinic and free upgrades are never undone by a
  webhook. A Stripe-billed clinic's plan and status follow Stripe; change those in Stripe.
- Deleting a clinic cancels its subscription first. Clinic ids are never reused.
- Moving to a smaller plan with more staff than it allows pauses new requests until the clinic removes
  people or upgrades.

Only the clinic's name and the admin's email go to Stripe. Each change is recorded in the clinic's
activity log. Without Stripe configured, the billing page tells customers to
email `SUPPORT_EMAIL`, and you set their plan from the operator console.

**Tested:** checkout and portal requests are tested against a stub; webhook handling is tested with
Stripe-signed payloads. Nothing here has talked to a live Stripe account, so run a test-mode purchase,
plan change, failed payment and cancellation before launch.

### Email

Set `SMTP_URL` (any SMTP provider, for example `smtps://user:pass@smtp.example.com:465`) and
`MAIL_FROM`. With email on, self-serve signup is confirmed by email before the clinic exists, so nobody can sign
up with someone else's address or accept the BAA in their name. Invitations need the inviting admin's
email to be confirmed and are limited per clinic and per person. Without email, signup creates the clinic
immediately, staff are added with a temporary password shown once, and "Forgot password" tells people to
ask their clinic admin.

### Operators

Operators are people at your company. Create a clinic for your company, then grant operator access:

```bash
npm run add-clinic -- "Your Company" you@yourcompany.example
npm run add-operator -- you@yourcompany.example
```

Sign in, turn on two-factor sign-in, sign out and back in with a code (the console needs a session opened
with a code), and open Account › Operator console. Clinics containing an operator are labelled as your
company and left out of revenue figures, and `add-operator` makes that clinic active so it never runs on a
trial. Only another operator or support (`add-user --reset-password --reset-mfa`) can recover an operator
account. Revenue counts subscriptions Stripe is actually charging, at their real price.

### Before you sell it

- **Legal documents.** `/legal/terms`, `/legal/privacy` and `/legal/baa` are placeholders that say so.
  Have counsel draft your Terms of Service, Privacy Policy and Business Associate Agreement, and point
  `TERMS_URL`, `PRIVACY_URL` and `BAA_URL` at them. Signup records who accepted and when.
- **No patient data goes to the AI provider.** The design assumes there is no BAA with the AI provider, so
  only de-identified text is ever sent: there are no identifier fields, staff confirm each request has
  none, two independent checks remove anything that slips in, and patient details are added in the
  browser only at print time. In production, AI drafting stays off unless a second detector runs alongside
  the built-in rules (`DEID_PROVIDER=presidio`, self-hosted, needs no BAA; or `comprehend`, under an AWS
  BAA). `AI_REQUIRE_NER=0` overrides this. Have counsel confirm your de-identification approach
  (HIPAA Safe Harbor), since free text is where an identifier could slip through.
- **Your other BAAs.** You will be a business associate of every clinic, so you need BAAs with your
  hosting and backup providers.
- **Marketing copy.** The landing page avoids claiming "HIPAA compliant" or any certification. Keep it
  that way unless you have something specific to point to.
- **Prices and limits.** Review `src/plans.js` against your costs, especially AI usage per plan.

## How de-identification works

```
browser form ──► server ──► de-identify ──► SQLite (de-identified text only)
 (live preview)                  │
                                 └──► Claude ──► de-identify again ──► draft
```

The built-in rules (`src/deid/rules.js`) follow the HIPAA Safe Harbor identifier list:

- **Names:** after titles (Dr., MRS.), after labels ("Patient name: SMITH, JOHN", "Pt: jane doe"),
  "Last, First" order, and common given names. Capitals, lower case, accents, apostrophes and hyphens are
  handled (José Núñez, O'Brien, McDonald, Garcia-Lopez).
- **Dates:** dates of birth and full dates in written and EHR forms (14-MAR-1950, 2026/03/14,
  March 14, 2026, 3/14 after "seen on" or "MRI"). Years and durations are kept.
- **Numbers:** Medicare Beneficiary Identifiers, labelled member/insurance/Medicaid/plan/MRN/account
  numbers, SSNs (with dashes or spaces), phone and fax numbers, long bare numbers, and mixed letter-digit
  IDs.
- **Other:** ages over 89 (including "92yoM"), street addresses, ZIP codes after a city and state, emails,
  URLs and IP addresses.

The rules deliberately leave clinical content alone: eponyms (Bruce protocol, Ann Arbor stage, Tommy John
surgery), CPT and HCPCS codes, spinal levels, doses and taper schedules, lab values and viral loads. If a
clinic's own terminology is still mistaken for a name, an admin can list the phrase under Account ›
Clinic settings, and it is never removed for that clinic.

Matches become tokens like `[NAME]`. Only counts by type are recorded, never the removed values.
`test/deid.test.js` holds every case found in review, checks that ordinary clinical text and the letter
templates are untouched, and checks that long adversarial input is handled in well under two seconds.
A protected phrase only ever un-redacts the words it covers, never a name or date next to it.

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

- Sign-in required; passwords hashed with scrypt (checked asynchronously, so sign-in attempts cannot stall
  the server); attempts limited per address and per account; optional or clinic-required two-factor;
  temporary passwords must be replaced at first sign-in; changing or resetting a password signs out other
  devices; admins cannot use the admin reset tools on their own account.
- Sessions end after 15 minutes without activity and after 12 hours regardless. Typing keeps a session
  alive; a warning appears before idle sign-out, and sign-out clears the screen, including any patient
  details typed into "Fill in & print".
- Status changes are checked at the moment they are saved, so two people clicking at once cannot record an
  impossible change, and parallel requests cannot exceed a clinic's daily AI limit.
- Sessions live in the database (only a hash of the cookie token is stored), so they survive restarts.
- Clinic isolation is enforced in the data layer and covered by tests: another clinic's requests cannot be
  read, changed or exported, and admin actions on another clinic's user fail as "not found". (Adding a
  user whose email is registered elsewhere does say it is taken; see Known limitations.)
- `HttpOnly`, `SameSite=Strict` session cookie; state-changing calls need a custom header; strict
  Content-Security-Policy with no inline script or third-party assets.
- Audit log of sign-ins, views, creations, edits, exports, status and user changes (metadata only),
  readable by admins on the Account page.
- Request bodies are never written to logs.

## Known limitations

- Usernames and emails are unique across the whole service, so an admin adding someone can learn that an
  email is already registered elsewhere.
- CSV dates are in UTC. The dashboard uses the viewer's time zone; the daily AI limit resets at midnight UTC.
- Regex de-identification cannot recognise every name. Use Presidio or Comprehend Medical in production.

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
- **Larger organisations** – SSO (SAML/OIDC), multiple locations per account, and annual billing.
- **Usage-based pricing** – the monthly request and AI counts are already tracked per clinic.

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
src/plans.js         plans, limits and what a clinic may do right now
src/billing.js       Stripe checkout, portal and webhooks
src/mailer.js        email and message templates
src/site.js          landing page and legal pages
public/              front end (vanilla JS, no build step)
scripts/             seed data, add-clinic, add-user, add-operator, backup
Dockerfile, docker-compose.yml
test/                node:test suites
```
