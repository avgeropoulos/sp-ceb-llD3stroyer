# Prior Auth Desk

A HIPAA-conscious prior authorization workspace for small outpatient clinics, built to be sold as a
monthly subscription. Staff enter a CPT code, the insurer and a short clinical justification; the app
strips identifiers, drafts a medical-necessity letter, and tracks each request through to a decision.
Clinics sign themselves up for a free trial, pay through Stripe, and invite their own staff.

> **Demo data only.** `npm run seed` creates synthetic requests. Do not load real patient data until the
> items under [Before real use](#before-real-use) are done. This software supports a compliance programme;
> it does not make a clinic HIPAA compliant on its own.

**Running this as a business?** Read [HIPAA.md](HIPAA.md) first: the shortest, cheapest list of what you
need to do, in plain language.

## Features

1. **Intake form** – CPT/HCPCS code, insurer, plan type, optional ICD-10 codes and a clinical
   justification. There is no field for name, date of birth or member ID. Each request gets a random
   reference (`PA-7F3K2Q`) for staff to note in the chart.
2. **De-identification layer** – every free-text field passes through it on the server before anything is
   stored. The form runs the same rules in the browser so staff see what will be removed before they submit.
3. **AI draft from codes only** – by default Claude is given the billing codes and the choices picked from
   lists, and nothing anyone typed. It writes the letter's framework with placeholders such as
   `[PATIENT NAME]`; the clinic's own summary is merged in on the server afterwards. The result is scrubbed
   again, and staff can edit it (edits are scrubbed too).
4. **Status tracker** – pending → approved / denied → appealed → approved / denied, with a timestamped
   history and optional notes. A denial records the payer's reason.
5. **Dashboard** – request volume over time, approval rate, open requests, median decision time, and
   breakdowns by status, insurer, code and denial reason.
6. **Appeal letters** – for a denied request, Claude drafts an appeal that answers the recorded denial
   reason (a choice from a list), under the same rules as the first letter.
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
22. **HIPAA readiness checklist** – in the operator console: what the server can verify about its own
    setup (HTTPS, what the AI receives, backups, agreements), what only you can confirm (signed BAAs, a
    risk assessment, training) with who confirmed it and when, and a printable record.
23. **Encrypted backups** – with `BACKUP_PASSPHRASE` set, a backup is written every day, encrypted with
    AES-256-GCM, and old ones are pruned. `npm run restore` checks a backup and puts it back.
24. **Your own agreements** – Terms, Privacy Policy and BAA are published from plain text files in
    `legal/`; starter drafts are included.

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
BACKUP_PASSPHRASE='five random words like these' npm run backup    # encrypted snapshot, safe while running
BACKUP_PASSPHRASE='five random words like these' npm run restore -- data/backups/<file>.db.enc --to /tmp/check.db
```

### Docker (the simplest way to run it for real)

On a fresh Debian or Ubuntu server, point a domain at it and run:

```bash
sudo bash scripts/server-setup.sh     # installs Docker, asks for your site address, starts everything
sudo bash scripts/server-update.sh    # later: back up, download the newest version, restart
```

The setup script installs Docker if needed, adds swap space on a very small server, asks for your site
address and support email (and optionally an Anthropic API key), writes `.env` with a generated backup
passphrase, starts the service, creates your own operator account and tells you whether the site is
reachable. On Google Cloud and AWS it also detects which region the server is in, and stops to warn you
if that is outside the United States and Canada. It keeps self-service sign-up closed (`SIGNUP_ENABLED=0`) until you open it. Run it again at
any time to change an answer; it keeps everything else.

By hand, the same thing is: copy `.env.example` to `.env`, set `DOMAIN`, `BACKUP_PASSPHRASE` and
`SUPPORT_EMAIL`, then:

```bash
docker compose up -d --build
docker compose exec app node scripts/add-clinic.js "Your Company" you@yourcompany.example --active
docker compose exec app node scripts/add-operator.js you@yourcompany.example
```

This starts the app and [Caddy](https://caddyserver.com), which gets and renews a free HTTPS certificate
for `DOMAIN` and redirects plain HTTP. The database and its encrypted backups live in the
`prior-auth-data` volume; your agreements are read from `./legal`. To add the free Presidio detector, set
`COMPOSE_PROFILES=presidio` and `DEID_PROVIDER=presidio` in `.env`.

**Tested:** the image was built and the whole stack run here with Docker Compose: HTTPS through Caddy
(with Caddy's local certificate, on `localhost`), the HTTP redirect, sign-in with a `Secure` cookie, the
automatic encrypted backup and a restore, and requests passing through the Presidio container (and being
refused when it was stopped). The build here needed this environment's proxy certificate added, and a real
domain with a public certificate was not available, so run it once on your own server before relying on it.
The setup script was run here from a clean state, both with typed answers and without a keyboard, and its
Docker installer in a clean Ubuntu 24.04 container. It has not run on a real cloud server or on Debian.

### Configuration

| Variable | Default | Purpose |
|---|---|---|
| `ANTHROPIC_API_KEY` | unset | Enables AI drafting. Without it the app produces a plain template draft. |
| `AI_INPUT` | `codes` | What the AI is given. `codes`: billing codes and list choices only. `deidentified`: the scrubbed free text as well. |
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
| `TERMS_URL`, `PRIVACY_URL`, `BAA_URL` | unset | Links to your legal documents, if you host them elsewhere. Otherwise they are read from `legal/`. |
| `LEGAL_DIR` | `legal` | Folder holding `terms.md`, `privacy.md` and `baa.md`. |
| `AI_REQUIRE_NER` | `1` in production | `AI_INPUT=deidentified` only takes effect with a second detector (Presidio or Comprehend); otherwise the server stays on `codes`. `0` allows the built-in rules alone. |
| `BACKUP_PASSPHRASE` | unset | 16+ characters. Turns on encrypted daily backups; required for `npm run backup` in production. |
| `BACKUP_KEEP` / `BACKUP_DIR` / `BACKUP_AUTO` | `14` / `data/backups` / `1` | How many backups to keep, where, and whether the server writes one daily. |
| `DOMAIN` | – | Docker setup only: the site address Caddy serves over HTTPS. Sets `APP_URL`. |
| `DATA_LOCATION` | unset | Where the server physically is, as a cloud region name (`us-central1`, `us-east-1`). Recorded by `server-setup.sh`, shown in the readiness checklist, and checked against Florida's rule that patient information stays in the continental US, a US territory or Canada. |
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

- **Work through [HIPAA.md](HIPAA.md)** and the readiness checklist in the operator console.
- **Legal documents.** `/legal/terms`, `/legal/privacy` and `/legal/baa` show a placeholder until you
  publish your own. Starter drafts are in `legal/templates/`: copy them into `legal/`, fill in every
  `{{blank}}` and read every line (see `legal/README.md`), or point `TERMS_URL`, `PRIVACY_URL` and `BAA_URL`
  at pages of your own. They are starting points, not legal advice; have a healthcare lawyer review them
  when you can. Signup records who accepted and when.
- **No patient data goes to the AI provider.** The design assumes there is no BAA with the AI provider. By
  default (`AI_INPUT=codes`) the AI is given only validated billing codes and choices from fixed lists;
  the justification, service description, typed insurer names and notes never leave the server, and the
  clinic's summary is merged into the letter afterwards. `AI_INPUT=deidentified` sends the scrubbed text
  too; in production that only takes effect with a second detector beside the built-in rules
  (`DEID_PROVIDER=presidio`, self-hosted, needs no BAA; or `comprehend`, under an AWS BAA), unless
  `AI_REQUIRE_NER=0`.
- **Your other BAAs.** You will be a business associate of every clinic, so you need a BAA with your
  hosting provider (free and self-service at AWS and Google Cloud). Keep backups with the same provider.
- **Marketing copy.** The landing page avoids claiming "HIPAA compliant" or any certification. Keep it
  that way unless you have something specific to point to.
- **Prices and limits.** Review `src/plans.js` against your costs, especially AI usage per plan.

## How de-identification works

```
browser form ──► server ──► de-identify ──► SQLite (de-identified text only)
 (live preview)                                   │
                    codes and list choices only ──┴──► Claude ──► clinic's summary merged in ──► de-identify again ──► draft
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

Named-entity models also mistake medical eponyms for people and places. The Presidio adapter drops a
person or place guess when the text shows a clinical term ("Thomas test", "Epworth score", "Ottawa ankle
rules", "Hoehn and Yahr stage") or a listed eponym that is rare as a surname ("Romberg negative"); a title
or label still marks a real person ("Mr. Thomas"). A drug brand name can still be taken for a person;
clinics can protect such words in Clinic settings.

**Tested:** the built-in rules, the eponym handling and the fail-closed path have automated tests. The
Presidio adapter was also run against the real Presidio analyzer (the official container): on seven
invented names the built-in rules do not know, the rules alone removed one and rules plus Presidio removed
six; of 28 synthetic clinical texts, 26 came through unchanged (the exceptions were a drug brand name and
"Finkelstein negative", an eponym that is also a common surname with no clinical word after it). The
Presidio container twice failed to answer after starting, out of about forty starts, so the compose file
gives it a watchdog that makes Docker restart it; freezing the analyzer on purpose confirmed that. The
Comprehend adapter and the live Claude call are written against their documented APIs but were not
exercised against the real services here.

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
- Regex de-identification cannot recognise every name, and Presidio does not catch every one either. That
  is why the AI is given codes only by default and why staff confirm each request.

## Before real use

- Accept a BAA with your hosting provider, and with any other vendor that could touch PHI (AWS, if you use
  Comprehend Medical). In the default codes-only mode the AI provider receives no patient information.
- Deploy behind HTTPS on an encrypted disk (the Docker setup handles HTTPS).
- Set `BACKUP_PASSPHRASE`, keep a copy of it off the server, copy backups off the server too, and test a
  restore.
- Turn on "Require two-factor sign-in" for each clinic.
- Publish your Terms, Privacy Policy and BAA.
- Do the risk assessment, policies and training listed in [HIPAA.md](HIPAA.md).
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
src/ai.js            Claude drafting (codes-only by default) + template fallback
src/lists.js         fixed lists and code formats (the only request values the AI can receive)
src/backup.js        encrypted backups and restore
src/readiness.js     the operator's HIPAA readiness checklist
src/store.js         SQLite schema and queries
src/stats.js         dashboard aggregation
src/followup.js      follow-up thresholds
src/totp.js          two-factor codes (RFC 6238)
src/plans.js         plans, limits and what a clinic may do right now
src/billing.js       Stripe checkout, portal and webhooks
src/mailer.js        email and message templates
src/site.js          landing page and legal pages
public/              front end (vanilla JS, no build step)
scripts/             seed data, add-clinic, add-user, add-operator, backup, restore, server-setup, server-update
legal/               your Terms, Privacy Policy and BAA (starter drafts in legal/templates)
Dockerfile, docker-compose.yml, Caddyfile
HIPAA.md             plain-language guide to running this under HIPAA
test/                node:test suites
```
