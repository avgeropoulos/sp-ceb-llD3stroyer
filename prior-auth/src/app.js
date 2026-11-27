import express from 'express';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { STATUSES, TRANSITIONS, verifyPassword } from './store.js';
import { DeidError } from './deid/index.js';
import { computeStats } from './stats.js';
import { followUpThresholds, waiting } from './followup.js';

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
  const sessions = new Map(); // token -> { username, role, last }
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

  app.use(express.json({ limit: '32kb' }));

  // State-changing API calls must come from our own front end (SameSite=Strict cookie + custom header).
  app.use('/api', (req, res, next) => {
    if (!['GET', 'HEAD'].includes(req.method) && req.get('x-requested-with') !== 'prior-auth-app') {
      return next(new HttpError(403, 'Missing request header'));
    }
    next();
  });

  // ---------- auth ----------
  function setSessionCookie(res, token, maxAgeSec) {
    const attrs = [`${SESSION_COOKIE}=${token}`, 'Path=/', 'HttpOnly', 'SameSite=Strict', `Max-Age=${maxAgeSec}`];
    if (secureCookies) attrs.push('Secure');
    res.append('Set-Cookie', attrs.join('; '));
  }

  function currentSession(req) {
    const token = parseCookies(req.headers.cookie)[SESSION_COOKIE];
    const s = token && sessions.get(token);
    if (!s) return null;
    if (Date.now() - s.last > idleMs) {
      sessions.delete(token);
      return null;
    }
    return { token, ...s };
  }

  function requireAuth(req, res, next) {
    const s = currentSession(req);
    if (!s) return next(new HttpError(401, 'Sign in required'));
    sessions.get(s.token).last = Date.now();
    req.user = { username: s.username, role: s.role };
    next();
  }

  function requireAdmin(req, res, next) {
    requireAuth(req, res, (err) => {
      if (err) return next(err);
      if (req.user.role !== 'admin') return next(new HttpError(403, 'Admins only'));
      next();
    });
  }

  function endSessions(username) {
    for (const [token, s] of sessions) if (s.username === username) sessions.delete(token);
  }

  app.post('/api/login', (req, res) => {
    const username = String(req.body?.username ?? '').trim().toLowerCase();
    const password = String(req.body?.password ?? '');
    const key = `${req.ip}|${username}`;
    const attempt = loginAttempts.get(key);
    if (attempt && attempt.resetAt > Date.now() && attempt.count >= 5) {
      throw new HttpError(429, 'Too many attempts. Try again in a few minutes.');
    }
    const user = username ? store.getUser(username) : null;
    if (!user || !verifyPassword(password, user.pw_hash)) {
      const fresh = !attempt || attempt.resetAt <= Date.now();
      loginAttempts.set(key, { count: fresh ? 1 : attempt.count + 1, resetAt: fresh ? Date.now() + 15 * 60_000 : attempt.resetAt });
      store.audit(username || '(blank)', 'login_failed');
      throw new HttpError(401, 'Incorrect username or password');
    }
    loginAttempts.delete(key);
    const token = randomBytes(32).toString('hex');
    sessions.set(token, { username: user.username, role: user.role, last: Date.now() });
    setSessionCookie(res, token, 12 * 3600);
    store.audit(user.username, 'login');
    res.json({ username: user.username, role: user.role });
  });

  app.post('/api/logout', (req, res) => {
    const s = currentSession(req);
    if (s) {
      sessions.delete(s.token);
      store.audit(s.username, 'logout');
    }
    setSessionCookie(res, '', 0);
    res.json({ ok: true });
  });

  app.get('/api/session', requireAuth, (req, res) => {
    res.json({
      user: req.user,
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
    let redactions = {};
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

  async function generateDraft(request, kind = 'letter') {
    let input = request;
    if (kind === 'appeal') {
      const denial = store.getEvents(request.id).findLast((e) => e.to_status === 'denied');
      input = { ...request, denial_note: denial?.note || null };
    }
    const result = kind === 'appeal' ? await drafter.appeal(input) : await drafter.draft(input);
    // Scrub the model's output too, in case it echoed or invented an identifier.
    const clean = await deid.deidentify(result.draft);
    store.setDraft(request.id, { draft: clean.text, source: result.source, note: result.reason }, kind);
    return store.getRequest(request.id);
  }

  const detail = (r) => ({
    ...r,
    ...waiting(r, thresholds),
    events: store.getEvents(r.id),
    nextStatuses: TRANSITIONS[r.status],
    canAppeal: r.status === 'denied' || r.status === 'appealed',
  });

  async function saveEditedDraft(req, kind) {
    const r = loadRequest(req);
    const text = String(req.body?.draft ?? '').slice(0, 12000);
    if (!text.trim()) throw new HttpError(400, 'The draft cannot be empty.');
    const clean = await deid.deidentify(text);
    store.setDraft(r.id, { draft: clean.text, source: 'edited', note: null }, kind);
    store.audit(req.user.username, `${kind}_edited`, r.ref, `identifiers_removed=${clean.total}`);
    return { ...detail(store.getRequest(r.id)), removedFromEdit: clean.total };
  }

  function filteredList(query) {
    const status = STATUSES.includes(query.status) ? query.status : undefined;
    const q = String(query.q ?? '').trim().slice(0, 40) || undefined;
    const all = store.listRequests({ q }).map((r) => ({ ...r, ...waiting(r, thresholds) }));
    const followUpCount = all.filter((r) => r.followUp).length;
    let requests = status ? all.filter((r) => r.status === status) : all;
    if (query.followup === '1') requests = all.filter((r) => r.followUp);
    return { requests, followUpCount };
  }

  function loadRequest(req) {
    const id = Number(req.params.id);
    const r = Number.isInteger(id) ? store.getRequest(id) : null;
    if (!r) throw new HttpError(404, 'Request not found');
    return r;
  }

  app.post('/api/requests', requireAuth, async (req, res) => {
    const intake = await validateIntake(req.body ?? {});
    const created = store.createRequest(intake, req.user.username);
    const removed = Object.values(intake.redactions).reduce((a, b) => a + b, 0);
    store.audit(req.user.username, 'request_created', created.ref, `identifiers_removed=${removed}`);
    res.status(201).json(detail(created));
  });

  app.get('/api/requests', requireAuth, (req, res) => {
    const { requests, followUpCount } = filteredList(req.query);
    res.json({ requests: requests.slice(0, 300), counts: store.statusCounts(), followUpCount });
  });

  // De-identified export. Cells are guarded against spreadsheet formula injection.
  app.get('/api/requests.csv', requireAuth, (req, res) => {
    const { requests } = filteredList(req.query);
    const cell = (v) => {
      let s = v === null || v === undefined ? '' : String(v);
      if (/^[=+\-@\t\r]/.test(s)) s = `'${s}`;
      return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
    };
    const days = (r) => (r.decided_at ? ((Date.parse(r.decided_at) - Date.parse(r.created_at)) / 86_400_000).toFixed(1) : '');
    const header = ['reference', 'cpt_code', 'service', 'insurer', 'plan_type', 'icd10', 'review', 'status', 'denial_reason',
      'created', 'decided', 'days_to_decision', 'days_waiting', 'needs_follow_up'];
    const lines = requests.map((r) =>
      [r.ref, r.cpt_code, r.service, r.payer, r.plan_type, r.icd10, r.urgency, r.status, r.denial_reason,
        r.created_at.slice(0, 10), r.decided_at?.slice(0, 10), days(r), r.daysWaiting, r.followUp ? 'yes' : ''].map(cell).join(','));
    store.audit(req.user.username, 'export_csv', null, `rows=${requests.length}`);
    res.set({ 'Content-Type': 'text/csv; charset=utf-8', 'Content-Disposition': `attachment; filename="prior-auth-${new Date().toISOString().slice(0, 10)}.csv"` });
    res.send([header.join(','), ...lines].join('\r\n') + '\r\n');
  });

  app.get('/api/requests/:id', requireAuth, (req, res) => {
    const r = loadRequest(req);
    store.audit(req.user.username, 'request_viewed', r.ref);
    res.json(detail(r));
  });

  app.post('/api/requests/:id/draft', requireAuth, async (req, res) => {
    const r = loadRequest(req);
    const updated = await generateDraft(r);
    store.audit(req.user.username, 'draft_generated', r.ref, `source=${updated.draft_source}`);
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
    const updated = await generateDraft(r, 'appeal');
    store.audit(req.user.username, 'appeal_generated', r.ref, `source=${updated.appeal_source}`);
    res.json(detail(updated));
  });

  app.put('/api/requests/:id/appeal-draft', requireAuth, async (req, res) => {
    res.json(await saveEditedDraft(req, 'appeal'));
  });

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
    const rawNote = String(req.body?.note ?? '').trim().slice(0, 300);
    const note = rawNote ? (await deid.deidentify(rawNote)).text : null;
    store.setStatus(r.id, to, note, req.user.username, undefined, reason);
    store.audit(req.user.username, 'status_changed', r.ref, `${r.status}->${to}`);
    res.json(detail(store.getRequest(r.id)));
  });

  // ---------- dashboard ----------
  app.get('/api/stats', requireAuth, (req, res) => {
    const range = RANGES.includes(Number(req.query.range)) ? Number(req.query.range) : 90;
    res.json(computeStats(store, range, thresholds));
  });

  // ---------- account & admin ----------
  const newPassword = () => randomBytes(12).toString('base64url');

  app.post('/api/password', requireAuth, (req, res) => {
    const current = String(req.body?.current ?? '');
    const next = String(req.body?.next ?? '');
    const user = store.getUser(req.user.username);
    if (!verifyPassword(current, user.pw_hash)) throw new HttpError(400, 'Your current password is incorrect.');
    if (next.length < 12 || next.length > 200) throw new HttpError(400, 'Use a new password of at least 12 characters.');
    if (next === current) throw new HttpError(400, 'Choose a password different from your current one.');
    store.setPassword(user.username, next);
    store.audit(user.username, 'password_changed');
    res.json({ ok: true });
  });

  app.get('/api/users', requireAdmin, (req, res) => res.json({ users: store.listUsers() }));

  app.post('/api/users', requireAdmin, (req, res) => {
    const username = String(req.body?.username ?? '').trim().toLowerCase();
    const role = req.body?.role === 'admin' ? 'admin' : 'staff';
    if (!USERNAME_RE.test(username)) throw new HttpError(400, 'Usernames are 3-32 characters: letters, numbers, dot, dash or underscore.');
    if (store.getUser(username)) throw new HttpError(409, 'That username is already taken.');
    const password = newPassword();
    store.addUser(username, password, role);
    store.audit(req.user.username, 'user_created', null, `${username} (${role})`);
    res.status(201).json({ username, role, password });
  });

  app.post('/api/users/:username/reset', requireAdmin, (req, res) => {
    const user = store.getUser(req.params.username);
    if (!user) throw new HttpError(404, 'User not found');
    const password = newPassword();
    store.setPassword(user.username, password);
    if (user.username !== req.user.username) endSessions(user.username);
    store.audit(req.user.username, 'password_reset', null, user.username);
    res.json({ username: user.username, password });
  });

  app.delete('/api/users/:username', requireAdmin, (req, res) => {
    const user = store.getUser(req.params.username);
    if (!user) throw new HttpError(404, 'User not found');
    if (user.username === req.user.username) throw new HttpError(400, 'You cannot remove your own account.');
    store.deleteUser(user.username);
    endSessions(user.username);
    store.audit(req.user.username, 'user_removed', null, user.username);
    res.json({ ok: true });
  });

  app.get('/api/audit', requireAdmin, (req, res) => res.json({ entries: store.auditLog() }));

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
