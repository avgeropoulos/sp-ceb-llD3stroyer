// SQLite persistence. Everything stored here has already been de-identified.
// Every request, user and audit row belongs to one clinic; all queries are scoped by clinic id.

import { DatabaseSync } from 'node:sqlite';
import { createHash, randomBytes, scrypt, scryptSync, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';

const scryptAsync = promisify(scrypt);

export const STATUSES = ['pending', 'approved', 'denied', 'appealed'];
export const TRANSITIONS = {
  pending: ['approved', 'denied'],
  denied: ['appealed'],
  appealed: ['approved', 'denied'],
  approved: [],
};

const SCHEMA = `
CREATE TABLE IF NOT EXISTS clinics (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  require_mfa INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS providers (
  id INTEGER PRIMARY KEY,
  clinic_id INTEGER NOT NULL REFERENCES clinics(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  npi TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  pw_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'staff',
  created_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  username TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  last_seen INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS requests (
  id INTEGER PRIMARY KEY,
  ref TEXT NOT NULL UNIQUE,
  cpt_code TEXT NOT NULL,
  service TEXT,
  payer TEXT NOT NULL,
  plan_type TEXT NOT NULL,
  icd10 TEXT,
  urgency TEXT NOT NULL,
  justification TEXT NOT NULL,          -- de-identified text only
  redactions TEXT NOT NULL DEFAULT '{}', -- counts by identifier type, never the values
  draft TEXT,
  draft_source TEXT,
  draft_note TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  created_by TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  decided_at TEXT
);
CREATE TABLE IF NOT EXISTS status_events (
  id INTEGER PRIMARY KEY,
  request_id INTEGER NOT NULL REFERENCES requests(id) ON DELETE CASCADE,
  from_status TEXT,
  to_status TEXT NOT NULL,
  note TEXT,
  actor TEXT NOT NULL,
  at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS tokens (
  token_hash TEXT PRIMARY KEY,
  kind TEXT NOT NULL,              -- 'invite' | 'reset' | 'verify'
  username TEXT NOT NULL,
  expires_at INTEGER NOT NULL,
  used_at INTEGER
);
CREATE TABLE IF NOT EXISTS pending_signups (
  token_hash TEXT PRIMARY KEY,
  email TEXT NOT NULL,
  data TEXT NOT NULL,              -- clinic name, person's name, password hash (never the password)
  expires_at INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS webhook_events (
  event_id TEXT PRIMARY KEY,
  at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS audit_log (
  id INTEGER PRIMARY KEY,
  at TEXT NOT NULL,
  actor TEXT NOT NULL,
  action TEXT NOT NULL,
  ref TEXT,
  detail TEXT
);
CREATE TABLE IF NOT EXISTS attestations (
  key TEXT PRIMARY KEY,            -- an item on the operator's readiness checklist
  done_at TEXT NOT NULL,
  done_by TEXT NOT NULL,
  note TEXT
);
`;

// Columns added after the first release. Applied to new and existing databases alike.
const COLUMNS = {
  clinics: {
    plan: 'TEXT', sub_status: 'TEXT', trial_ends_at: 'TEXT', current_period_end: 'TEXT',
    stripe_customer_id: 'TEXT', stripe_subscription_id: 'TEXT',
    terms_accepted_at: 'TEXT', terms_accepted_by: 'TEXT',
    followup_standard: 'INTEGER', followup_expedited: 'INTEGER', followup_appeal: 'INTEGER',
    deid_allow: "TEXT NOT NULL DEFAULT '[]'",
    // Operator decisions, kept apart from Stripe's state so webhooks never overwrite them.
    suspended: 'INTEGER NOT NULL DEFAULT 0', plan_override: 'TEXT',
    // What Stripe says: its own status, the subscription's real monthly amount, and a checkout in progress.
    stripe_status: 'TEXT', amount_cents: 'INTEGER', checkout_session_id: 'TEXT', billing_alert: 'TEXT',
    deleted_at: 'TEXT',
  },
  sessions: { mfa_verified: 'INTEGER NOT NULL DEFAULT 0' },
  users: {
    clinic_id: 'INTEGER', must_change_password: 'INTEGER NOT NULL DEFAULT 0', totp_secret: 'TEXT', totp_enabled: 'INTEGER NOT NULL DEFAULT 0', totp_last_step: 'INTEGER NOT NULL DEFAULT 0',
    email: 'TEXT', display_name: 'TEXT', is_operator: 'INTEGER NOT NULL DEFAULT 0', email_verified_at: 'TEXT', invite_pending: 'INTEGER NOT NULL DEFAULT 0', last_login_at: 'TEXT',
    digest_opt_in: 'INTEGER NOT NULL DEFAULT 0', digest_last_sent: 'TEXT',
  },
  requests: { clinic_id: 'INTEGER', denial_reason: 'TEXT', appeal_draft: 'TEXT', appeal_source: 'TEXT', appeal_note: 'TEXT', draft_checklist: 'TEXT', appeal_checklist: 'TEXT' },
  // has_prev: the event stored the request's earlier state, so it can be undone. reversed: it was undone.
  status_events: { reason: 'TEXT', kind: "TEXT NOT NULL DEFAULT 'change'", prev_denial_reason: 'TEXT', prev_decided_at: 'TEXT', has_prev: 'INTEGER NOT NULL DEFAULT 0', reversed: 'INTEGER NOT NULL DEFAULT 0' },
  audit_log: { clinic_id: 'INTEGER' },
};

const INDEXES = `
CREATE INDEX IF NOT EXISTS idx_requests_clinic_created ON requests(clinic_id, created_at);
CREATE INDEX IF NOT EXISTS idx_requests_clinic_status ON requests(clinic_id, status);
CREATE INDEX IF NOT EXISTS idx_events_request ON status_events(request_id);
CREATE INDEX IF NOT EXISTS idx_audit_clinic ON audit_log(clinic_id, id);
CREATE INDEX IF NOT EXISTS idx_users_clinic ON users(clinic_id);
CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(username);
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email ON users(email) WHERE email IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_clinics_customer ON clinics(stripe_customer_id);
CREATE INDEX IF NOT EXISTS idx_tokens_user ON tokens(username, kind);
CREATE INDEX IF NOT EXISTS idx_audit_action_at ON audit_log(action, at);
`;

const REF_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I

export function hashPassword(password) {
  const salt = randomBytes(16);
  const hash = scryptSync(password, salt, 64);
  return `scrypt$${salt.toString('hex')}$${hash.toString('hex')}`;
}

// Async so that checking a password never blocks other requests.
export async function verifyPassword(password, stored) {
  const [scheme, saltHex, hashHex] = String(stored).split('$');
  if (scheme !== 'scrypt' || !saltHex || !hashHex) return false;
  const expected = Buffer.from(hashHex, 'hex');
  const actual = await scryptAsync(String(password), Buffer.from(saltHex, 'hex'), expected.length);
  return timingSafeEqual(actual, expected);
}

// Used when there is no such account, so a wrong username takes as long as a wrong password.
const DUMMY_HASH = hashPassword(randomBytes(16).toString('hex'));
export const verifyAgainstNothing = (password) => verifyPassword(password, DUMMY_HASH).then(() => false);

export const hashToken = (token) => createHash('sha256').update(token).digest('hex');

export class StoreError extends Error {}

export function openStore(file = ':memory:') {
  const db = new DatabaseSync(file);
  db.exec('PRAGMA foreign_keys = ON;');
  if (file !== ':memory:') db.exec('PRAGMA journal_mode = WAL; PRAGMA busy_timeout = 5000;');
  db.exec(SCHEMA);

  for (const [table, columns] of Object.entries(COLUMNS)) {
    const existing = db.prepare(`PRAGMA table_info(${table})`).all().map((c) => c.name);
    for (const [column, type] of Object.entries(columns)) {
      if (!existing.includes(column)) db.exec(`ALTER TABLE ${table} ADD COLUMN ${column} ${type}`);
    }
  }
  db.exec(INDEXES);

  const now = () => new Date().toISOString();

  // Databases from before multi-clinic support: move everything into one clinic.
  const orphaned = (table) => db.prepare(`SELECT COUNT(*) AS n FROM ${table} WHERE clinic_id IS NULL`).get().n;
  if (orphaned('users') || orphaned('requests')) {
    let clinic = db.prepare('SELECT id FROM clinics ORDER BY id LIMIT 1').get();
    if (!clinic) clinic = { id: Number(db.prepare('INSERT INTO clinics (name, created_at) VALUES (?, ?)').run('My Clinic', now()).lastInsertRowid) };
    for (const table of ['users', 'requests', 'audit_log']) db.prepare(`UPDATE ${table} SET clinic_id = ? WHERE clinic_id IS NULL`).run(clinic.id);
  }
  // Clinics from before subscriptions keep working as paying customers on the middle plan.
  db.exec("UPDATE clinics SET sub_status = 'active', plan = COALESCE(plan, 'practice') WHERE sub_status IS NULL");
  // Suspension used to be a subscription status; it is now a separate operator flag.
  db.exec("UPDATE clinics SET suspended = 1, sub_status = 'active' WHERE sub_status = 'suspended'");

  // When the current status began: the latest change that was not itself undone (corrections do not restart the clock).
  const STATUS_AT = "(SELECT MAX(at) FROM status_events WHERE request_id = requests.id AND kind != 'correction' AND reversed = 0) AS status_at";
  const parse = (row) => row && { ...row, redactions: JSON.parse(row.redactions || '{}') };

  function newRef() {
    for (;;) {
      const ref = 'PA-' + [...randomBytes(6)].map((b) => REF_ALPHABET[b % REF_ALPHABET.length]).join('');
      if (!db.prepare('SELECT 1 FROM requests WHERE ref = ?').get(ref)) return ref;
    }
  }

  function listWhere(clinicId, { status, q, open }) {
    const where = ['clinic_id = ?'];
    const args = [clinicId];
    if (status) {
      where.push('status = ?');
      args.push(status);
    }
    if (open) where.push("status IN ('pending', 'appealed')");
    if (q) {
      where.push('(ref LIKE ? OR cpt_code LIKE ? OR payer LIKE ? OR service LIKE ? OR icd10 LIKE ?)');
      const like = `%${q.replace(/[%_]/g, '')}%`;
      args.push(like, like, like, like, like);
    }
    return { sql: where.join(' AND '), args };
  }

  return {
    db,
    close: () => db.close(),
    ping: () => db.prepare('SELECT 1 AS ok').get().ok === 1,

    // --- clinics
    /** status 'trialing' needs trialEndsAt. Operator-created clinics default to an active Practice plan. */
    createClinic(name, { plan = 'practice', status = 'active', trialEndsAt = null, termsAcceptedBy = null } = {}) {
      const at = now();
      return Number(
        db.prepare(`INSERT INTO clinics (name, plan, sub_status, trial_ends_at, terms_accepted_at, terms_accepted_by, created_at)
                    VALUES (?, ?, ?, ?, ?, ?, ?)`)
          .run(name, plan, status, trialEndsAt, termsAcceptedBy ? at : null, termsAcceptedBy, at).lastInsertRowid
      );
    },
    findClinicByCustomer(customerId) {
      return customerId ? db.prepare('SELECT * FROM clinics WHERE stripe_customer_id = ?').get(customerId) : undefined;
    },
    /** Only the fields given are changed. */
    updateSubscription(id, fields) {
      const cols = { plan: 'plan', status: 'sub_status', trialEndsAt: 'trial_ends_at', currentPeriodEnd: 'current_period_end',
        customerId: 'stripe_customer_id', subscriptionId: 'stripe_subscription_id', stripeStatus: 'stripe_status', amountCents: 'amount_cents',
        checkoutSessionId: 'checkout_session_id', billingAlert: 'billing_alert', suspended: 'suspended', planOverride: 'plan_override' };
      const sets = Object.keys(fields).filter((k) => cols[k] && fields[k] !== undefined);
      if (!sets.length) return;
      db.prepare(`UPDATE clinics SET ${sets.map((k) => `${cols[k]} = ?`).join(', ')} WHERE id = ?`).run(...sets.map((k) => fields[k]), id);
    },
    webhookSeen(eventId) {
      return Boolean(db.prepare('SELECT 1 FROM webhook_events WHERE event_id = ?').get(eventId));
    },
    /** Returns false if this webhook event was already processed. */
    recordWebhook(eventId) {
      return db.prepare('INSERT OR IGNORE INTO webhook_events (event_id, at) VALUES (?, ?)').run(eventId, now()).changes === 1;
    },
    getClinic(id) {
      return db.prepare('SELECT * FROM clinics WHERE id = ? AND deleted_at IS NULL').get(id);
    },
    /** Metadata only, for the operator console. Never request content. */
    listClinics(monthStartIso = new Date(0).toISOString()) {
      return db.prepare(`SELECT c.id, c.name, c.created_at, c.plan, c.sub_status, c.trial_ends_at, c.current_period_end,
          c.stripe_customer_id IS NOT NULL AS has_billing, c.require_mfa,
          EXISTS (SELECT 1 FROM users WHERE clinic_id = c.id AND is_operator = 1) AS internal,
          c.suspended, c.plan_override, c.stripe_status, c.amount_cents, c.billing_alert, c.stripe_subscription_id IS NOT NULL AS has_subscription,
          (SELECT COUNT(*) FROM users WHERE clinic_id = c.id) AS users,
          (SELECT COUNT(*) FROM requests WHERE clinic_id = c.id) AS requests,
          (SELECT COUNT(*) FROM requests WHERE clinic_id = c.id AND created_at >= ?) AS requests_this_month,
          (SELECT MAX(last_login_at) FROM users WHERE clinic_id = c.id) AS last_login_at
        FROM clinics c WHERE c.deleted_at IS NULL ORDER BY c.id`).all(monthStartIso);
    },
    updateClinic(id, { name, requireMfa, followUp, deidAllow }) {
      db.prepare('UPDATE clinics SET name = ?, require_mfa = ?, followup_standard = ?, followup_expedited = ?, followup_appeal = ? WHERE id = ?')
        .run(name, requireMfa ? 1 : 0, followUp?.standard ?? null, followUp?.expedited ?? null, followUp?.appealed ?? null, id);
      if (deidAllow) db.prepare('UPDATE clinics SET deid_allow = ? WHERE id = ?').run(JSON.stringify(deidAllow), id);
    },
    /** Removes a clinic and everything that belongs to it. */
    deleteClinic(id) {
      db.exec('BEGIN');
      try {
        const users = db.prepare('SELECT username FROM users WHERE clinic_id = ?').all(id).map((u) => u.username);
        for (const u of users) {
          db.prepare('DELETE FROM sessions WHERE username = ?').run(u);
          db.prepare('DELETE FROM tokens WHERE username = ?').run(u);
        }
        db.prepare('DELETE FROM status_events WHERE request_id IN (SELECT id FROM requests WHERE clinic_id = ?)').run(id);
        for (const table of ['requests', 'users', 'providers', 'audit_log']) db.prepare(`DELETE FROM ${table} WHERE clinic_id = ?`).run(id);
        // A placeholder row stays so the id is never given to a new clinic (a late Stripe event for the
        // departed clinic must never land on someone else).
        db.prepare(`UPDATE clinics SET name = '(deleted)', deleted_at = ?, stripe_customer_id = NULL, stripe_subscription_id = NULL,
                    checkout_session_id = NULL, deid_allow = '[]', sub_status = 'canceled' WHERE id = ?`).run(now(), id);
        db.exec('COMMIT');
      } catch (err) {
        db.exec('ROLLBACK');
        throw err;
      }
    },
    listProviders(clinicId) {
      return db.prepare('SELECT id, name, npi FROM providers WHERE clinic_id = ? ORDER BY name').all(clinicId);
    },
    addProvider(clinicId, name, npi) {
      return Number(db.prepare('INSERT INTO providers (clinic_id, name, npi) VALUES (?, ?, ?)').run(clinicId, name, npi).lastInsertRowid);
    },
    deleteProvider(clinicId, id) {
      return db.prepare('DELETE FROM providers WHERE clinic_id = ? AND id = ?').run(clinicId, id).changes;
    },

    // --- users
    addUser(clinicId, username, password, role = 'staff', { mustChange = false, email = null, invitePending = false, emailVerified = false, displayName = null, pwHash = null } = {}) {
      db.prepare(`INSERT INTO users (clinic_id, username, pw_hash, role, must_change_password, email, invite_pending, email_verified_at, display_name, created_at)
                  VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`)
        .run(clinicId, username, pwHash ?? hashPassword(password), role, mustChange ? 1 : 0, email, invitePending ? 1 : 0, emailVerified ? now() : null, displayName, now());
    },
    /** Sign-in accepts a username or an email address. */
    getUserByLogin(identifier) {
      const id = String(identifier ?? '').trim().toLowerCase();
      if (!id) return undefined;
      return db.prepare('SELECT * FROM users WHERE username = ?').get(id) || db.prepare('SELECT * FROM users WHERE email = ?').get(id);
    },
    emailInUse(email) {
      return Boolean(db.prepare('SELECT 1 FROM users WHERE email = ? OR username = ?').get(email, email));
    },
    markLogin(username) {
      db.prepare('UPDATE users SET last_login_at = ? WHERE username = ?').run(now(), username);
    },
    markEmailVerified(username) {
      db.prepare('UPDATE users SET email_verified_at = COALESCE(email_verified_at, ?) WHERE username = ?').run(now(), username);
    },
    /** Sets the password chosen from an invitation link, which also proves the email address. */
    acceptInvite(username, password) {
      db.prepare('UPDATE users SET pw_hash = ?, invite_pending = 0, must_change_password = 0, email_verified_at = COALESCE(email_verified_at, ?) WHERE username = ?')
        .run(hashPassword(password), now(), username);
    },
    setDigest(username, on) {
      db.prepare('UPDATE users SET digest_opt_in = ? WHERE username = ?').run(on ? 1 : 0, username);
    },
    /** People who want the daily follow-up email and have not had today's. */
    digestRecipients(today) {
      return db.prepare(`SELECT username, email, clinic_id FROM users
                         WHERE digest_opt_in = 1 AND email IS NOT NULL AND invite_pending = 0
                           AND (digest_last_sent IS NULL OR digest_last_sent < ?)`).all(today);
    },
    markDigestSent(username, today) {
      db.prepare('UPDATE users SET digest_last_sent = ? WHERE username = ?').run(today, username);
    },
    setDisplayName(username, name) {
      db.prepare('UPDATE users SET display_name = ? WHERE username = ?').run(name, username);
    },
    setRole(clinicId, username, role) {
      return db.prepare('UPDATE users SET role = ? WHERE clinic_id = ? AND username = ?').run(role, clinicId, username).changes;
    },
    setOperator(username, on) {
      return db.prepare('UPDATE users SET is_operator = ? WHERE username = ?').run(on ? 1 : 0, username).changes;
    },
    seatCount(clinicId) {
      return db.prepare('SELECT COUNT(*) AS n FROM users WHERE clinic_id = ?').get(clinicId).n;
    },

    // --- single-use links (invite, password reset, email confirmation); only a hash is stored
    createToken(kind, username, ttlMs) {
      const token = randomBytes(32).toString('base64url');
      db.prepare('DELETE FROM tokens WHERE username = ? AND kind = ?').run(username, kind);
      db.prepare('INSERT INTO tokens (token_hash, kind, username, expires_at) VALUES (?, ?, ?, ?)').run(hashToken(token), kind, username, Date.now() + ttlMs);
      return token;
    },
    /** Returns the token's row if it is valid for this kind, without using it up. */
    peekToken(token, kind) {
      const row = db.prepare('SELECT * FROM tokens WHERE token_hash = ?').get(hashToken(String(token ?? '')));
      return row && row.kind === kind && !row.used_at && row.expires_at > Date.now() ? row : null;
    },
    /** Marks the token used. Returns its row, or null if it was invalid, expired or already used. */
    useToken(token, kind) {
      const row = this.peekToken(token, kind);
      if (!row) return null;
      const used = db.prepare('UPDATE tokens SET used_at = ? WHERE token_hash = ? AND used_at IS NULL').run(Date.now(), row.token_hash).changes;
      return used ? row : null;
    },
    setPassword(username, password, { mustChange = false } = {}) {
      return db.prepare('UPDATE users SET pw_hash = ?, must_change_password = ?, invite_pending = 0 WHERE username = ?')
        .run(hashPassword(password), mustChange ? 1 : 0, username).changes;
    },
    setTotp(username, { secret, enabled, lastStep = 0 }) {
      db.prepare('UPDATE users SET totp_secret = ?, totp_enabled = ?, totp_last_step = ? WHERE username = ?')
        .run(secret, enabled ? 1 : 0, lastStep, username);
    },
    getUser(username) {
      return db.prepare('SELECT * FROM users WHERE username = ?').get(username);
    },
    listUsers(clinicId) {
      return db.prepare(`SELECT username, email, display_name, role, created_at, totp_enabled, must_change_password, invite_pending, last_login_at
                         FROM users WHERE clinic_id = ? ORDER BY username`).all(clinicId);
    },
    deleteUser(clinicId, username) {
      return db.prepare('DELETE FROM users WHERE clinic_id = ? AND username = ?').run(clinicId, username).changes;
    },
    adminCount(clinicId) {
      return db.prepare("SELECT COUNT(*) AS n FROM users WHERE clinic_id = ? AND role = 'admin'").get(clinicId).n;
    },
    userCount() {
      return db.prepare('SELECT COUNT(*) AS n FROM users').get().n;
    },

    // --- sessions (only a hash of the cookie token is stored)
    createSession(token, username, at = Date.now(), { mfaVerified = false } = {}) {
      db.prepare('INSERT INTO sessions (token_hash, username, created_at, last_seen, mfa_verified) VALUES (?, ?, ?, ?, ?)')
        .run(hashToken(token), username, at, at, mfaVerified ? 1 : 0);
    },
    getSession(token) {
      return db.prepare('SELECT username, created_at, last_seen, mfa_verified FROM sessions WHERE token_hash = ?').get(hashToken(token));
    },
    markSessionMfa(token) {
      db.prepare('UPDATE sessions SET mfa_verified = 1 WHERE token_hash = ?').run(hashToken(token));
    },

    // --- signups waiting for the email link (double opt-in)
    createPendingSignup(email, data, ttlMs) {
      const token = randomBytes(32).toString('base64url');
      db.prepare('DELETE FROM pending_signups WHERE email = ? OR expires_at < ?').run(email, Date.now());
      db.prepare('INSERT INTO pending_signups (token_hash, email, data, expires_at) VALUES (?, ?, ?, ?)')
        .run(hashToken(token), email, JSON.stringify(data), Date.now() + ttlMs);
      return token;
    },
    /** Returns and removes a pending signup, or null if the link is invalid or expired. */
    takePendingSignup(token) {
      const h = hashToken(String(token ?? ''));
      const row = db.prepare('SELECT * FROM pending_signups WHERE token_hash = ?').get(h);
      if (!row) return null;
      db.prepare('DELETE FROM pending_signups WHERE token_hash = ?').run(h);
      return row.expires_at > Date.now() ? { email: row.email, ...JSON.parse(row.data) } : null;
    },
    touchSession(token, at = Date.now()) {
      db.prepare('UPDATE sessions SET last_seen = ? WHERE token_hash = ?').run(at, hashToken(token));
    },
    deleteSession(token) {
      db.prepare('DELETE FROM sessions WHERE token_hash = ?').run(hashToken(token));
    },
    /** Invitations never accepted within 14 days are removed, so the email can be used elsewhere. */
    purgeStaleInvites() {
      const cutoff = new Date(Date.now() - 14 * 86_400_000).toISOString();
      return db.prepare('DELETE FROM users WHERE invite_pending = 1 AND created_at < ?').run(cutoff).changes;
    },
    countAuditSince(clinicId, actions, sinceIso) {
      return db.prepare(`SELECT COUNT(*) AS n FROM audit_log WHERE clinic_id = ? AND at >= ? AND action IN (${actions.map(() => '?').join(',')})`)
        .get(clinicId, sinceIso, ...actions).n;
    },
    purgeTokens() {
      return db.prepare('DELETE FROM tokens WHERE expires_at < ?').run(Date.now() - 86_400_000).changes;
    },
    deleteUserSessions(username, exceptToken = null) {
      db.prepare('DELETE FROM sessions WHERE username = ? AND token_hash != ?').run(username, exceptToken ? hashToken(exceptToken) : '');
    },
    purgeSessions(olderThan) {
      return db.prepare('DELETE FROM sessions WHERE last_seen < ?').run(olderThan).changes;
    },

    // --- requests
    createRequest(clinicId, r, actor, at = now()) {
      const ref = newRef();
      const info = db
        .prepare(
          `INSERT INTO requests (clinic_id, ref, cpt_code, service, payer, plan_type, icd10, urgency, justification, redactions,
             status, created_by, created_at, updated_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?)`
        )
        .run(clinicId, ref, r.cpt_code, r.service || null, r.payer, r.plan_type, r.icd10 || null, r.urgency, r.justification,
          JSON.stringify(r.redactions || {}), actor, at, at);
      const id = Number(info.lastInsertRowid);
      db.prepare("INSERT INTO status_events (request_id, from_status, to_status, actor, at) VALUES (?, NULL, 'pending', ?, ?)").run(id, actor, at);
      return this.getRequest(clinicId, id);
    },
    getRequest(clinicId, id) {
      return parse(db.prepare(`SELECT *, ${STATUS_AT} FROM requests WHERE clinic_id = ? AND id = ?`).get(clinicId, id));
    },
    getEvents(id) {
      return db.prepare('SELECT from_status, to_status, reason, note, kind, has_prev, reversed, actor, at FROM status_events WHERE request_id = ? ORDER BY id').all(id);
    },
    /** before: { createdAt, id } of the last row already shown, so new requests never shift the pages. */
    listRequests(clinicId, { status, q, open, limit = 50, offset = 0, before = null } = {}) {
      const { sql, args } = listWhere(clinicId, { status, q, open });
      const cursor = before ? ' AND (created_at < ? OR (created_at = ? AND id < ?))' : '';
      const cursorArgs = before ? [before.createdAt, before.createdAt, before.id] : [];
      return db.prepare(
        `SELECT id, ref, cpt_code, service, payer, plan_type, icd10, urgency, status, denial_reason,
                created_at, updated_at, decided_at, ${STATUS_AT}
         FROM requests WHERE ${sql}${cursor} ORDER BY created_at DESC, id DESC LIMIT ? OFFSET ?`
      ).all(...args, ...cursorArgs, limit, before ? 0 : offset);
    },
    countRequests(clinicId, filter = {}) {
      const { sql, args } = listWhere(clinicId, filter);
      return db.prepare(`SELECT COUNT(*) AS n FROM requests WHERE ${sql}`).get(...args).n;
    },
    statusCounts(clinicId, { q } = {}) {
      const counts = Object.fromEntries(STATUSES.map((s) => [s, 0]));
      const { sql, args } = listWhere(clinicId, { q });
      for (const row of db.prepare(`SELECT status, COUNT(*) AS n FROM requests WHERE ${sql} GROUP BY status`).all(...args)) counts[row.status] = row.n;
      return counts;
    },
    /** kind: 'letter' (the original request) or 'appeal'. */
    /** checklist: the staff-only "before sending" notes; leave undefined to keep the current ones (staff edits). */
    setDraft(id, { draft, source, note, checklist }, kind = 'letter') {
      const prefix = kind === 'appeal' ? 'appeal' : 'draft';
      const textCol = kind === 'appeal' ? 'appeal_draft' : 'draft';
      db.prepare(`UPDATE requests SET ${textCol} = ?, ${prefix}_source = ?, ${prefix}_note = ?, updated_at = ? WHERE id = ?`)
        .run(draft, source, note || null, now(), id);
      if (checklist !== undefined) db.prepare(`UPDATE requests SET ${prefix}_checklist = ? WHERE id = ?`).run(checklist, id);
    },
    setStatus(clinicId, id, to, { note = null, reason = null, actor, at = now() }) {
      const row = this.getRequest(clinicId, id);
      // Checked here, synchronously, so two people clicking at once cannot record an impossible change.
      if (!row || !TRANSITIONS[row.status].includes(to)) throw new StoreError(`A ${row?.status ?? 'missing'} request cannot be marked ${to}.`);
      const decided = to === 'approved' || to === 'denied' ? at : null;
      db.prepare('UPDATE requests SET status = ?, decided_at = ?, denial_reason = ?, updated_at = ? WHERE id = ?')
        .run(to, decided, to === 'denied' ? reason : row.denial_reason, at, id);
      db.prepare(
        `INSERT INTO status_events (request_id, from_status, to_status, reason, note, kind, prev_denial_reason, prev_decided_at, has_prev, actor, at)
         VALUES (?, ?, ?, ?, ?, 'change', ?, ?, 1, ?, ?)`
      ).run(id, row.status, to, to === 'denied' ? reason : null, note, row.denial_reason, row.decided_at, actor, at);
    },
    /** Reverses the most recent status change. History is kept: a correction event is appended. */
    undoLastStatus(clinicId, id, { note, actor, at = now() }) {
      const row = this.getRequest(clinicId, id);
      const last = db.prepare('SELECT * FROM status_events WHERE request_id = ? ORDER BY id DESC LIMIT 1').get(id);
      if (!last?.from_status) throw new StoreError('There is no status change to correct.');
      if (last.kind === 'correction') throw new StoreError('The last change was already a correction. Set the right status instead.');
      if (!last.has_prev) throw new StoreError('This change was made before corrections were available, so it cannot be undone. Set the right status instead.');
      db.prepare('UPDATE requests SET status = ?, decided_at = ?, denial_reason = ?, updated_at = ? WHERE id = ?')
        .run(last.from_status, last.prev_decided_at, last.prev_denial_reason, at, id);
      db.prepare('UPDATE status_events SET reversed = 1 WHERE id = ?').run(last.id);
      db.prepare(
        `INSERT INTO status_events (request_id, from_status, to_status, note, kind, prev_denial_reason, prev_decided_at, actor, at)
         VALUES (?, ?, ?, ?, 'correction', ?, ?, ?, ?)`
      ).run(id, row.status, last.from_status, note, row.denial_reason, row.decided_at, actor, at);
    },
    countCreatedSince(clinicId, sinceIso) {
      return db.prepare('SELECT COUNT(*) AS n FROM requests WHERE clinic_id = ? AND created_at >= ?').get(clinicId, sinceIso).n;
    },
    /** Everything a clinic has stored, for its own records or when it leaves. */
    exportClinic(clinicId) {
      const requests = db.prepare('SELECT * FROM requests WHERE clinic_id = ? ORDER BY created_at').all(clinicId).map((r) => {
        const { clinic_id, ...rest } = parse(r);
        return { ...rest, events: this.getEvents(r.id) };
      });
      const clinic = db.prepare('SELECT * FROM clinics WHERE id = ?').get(clinicId);
      return {
        settings: {
          requireTwoFactor: Boolean(clinic.require_mfa),
          followUpDays: { standard: clinic.followup_standard, expedited: clinic.followup_expedited, appealed: clinic.followup_appeal },
          protectedPhrases: JSON.parse(clinic.deid_allow || '[]'),
          termsAcceptedAt: clinic.terms_accepted_at,
          termsAcceptedBy: clinic.terms_accepted_by,
        },
        requests,
        providers: this.listProviders(clinicId),
        activityLog: db.prepare('SELECT at, actor, action, ref, detail FROM audit_log WHERE clinic_id = ? ORDER BY id').all(clinicId),
      };
    },
    requestsSince(clinicId, sinceIso) {
      return db.prepare('SELECT cpt_code, payer, status, denial_reason, created_at, decided_at FROM requests WHERE clinic_id = ? AND created_at >= ?')
        .all(clinicId, sinceIso);
    },
    openRequests(clinicId) {
      return db.prepare(`SELECT status, urgency, created_at, ${STATUS_AT} FROM requests WHERE clinic_id = ? AND status IN ('pending', 'appealed')`).all(clinicId);
    },

    // --- audit (metadata only; never request content)
    audit(clinicId, actor, action, ref = null, detail = null) {
      db.prepare('INSERT INTO audit_log (clinic_id, at, actor, action, ref, detail) VALUES (?, ?, ?, ?, ?, ?)').run(clinicId, now(), actor, action, ref, detail);
    },
    /** Newest first. beforeId pages back through older entries. */
    auditLog(clinicId, limit = 200, beforeId = null) {
      limit = Math.min(limit, 1_000_000);
      return db.prepare(`SELECT id, at, actor, action, ref, detail FROM audit_log WHERE clinic_id = ?${beforeId ? ' AND id < ?' : ''} ORDER BY id DESC LIMIT ?`)
        .all(clinicId, ...(beforeId ? [beforeId] : []), limit);
    },
    /** AI drafts made today by every clinic on a free trial, for the trial-wide cap. */
    aiDraftsForTrialsSince(sinceIso) {
      return db.prepare(
        `SELECT COUNT(*) AS n FROM audit_log WHERE action IN ('draft_generated', 'appeal_generated') AND at >= ? AND detail = 'source=ai'
           AND clinic_id IN (SELECT id FROM clinics WHERE sub_status = 'trialing')`
      ).get(sinceIso).n;
    },
    aiDraftsSince(clinicId, sinceIso) {
      return db.prepare(
        "SELECT COUNT(*) AS n FROM audit_log WHERE clinic_id = ? AND at >= ? AND action IN ('draft_generated', 'appeal_generated') AND detail = 'source=ai'"
      ).get(clinicId, sinceIso).n;
    },

    // --- operator readiness checklist: what the people running the service have confirmed, and when
    listAttestations() {
      return db.prepare('SELECT key, done_at, done_by, note FROM attestations').all();
    },
    setAttestation(key, by, note = null) {
      db.prepare(
        `INSERT INTO attestations (key, done_at, done_by, note) VALUES (?, ?, ?, ?)
         ON CONFLICT(key) DO UPDATE SET done_at = excluded.done_at, done_by = excluded.done_by, note = excluded.note`
      ).run(key, now(), by, note);
    },
    clearAttestation(key) {
      db.prepare('DELETE FROM attestations WHERE key = ?').run(key);
    },
  };
}
