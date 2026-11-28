import express from 'express';
import path from 'node:path';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import QRCode from 'qrcode';
import { STATUSES, TRANSITIONS, StoreError, hashPassword, verifyAgainstNothing, verifyPassword } from './store.js';
import { isLiveStripeStatus } from './billing.js';
import { DeidError } from './deid/index.js';
import { computeStats } from './stats.js';
import { followUpThresholds, waiting } from './followup.js';
import { templateAppeal, templateDraft } from './ai.js';
import { generateSecret, otpauthUri, verifyCode } from './totp.js';
import { PLAN_KEYS, TRIAL_PLAN, accessFor, fromStripeStatus, loadPlans, trialDays } from './plans.js';
import { templates as mail } from './mailer.js';
import { hasBlanks, renderLanding, renderLegal } from './site.js';
import { sendDigests } from './digest.js';
import { CPT_RE, DENIAL_REASONS, ICD10_RE, MAX_ICD10_CODES, PAYERS, PLAN_TYPES, URGENCIES } from './lists.js';
import { ATTESTATIONS, BUILT_IN, attestationList, automaticChecks, locationCountry } from './readiness.js';

const here = path.dirname(fileURLToPath(import.meta.url));

export { PAYERS, PLAN_TYPES, DENIAL_REASONS };
const RANGES = [30, 90, 180, 365];
const USERNAME_RE = /^[a-z0-9._-]{3,32}$/;
const EMAIL_RE = /^[^\s@]{1,64}@[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,24}$/;
const isEmail = (s) => s.length <= 254 && EMAIL_RE.test(s);

const SESSION_COOKIE = 'pa_session';
const DAY = 86_400_000;
const HOUR = 3_600_000;

class HttpError extends Error {
  constructor(status, message, extra) {
    super(message);
    this.status = status;
    this.extra = extra;
  }
}

function parseCookies(header = '') {
  const out = {};
  for (const part of header.split(';')) {
    const i = part.indexOf('=');
    if (i <= 0) continue;
    // Other sites' cookies on the same host can hold anything; a bad one must not break sign-in.
    try {
      out[part.slice(0, i).trim()] = decodeURIComponent(part.slice(i + 1).trim());
    } catch {
      /* ignore malformed cookie */
    }
  }
  return out;
}

const disabledBilling = { enabled: false, availablePlans: [] };
const disabledMailer = { enabled: false, send: async () => false };

/**
 * Fixed-window counter per key, with bounded memory: past 20,000 keys the oldest are dropped.
 * hit(key) counts and returns whether the key is still within its limit; blocked(key) only checks.
 */
function limiter(max, windowMs) {
  const hits = new Map();
  const live = (key, now) => {
    const e = hits.get(key);
    return e && e.resetAt > now ? e : null;
  };
  return {
    blocked: (key) => (live(key, Date.now())?.count ?? 0) >= max,
    hit(key) {
      const now = Date.now();
      const e = live(key, now);
      if (e) {
        e.count++;
        return e.count <= max;
      }
      hits.delete(key);
      hits.set(key, { count: 1, resetAt: now + windowMs });
      if (hits.size > 20_000) {
        for (const [k, v] of hits) if (v.resetAt <= now) hits.delete(k);
        for (const k of hits.keys()) {
          if (hits.size <= 20_000) break;
          hits.delete(k);
        }
      }
      return true;
    },
    reset: (key) => hits.delete(key),
    release(key) {
      const e = live(key, Date.now());
      if (e && e.count > 0) e.count--;
    },
  };
}

