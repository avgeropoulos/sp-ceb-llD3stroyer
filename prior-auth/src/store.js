// SQLite persistence. Everything stored here has already been de-identified.

import { DatabaseSync } from 'node:sqlite';
import { randomBytes, scryptSync, timingSafeEqual } from 'node:crypto';

export const STATUSES = ['pending', 'approved', 'denied', 'appealed'];
export const TRANSITIONS = {
  pending: ['approved', 'denied'],
  denied: ['appealed'],
  appealed: ['approved', 'denied'],
  approved: [],
};

const SCHEMA = `
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  pw_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'staff',
  created_at TEXT NOT NULL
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
CREATE INDEX IF NOT EXISTS idx_requests_created ON requests(created_at);
CREATE INDEX IF NOT EXISTS idx_requests_status ON requests(status);
CREATE TABLE IF NOT EXISTS status_events (
  id INTEGER PRIMARY KEY,
  request_id INTEGER NOT NULL REFERENCES requests(id) ON DELETE CASCADE,
  from_status TEXT,
  to_status TEXT NOT NULL,
  note TEXT,
  actor TEXT NOT NULL,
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
`;

const REF_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I

export function hashPassword(password) {
  const salt = randomBytes(16);
  const hash = scryptSync(password, salt, 64);
  return `scrypt$${salt.toString('hex')}$${hash.toString('hex')}`;
}

export function verifyPassword(password, stored) {
  const [scheme, saltHex, hashHex] = String(stored).split('$');
  if (scheme !== 'scrypt' || !saltHex || !hashHex) return false;
  const expected = Buffer.from(hashHex, 'hex');
  const actual = scryptSync(password, Buffer.from(saltHex, 'hex'), expected.length);
  return timingSafeEqual(actual, expected);
}

