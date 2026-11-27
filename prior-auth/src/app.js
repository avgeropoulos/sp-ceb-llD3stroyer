import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import QRCode from 'qrcode';
import { STATUSES, TRANSITIONS, StoreError, verifyPassword } from './store.js';
import { DeidError } from './deid/index.js';
import { computeStats } from './stats.js';
import { followUpThresholds, waiting } from './followup.js';
import { templateAppeal, templateDraft } from './ai.js';
import { generateSecret, otpauthUri, verifyCode } from './totp.js';

const here = path.dirname(fileURLToPath(import.meta.url));

export const PAYERS = [
  'Aetna', 'Anthem Blue Cross Blue Shield', 'Cigna', 'Humana', 'Kaiser Permanente',
  'Medicaid', 'Medicare', 'Tricare', 'UnitedHealthcare', 'Other',
];
export const PLAN_TYPES = ['Commercial', 'Medicare Advantage', 'Medicare', 'Medicaid', 'Other'];
export const DENIAL_REASONS = [
  'Medical necessity not met',
  'Missing or insufficient documentation',
  'Conservative treatment or step therapy required',
  'Not a covered benefit',
  'Out of network',
  'Coding or eligibility issue',
  'Other',
];
const RANGES = [30, 90, 180, 365];
const USERNAME_RE = /^[a-z0-9._-]{3,32}$/;

// CPT Category I (5 digits), Category II/III (4 digits + F/T), PLA (4 digits + U), HCPCS Level II (letter + 4 digits)
const CPT_RE = /^(?:\d{5}|\d{4}[FTU]|[A-V]\d{4})$/;
const ICD10_RE = /^[A-TV-Z]\d[0-9A-Z](?:\.[0-9A-Z]{1,4})?$/;

const SESSION_COOKIE = 'pa_session';
const DAY = 86_400_000;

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
    if (i > 0) out[part.slice(0, i).trim()] = decodeURIComponent(part.slice(i + 1).trim());
  }
  return out;
}