export function createApp({ store, deid, drafter, billing = disabledBilling, mailer = disabledMailer, config = {} }) {
  const idleMs = (config.sessionIdleMinutes ?? 15) * 60_000;
  const secureCookies = config.secureCookies ?? false;
  const defaultThresholds = config.followUp ?? followUpThresholds({});
  const plans = config.plans ?? loadPlans({});
  const trialLength = config.trialDays ?? trialDays({});
  const appUrl = (config.appUrl || 'http://localhost:3000').replace(/\/$/, '');
  const signupEnabled = config.signupEnabled ?? true;
  const supportEmail = config.supportEmail || null;
  const operatorMfaRequired = config.operatorMfaRequired ?? true;
  const trialAiDailyCap = config.trialAiDailyCap ?? 2000;
  const legal = config.legal ?? {};
  const LEGAL_DOCS = ['terms', 'privacy', 'baa'];
  const legalDir = config.legalDir ?? path.join(here, '..', 'legal');
  /** The operator's own document from the legal folder, once every blank in it has been filled in. */
  function legalFile(doc) {
    try {
      const text = readFileSync(path.join(legalDir, `${doc}.md`), 'utf8');
      return text.trim() && !hasBlanks(text) ? text : null;
    } catch {
      return null;
    }
  }
  const legalState = (doc) => (legal[doc] ? 'custom' : legalFile(doc) ? 'file' : 'placeholder');
  // Only a drafter that says it sends codes alone is described that way to users.
  const aiInput = drafter.input === 'codes' ? 'codes' : 'deidentified';
  const MAX_SESSION_MS = 12 * HOUR;
  const loginByIp = limiter(5, 15 * 60_000); // per address and account
  const loginByAccount = limiter(50, 15 * 60_000); // per account, whatever the address; high enough that strangers cannot lock someone out
  const clearAccountLimit = (u) => {
    for (const k of [u.username, u.email]) if (k) loginByAccount.reset(String(k).trim().toLowerCase());
  };
  const codesByAccount = limiter(5, 15 * 60_000); // wrong 2FA codes, counted only after a correct password
  const reauthByAccount = limiter(5, 15 * 60_000); // wrong current password on account pages
  // IPv6 clients usually control a whole /64, so count those addresses together.
  const ipBucket = (ip = '') => (ip.includes(':') && !ip.startsWith('::ffff:') ? ip.split(':').slice(0, 4).join(':') : ip);
  /** Confirms the signed-in person's password before a sensitive change. */
  async function confirmPassword(req, password) {
    const key = req.user.username;
    if (!password) throw new HttpError(400, 'Enter your password to continue.');
    if (reauthByAccount.blocked(key)) throw new HttpError(429, 'Too many wrong passwords. Wait 15 minutes and try again.');
    if (!(await verifyPassword(String(password ?? ''), req.userRecord.pw_hash))) {
      reauthByAccount.hit(key);
      throw new HttpError(400, 'Your password is incorrect.');
    }
    reauthByAccount.reset(key);
  }
  const signupLimit = limiter(5, HOUR); // successful sign-ups per address
  const signupFailures = limiter(30, HOUR); // mistakes are allowed, but not endless probing
  const resendLimit = limiter(1, 10 * 60_000); // invitation re-sends per person
  const resendDaily = limiter(5, DAY);
  const requestsInFlight = new Map(); // clinicId -> requests being created right now
  const checkoutBusy = new Set(); // clinics preparing a checkout right now
  const emailLimit = limiter(5, HOUR);
  const aiInFlight = new Map(); // clinicId -> drafts being generated right now

  const app = express();
  app.disable('x-powered-by');
  if (config.trustProxy) app.set('trust proxy', 1);

  app.use((req, res, next) => {
    res.set({
      'Content-Security-Policy':
        "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'",
      'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'no-referrer',
      'X-Frame-Options': 'DENY',
    });
    if (secureCookies) res.set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains');
    if (req.path.startsWith('/api/')) res.set('Cache-Control', 'no-store');
    next();
  });

  // Liveness/readiness probe for load balancers and container orchestrators.
  app.get('/healthz', (req, res) => {
    try {
      res.json({ ok: store.ping() });
    } catch {
      res.status(503).json({ ok: false });
    }
  });

  // ---------- Stripe ----------
  /**
   * Brings a clinic in line with one Stripe subscription's CURRENT state (fetched from Stripe, never taken
   * from an event payload), so retried or out-of-order events cannot apply stale data.
   */
  async function applySubscription(sub, hint = {}) {
    let clinic = store.getClinic(sub.clinicId || hint.clinicId);
    // The subscription must belong to this clinic's Stripe customer, and must not predate the clinic.
    if (clinic && clinic.stripe_customer_id && clinic.stripe_customer_id !== sub.customerId) clinic = null;
    if (clinic && sub.created && sub.created < clinic.created_at) clinic = null;
    clinic ??= store.findClinicByCustomer(sub.customerId);
    if (!clinic) {
      console.error(`[billing] subscription ${sub.id} matched no clinic`);
      return;
    }
    const current = clinic.stripe_subscription_id;
    if (current && current !== sub.id) {
      if (!isLiveStripeStatus(sub.status)) return; // an old or abandoned subscription
      const stored = await billing.fetchSubscription(current).catch(() => null);
      if (stored && isLiveStripeStatus(stored.status)) {
        // Two live subscriptions: the clinic is being charged twice. Keep the first and alert the operator.
        if (clinic.billing_alert !== sub.id) {
          store.updateSubscription(clinic.id, { billingAlert: sub.id });
          store.audit(clinic.id, 'billing', 'duplicate_subscription', null, `${current} and ${sub.id}`);
          console.error(`[billing] clinic ${clinic.id} has two live subscriptions: ${current} and ${sub.id}`);
        }
        return;
      }
    } else if (!current && !isLiveStripeStatus(sub.status)) {
      return; // never adopt a subscription that is not live (e.g. an abandoned first payment)
    }
    const status = fromStripeStatus(sub.status);
    const before = `${clinic.stripe_status ?? ''} ${clinic.plan}`;
    store.updateSubscription(clinic.id, {
      customerId: sub.customerId,
      subscriptionId: sub.id,
      stripeStatus: sub.status,
      status: status ?? undefined,
      plan: sub.plan ?? undefined,
      currentPeriodEnd: sub.currentPeriodEnd ?? undefined,
      amountCents: sub.amountCents,
      ...(isLiveStripeStatus(sub.status) ? { checkoutSessionId: null } : {}),
    });
    const after = `${sub.status} ${sub.plan ?? clinic.plan}`;
    if (before !== after) store.audit(clinic.id, 'billing', 'subscription_updated', null, after);
  }

  // Raw body for signature verification; must come before the JSON parser.
  app.post('/webhooks/stripe', express.raw({ type: '*/*', limit: '1mb' }), async (req, res) => {
    if (!billing.enabled) return res.status(404).json({ error: 'Not found' });
    let ref;
    try {
      ref = billing.parseWebhook(req.body, req.get('stripe-signature'));
    } catch {
      return res.status(400).json({ error: 'Invalid signature' });
    }
    if (!ref) return res.json({ received: true });
    if (store.webhookSeen(ref.eventId)) return res.json({ received: true, duplicate: true });
    try {
      await applySubscription(await billing.fetchSubscription(ref.subscriptionId), ref);
    } catch (err) {
      console.error(`[billing] webhook ${ref.eventId} failed: ${err?.type || err?.constructor?.name}`);
      return res.status(500).json({ error: 'Try again' }); // Stripe retries
    }
    store.recordWebhook(ref.eventId);
    res.json({ received: true });
  });

  app.use(express.json({ limit: '32kb' }));

  // State-changing API calls must come from our own front end (SameSite=Strict cookie + custom header).
  app.use('/api', (req, res, next) => {
    if (!['GET', 'HEAD'].includes(req.method) && req.get('x-requested-with') !== 'prior-auth-app') {
      return next(new HttpError(403, 'Missing request header'));
    }
    next();
  });

  // ---------- sessions ----------
  function setSessionCookie(res, token, maxAgeSec) {
    const attrs = [`${SESSION_COOKIE}=${token}`, 'Path=/', 'HttpOnly', 'SameSite=Strict', `Max-Age=${maxAgeSec}`];
    if (secureCookies) attrs.push('Secure');
    res.append('Set-Cookie', attrs.join('; '));
  }

  function startSession(res, user, { mfaVerified = false } = {}) {
    const token = randomBytes(32).toString('hex');
    store.createSession(token, user.username, Date.now(), { mfaVerified });
    store.markLogin(user.username);
    setSessionCookie(res, token, 12 * 3600);
  }

  /** What the user must do before using the app: change a temporary password, or set up two-factor. */
  const gateFor = (user, clinic) => (user.must_change_password ? 'password' : clinic.require_mfa && !user.totp_enabled ? 'mfa' : null);

  const thresholdsFor = (clinic) => ({
    standard: clinic.followup_standard ?? defaultThresholds.standard,
    expedited: clinic.followup_expedited ?? defaultThresholds.expedited,
    appealed: clinic.followup_appeal ?? defaultThresholds.appealed,
  });

  function loadSession(req) {
    const token = parseCookies(req.headers.cookie)[SESSION_COOKIE];
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return null;
    const session = store.getSession(token);
    if (!session) return null;
    const expired = Date.now() - session.last_seen > idleMs || Date.now() - session.created_at > MAX_SESSION_MS;
    const user = expired ? null : store.getUser(session.username);
    const clinic = user && store.getClinic(user.clinic_id);
    if (!user || !clinic) {
      store.deleteSession(token);
      return null;
    }
    if (Date.now() - session.last_seen > 30_000) store.touchSession(token);
    return {
      token,
      record: user,
      clinic,
      access: accessFor(clinic, plans),
      user: { username: user.username, role: user.role, clinicId: user.clinic_id },
      gate: gateFor(user, clinic),
      mfaVerified: Boolean(session.mfa_verified),
    };
  }

  // requireSession: signed in. requireAuth: signed in AND nothing outstanding (password change / 2FA setup).
  function requireSession(req, res, next) {
    const s = loadSession(req);
    if (!s) return next(new HttpError(401, 'Sign in required'));
    Object.assign(req, { user: s.user, userRecord: s.record, clinic: s.clinic, access: s.access, gate: s.gate, sessionToken: s.token, mfaVerified: s.mfaVerified });
    next();
  }
  function requireAuth(req, res, next) {
    requireSession(req, res, (err) => {
      if (err) return next(err);
      if (req.gate) return next(new HttpError(403, 'Finish setting up your account first.', { gate: req.gate }));
      next();
    });
  }
  function requireAdmin(req, res, next) {
    requireAuth(req, res, (err) => {
      if (err) return next(err);
      if (req.user.role !== 'admin') return next(new HttpError(403, 'Admins only'));
      next();
    });
  }
  const READONLY_MESSAGES = {
    trial_ended: 'Your free trial has ended. Choose a plan to keep creating requests. You can still view and export everything.',
    canceled: 'Your subscription has ended. Choose a plan to keep creating requests. You can still view and export everything.',
    suspended: 'This account is paused. Contact support to restore it. You can still view and export everything.',
  };
  const overSeats = (clinic, access) => {
    const seats = store.seatCount(clinic.id);
    return seats > access.limits.seats ? { seats, limit: access.limits.seats } : null;
  };
  // Changes to requests need an active trial or subscription. Viewing and exporting never do.
  function requireWritable(req, res, next) {
    requireAuth(req, res, (err) => {
      if (err) return next(err);
      if (req.access.mode !== 'full') {
        return next(new HttpError(402, READONLY_MESSAGES[req.access.reason] || READONLY_MESSAGES.canceled, { readonly: req.access.reason }));
      }
      // A clinic that moved to a smaller plan keeps working once it is back within its staff accounts.
      const over = overSeats(req.clinic, req.access);
      if (over) {
        return next(new HttpError(402, `Your ${req.access.planName} plan includes ${over.limit} staff accounts and your clinic has ${over.seats}. An admin can remove ${over.seats - over.limit} on the Account page, or upgrade on the Billing page.`, { limit: 'seats_over' }));
      }
      next();
    });
  }
  function requireOperator(req, res, next) {
    requireAuth(req, res, (err) => {
      if (err) return next(err);
      if (!req.userRecord.is_operator) return next(new HttpError(404, 'Not found'));
      // Two-factor must be on AND this session must have been opened with a code.
      if (operatorMfaRequired && (!req.userRecord.totp_enabled || !req.mfaVerified)) {
        return next(new HttpError(403, 'The operator console needs two-factor sign-in. Turn it on in Account, then sign out and back in with a code.'));
      }
      next();
    });
  }
  const audit = (req, action, ref = null, detail = null) => store.audit(req.user.clinicId, req.user.username, action, ref, detail);
  const monthStart = () => {
    const d = new Date();
    return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1)).toISOString();
  };
  const dayStart = () => new Date(Math.floor(Date.now() / DAY) * DAY).toISOString();
  const aiLimitFor = (access) => config.aiDailyLimit ?? access.limits.aiDraftsPerDay;

  function usageFor(clinic, access) {
    return {
      seats: store.seatCount(clinic.id),
      seatLimit: access.limits.seats,
      requestsThisMonth: store.countCreatedSince(clinic.id, monthStart()),
      requestLimit: access.limits.requestsPerMonth,
      aiToday: store.aiDraftsSince(clinic.id, dayStart()),
      aiLimit: aiLimitFor(access),
    };
  }

  const validPassword = (pw) => typeof pw === 'string' && pw.length >= 12 && pw.length <= 200;
  const PASSWORD_RULE = 'Use a password of at least 12 characters. A short phrase is easiest to remember.';

  // ---------- public ----------
  const publicPlans = () => PLAN_KEYS.map((k) => {
    const p = plans[k];
    return { key: k, name: p.name, blurb: p.blurb, price: p.price, seats: p.seats, requestsPerMonth: p.requestsPerMonth, recommended: Boolean(p.recommended) };
  });

  app.get('/api/public', (req, res) => {
    res.json({
      aiEnabled: Boolean(drafter.enabled),
      aiInput,
      signupEnabled,
      trialDays: trialLength,
      plans: publicPlans(),
      mailEnabled: mailer.enabled,
      supportEmail,
      legal: { terms: '/legal/terms', privacy: '/legal/privacy', baa: '/legal/baa' },
    });
  });

  app.post('/api/login', async (req, res) => {
    const login = String(req.body?.username ?? '').trim().toLowerCase().slice(0, 254);
    const password = String(req.body?.password ?? '').slice(0, 200);
    const code = String(req.body?.code ?? '').trim();
    const ipKey = `${ipBucket(req.ip)}|${login}`;
    // Counted before the (slow) password check, so a burst of parallel guesses cannot all slip through.
    const ipOk = loginByIp.hit(ipKey);
    const accountOk = loginByAccount.hit(login);
    if (!ipOk || !accountOk) {
      throw new HttpError(429, 'Too many attempts. Wait 15 minutes, or use "Forgot password".');
    }
    const fail = (message, extra) => {
      throw new HttpError(401, message, extra);
    };

    const user = login ? store.getUserByLogin(login) : null;
    const ok = user && !user.invite_pending ? await verifyPassword(password, user.pw_hash) : await verifyAgainstNothing(password);
    if (!ok) {
      if (user) store.audit(user.clinic_id, user.username, 'login_failed');
      fail('That email or password is not right. Check for typos, or use "Forgot password".');
    }
    if (user.totp_enabled) {
      // The password was right; ask for the code without counting it as a failure.
      if (!code) {
        loginByIp.release(ipKey);
        loginByAccount.release(login);
        throw new HttpError(401, 'Enter the 6-digit code from your authenticator app.', { mfaRequired: true });
      }
      if (codesByAccount.blocked(user.username)) {
        throw new HttpError(429, 'Too many wrong codes. Wait 15 minutes, or ask your clinic admin to reset two-factor sign-in.', { mfaRequired: true });
      }
      const step = verifyCode(user.totp_secret, code, { lastStep: user.totp_last_step });
      if (!step) {
        codesByAccount.hit(user.username);
        store.audit(user.clinic_id, user.username, 'login_failed', null, 'bad_code');
        fail('That code did not work. Codes change every 30 seconds; enter the one showing now.', { mfaRequired: true });
      }
      store.setTotp(user.username, { secret: user.totp_secret, enabled: true, lastStep: step });
      codesByAccount.reset(user.username);
    }
    loginByIp.reset(ipKey);
    clearAccountLimit(user);
    startSession(res, user, { mfaVerified: Boolean(user.totp_enabled) });
    store.audit(user.clinic_id, user.username, 'login');
    res.json({ username: user.username, role: user.role });
  });

  app.post('/api/logout', (req, res) => {
    const s = loadSession(req);
    if (s) {
      store.deleteSession(s.token);
      store.audit(s.user.clinicId, s.user.username, 'logout');
    }
    setSessionCookie(res, '', 0);
    res.json({ ok: true });
  });

  // Names appear in emails we send; web addresses in them would turn our invitations into phishing.
  const NO_LINKS = /(?:https?:|www\.|[a-z0-9-]\.(?:com|net|org|io|co|info|biz|xyz|app|link|me)\b)/i;
  function checkName(value, label) {
    if (NO_LINKS.test(value)) throw new HttpError(400, `${label} cannot contain a web address.`, { fields: { [label === 'Clinic name' ? 'clinicName' : 'name']: 'Remove the web address.' } });
  }

  function createTrialClinic({ clinicName, name, email, pwHash }) {
    const clinicId = store.createClinic(clinicName, {
      plan: TRIAL_PLAN,
      status: 'trialing',
      trialEndsAt: new Date(Date.now() + trialLength * DAY).toISOString(),
      termsAcceptedBy: email,
    });
    store.addUser(clinicId, email, null, 'admin', { email, displayName: name, pwHash, emailVerified: mailer.enabled });
    store.audit(clinicId, email, 'clinic_signup', null, 'terms_and_baa_accepted');
    return store.getUser(email);
  }

  // Self-serve signup. With email on, nothing is created until the person confirms the address
  // (double opt-in), so nobody can claim someone else's email or accept the BAA in their name.
  app.post('/api/signup', (req, res) => {
    if (!signupEnabled) throw new HttpError(404, 'Not found');
    if (signupLimit.blocked(req.ip) || signupFailures.blocked(req.ip)) throw new HttpError(429, 'Too many sign-ups from this network. Try again later.');
    const failed = (status, message, extra) => {
      signupFailures.hit(req.ip);
      throw new HttpError(status, message, extra);
    };
    const clinicName = String(req.body?.clinicName ?? '').trim().slice(0, 80);
    const name = String(req.body?.name ?? '').trim().slice(0, 80);
    const email = String(req.body?.email ?? '').trim().toLowerCase();
    const password = req.body?.password;
    const errors = {};
    if (clinicName.length < 2) errors.clinicName = 'Enter your clinic or practice name.';
    else if (NO_LINKS.test(clinicName)) errors.clinicName = 'Remove the web address.';
    if (name.length < 2) errors.name = 'Enter your name.';
    else if (NO_LINKS.test(name)) errors.name = 'Remove the web address.';
    if (!isEmail(email)) errors.email = 'Enter a valid work email address.';
    if (!validPassword(password)) errors.password = PASSWORD_RULE;
    if (req.body?.acceptTerms !== true) errors.acceptTerms = 'Please accept the terms to continue.';
    if (Object.keys(errors).length) failed(400, 'Please fix the highlighted fields.', { fields: errors });
    const existing = store.getUserByLogin(email);
    if (existing?.invite_pending) {
      failed(409, 'This email has a pending invitation to join a clinic. Use the link in that email, or use "Forgot password" and we will send it again.', { fields: { email: 'Invited already.' } });
    }
    if (existing || store.emailInUse(email)) {
      failed(409, 'An account with this email already exists. Sign in, or use "Forgot password".', { fields: { email: 'Already registered.' } });
    }
    signupLimit.hit(req.ip);
    const pwHash = hashPassword(password);
    if (mailer.enabled) {
      const token = store.createPendingSignup(email, { clinicName, name, pwHash }, DAY);
      mailer.send({ to: email, ...mail.confirmSignup({ clinicName, link: `${appUrl}/app#/confirm/${token}` }) });
      return res.status(202).json({ pending: true, email });
    }
    startSession(res, createTrialClinic({ clinicName, name, email, pwHash }));
    res.status(201).json({ ok: true });
  });

  app.post('/api/signup/confirm', (req, res) => {
    const pending = store.takePendingSignup(req.body?.token);
    if (!pending) throw new HttpError(400, 'This link has expired or was already used. Sign up again to get a new one.');
    if (store.emailInUse(pending.email)) throw new HttpError(409, 'This email already has an account. Sign in, or use "Forgot password".');
    startSession(res, createTrialClinic(pending));
    res.status(201).json({ ok: true });
  });

  // Checking a link before showing its form. POST keeps the token out of URLs and logs.
  app.post('/api/tokens/check', (req, res) => {
    const kind = String(req.body?.kind ?? '');
    if (!['invite', 'reset', 'verify'].includes(kind)) throw new HttpError(400, 'Unknown link');
    const row = store.peekToken(req.body?.token, kind);
    const user = row && store.getUser(row.username);
    if (!user) return res.json({ valid: false });
    res.json({ valid: true, username: user.username, clinicName: store.getClinic(user.clinic_id)?.name });
  });

  app.post('/api/password/forgot', (req, res) => {
    if (!mailer.enabled) return res.json({ ok: true, mailEnabled: false });
    if (!emailLimit.hit(req.ip)) throw new HttpError(429, 'Too many requests. Try again later.');
    const user = store.getUserByLogin(String(req.body?.email ?? '').slice(0, 254));
    if (user?.email && !user.invite_pending) {
      const token = store.createToken('reset', user.username, HOUR);
      mailer.send({ to: user.email, ...mail.reset({ link: `${appUrl}/app#/reset/${token}` }) });
      store.audit(user.clinic_id, user.username, 'password_reset_requested');
    } else if (user?.email && user.invite_pending && resendLimit.hit(`invite|${user.username}`)) {
      // Never accepted the invitation: send it again rather than a reset link.
      const token = store.createToken('invite', user.username, 7 * DAY);
      const clinic = store.getClinic(user.clinic_id);
      mailer.send({ to: user.email, ...mail.invite({ clinicName: clinic?.name ?? 'your clinic', inviter: 'Your clinic admin', link: `${appUrl}/app#/invite/${token}` }) });
      store.audit(user.clinic_id, user.username, 'invite_resent', null, 'via forgot password');
    }
    // Same answer whether or not the account exists.
    res.json({ ok: true, mailEnabled: true });
  });

  app.post('/api/password/reset', (req, res) => {
    if (!validPassword(req.body?.password)) throw new HttpError(400, PASSWORD_RULE);
    const row = store.useToken(req.body?.token, 'reset');
    const user = row && store.getUser(row.username);
    if (!user) throw new HttpError(400, 'This link has expired or was already used. Ask for a new one from the sign-in page.');
    store.setPassword(user.username, req.body.password);
    clearAccountLimit(user);
    store.markEmailVerified(user.username);
    store.deleteUserSessions(user.username);
    store.audit(user.clinic_id, user.username, 'password_reset_by_email');
    res.json({ ok: true });
  });

  app.post('/api/invite/accept', (req, res) => {
    if (!validPassword(req.body?.password)) throw new HttpError(400, PASSWORD_RULE);
    const row = store.useToken(req.body?.token, 'invite');
    const user = row && store.getUser(row.username);
    if (!user || !user.invite_pending) throw new HttpError(400, 'This invitation has expired or was already used. Ask your clinic admin to send a new one.');
    store.acceptInvite(user.username, req.body.password);
    clearAccountLimit(user);
    store.audit(user.clinic_id, user.username, 'invite_accepted');
    startSession(res, store.getUser(user.username));
    res.json({ ok: true });
  });

  app.post('/api/email/verify', (req, res) => {
    const row = store.useToken(req.body?.token, 'verify');
    if (!row) throw new HttpError(400, 'This link has expired or was already used.');
    store.markEmailVerified(row.username);
    res.json({ ok: true });
  });

  const allowFor = (clinic) => {
    try {
      return JSON.parse(clinic.deid_allow || '[]');
    } catch {
      return [];
    }
  };
  const clinicView = (clinic) => ({
    deidAllow: allowFor(clinic),
    name: clinic.name,
    requireMfa: Boolean(clinic.require_mfa),
    providers: store.listProviders(clinic.id),
    followUp: thresholdsFor(clinic),
  });

  app.get('/api/session', requireSession, (req, res) => {
    const u = req.userRecord;
    const isAdmin = u.role === 'admin';
    const { limits, ...access } = req.access;
    res.json({
      user: {
        username: u.username,
        displayName: u.display_name,
        email: u.email,
        emailVerified: Boolean(u.email_verified_at),
        role: u.role,
        mfaEnabled: Boolean(u.totp_enabled),
        isOperator: Boolean(u.is_operator),
        digest: Boolean(u.digest_opt_in),
      },
      clinic: clinicView(req.clinic),
      access,
      seatsOver: overSeats(req.clinic, req.access),
      onboarding: isAdmin
        ? {
            providers: store.listProviders(req.clinic.id).length > 0,
            team: store.seatCount(req.clinic.id) > 1,
            mfa: Boolean(u.totp_enabled),
            firstRequest: store.countRequests(req.clinic.id) > 0,
            plan: req.clinic.sub_status !== 'trialing',
          }
        : null,
      features: { billing: billing.enabled, mail: mailer.enabled },
      supportEmail,
      gate: req.gate,
      idleMinutes: idleMs / 60_000,
      payers: PAYERS,
      planTypes: PLAN_TYPES,
      statuses: STATUSES,
      transitions: TRANSITIONS,
      denialReasons: DENIAL_REASONS,
      followUpDays: thresholdsFor(req.clinic),
      ai: { enabled: Boolean(drafter.enabled), input: aiInput },
      deidProvider: deid.provider,
    });
  });

  // Keeps a session alive while someone is typing (the page calls this every few minutes of activity).
  app.post('/api/ping', requireSession, (req, res) => {
    store.touchSession(req.sessionToken);
    res.json({ ok: true });
  });

  app.post('/api/email/verify/resend', requireSession, (req, res) => {
    const u = req.userRecord;
    if (!mailer.enabled || !u.email) throw new HttpError(400, 'Email is not set up on this server.');
    if (u.email_verified_at) return res.json({ ok: true });
    if (!emailLimit.hit(`verify|${u.username}`)) throw new HttpError(429, 'Please wait before asking again.');
    const token = store.createToken('verify', u.username, 3 * DAY);
    mailer.send({ to: u.email, ...mail.verify({ clinicName: req.clinic.name, link: `${appUrl}/app#/verify/${token}` }) });
    res.json({ ok: true });
  });

  // ---------- intake ----------
  async function validateIntake(body, allow) {
    const scrubOpts = { allow };
    const errors = {};
    const str = (v, max) => String(v ?? '').trim().slice(0, max);

    const cpt_code = str(body.cpt_code, 8).toUpperCase();
    if (!CPT_RE.test(cpt_code)) errors.cpt_code = 'Enter a 5-character CPT or HCPCS code, for example 72148 or E0601.';

    const payerChoice = str(body.payer, 60);
    let payer = payerChoice;
    const redactions = {};
    const add = (counts) => {
      for (const [k, v] of Object.entries(counts)) redactions[k] = (redactions[k] || 0) + v;
    };
    if (!PAYERS.includes(payerChoice)) errors.payer = 'Choose an insurer.';
    if (payerChoice === 'Other') {
      const other = str(body.payer_other, 60);
      if (!other) errors.payer = 'Enter the insurer name.';
      else {
        const d = await deid.deidentify(other, scrubOpts);
        payer = d.text;
        add(d.counts);
      }
    }

    const plan_type = str(body.plan_type, 30);
    if (!PLAN_TYPES.includes(plan_type)) errors.plan_type = 'Choose a plan type.';

    const urgency = str(body.urgency, 10) || 'standard';
    if (!URGENCIES.includes(urgency)) errors.urgency = 'Choose standard or expedited.';

    // Accept codes typed without the dot (M5416 -> M54.16).
    const codes = str(body.icd10, 80).toUpperCase().split(/[\s,;]+/).filter(Boolean)
      .map((c) => (!c.includes('.') && c.length > 3 ? `${c.slice(0, 3)}.${c.slice(3)}` : c));
    if (codes.length > MAX_ICD10_CODES || codes.some((c) => !ICD10_RE.test(c))) {
      errors.icd10 = 'Enter up to 4 ICD-10 codes separated by commas, for example M54.16.';
    }

    let service = str(body.service, 80);
    if (service) {
      const d = await deid.deidentify(service, scrubOpts);
      service = d.text;
      add(d.counts);
    }

    const rawJustification = String(body.justification ?? '').trim();
    let justification = '';
    if (rawJustification.length < 20) errors.justification = 'Add a short clinical justification (at least 20 characters).';
    else if (rawJustification.length > 2000) errors.justification = `Shorten the justification to 2,000 characters (it is ${rawJustification.length.toLocaleString('en-US')}). Keep the key facts: symptoms and duration, treatments tried, findings.`;
    else {
      const d = await deid.deidentify(rawJustification, scrubOpts);
      justification = d.text;
      add(d.counts);
    }

    // Staff confirm every request: automatic removal is a safety net, not a replacement for leaving identifiers out.
    if (body.confirmNoIdentifiers !== true) errors.confirmNoIdentifiers = 'Confirm that this request contains no patient names, dates of birth, ID numbers or contact details.';

    if (Object.keys(errors).length) throw new HttpError(400, 'Please fix the highlighted fields.', { fields: errors });
    return { cpt_code, payer, plan_type, urgency, icd10: codes.join(', '), service, justification, redactions };
  }

  async function generateDraft(req, request, kind = 'letter') {
    const clinicId = req.user.clinicId;
    let input = request;
    if (kind === 'appeal') {
      const denial = store.getEvents(request.id).findLast((e) => e.to_status === 'denied' && e.kind === 'change');
      input = { ...request, denial_note: denial?.note || null };
    }
    const action = kind === 'appeal' ? 'appeal_generated' : 'draft_generated';
    const template = (reason) => ({ draft: kind === 'appeal' ? templateAppeal(input) : templateDraft(input), source: 'template', reason });
    // Cost guards: a clinic's daily allowance (drafts still in progress count), and a cap across all free
    // trials together, so throwaway trials cannot run up the AI bill.
    const busy = aiInFlight.get(clinicId) ?? 0;
    const trialCapHit = req.clinic.sub_status === 'trialing' && store.aiDraftsForTrialsSince(dayStart()) >= trialAiDailyCap;
    const overLimit = store.aiDraftsSince(clinicId, dayStart()) + busy >= aiLimitFor(req.access);
    if (!drafter.enabled || overLimit || trialCapHit) {
      const fallback = kind === 'appeal' ? drafter.appeal : drafter.draft;
      const result = drafter.enabled
        ? template(overLimit ? "Today's AI draft limit for your plan has been reached" : 'AI drafting is busy for free trials right now')
        : (await fallback?.(input)) ?? template('AI is not configured');
      const clean = await deid.deidentify(result.draft, { allow: allowFor(req.clinic) });
      const checklist = result.checklist ? (await deid.deidentify(result.checklist, { allow: allowFor(req.clinic) })).text : null;
      store.setDraft(request.id, { draft: clean.text, source: result.source, note: result.reason, checklist }, kind);
      audit(req, action, request.ref, `source=${result.source}`);
      return store.getRequest(clinicId, request.id);
    }
    aiInFlight.set(clinicId, busy + 1);
    try {
      const result = kind === 'appeal' ? await drafter.appeal(input) : await drafter.draft(input);
      // Scrub the model's output too, in case it echoed or invented an identifier.
      const clean = await deid.deidentify(result.draft, { allow: allowFor(req.clinic) });
      const checklist = result.checklist ? (await deid.deidentify(result.checklist, { allow: allowFor(req.clinic) })).text : null;
      store.setDraft(request.id, { draft: clean.text, source: result.source, note: result.reason, checklist }, kind);
      // Recorded before the slot is released, so the usage count is never behind.
      audit(req, action, request.ref, `source=${result.source}`);
    } finally {
      const n = (aiInFlight.get(clinicId) ?? 1) - 1;
      if (n > 0) aiInFlight.set(clinicId, n);
      else aiInFlight.delete(clinicId);
    }
    return store.getRequest(clinicId, request.id);
  }

  function detail(r, clinic) {
    const events = store.getEvents(r.id);
    const { clinic_id, ...rest } = r;
    return {
      ...rest,
      ...waiting(r, thresholdsFor(clinic)),
      events,
      nextStatuses: TRANSITIONS[r.status],
      canAppeal: r.status === 'denied' || r.status === 'appealed',
      canUndo: events.length > 1 && events.at(-1).kind !== 'correction' && Boolean(events.at(-1).has_prev),
    };
  }

  // Requests are always looked up within the caller's clinic, so another clinic's id is simply "not found".
  function loadRequest(req) {
    const id = Number(req.params.id);
    const r = Number.isInteger(id) ? store.getRequest(req.user.clinicId, id) : null;
    if (!r) throw new HttpError(404, 'Request not found');
    return r;
  }

  async function saveEditedDraft(req, kind) {
    const r = loadRequest(req);
    const text = String(req.body?.draft ?? '');
    if (!text.trim()) throw new HttpError(400, 'The draft cannot be empty.');
    if (text.length > 12000) throw new HttpError(400, `The letter is too long to save (${text.length.toLocaleString('en-US')} characters; the limit is 12,000).`);
    const clean = await deid.deidentify(text, { allow: allowFor(req.clinic) });
    store.setDraft(r.id, { draft: clean.text, source: 'edited', note: null }, kind);
    audit(req, `${kind}_edited`, r.ref, `identifiers_removed=${clean.total}`);
    return { ...detail(store.getRequest(req.user.clinicId, r.id), req.clinic), removedFromEdit: clean.total };
  }

  function listPage(req, { limit, offset }) {
    const clinicId = req.user.clinicId;
    const thresholds = thresholdsFor(req.clinic);
    const status = STATUSES.includes(req.query.status) ? req.query.status : undefined;
    const q = String(req.query.q ?? '').trim().slice(0, 40) || undefined;
    const flag = (r) => ({ ...r, ...waiting(r, thresholds) });
    const [createdAt, id] = String(req.query.before ?? '').split('|');
    const before = createdAt && Number.isInteger(Number(id)) ? { createdAt, id: Number(id) } : null;
    if (req.query.followup === '1') {
      // Only open requests can need follow-up, and that set stays small. Rows come newest first.
      const overdue = store.listRequests(clinicId, { q, open: true, limit: 5000 }).map(flag).filter((r) => r.followUp);
      const rows = before ? overdue.filter((r) => r.created_at < before.createdAt || (r.created_at === before.createdAt && r.id < before.id)) : overdue.slice(offset);
      return { requests: rows.slice(0, limit), total: overdue.length };
    }
    return { requests: store.listRequests(clinicId, { status, q, limit, offset, before }).map(flag), total: store.countRequests(clinicId, { status, q }) };
  }

  app.post('/api/requests', requireWritable, async (req, res) => {
    const clinicId = req.user.clinicId;
    // Requests being created right now count, so parallel submissions cannot pass the monthly allowance.
    const inFlight = requestsInFlight.get(clinicId) ?? 0;
    if (store.countCreatedSince(clinicId, monthStart()) + inFlight >= req.access.limits.requestsPerMonth) {
      throw new HttpError(402, `Your ${req.access.planName}${req.clinic.sub_status === 'trialing' ? ' trial' : ' plan'} includes ${req.access.limits.requestsPerMonth} requests a month, and this month's are used. An admin can upgrade on the Billing page.`, { limit: 'requests' });
    }
    requestsInFlight.set(clinicId, inFlight + 1);
    let created, intake;
    try {
      intake = await validateIntake(req.body ?? {}, allowFor(req.clinic));
      created = store.createRequest(clinicId, intake, req.user.username);
    } finally {
      const n = (requestsInFlight.get(clinicId) ?? 1) - 1;
      if (n > 0) requestsInFlight.set(clinicId, n);
      else requestsInFlight.delete(clinicId);
    }
    const removed = Object.values(intake.redactions).reduce((a, b) => a + b, 0);
    audit(req, 'request_created', created.ref, `identifiers_removed=${removed} staff_confirmed_no_identifiers`);
    res.status(201).json(detail(created, req.clinic));
  });

  app.get('/api/requests', requireAuth, (req, res) => {
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 50));
    const offset = Math.max(0, Number(req.query.offset) || 0);
    const page = listPage(req, { limit, offset });
    const thresholds = thresholdsFor(req.clinic);
    const followUpCount = store.openRequests(req.user.clinicId).filter((r) => waiting(r, thresholds).followUp).length;
    const q = String(req.query.q ?? '').trim().slice(0, 40) || undefined;
    res.json({ ...page, offset, counts: store.statusCounts(req.user.clinicId, { q }), followUpCount });
  });

  // De-identified export. Cells are guarded against spreadsheet formula injection.
  app.get('/api/requests.csv', requireAuth, (req, res) => {
    const { requests } = listPage(req, { limit: 1_000_000, offset: 0 });
    const cell = (v) => {
      let s = v === null || v === undefined ? '' : String(v);
      if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
      return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
    };
    const days = (r) => (r.decided_at ? ((Date.parse(r.decided_at) - Date.parse(r.created_at)) / DAY).toFixed(1) : '');
    const header = ['reference', 'cpt_code', 'service', 'insurer', 'plan_type', 'icd10', 'review', 'status', 'denial_reason',
      'created', 'decided', 'days_to_decision', 'days_waiting', 'needs_follow_up'];
    const lines = requests.map((r) =>
      [r.ref, r.cpt_code, r.service, r.payer, r.plan_type, r.icd10, r.urgency, r.status, r.denial_reason,
        r.created_at.slice(0, 10), r.decided_at?.slice(0, 10), days(r), r.daysWaiting, r.followUp ? 'yes' : ''].map(cell).join(','));
    audit(req, 'export_csv', null, `rows=${requests.length}`);
    res.set({ 'Content-Type': 'text/csv; charset=utf-8', 'Content-Disposition': `attachment; filename="prior-auth-${new Date().toISOString().slice(0, 10)}.csv"` });
    res.send([header.join(','), ...lines].join('\r\n') + '\r\n');
  });

  // Everything the clinic has stored, as JSON. Always available, including after a subscription ends.
  app.get('/api/export.json', requireAdmin, (req, res) => {
    const data = store.exportClinic(req.user.clinicId);
    const users = store.listUsers(req.user.clinicId).map((u) => ({ username: u.username, email: u.email, name: u.display_name, role: u.role, created_at: u.created_at }));
    audit(req, 'export_full', null, `requests=${data.requests.length}`);
    res.set({ 'Content-Disposition': `attachment; filename="prior-auth-export-${new Date().toISOString().slice(0, 10)}.json"` });
    res.json({ exportedAt: new Date().toISOString(), clinic: { name: req.clinic.name }, users, ...data });
  });

  app.get('/api/requests/:id', requireAuth, (req, res) => {
    const r = loadRequest(req);
    audit(req, 'request_viewed', r.ref);
    res.json(detail(r, req.clinic));
  });

  app.post('/api/requests/:id/draft', requireWritable, async (req, res) => {
    const r = loadRequest(req);
    const updated = await generateDraft(req, r);
    res.json(detail(updated, req.clinic));
  });

  app.put('/api/requests/:id/draft', requireWritable, async (req, res) => {
    res.json(await saveEditedDraft(req, 'letter'));
  });

  app.post('/api/requests/:id/appeal-draft', requireWritable, async (req, res) => {
    const r = loadRequest(req);
    if (r.status !== 'denied' && r.status !== 'appealed') {
      throw new HttpError(409, 'An appeal letter can only be drafted for a denied or appealed request.');
    }
    const updated = await generateDraft(req, r, 'appeal');
    res.json(detail(updated, req.clinic));
  });

  app.put('/api/requests/:id/appeal-draft', requireWritable, async (req, res) => {
    res.json(await saveEditedDraft(req, 'appeal'));
  });

  const cleanNote = async (raw, clinic) => {
    const note = String(raw ?? '').trim();
    if (note.length > 300) throw new HttpError(400, 'Keep the note under 300 characters.');
    return note ? (await deid.deidentify(note, { allow: allowFor(clinic) })).text : null;
  };

  app.post('/api/requests/:id/status', requireWritable, async (req, res) => {
    const r = loadRequest(req);
    const to = String(req.body?.status ?? '');
    if (!TRANSITIONS[r.status].includes(to)) {
      throw new HttpError(409, `A ${r.status} request cannot be marked ${to || 'that'}.`);
    }
    let reason = null;
    if (to === 'denied') {
      reason = String(req.body?.reason ?? '');
      if (!DENIAL_REASONS.includes(reason)) throw new HttpError(400, 'Choose the reason the payer gave for the denial.');
    }
    const note = await cleanNote(req.body?.note, req.clinic);
    try {
      store.setStatus(req.user.clinicId, r.id, to, { note, reason, actor: req.user.username });
    } catch (err) {
      if (err instanceof StoreError) throw new HttpError(409, `${err.message} Someone may have just changed it; reload to see the latest.`);
      throw err;
    }
    audit(req, 'status_changed', r.ref, `${r.status}->${to}`);
    res.json(detail(store.getRequest(req.user.clinicId, r.id), req.clinic));
  });

  // Undo a status set by mistake. The original change stays in the history.
  app.post('/api/requests/:id/status/undo', requireWritable, async (req, res) => {
    const r = loadRequest(req);
    const note = await cleanNote(req.body?.note, req.clinic);
    if (!note) throw new HttpError(400, 'Say briefly why this is being corrected.');
    try {
      store.undoLastStatus(req.user.clinicId, r.id, { note, actor: req.user.username });
    } catch (err) {
      if (err instanceof StoreError) throw new HttpError(409, err.message);
      throw err;
    }
    const updated = store.getRequest(req.user.clinicId, r.id);
    audit(req, 'status_corrected', r.ref, `${r.status}->${updated.status}`);
    res.json(detail(updated, req.clinic));
  });

  // ---------- dashboard ----------
  app.get('/api/stats', requireAuth, (req, res) => {
    const range = RANGES.includes(Number(req.query.range)) ? Number(req.query.range) : 90;
    const tz = Number(req.query.tz);
    const offset = Number.isInteger(tz) && Math.abs(tz) <= 14 * 60 ? tz : 0;
    res.json(computeStats(store, req.user.clinicId, range, thresholdsFor(req.clinic), new Date(), offset));
  });

  // ---------- account ----------
  const newPassword = () => randomBytes(12).toString('base64url');

  app.post('/api/password', requireSession, async (req, res) => {
    const current = String(req.body?.current ?? '');
    const next = String(req.body?.next ?? '');
    await confirmPassword(req, current);
    if (!validPassword(next)) throw new HttpError(400, PASSWORD_RULE);
    if (next === current) throw new HttpError(400, 'Choose a password different from your current one.');
    store.setPassword(req.user.username, next);
    store.deleteUserSessions(req.user.username, req.sessionToken); // sign out everywhere else
    audit(req, 'password_changed');
    res.json({ ok: true });
  });

  app.put('/api/profile', requireSession, (req, res) => {
    if (req.body?.name !== undefined) {
      const name = String(req.body.name ?? '').trim().slice(0, 80);
      if (name) checkName(name, 'Name');
      store.setDisplayName(req.user.username, name || null);
    }
    if (req.body?.digest !== undefined) {
      if (req.body.digest && !req.userRecord.email) throw new HttpError(400, 'Add an email address to your account to get the daily email.');
      store.setDigest(req.user.username, Boolean(req.body.digest));
    }
    res.json({ ok: true });
  });

  // From the Account page this needs your password, so someone at an unattended computer cannot put
  // their own phone on your account. The first-sign-in setup (gate 'mfa') follows a fresh sign-in.
  app.post('/api/mfa/setup', requireSession, async (req, res) => {
    if (req.userRecord.totp_enabled) throw new HttpError(409, 'Two-factor sign-in is already on.');
    if (req.gate !== 'mfa') await confirmPassword(req, req.body?.password);
    const secret = generateSecret();
    store.setTotp(req.user.username, { secret, enabled: false });
    const uri = otpauthUri(secret, req.userRecord.email || req.user.username);
    res.json({ secret, qr: await QRCode.toDataURL(uri, { margin: 1, width: 220 }) });
  });

  app.post('/api/mfa/enable', requireSession, (req, res) => {
    const user = req.userRecord;
    if (user.totp_enabled) throw new HttpError(409, 'Two-factor sign-in is already on.');
    if (!user.totp_secret) throw new HttpError(400, 'Start setup first.');
    const step = verifyCode(user.totp_secret, req.body?.code);
    if (!step) throw new HttpError(400, 'That code did not work. Check the time on your phone is set automatically, then enter the code showing now.');
    store.setTotp(user.username, { secret: user.totp_secret, enabled: true, lastStep: step });
    store.markSessionMfa(req.sessionToken);
    audit(req, 'mfa_enabled');
    res.json({ ok: true });
  });

  app.post('/api/mfa/disable', requireAuth, async (req, res) => {
    if (req.clinic.require_mfa) throw new HttpError(403, 'Your clinic requires two-factor sign-in.');
    await confirmPassword(req, req.body?.password);
    store.setTotp(req.user.username, { secret: null, enabled: false });
    audit(req, 'mfa_disabled');
    res.json({ ok: true });
  });

  // ---------- clinic administration ----------
  app.put('/api/clinic', requireAdmin, (req, res) => {
    const name = String(req.body?.name ?? '').trim().slice(0, 80);
    if (name.length < 2) throw new HttpError(400, 'Enter the clinic name.');
    checkName(name, 'Clinic name');
    const requireMfa = Boolean(req.body?.requireMfa);
    if (requireMfa && !req.userRecord.totp_enabled) {
      throw new HttpError(400, 'Turn on two-factor sign-in for your own account before requiring it for everyone.');
    }
    let followUp = null;
    if (req.body?.followUp) {
      followUp = {};
      for (const key of ['standard', 'expedited', 'appealed']) {
        const n = Number(req.body.followUp[key]);
        if (!Number.isInteger(n) || n < 1 || n > 120) throw new HttpError(400, 'Follow-up reminders must be between 1 and 120 days.');
        followUp[key] = n;
      }
    } else {
      const current = thresholdsFor(req.clinic);
      followUp = req.clinic.followup_standard === null && req.clinic.followup_expedited === null && req.clinic.followup_appeal === null ? null : current;
    }
    let deidAllow;
    if (req.body?.deidAllow !== undefined) {
      if (!Array.isArray(req.body.deidAllow)) throw new HttpError(400, 'Protected phrases must be a list.');
      deidAllow = [...new Set(req.body.deidAllow.map((p) => String(p ?? '').trim().replace(/\s+/g, ' ')).filter(Boolean))];
      if (deidAllow.length > 100) throw new HttpError(400, 'Keep the list to 100 phrases.');
      const bad = deidAllow.find((p) => p.length < 3 || p.length > 60 || /\d{3,}|@/.test(p));
      if (bad) throw new HttpError(400, `"${bad.slice(0, 60)}" cannot be protected. Use clinical terms of 3 to 60 characters, without numbers or emails.`);
    }
    store.updateClinic(req.user.clinicId, { name, requireMfa, followUp, deidAllow });
    audit(req, 'clinic_updated', null, `require_mfa=${requireMfa}`);
    res.json(clinicView(store.getClinic(req.user.clinicId)));
  });

  app.post('/api/providers', requireAdmin, (req, res) => {
    const name = String(req.body?.name ?? '').trim().slice(0, 80);
    const npi = String(req.body?.npi ?? '').trim();
    if (name.length < 2) throw new HttpError(400, 'Enter the provider’s name.');
    if (!/^\d{10}$/.test(npi)) throw new HttpError(400, 'An NPI is 10 digits.');
    if (store.listProviders(req.user.clinicId).length >= 100) throw new HttpError(400, 'Provider limit reached.');
    store.addProvider(req.user.clinicId, name, npi);
    audit(req, 'provider_added');
    res.status(201).json(clinicView(req.clinic));
  });

  app.delete('/api/providers/:id', requireAdmin, (req, res) => {
    if (!store.deleteProvider(req.user.clinicId, Number(req.params.id))) throw new HttpError(404, 'Provider not found');
    audit(req, 'provider_removed');
    res.json(clinicView(req.clinic));
  });

  app.get('/api/users', requireAdmin, (req, res) => {
    res.json({
      users: store.listUsers(req.user.clinicId).map((u) => ({
        username: u.username,
        email: u.email,
        name: u.display_name,
        role: u.role,
        created_at: u.created_at,
        lastLoginAt: u.last_login_at,
        mfaEnabled: Boolean(u.totp_enabled),
        temporaryPassword: Boolean(u.must_change_password),
        invitePending: Boolean(u.invite_pending),
      })),
      seats: store.seatCount(req.user.clinicId),
      seatLimit: req.access.limits.seats,
    });
  });

  // Invitations go out from our domain, so they are limited: per clinic per day, and per person.
  function checkInviteAllowance(req, username) {
    if (req.userRecord.email && !req.userRecord.email_verified_at) {
      throw new HttpError(403, 'Confirm your own email address first (use the link we sent you), then invite your team.');
    }
    const perDay = req.clinic.sub_status === 'trialing' ? 20 : 100;
    if (store.countAuditSince(req.user.clinicId, ['user_invited', 'invite_resent'], dayStart()) >= perDay) {
      throw new HttpError(429, `You can send up to ${perDay} invitations a day. Try again tomorrow.`);
    }
    if (username && (!resendLimit.hit(`invite|${username}`) || !resendDaily.hit(`invite|${username}`))) {
      throw new HttpError(429, 'An invitation was just sent to this person. Wait a few minutes before sending another.');
    }
  }

  function sendInvite(req, username, email) {
    const token = store.createToken('invite', username, 7 * DAY);
    const inviter = req.userRecord.display_name || req.user.username;
    return mailer.send({ to: email, ...mail.invite({ clinicName: req.clinic.name, inviter, link: `${appUrl}/app#/invite/${token}` }) });
  }

  // Add a staff member: by email (sends an invitation when email is set up) or by username (temporary password).
  app.post('/api/users', requireAdmin, async (req, res) => {
    const value = String(req.body?.username ?? '').trim().toLowerCase();
    const role = req.body?.role === 'admin' ? 'admin' : 'staff';
    const name = String(req.body?.name ?? '').trim().slice(0, 80) || null;
    if (name) checkName(name, 'Name');
    const email = isEmail(value) ? value : null;
    if (!email && !USERNAME_RE.test(value)) {
      throw new HttpError(400, 'Enter their work email address. For someone without email, use a username of 3-32 letters, numbers, dots or dashes.');
    }
    if (store.getUser(value) || (email && store.emailInUse(email))) throw new HttpError(409, 'Someone with that email or username already has an account.');
    if (store.seatCount(req.user.clinicId) >= req.access.limits.seats) {
      throw new HttpError(402, `Your ${req.access.planName} plan includes ${req.access.limits.seats} staff accounts. Upgrade on the Billing page to add more.`, { limit: 'seats' });
    }
    if (email && mailer.enabled) {
      checkInviteAllowance(req, value);
      store.addUser(req.user.clinicId, value, randomBytes(32).toString('hex'), role, { email, invitePending: true, displayName: name });
      const sent = await sendInvite(req, value, email);
      audit(req, 'user_invited', null, `${value} (${role})`);
      return res.status(201).json({ username: value, role, invited: true, sent });
    }
    const password = newPassword();
    store.addUser(req.user.clinicId, value, password, role, { mustChange: true, email, displayName: name });
    audit(req, 'user_created', null, `${value} (${role})`);
    res.status(201).json({ username: value, role, password });
  });

  // Admin actions on a user in another clinic fail as "not found". Operator accounts (your company's
  // staff) can only be changed by another operator or by support on the command line.
  function loadClinicUser(req) {
    const user = store.getUser(String(req.params.username).toLowerCase());
    if (!user || user.clinic_id !== req.user.clinicId) throw new HttpError(404, 'User not found');
    if (user.is_operator && !req.userRecord.is_operator && req.method !== 'GET') {
      throw new HttpError(403, 'This is an operator account. It can only be changed by another operator or by support.');
    }
    return user;
  }

  app.post('/api/users/:username/invite', requireAdmin, async (req, res) => {
    const user = loadClinicUser(req);
    if (!user.invite_pending || !user.email) throw new HttpError(409, 'This person has already joined.');
    if (!mailer.enabled) throw new HttpError(400, 'Email is not set up on this server.');
    checkInviteAllowance(req, user.username);
    const sent = await sendInvite(req, user.username, user.email);
    audit(req, 'invite_resent', null, user.username);
    res.json({ ok: true, sent });
  });

  app.put('/api/users/:username/role', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    const role = req.body?.role === 'admin' ? 'admin' : 'staff';
    if (user.role === 'admin' && role === 'staff' && store.adminCount(req.user.clinicId) <= 1) {
      throw new HttpError(400, 'A clinic needs at least one admin. Make someone else an admin first.');
    }
    store.setRole(req.user.clinicId, user.username, role);
    audit(req, 'role_changed', null, `${user.username} -> ${role}`);
    res.json({ ok: true });
  });

  // Admin tools act on other people. Your own password and two-factor are changed on your own
  // account page, which asks for your current password, so an unattended session cannot take over.
  const notYourself = (req, user) => {
    if (user.username === req.user.username) throw new HttpError(400, 'To change your own password or two-factor, use the sections above on this page.');
  };

  app.post('/api/users/:username/reset', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    notYourself(req, user);
    const password = newPassword();
    store.setPassword(user.username, password, { mustChange: true });
    store.deleteUserSessions(user.username);
    audit(req, 'password_reset', null, user.username);
    res.json({ username: user.username, password });
  });

  // For a lost or replaced phone.
  app.post('/api/users/:username/mfa-reset', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    notYourself(req, user);
    store.setTotp(user.username, { secret: null, enabled: false });
    store.deleteUserSessions(user.username);
    audit(req, 'mfa_reset', null, user.username);
    res.json({ ok: true });
  });

  app.delete('/api/users/:username', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    if (user.username === req.user.username) throw new HttpError(400, 'You cannot remove your own account.');
    store.deleteUser(req.user.clinicId, user.username);
    store.deleteUserSessions(user.username);
    audit(req, 'user_removed', null, user.username);
    res.json({ ok: true });
  });

  app.get('/api/audit', requireAdmin, (req, res) => {
    const before = Number(req.query.before) || null;
    const entries = store.auditLog(req.user.clinicId, 201, before);
    res.json({ entries: entries.slice(0, 200), more: entries.length > 200 });
  });

  // The full activity log, for a compliance review. Metadata only, like the log itself.
  app.get('/api/audit.csv', requireAdmin, (req, res) => {
    const rows = store.auditLog(req.user.clinicId, 1_000_000);
    const cell = (v) => {
      let s = v === null || v === undefined ? '' : String(v);
      if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
      return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
    };
    audit(req, 'export_audit', null, `rows=${rows.length}`);
    res.set({ 'Content-Type': 'text/csv; charset=utf-8', 'Content-Disposition': `attachment; filename="activity-log-${new Date().toISOString().slice(0, 10)}.csv"` });
    res.send(['time_utc,user,action,request,detail', ...rows.map((e) => [e.at, e.actor, e.action, e.ref, e.detail].map(cell).join(','))].join('\r\n') + '\r\n');
  });

  // ---------- billing ----------
  const hasLiveSubscription = (clinic) => Boolean(clinic.stripe_subscription_id) && isLiveStripeStatus(clinic.stripe_status);

  app.get('/api/billing', requireAdmin, (req, res) => {
    const { limits, ...access } = req.access;
    res.json({
      access,
      usage: usageFor(req.clinic, req.access),
      plans: publicPlans().map((p) => ({ ...p, aiDraftsPerDay: plans[p.key].aiDraftsPerDay, available: billing.availablePlans.includes(p.key) })),
      billingEnabled: billing.enabled,
      hasSubscription: hasLiveSubscription(req.clinic),
      stripeTrialing: req.clinic.stripe_status === 'trialing',
      canManage: Boolean(req.clinic.stripe_customer_id),
      currentPeriodEnd: req.clinic.current_period_end,
      supportEmail,
    });
  });

  app.post('/api/billing/checkout', requireAdmin, async (req, res) => {
    if (!billing.enabled) throw new HttpError(400, supportEmail ? `Online billing is not set up. Email ${supportEmail} to choose a plan.` : 'Online billing is not set up on this server.');
    const plan = String(req.body?.plan ?? '');
    if (!billing.availablePlans.includes(plan)) throw new HttpError(400, 'Choose one of the plans shown.');
    if (hasLiveSubscription(req.clinic)) {
      throw new HttpError(409, 'You already have a subscription. Use "Manage billing" to change plans or update your card.');
    }
    // One checkout at a time per clinic, on one Stripe customer, and never while a subscription is live.
    if (checkoutBusy.has(req.clinic.id)) throw new HttpError(409, 'A checkout is already being prepared. Please wait a moment.');
    checkoutBusy.add(req.clinic.id);
    try {
      const customerId = await billing.ensureCustomer({ clinic: req.clinic, email: req.userRecord.email });
      if (!req.clinic.stripe_customer_id) store.updateSubscription(req.clinic.id, { customerId });
      const live = await billing.liveSubscriptions(customerId);
      if (live.length) {
        await applySubscription(live[0], { clinicId: req.clinic.id }); // the webhook may simply be late
        throw new HttpError(409, 'You already have a subscription. Use "Manage billing" to change plans or update your card.');
      }
      const trialLeft = req.clinic.sub_status === 'trialing' ? Date.parse(req.clinic.trial_ends_at) - Date.now() : 0;
      const session = await billing.createCheckout({
        clinic: store.getClinic(req.clinic.id),
        customerId,
        plan,
        appUrl,
        trialEnd: trialLeft > 2 * DAY ? req.clinic.trial_ends_at : null,
      });
      store.updateSubscription(req.clinic.id, { checkoutSessionId: session.id });
      audit(req, 'checkout_started', null, plan);
      res.json({ url: session.url });
    } catch (err) {
      if (err instanceof HttpError) throw err;
      console.error(`[billing] checkout failed: ${err?.type || err?.constructor?.name}`);
      throw new HttpError(502, 'Billing is temporarily unavailable. Please try again in a few minutes.');
    } finally {
      checkoutBusy.delete(req.clinic.id);
    }
  });

  app.post('/api/billing/portal', requireAdmin, async (req, res) => {
    if (!billing.enabled || !req.clinic.stripe_customer_id) throw new HttpError(400, 'There is no billing account to manage yet. Choose a plan first.');
    let url;
    try {
      url = await billing.createPortal({ customerId: req.clinic.stripe_customer_id, appUrl });
    } catch (err) {
      console.error(`[billing] portal failed: ${err?.type || err?.constructor?.name}`);
      throw new HttpError(502, 'Billing is temporarily unavailable. Please try again in a few minutes.');
    }
    res.json({ url });
  });

  // ---------- operator console (your company, not your customers) ----------
  // Metadata only: operators never see request content.
  app.get('/api/operator/clinics', requireOperator, (req, res) => {
    const since30 = Date.now() - 30 * DAY;
    const clinics = store.listClinics(monthStart()).map((c) => {
      const access = accessFor(c, plans);
      return {
        ...c,
        has_billing: Boolean(c.has_billing),
        has_subscription: Boolean(c.has_subscription),
        stripeLive: Boolean(c.has_subscription) && isLiveStripeStatus(c.stripe_status),
        require_mfa: Boolean(c.require_mfa),
        internal: Boolean(c.internal),
        suspended: Boolean(c.suspended),
        mode: access.mode,
        trialDaysLeft: access.trialDaysLeft ?? null,
        planName: access.planName,
      };
    });
    // Your own company's clinic (where operators sit) is not a customer: leave it out of the business numbers.
    const customers = clinics.filter((c) => !c.internal);
    // Revenue counts only subscriptions Stripe is actually charging (not in a Stripe trial), at their real price.
    const charging = customers.filter((c) => c.stripeLive && c.stripe_status !== 'trialing');
    res.json({
      clinics,
      plans: publicPlans(),
      totals: {
        clinics: customers.length,
        trialing: customers.filter((c) => c.sub_status === 'trialing' && c.mode === 'full').length,
        paying: charging.length,
        cardOnFileTrials: customers.filter((c) => c.stripeLive && c.stripe_status === 'trialing').length,
        manual: customers.filter((c) => c.sub_status === 'active' && !c.stripeLive).length,
        pastDue: customers.filter((c) => c.sub_status === 'past_due').length,
        readonly: customers.filter((c) => c.mode === 'readonly').length,
        mrr: Math.round(charging.reduce((sum, c) => sum + (c.amount_cents ?? 0), 0) / 100),
        signups30d: customers.filter((c) => Date.parse(c.created_at) >= since30).length,
        alerts: customers.filter((c) => c.billing_alert).length,
      },
    });
  });

  // Clinics billed through Stripe keep their plan and status in Stripe. Operators can still pause a clinic
  // or give it a free upgrade; those are stored separately, so Stripe events never undo them.
  app.put('/api/operator/clinics/:id', requireOperator, (req, res) => {
    const clinic = store.getClinic(Number(req.params.id));
    if (!clinic) throw new HttpError(404, 'Clinic not found');
    const fields = {};
    const b = req.body ?? {};
    if (b.suspended !== undefined) fields.suspended = b.suspended ? 1 : 0;
    if (b.planOverride !== undefined) {
      if (b.planOverride !== null && !PLAN_KEYS.includes(b.planOverride)) throw new HttpError(400, 'Unknown plan');
      fields.planOverride = b.planOverride;
    }
    if (b.clearAlert) fields.billingAlert = null;
    const billingChange = b.plan !== undefined || b.status !== undefined || b.extendTrialDays !== undefined;
    if (billingChange && hasLiveSubscription(clinic)) {
      throw new HttpError(409, 'This clinic is billed through Stripe, so its plan and status follow Stripe. Change the subscription in Stripe, or use "Free upgrade" or "Pause" here.');
    }
    if (b.plan !== undefined) {
      if (!PLAN_KEYS.includes(b.plan)) throw new HttpError(400, 'Unknown plan');
      fields.plan = b.plan;
    }
    if (b.status !== undefined) {
      if (!['trialing', 'active', 'canceled'].includes(b.status)) throw new HttpError(400, 'Unknown status');
      fields.status = b.status;
    }
    if (b.extendTrialDays !== undefined && ['active', 'past_due'].includes(clinic.sub_status)) {
      throw new HttpError(409, 'This clinic is on a paid plan. A trial extension would turn it back into a trial; give a free upgrade instead.');
    }
    if (b.extendTrialDays !== undefined) {
      const days = Number(b.extendTrialDays);
      if (!Number.isInteger(days) || days < 1 || days > 90) throw new HttpError(400, 'Extend by 1-90 days.');
      const from = Math.max(Date.now(), Date.parse(clinic.trial_ends_at) || 0);
      fields.trialEndsAt = new Date(from + days * DAY).toISOString();
      fields.status = 'trialing';
    }
    if (!Object.keys(fields).length) throw new HttpError(400, 'Nothing to change');
    store.updateSubscription(clinic.id, fields);
    // Recorded in the customer's own audit log, so clinics can see what the vendor changed.
    store.audit(clinic.id, `operator:${req.user.username}`, 'subscription_changed_by_operator', null, JSON.stringify(fields));
    res.json({ ok: true });
  });

  // Deleting a clinic cancels its Stripe subscription first, so nobody keeps paying for a closed account.
  app.delete('/api/operator/clinics/:id', requireOperator, async (req, res) => {
    const clinic = store.getClinic(Number(req.params.id));
    if (!clinic) throw new HttpError(404, 'Clinic not found');
    if (clinic.id === req.user.clinicId) throw new HttpError(400, 'You cannot delete your own clinic from here.');
    if (String(req.body?.confirmName ?? '') !== clinic.name) throw new HttpError(400, 'Type the clinic name exactly to confirm.');
    if (hasLiveSubscription(clinic)) {
      if (!billing.enabled) throw new HttpError(409, 'This clinic has a live Stripe subscription. Cancel it in Stripe first.');
      try {
        await billing.cancelSubscription(clinic.stripe_subscription_id);
      } catch (err) {
        console.error(`[billing] cancel failed: ${err?.type || err?.constructor?.name}`);
        throw new HttpError(502, 'Could not cancel the Stripe subscription, so nothing was deleted. Try again, or cancel it in Stripe first.');
      }
    }
    store.deleteClinic(clinic.id);
    audit(req, 'clinic_deleted', null, `clinic ${clinic.id}${clinic.stripe_subscription_id ? ', subscription cancelled' : ''}`);
    res.json({ ok: true });
  });

  // ---------- operator: HIPAA readiness checklist ----------
  const readinessSettings = () => ({
    production: Boolean(config.production),
    appUrl,
    ai: { enabled: Boolean(drafter.enabled), input: aiInput },
    deidProvider: deid.provider,
    dataLocation: config.dataLocation ?? null,
    backups: config.backups
      ? { enabled: Boolean(config.backups.enabled), keep: config.backups.keep, lastAt: config.backups.last?.()?.at ?? null }
      : { enabled: false },
    legal: Object.fromEntries(LEGAL_DOCS.map((doc) => [doc, legalState(doc)])),
    mail: mailer.enabled,
    supportEmail,
    operatorMfaRequired,
    idleMinutes: idleMs / 60_000,
  });
  const readiness = () => ({
    checks: automaticChecks(readinessSettings()),
    attestations: attestationList(store.listAttestations()),
    builtIn: BUILT_IN,
  });

  app.get('/api/operator/readiness', requireOperator, (req, res) => res.json(readiness()));

  // The operator records what only a person can confirm (an agreement signed, a risk assessment done).
  app.put('/api/operator/readiness/:key', requireOperator, (req, res) => {
    const item = ATTESTATIONS.find((a) => a.key === req.params.key);
    if (!item) throw new HttpError(404, 'Not found');
    if (req.body?.done === true) {
      const note = String(req.body?.note ?? '').trim().slice(0, 300) || null;
      store.setAttestation(item.key, req.user.username, note);
      audit(req, 'readiness_confirmed', null, item.key);
    } else if (req.body?.done === false) {
      store.clearAttestation(item.key);
      audit(req, 'readiness_cleared', null, item.key);
    } else {
      throw new HttpError(400, 'Say whether this is done.');
    }
    res.json(readiness());
  });

  app.use('/api', (req, res, next) => next(new HttpError(404, 'Not found')));

  // ---------- pages ----------
  const publicDir = path.join(here, '..', 'public');
  const appShell = readFileSync(path.join(publicDir, 'index.html'));
  const landingHtml = config.landing === false ? null : renderLanding({ plans: publicPlans(), trialDays: trialLength, signupEnabled, supportEmail, aiEnabled: drafter.enabled, aiInput, dataCountry: locationCountry(config.dataLocation) });
  const sendShell = (req, res) => res.type('html').send(appShell);

  app.get('/', (req, res) => (landingHtml ? res.type('html').send(landingHtml) : res.redirect(302, '/app')));
  app.get(['/app', '/app/'], sendShell);
  app.get('/legal/:doc', (req, res, next) => {
    const doc = req.params.doc;
    if (!LEGAL_DOCS.includes(doc)) return next();
    if (legal[doc]) return res.redirect(302, legal[doc]);
    res.type('html').send(renderLegal(doc, { supportEmail, markdown: legalFile(doc) }));
  });
  app.get('/deid-rules.js', (req, res) => res.sendFile(path.join(here, 'deid', 'rules.js')));
  app.use(express.static(publicDir, { index: false }));

  // ---------- errors (never log request bodies) ----------
  // eslint-disable-next-line no-unused-vars
  app.use((err, req, res, next) => {
    if (err instanceof DeidError) {
      console.error(`[deid] ${err.message}`);
      return res.status(503).json({ error: 'De-identification is unavailable, so nothing was saved or sent. Try again shortly.' });
    }
    if (err instanceof HttpError) return res.status(err.status).json({ error: err.message, ...err.extra });
    if (err?.type === 'entity.too.large') return res.status(413).json({ error: 'Request too large' });
    if (err?.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON' });
    console.error(`[error] ${req.method} ${req.path}: ${err?.constructor?.name}`);
    res.status(500).json({ error: 'Something went wrong on our side.' });
  });

  // Exposed for the server's scheduler and for tests.
  app.locals.sendDigests = (now) => sendDigests({ store, mailer, appUrl, thresholdsFor, now });
  app.locals.readiness = readiness;

  return app;
}