export function openStore(file = ':memory:') {
  const db = new DatabaseSync(file);
  db.exec('PRAGMA foreign_keys = ON;');
  if (file !== ':memory:') db.exec('PRAGMA journal_mode = WAL;');
  db.exec(SCHEMA);

  // Additive migrations for databases created by earlier versions.
  const addColumn = (table, column, type) => {
    const existing = db.prepare(`PRAGMA table_info(${table})`).all().map((c) => c.name);
    if (!existing.includes(column)) db.exec(`ALTER TABLE ${table} ADD COLUMN ${column} ${type}`);
  };
  for (const col of ['denial_reason', 'appeal_draft', 'appeal_source', 'appeal_note']) addColumn('requests', col, 'TEXT');

  const STATUS_AT = '(SELECT MAX(at) FROM status_events WHERE request_id = requests.id) AS status_at';

  const now = () => new Date().toISOString();

  function newRef() {
    for (;;) {
      const bytes = randomBytes(6);
      const ref = 'PA-' + [...bytes].map((b) => REF_ALPHABET[b % REF_ALPHABET.length]).join('');
      if (!db.prepare('SELECT 1 FROM requests WHERE ref = ?').get(ref)) return ref;
    }
  }

  const parse = (row) => row && { ...row, redactions: JSON.parse(row.redactions || '{}') };

  return {
    db,

    // --- users
    addUser(username, password, role = 'staff') {
      db.prepare('INSERT INTO users (username, pw_hash, role, created_at) VALUES (?, ?, ?, ?)').run(
        username,
        hashPassword(password),
        role,
        now()
      );
    },
    setPassword(username, password) {
      return db.prepare('UPDATE users SET pw_hash = ? WHERE username = ?').run(hashPassword(password), username).changes;
    },
    getUser(username) {
      return db.prepare('SELECT * FROM users WHERE username = ?').get(username);
    },
    listUsers() {
      return db.prepare('SELECT username, role, created_at FROM users ORDER BY username').all();
    },
    deleteUser(username) {
      return db.prepare('DELETE FROM users WHERE username = ?').run(username).changes;
    },
    userCount() {
      return db.prepare('SELECT COUNT(*) AS n FROM users').get().n;
    },

    // --- requests
    createRequest(r, actor, at = now()) {
      const ref = newRef();
      const info = db
        .prepare(
          `INSERT INTO requests (ref, cpt_code, service, payer, plan_type, icd10, urgency, justification, redactions,
             status, created_by, created_at, updated_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?, ?)`
        )
        .run(ref, r.cpt_code, r.service || null, r.payer, r.plan_type, r.icd10 || null, r.urgency, r.justification,
          JSON.stringify(r.redactions || {}), actor, at, at);
      const id = Number(info.lastInsertRowid);
      db.prepare('INSERT INTO status_events (request_id, from_status, to_status, note, actor, at) VALUES (?, NULL, ?, NULL, ?, ?)')
        .run(id, 'pending', actor, at);
      return this.getRequest(id);
    },
    getRequest(id) {
      return parse(db.prepare(`SELECT *, ${STATUS_AT} FROM requests WHERE id = ?`).get(id));
    },
    getEvents(id) {
      return db.prepare('SELECT from_status, to_status, note, actor, at FROM status_events WHERE request_id = ? ORDER BY id').all(id);
    },
    listRequests({ status, q } = {}) {
      const where = [];
      const args = [];
      if (status) {
        where.push('status = ?');
        args.push(status);
      }
      if (q) {
        where.push('(ref LIKE ? OR cpt_code LIKE ? OR payer LIKE ?)');
        const like = `%${q.replace(/[%_]/g, '')}%`;
        args.push(like, like, like);
      }
      const sql = `SELECT id, ref, cpt_code, service, payer, plan_type, icd10, urgency, status, denial_reason,
                          created_at, updated_at, decided_at, ${STATUS_AT}
                   FROM requests ${where.length ? 'WHERE ' + where.join(' AND ') : ''}
                   ORDER BY created_at DESC LIMIT 2000`;
      return db.prepare(sql).all(...args);
    },
    statusCounts() {
      const counts = Object.fromEntries(STATUSES.map((s) => [s, 0]));
      for (const row of db.prepare('SELECT status, COUNT(*) AS n FROM requests GROUP BY status').all()) counts[row.status] = row.n;
      return counts;
    },
    /** kind: 'letter' (the original request) or 'appeal'. */
    setDraft(id, { draft, source, note }, kind = 'letter') {
      const prefix = kind === 'appeal' ? 'appeal' : 'draft';
      const textCol = kind === 'appeal' ? 'appeal_draft' : 'draft';
      db.prepare(`UPDATE requests SET ${textCol} = ?, ${prefix}_source = ?, ${prefix}_note = ?, updated_at = ? WHERE id = ?`)
        .run(draft, source, note || null, now(), id);
    },
    setStatus(id, to, note, actor, at = now(), reason = null) {
      const row = this.getRequest(id);
      const decided = to === 'approved' || to === 'denied' ? at : null;
      db.prepare('UPDATE requests SET status = ?, decided_at = ?, updated_at = ? WHERE id = ?').run(to, decided, at, id);
      if (to === 'denied') db.prepare('UPDATE requests SET denial_reason = ? WHERE id = ?').run(reason, id);
      const eventNote = [to === 'denied' ? reason : null, note].filter(Boolean).join(' - ') || null;
      db.prepare('INSERT INTO status_events (request_id, from_status, to_status, note, actor, at) VALUES (?, ?, ?, ?, ?, ?)')
        .run(id, row.status, to, eventNote, actor, at);
    },
    requestsSince(sinceIso) {
      return db.prepare('SELECT cpt_code, payer, status, denial_reason, created_at, decided_at FROM requests WHERE created_at >= ?').all(sinceIso);
    },
    openRequests() {
      return db.prepare(`SELECT status, urgency, created_at, ${STATUS_AT} FROM requests WHERE status IN ('pending', 'appealed')`).all();
    },

    // --- audit (metadata only; never request content)
    audit(actor, action, ref = null, detail = null) {
      db.prepare('INSERT INTO audit_log (at, actor, action, ref, detail) VALUES (?, ?, ?, ?, ?)').run(now(), actor, action, ref, detail);
    },
    auditLog(limit = 200) {
      return db.prepare('SELECT at, actor, action, ref, detail FROM audit_log ORDER BY id DESC LIMIT ?').all(limit);
    },
  };
}