export function createApp({ store, deid, drafter, config = {} }) {
  const idleMs = (config.sessionIdleMinutes ?? 15) * 60_000;
  const secureCookies = config.secureCookies ?? false;
  const thresholds = config.followUp ?? followUpThresholds({});
  const aiDailyLimit = config.aiDailyLimit ?? 200;
  const loginAttempts = new Map(); // key -> { count, resetAt }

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

  /** What the user must do before using the app: change a temporary password, or set up two-factor. */
  const gateFor = (user, clinic) => (user.must_change_password ? 'password' : clinic.require_mfa && !user.totp_enabled ? 'mfa' : null);

  function loadSession(req) {
    const token = parseCookies(req.headers.cookie)[SESSION_COOKIE];
    if (!token || !/^[0-9a-f]{64}$/.test(token)) return null;
    const session = store.getSession(token);
    if (!session) return null;
    const user = Date.now() - session.last_seen > idleMs ? null : store.getUser(session.username);
    if (!user) {
      store.deleteSession(token);
      return null;
    }
    if (Date.now() - session.last_seen > 30_000) store.touchSession(token);
    const clinic = store.getClinic(user.clinic_id);
    return { token, record: user, clinic, user: { username: user.username, role: user.role, clinicId: user.clinic_id }, gate: gateFor(user, clinic) };
  }

  // requireSession: signed in. requireAuth: signed in AND nothing outstanding (password change / 2FA setup).
  function requireSession(req, res, next) {
    const s = loadSession(req);
    if (!s) return next(new HttpError(401, 'Sign in required'));
    Object.assign(req, { user: s.user, userRecord: s.record, clinic: s.clinic, gate: s.gate, sessionToken: s.token });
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
  const audit = (req, action, ref = null, detail = null) => store.audit(req.user.clinicId, req.user.username, action, ref, detail);

  app.post('/api/login', (req, res) => {
    const username = String(req.body?.username ?? '').trim().toLowerCase();
    const password = String(req.body?.password ?? '');
    const code = String(req.body?.code ?? '').trim();
    const key = `${req.ip}|${username}`;
    const attempt = loginAttempts.get(key);
    if (attempt && attempt.resetAt > Date.now() && attempt.count >= 5) {
      throw new HttpError(429, 'Too many attempts. Try again in a few minutes.');
    }
    const fail = (message, extra) => {
      const fresh = !attempt || attempt.resetAt <= Date.now();
      loginAttempts.set(key, { count: fresh ? 1 : attempt.count + 1, resetAt: fresh ? Date.now() + 15 * 60_000 : attempt.resetAt });
      if (loginAttempts.size > 10_000) for (const [k, v] of loginAttempts) if (v.resetAt <= Date.now()) loginAttempts.delete(k);
      throw new HttpError(401, message, extra);
    };

    const user = username ? store.getUser(username) : null;
    if (!user || !verifyPassword(password, user.pw_hash)) {
      if (user) store.audit(user.clinic_id, user.username, 'login_failed');
      fail('Incorrect username or password');
    }
    if (user.totp_enabled) {
      // The password was right; ask for the code without counting it as a failure.
      if (!code) throw new HttpError(401, 'Enter the 6-digit code from your authenticator app.', { mfaRequired: true });
      const step = verifyCode(user.totp_secret, code, { lastStep: user.totp_last_step });
      if (!step) {
        store.audit(user.clinic_id, user.username, 'login_failed', null, 'bad_code');
        fail('That code is not valid. Check your authenticator app and try again.', { mfaRequired: true });
      }
      store.setTotp(user.username, { secret: user.totp_secret, enabled: true, lastStep: step });
    }
    loginAttempts.delete(key);
    const token = randomBytes(32).toString('hex');
    store.createSession(token, user.username);
    setSessionCookie(res, token, 12 * 3600);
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

  const clinicView = (clinic) => ({ name: clinic.name, requireMfa: Boolean(clinic.require_mfa), providers: store.listProviders(clinic.id) });

  app.get('/api/session', requireSession, (req, res) => {
    res.json({
      user: { username: req.user.username, role: req.user.role, mfaEnabled: Boolean(req.userRecord.totp_enabled) },
      clinic: clinicView(req.clinic),
      gate: req.gate,
      idleMinutes: idleMs / 60_000,
      payers: PAYERS,
      planTypes: PLAN_TYPES,
      statuses: STATUSES,
      transitions: TRANSITIONS,
      denialReasons: DENIAL_REASONS,
      followUpDays: thresholds,
      ai: { enabled: drafter.enabled },
      deidProvider: deid.provider,
    });
  });

  // ---------- intake ----------
  async function validateIntake(body) {
    const errors = {};
    const str = (v, max) => String(v ?? '').trim().slice(0, max);

    const cpt_code = str(body.cpt_code, 8).toUpperCase();
    if (!CPT_RE.test(cpt_code)) errors.cpt_code = 'Enter a valid CPT or HCPCS code, for example 72148.';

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
        const d = await deid.deidentify(other);
        payer = d.text;
        add(d.counts);
      }
    }

    const plan_type = str(body.plan_type, 30);
    if (!PLAN_TYPES.includes(plan_type)) errors.plan_type = 'Choose a plan type.';

    const urgency = str(body.urgency, 10) || 'standard';
    if (!['standard', 'expedited'].includes(urgency)) errors.urgency = 'Choose standard or expedited.';

    const codes = str(body.icd10, 80).toUpperCase().split(/[\s,;]+/).filter(Boolean);
    if (codes.length > 4 || codes.some((c) => !ICD10_RE.test(c))) {
      errors.icd10 = 'Enter up to 4 ICD-10 codes separated by commas, for example M54.16.';
    }

    let service = str(body.service, 80);
    if (service) {
      const d = await deid.deidentify(service);
      service = d.text;
      add(d.counts);
    }

    const rawJustification = str(body.justification, 2000);
    let justification = '';
    if (rawJustification.length < 20) errors.justification = 'Add a short clinical justification (at least 20 characters).';
    else {
      const d = await deid.deidentify(rawJustification);
      justification = d.text;
      add(d.counts);
    }

    if (Object.keys(errors).length) throw new HttpError(400, 'Please fix the highlighted fields.', { fields: errors });
    return { cpt_code, payer, plan_type, urgency, icd10: codes.join(', '), service, justification, redactions };
  }

  async function generateDraft(clinicId, request, kind = 'letter') {
    let input = request;
    if (kind === 'appeal') {
      const denial = store.getEvents(request.id).findLast((e) => e.to_status === 'denied' && e.kind === 'change');
      input = { ...request, denial_note: denial?.note || null };
    }
    let result;
    const startOfDay = new Date(Math.floor(Date.now() / DAY) * DAY).toISOString();
    if (drafter.enabled && store.aiDraftsSince(clinicId, startOfDay) >= aiDailyLimit) {
      // Cost guard: one clinic cannot run up unbounded AI usage.
      result = { draft: kind === 'appeal' ? templateAppeal(input) : templateDraft(input), source: 'template', reason: "Today's AI draft limit has been reached" };
    } else {
      result = kind === 'appeal' ? await drafter.appeal(input) : await drafter.draft(input);
    }
    // Scrub the model's output too, in case it echoed or invented an identifier.
    const clean = await deid.deidentify(result.draft);
    store.setDraft(request.id, { draft: clean.text, source: result.source, note: result.reason }, kind);
    return store.getRequest(clinicId, request.id);
  }

  function detail(r) {
    const events = store.getEvents(r.id);
    const { clinic_id, ...rest } = r;
    return {
      ...rest,
      ...waiting(r, thresholds),
      events,
      nextStatuses: TRANSITIONS[r.status],
      canAppeal: r.status === 'denied' || r.status === 'appealed',
      canUndo: events.length > 1 && events.at(-1).kind !== 'correction',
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
    const text = String(req.body?.draft ?? '').slice(0, 12000);
    if (!text.trim()) throw new HttpError(400, 'The draft cannot be empty.');
    const clean = await deid.deidentify(text);
    store.setDraft(r.id, { draft: clean.text, source: 'edited', note: null }, kind);
    audit(req, `${kind}_edited`, r.ref, `identifiers_removed=${clean.total}`);
    return { ...detail(store.getRequest(req.user.clinicId, r.id)), removedFromEdit: clean.total };
  }

  function listPage(req, { limit, offset }) {
    const clinicId = req.user.clinicId;
    const status = STATUSES.includes(req.query.status) ? req.query.status : undefined;
    const q = String(req.query.q ?? '').trim().slice(0, 40) || undefined;
    const flag = (r) => ({ ...r, ...waiting(r, thresholds) });
    if (req.query.followup === '1') {
      // Only open requests can need follow-up, and that set stays small.
      const overdue = store.listRequests(clinicId, { q, open: true, limit: 5000 }).map(flag).filter((r) => r.followUp);
      return { requests: overdue.slice(offset, offset + limit), total: overdue.length };
    }
    return { requests: store.listRequests(clinicId, { status, q, limit, offset }).map(flag), total: store.countRequests(clinicId, { status, q }) };
  }

  app.post('/api/requests', requireAuth, async (req, res) => {
    const intake = await validateIntake(req.body ?? {});
    const created = store.createRequest(req.user.clinicId, intake, req.user.username);
    const removed = Object.values(intake.redactions).reduce((a, b) => a + b, 0);
    audit(req, 'request_created', created.ref, `identifiers_removed=${removed}`);
    res.status(201).json(detail(created));
  });

  app.get('/api/requests', requireAuth, (req, res) => {
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 50));
    const offset = Math.max(0, Number(req.query.offset) || 0);
    const page = listPage(req, { limit, offset });
    const followUpCount = store.openRequests(req.user.clinicId).filter((r) => waiting(r, thresholds).followUp).length;
    res.json({ ...page, offset, counts: store.statusCounts(req.user.clinicId), followUpCount });
  });

  // De-identified export. Cells are guarded against spreadsheet formula injection.
  app.get('/api/requests.csv', requireAuth, (req, res) => {
    const { requests } = listPage(req, { limit: 10_000, offset: 0 });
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

  app.get('/api/requests/:id', requireAuth, (req, res) => {
    const r = loadRequest(req);
    audit(req, 'request_viewed', r.ref);
    res.json(detail(r));
  });

  app.post('/api/requests/:id/draft', requireAuth, async (req, res) => {
    const r = loadRequest(req);
    const updated = await generateDraft(req.user.clinicId, r);
    audit(req, 'draft_generated', r.ref, `source=${updated.draft_source}`);
    res.json(detail(updated));
  });

  app.put('/api/requests/:id/draft', requireAuth, async (req, res) => {
    res.json(await saveEditedDraft(req, 'letter'));
  });

  app.post('/api/requests/:id/appeal-draft', requireAuth, async (req, res) => {
    const r = loadRequest(req);
    if (r.status !== 'denied' && r.status !== 'appealed') {
      throw new HttpError(409, 'An appeal letter can only be drafted for a denied or appealed request.');
    }
    const updated = await generateDraft(req.user.clinicId, r, 'appeal');
    audit(req, 'appeal_generated', r.ref, `source=${updated.appeal_source}`);
    res.json(detail(updated));
  });

  app.put('/api/requests/:id/appeal-draft', requireAuth, async (req, res) => {
    res.json(await saveEditedDraft(req, 'appeal'));
  });

  const cleanNote = async (raw) => {
    const note = String(raw ?? '').trim().slice(0, 300);
    return note ? (await deid.deidentify(note)).text : null;
  };

  app.post('/api/requests/:id/status', requireAuth, async (req, res) => {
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
    store.setStatus(req.user.clinicId, r.id, to, { note: await cleanNote(req.body?.note), reason, actor: req.user.username });
    audit(req, 'status_changed', r.ref, `${r.status}->${to}`);
    res.json(detail(store.getRequest(req.user.clinicId, r.id)));
  });

  // Undo a status set by mistake. The original change stays in the history.
  app.post('/api/requests/:id/status/undo', requireAuth, async (req, res) => {
    const r = loadRequest(req);
    const note = await cleanNote(req.body?.note);
    if (!note) throw new HttpError(400, 'Say briefly why this is being corrected.');
    try {
      store.undoLastStatus(req.user.clinicId, r.id, { note, actor: req.user.username });
    } catch (err) {
      if (err instanceof StoreError) throw new HttpError(409, err.message);
      throw err;
    }
    const updated = store.getRequest(req.user.clinicId, r.id);
    audit(req, 'status_corrected', r.ref, `${r.status}->${updated.status}`);
    res.json(detail(updated));
  });

  // ---------- dashboard ----------
  app.get('/api/stats', requireAuth, (req, res) => {
    const range = RANGES.includes(Number(req.query.range)) ? Number(req.query.range) : 90;
    res.json(computeStats(store, req.user.clinicId, range, thresholds));
  });

  // ---------- account ----------
  const newPassword = () => randomBytes(12).toString('base64url');

  app.post('/api/password', requireSession, (req, res) => {
    const current = String(req.body?.current ?? '');
    const next = String(req.body?.next ?? '');
    if (!verifyPassword(current, req.userRecord.pw_hash)) throw new HttpError(400, 'Your current password is incorrect.');
    if (next.length < 12 || next.length > 200) throw new HttpError(400, 'Use a new password of at least 12 characters.');
    if (next === current) throw new HttpError(400, 'Choose a password different from your current one.');
    store.setPassword(req.user.username, next);
    store.deleteUserSessions(req.user.username, req.sessionToken); // sign out everywhere else
    audit(req, 'password_changed');
    res.json({ ok: true });
  });

  app.post('/api/mfa/setup', requireSession, async (req, res) => {
    if (req.userRecord.totp_enabled) throw new HttpError(409, 'Two-factor sign-in is already on.');
    const secret = generateSecret();
    store.setTotp(req.user.username, { secret, enabled: false });
    const uri = otpauthUri(secret, req.user.username);
    res.json({ secret, qr: await QRCode.toDataURL(uri, { margin: 1, width: 220 }) });
  });

  app.post('/api/mfa/enable', requireSession, (req, res) => {
    const user = req.userRecord;
    if (user.totp_enabled) throw new HttpError(409, 'Two-factor sign-in is already on.');
    if (!user.totp_secret) throw new HttpError(400, 'Start setup first.');
    const step = verifyCode(user.totp_secret, req.body?.code);
    if (!step) throw new HttpError(400, 'That code is not valid. Check the time on your phone and try the next code.');
    store.setTotp(user.username, { secret: user.totp_secret, enabled: true, lastStep: step });
    audit(req, 'mfa_enabled');
    res.json({ ok: true });
  });

  app.post('/api/mfa/disable', requireAuth, (req, res) => {
    if (req.clinic.require_mfa) throw new HttpError(403, 'Your clinic requires two-factor sign-in.');
    if (!verifyPassword(String(req.body?.password ?? ''), req.userRecord.pw_hash)) throw new HttpError(400, 'Your password is incorrect.');
    store.setTotp(req.user.username, { secret: null, enabled: false });
    audit(req, 'mfa_disabled');
    res.json({ ok: true });
  });

  // ---------- clinic administration ----------
  app.put('/api/clinic', requireAdmin, (req, res) => {
    const name = String(req.body?.name ?? '').trim().slice(0, 80);
    if (name.length < 2) throw new HttpError(400, 'Enter the clinic name.');
    const requireMfa = Boolean(req.body?.requireMfa);
    if (requireMfa && !req.userRecord.totp_enabled) {
      throw new HttpError(400, 'Turn on two-factor sign-in for your own account before requiring it for everyone.');
    }
    store.updateClinic(req.user.clinicId, { name, requireMfa });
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
        username: u.username, role: u.role, created_at: u.created_at,
        mfaEnabled: Boolean(u.totp_enabled), temporaryPassword: Boolean(u.must_change_password),
      })),
    });
  });

  app.post('/api/users', requireAdmin, (req, res) => {
    const username = String(req.body?.username ?? '').trim().toLowerCase();
    const role = req.body?.role === 'admin' ? 'admin' : 'staff';
    if (!USERNAME_RE.test(username)) throw new HttpError(400, 'Usernames are 3-32 characters: letters, numbers, dot, dash or underscore.');
    if (store.getUser(username)) throw new HttpError(409, 'That username is already taken.');
    const password = newPassword();
    store.addUser(req.user.clinicId, username, password, role, { mustChange: true });
    audit(req, 'user_created', null, `${username} (${role})`);
    res.status(201).json({ username, role, password });
  });

  // A user in another clinic is indistinguishable from one that does not exist.
  function loadClinicUser(req) {
    const user = store.getUser(String(req.params.username));
    if (!user || user.clinic_id !== req.user.clinicId) throw new HttpError(404, 'User not found');
    return user;
  }

  app.post('/api/users/:username/reset', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    const password = newPassword();
    store.setPassword(user.username, password, { mustChange: true });
    store.deleteUserSessions(user.username, user.username === req.user.username ? req.sessionToken : null);
    audit(req, 'password_reset', null, user.username);
    res.json({ username: user.username, password });
  });

  // For a lost or replaced phone.
  app.post('/api/users/:username/mfa-reset', requireAdmin, (req, res) => {
    const user = loadClinicUser(req);
    store.setTotp(user.username, { secret: null, enabled: false });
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

  app.get('/api/audit', requireAdmin, (req, res) => res.json({ entries: store.auditLog(req.user.clinicId) }));

  app.use('/api', (req, res, next) => next(new HttpError(404, 'Not found')));

  // ---------- static front end ----------
  app.get('/deid-rules.js', (req, res) => res.sendFile(path.join(here, 'deid', 'rules.js')));
  app.use(express.static(path.join(here, '..', 'public'), { index: 'index.html' }));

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

  return app;
}
