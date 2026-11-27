import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import path from 'node:path';
import { tmpdir } from 'node:os';
import { mkdtempSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';
import { templateDraft, templateAppeal } from '../src/ai.js';
import { codeAt, verifyCode, base32Encode } from '../src/totp.js';

// All data here is invented. No real patient data.
let server, base, store, clinicA, clinicB;
const sentToAi = [];
const PASSWORD = 'correct horse battery';

// Stub drafter: records exactly what would have been sent to the model.
const drafter = {
  enabled: true,
  async draft(request) {
    sentToAi.push(JSON.stringify(request));
    return { draft: templateDraft(request) + '\nContact Dr. Rivera at 555-010-2020.', source: 'ai' };
  },
  async appeal(request) {
    sentToAi.push(JSON.stringify(request));
    return { draft: templateAppeal(request), source: 'ai' };
  },
};

/** A signed-in (or anonymous) API client with its own cookie. */
function client() {
  let cookie = null;
  const call = async (method, path, body) => {
    const res = await fetch(base + path, {
      method,
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}) },
      body: body ? JSON.stringify(body) : undefined,
    });
    const text = await res.text();
    let parsed = text;
    try { parsed = JSON.parse(text); } catch { /* csv */ }
    return { status: res.status, body: parsed, headers: res.headers };
  };
  call.login = async (username, password = PASSWORD, code) => {
    const res = await call('POST', '/api/login', { username, password, code });
    if (res.status === 200) cookie = res.headers.get('set-cookie').split(';')[0];
    return res;
  };
  call.cookie = () => cookie;
  return call;
}

const intake = {
  confirmNoIdentifiers: true,
  cpt_code: '72148',
  payer: 'Aetna',
  plan_type: 'Commercial',
  urgency: 'standard',
  icd10: 'M54.16',
  // Invented identifiers, to prove they are stripped.
  justification:
    'Patient Jane Doe, DOB 02/03/1960, MRN 4455667, has 10 weeks of lumbar radicular pain. Failed 6 weeks of PT and NSAIDs.',
};

let admin; // clinic A admin
before(async () => {
  store = openStore(':memory:');
  clinicA = store.createClinic('Clinic A');
  clinicB = store.createClinic('Clinic B');
  store.addUser(clinicA, 'tester', PASSWORD, 'admin');
  store.addUser(clinicB, 'other', PASSWORD, 'admin');
  const app = createApp({ store, deid: createDeidentifier({}), drafter, config: { aiDailyLimit: 3 } });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
  admin = client();
});
after(() => server.close());

test('health check', async () => {
  const res = await fetch(base + '/healthz');
  assert.deepEqual(await res.json(), { ok: true });
});

test('API requires sign-in', async () => {
  const anon = client();
  assert.equal((await anon('GET', '/api/requests')).status, 401);
  assert.equal((await anon.login('tester', 'wrong')).status, 401);
});

test('sign in stores only a hash of the session token', async () => {
  const res = await admin.login('tester');
  assert.equal(res.status, 200);
  const set = res.headers.get('set-cookie');
  assert.match(set, /HttpOnly/);
  assert.match(set, /SameSite=Strict/);
  const token = admin.cookie().split('=')[1];
  const rows = store.db.prepare('SELECT token_hash FROM sessions').all();
  assert.equal(rows.length, 1);
  assert.notEqual(rows[0].token_hash, token);
});

test('state-changing calls need the app header', async () => {
  const res = await fetch(base + '/api/requests', {
    method: 'POST',
    headers: { 'content-type': 'application/json', cookie: admin.cookie() },
    body: JSON.stringify(intake),
  });
  assert.equal(res.status, 403);
});

test('intake validates structured fields', async () => {
  const res = await admin('POST', '/api/requests', { ...intake, cpt_code: '12', icd10: 'nope', confirmNoIdentifiers: false });
  assert.equal(res.status, 400);
  assert.ok(res.body.fields.confirmNoIdentifiers, 'staff must confirm there are no identifiers');
  assert.ok(res.body.fields.cpt_code);
  assert.ok(res.body.fields.icd10);
});

let id;
test('identifiers are stripped before storage and before the AI call', async () => {
  const created = await admin('POST', '/api/requests', intake);
  assert.equal(created.status, 201);
  id = created.body.id;
  assert.match(created.body.ref, /^PA-[A-Z2-9]{6}$/);
  assert.equal(created.body.status, 'pending');
  assert.deepEqual(created.body.redactions, { NAME: 1, DOB: 1, ID: 1 });
  assert.equal(created.body.clinic_id, undefined);

  const drafted = await admin('POST', `/api/requests/${id}/draft`);
  assert.equal(drafted.status, 200);

  const stored = JSON.stringify(store.db.prepare('SELECT * FROM requests').all());
  for (const secret of ['Jane', 'Doe', '02/03/1960', '4455667']) {
    assert.ok(!stored.includes(secret), `stored row leaked ${secret}`);
    assert.ok(!sentToAi.join('').includes(secret), `AI payload leaked ${secret}`);
  }
  // The model's own output is scrubbed too.
  assert.ok(!drafted.body.draft.includes('Rivera'));
  assert.ok(!drafted.body.draft.includes('555-010-2020'));
  assert.ok(drafted.body.draft.includes('[PATIENT NAME]'));
});

test('status tracker enforces the workflow, with appeals', async () => {
  const status = (body) => admin('POST', `/api/requests/${id}/status`, body);
  assert.equal((await status({ status: 'appealed' })).status, 409);
  assert.equal((await status({ status: 'denied' })).status, 400);
  assert.equal((await admin('POST', `/api/requests/${id}/appeal-draft`)).status, 409);

  const denied = await status({ status: 'denied', reason: 'Medical necessity not met', note: 'Spoke with Mr. Lee at payer' });
  assert.equal(denied.body.status, 'denied');
  assert.equal(denied.body.events.at(-1).reason, 'Medical necessity not met');
  assert.equal(denied.body.events.at(-1).note, 'Spoke with [NAME] at payer');
  assert.equal(denied.body.denial_reason, 'Medical necessity not met');
  assert.ok(denied.body.decided_at);

  const appeal = await admin('POST', `/api/requests/${id}/appeal-draft`);
  assert.match(appeal.body.appeal_draft, /Appeals Department/);
  assert.match(appeal.body.appeal_draft, /Medical necessity not met/);
  assert.match(sentToAi.at(-1), /Spoke with \[NAME\] at payer/);
  const edited = await admin('PUT', `/api/requests/${id}/appeal-draft`, { draft: 'Appeal for Jane Doe, see notes.' });
  assert.equal(edited.body.appeal_draft, 'Appeal for [NAME], see notes.');
  assert.equal(edited.body.removedFromEdit, 1);

  const appealed = await status({ status: 'appealed' });
  assert.equal(appealed.body.status, 'appealed');
  assert.equal(appealed.body.decided_at, null);
  const approved = await status({ status: 'approved' });
  assert.deepEqual(approved.body.nextStatuses, []);
  assert.equal(approved.body.events.length, 4);
});

test('a mistaken status can be corrected once, keeping the history', async () => {
  const undo = (note) => admin('POST', `/api/requests/${id}/status/undo`, { note });
  assert.equal((await undo('')).status, 400);
  const corrected = await undo('Clicked approved by mistake');
  assert.equal(corrected.status, 200);
  assert.equal(corrected.body.status, 'appealed');
  assert.equal(corrected.body.decided_at, null);
  assert.equal(corrected.body.denial_reason, 'Medical necessity not met');
  assert.equal(corrected.body.events.length, 5);
  assert.equal(corrected.body.events.at(-1).kind, 'correction');
  assert.equal(corrected.body.canUndo, false);
  assert.equal((await undo('again')).status, 409);
  await admin('POST', `/api/requests/${id}/status`, { status: 'approved' });
});

test('list, paging and dashboard stats', async () => {
  for (const cpt of ['73721', '73722', '73723']) await admin('POST', '/api/requests', { ...intake, cpt_code: cpt, payer: 'Cigna' });
  const page1 = (await admin('GET', '/api/requests?limit=2')).body;
  assert.equal(page1.total, 4);
  assert.equal(page1.requests.length, 2);
  const page2 = (await admin('GET', '/api/requests?limit=2&offset=2')).body;
  assert.equal(page2.requests.length, 2);
  assert.equal(new Set([...page1.requests, ...page2.requests].map((r) => r.id)).size, 4);
  assert.deepEqual(page1.counts, { pending: 3, approved: 1, denied: 0, appealed: 0 });
  assert.equal((await admin('GET', '/api/requests?status=approved')).body.total, 1);
  assert.equal((await admin('GET', '/api/requests?q=cigna')).body.total, 3);

  const stats = (await admin('GET', '/api/stats?range=30')).body;
  assert.equal(stats.total, 4);
  assert.equal(stats.approvalRate, 1);
  assert.equal(stats.openNow, 3);
  assert.equal(stats.series.length, 30);
  assert.equal(stats.series.at(-1).count, 4);
  assert.deepEqual(stats.denialReasons.map((d) => [d.label, d.total]), [['Medical necessity not met', 1]]);
});

test('dashboard days follow the viewer’s time zone', async () => {
  const { computeStats } = await import('../src/stats.js');
  const fake = { requestsSince: () => [{ created_at: '2026-03-10T02:30:00.000Z', status: 'pending', payer: 'X', cpt_code: '72148' }], statusCounts: () => ({ pending: 1, approved: 0, denied: 0, appealed: 0 }), openRequests: () => [] };
  const now = new Date('2026-03-12T15:00:00.000Z');
  const thresholds = { standard: 7, expedited: 3, appealed: 30 };
  // 02:30 UTC on the 10th is 9:30pm on the 9th in New York (UTC-5).
  const ny = computeStats(fake, 1, 30, thresholds, now, -300);
  assert.equal(ny.series.find((b) => b.count === 1).start, '2026-03-09');
  const utc = computeStats(fake, 1, 30, thresholds, now, 0);
  assert.equal(utc.series.find((b) => b.count === 1).start, '2026-03-10');
});

test('follow-up flags overdue open requests', async () => {
  const old = new Date(Date.now() - 9 * 86_400_000).toISOString();
  store.db.prepare("UPDATE status_events SET at = ? WHERE request_id = (SELECT id FROM requests WHERE cpt_code = '73721')").run(old);
  const list = (await admin('GET', '/api/requests?followup=1')).body;
  assert.equal(list.followUpCount, 1);
  assert.equal(list.total, 1);
  assert.equal(list.requests[0].daysWaiting, 9);
  assert.equal((await admin('GET', '/api/stats?range=30')).body.needFollowUp, 1);
});

test('CSV export is de-identified and guarded against formula injection', async () => {
  store.db.prepare("UPDATE requests SET service = '=HYPERLINK(1)' WHERE cpt_code = '73721'").run();
  const res = await admin('GET', '/api/requests.csv');
  assert.equal(res.status, 200);
  assert.match(res.headers.get('content-type'), /text\/csv/);
  const lines = res.body.trim().split('\r\n');
  assert.equal(lines.length, 5);
  assert.match(lines[0], /^reference,cpt_code/);
  assert.ok(res.body.includes("'=HYPERLINK(1)"));
  assert.ok(!res.body.includes('lumbar'), 'export must not include justification text');
});

test('per-clinic daily AI limit falls back to a template', async () => {
  // Limit is 3 in this test app; two AI drafts were generated above.
  const third = await admin('POST', `/api/requests/${id}/draft`);
  assert.equal(third.body.draft_source, 'ai');
  const calls = sentToAi.length;
  const fourth = await admin('POST', `/api/requests/${id}/draft`);
  assert.equal(fourth.body.draft_source, 'template');
  assert.match(fourth.body.draft_note, /limit/);
  assert.equal(sentToAi.length, calls, 'no AI call once the limit is reached');
});

test('clinics are isolated from each other', async () => {
  const other = client();
  await other.login('other');
  assert.equal((await other('GET', '/api/requests')).body.total, 0);
  assert.equal((await other('GET', `/api/requests/${id}`)).status, 404);
  assert.equal((await other('POST', `/api/requests/${id}/status`, { status: 'denied', reason: 'Other' })).status, 404);
  assert.equal((await other('PUT', `/api/requests/${id}/draft`, { draft: 'overwrite' })).status, 404);
  assert.equal((await other('GET', '/api/stats')).body.total, 0);
  assert.equal((await other('GET', '/api/requests.csv')).body.trim().split('\r\n').length, 1);
  assert.deepEqual((await other('GET', '/api/users')).body.users.map((u) => u.username), ['other']);
  assert.equal((await other('POST', '/api/users/tester/reset')).status, 404);
  assert.equal((await other('DELETE', '/api/users/tester')).status, 404);
  const audit = (await other('GET', '/api/audit')).body.entries;
  assert.ok(audit.every((e) => e.actor === 'other'));
  assert.equal((await other('GET', '/api/session')).body.clinic.name, 'Clinic B');
});

test('audit log records actions without content', async () => {
  const audit = (await admin('GET', '/api/audit')).body.entries;
  assert.ok(audit.some((e) => e.action === 'request_created' && e.detail === 'identifiers_removed=3 staff_confirmed_no_identifiers'));
  assert.ok(audit.some((e) => e.action === 'status_corrected'));
  assert.ok(!JSON.stringify(audit).includes('lumbar'));
});

test('new users must replace their temporary password; removal ends their sessions', async () => {
  const made = await admin('POST', '/api/users', { username: 'Front.Desk', role: 'staff' });
  assert.equal(made.status, 201);
  assert.equal(made.body.username, 'front.desk');
  assert.equal((await admin('POST', '/api/users', { username: 'front.desk' })).status, 409);
  assert.equal((await admin('DELETE', '/api/users/tester')).status, 400);

  const staff = client();
  await staff.login('front.desk', made.body.password);
  assert.equal((await staff('GET', '/api/session')).body.gate, 'password');
  const blocked = await staff('GET', '/api/requests');
  assert.equal(blocked.status, 403);
  assert.equal(blocked.body.gate, 'password');
  assert.equal((await staff('POST', '/api/password', { current: made.body.password, next: 'short' })).status, 400);
  assert.equal((await staff('POST', '/api/password', { current: made.body.password, next: 'a much longer passphrase' })).status, 200);
  assert.equal((await staff('GET', '/api/requests')).status, 200);
  assert.equal((await staff('GET', '/api/users')).status, 403);
  assert.equal((await staff('GET', '/api/audit')).status, 403);

  assert.equal((await admin('DELETE', '/api/users/front.desk')).status, 200);
  assert.equal((await staff('GET', '/api/requests')).status, 401);
});

test('TOTP matches the RFC 6238 reference vector and rejects replays', () => {
  const secret = base32Encode(Buffer.from('12345678901234567890'));
  assert.equal(codeAt(secret, Math.floor(59 / 30)), '287082');
  const now = 1_111_111_109_000;
  const step = verifyCode(secret, '081804', { now });
  assert.ok(step);
  assert.equal(verifyCode(secret, '081804', { now, lastStep: step }), null);
  assert.equal(verifyCode(secret, '000000', { now }), null);
});

test('two-factor sign-in, clinic-wide requirement, and reset', async () => {
  // An admin cannot require 2FA for everyone before setting up their own.
  assert.equal((await admin('PUT', '/api/clinic', { name: 'Clinic A', requireMfa: true })).status, 400);

  const setup = await admin('POST', '/api/mfa/setup', { password: PASSWORD });
  assert.match(setup.body.qr, /^data:image\/png;base64,/);
  const secret = setup.body.secret;
  const step = Math.floor(Date.now() / 30_000);
  assert.equal((await admin('POST', '/api/mfa/enable', { code: '000000' })).status, 400);
  assert.equal((await admin('POST', '/api/mfa/enable', { code: codeAt(secret, step) })).status, 200);

  // Password alone is no longer enough, and the enrolment code cannot be reused.
  const again = client();
  const noCode = await again.login('tester');
  assert.equal(noCode.status, 401);
  assert.equal(noCode.body.mfaRequired, true);
  assert.equal((await again.login('tester', PASSWORD, codeAt(secret, step))).status, 401);
  assert.equal((await again.login('tester', PASSWORD, codeAt(secret, step + 1))).status, 200);

  // Requiring 2FA gates everyone in the clinic who has not set it up.
  const updated = await admin('PUT', '/api/clinic', { name: 'Clinic A Renamed', requireMfa: true });
  assert.equal(updated.body.name, 'Clinic A Renamed');
  assert.equal((await admin('POST', '/api/mfa/disable', { password: PASSWORD })).status, 403);
  store.addUser(clinicA, 'nurse', PASSWORD, 'staff');
  const nurse = client();
  await nurse.login('nurse');
  assert.equal((await nurse('GET', '/api/session')).body.gate, 'mfa');
  assert.equal((await nurse('GET', '/api/requests')).status, 403);
  const nurseSetup = await nurse('POST', '/api/mfa/setup');
  assert.equal((await nurse('POST', '/api/mfa/enable', { code: codeAt(nurseSetup.body.secret, Math.floor(Date.now() / 30_000)) })).status, 200);
  assert.equal((await nurse('GET', '/api/requests')).status, 200);

  // Lost phone: an admin resets it and the user is gated again.
  assert.equal((await admin('POST', '/api/users/nurse/mfa-reset')).status, 200);
  assert.equal((await nurse('GET', '/api/session')).status, 401, 'signed out everywhere');
  await nurse.login('nurse');
  assert.equal((await nurse('GET', '/api/session')).body.gate, 'mfa');
});

test('providers are managed per clinic', async () => {
  assert.equal((await admin('POST', '/api/providers', { name: 'Dr. Test', npi: '123' })).status, 400);
  const added = await admin('POST', '/api/providers', { name: 'Dr. Test Provider', npi: '1234567893' });
  assert.equal(added.status, 201);
  assert.equal(added.body.providers.length, 1);
  const other = client();
  await other.login('other');
  assert.equal((await other('GET', '/api/session')).body.clinic.providers.length, 0);
  assert.equal((await other('DELETE', `/api/providers/${added.body.providers[0].id}`)).status, 404);
  assert.equal((await admin('DELETE', `/api/providers/${added.body.providers[0].id}`)).body.providers.length, 0);
});

test('sessions survive an app restart on the same database', async () => {
  const app2 = createApp({ store, deid: createDeidentifier({}), drafter });
  const server2 = app2.listen(0, '127.0.0.1');
  await new Promise((r) => server2.once('listening', r));
  const res = await fetch(`http://127.0.0.1:${server2.address().port}/api/session`, { headers: { cookie: admin.cookie() } });
  assert.equal(res.status, 200);
  server2.close();
});

test('databases from before multi-clinic support are migrated into one clinic', () => {
  const file = path.join(mkdtempSync(path.join(tmpdir(), 'pa-test-')), 'legacy.db');
  const old = new DatabaseSync(file);
  old.exec(`
    CREATE TABLE users (id INTEGER PRIMARY KEY, username TEXT NOT NULL UNIQUE, pw_hash TEXT NOT NULL, role TEXT NOT NULL DEFAULT 'staff', created_at TEXT NOT NULL);
    CREATE TABLE requests (id INTEGER PRIMARY KEY, ref TEXT NOT NULL UNIQUE, cpt_code TEXT NOT NULL, service TEXT, payer TEXT NOT NULL, plan_type TEXT NOT NULL,
      icd10 TEXT, urgency TEXT NOT NULL, justification TEXT NOT NULL, redactions TEXT NOT NULL DEFAULT '{}', draft TEXT, draft_source TEXT, draft_note TEXT,
      status TEXT NOT NULL DEFAULT 'pending', created_by TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, decided_at TEXT);
    CREATE TABLE status_events (id INTEGER PRIMARY KEY, request_id INTEGER NOT NULL, from_status TEXT, to_status TEXT NOT NULL, note TEXT, actor TEXT NOT NULL, at TEXT NOT NULL);
    CREATE TABLE audit_log (id INTEGER PRIMARY KEY, at TEXT NOT NULL, actor TEXT NOT NULL, action TEXT NOT NULL, ref TEXT, detail TEXT);
    INSERT INTO users (username, pw_hash, role, created_at) VALUES ('old', 'x', 'admin', '2026-01-01T00:00:00Z');
    INSERT INTO requests (ref, cpt_code, payer, plan_type, urgency, justification, created_by, created_at, updated_at)
      VALUES ('PA-LEGACY', '72148', 'Aetna', 'Commercial', 'standard', 'Synthetic legacy row for the migration test.', 'old', '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');
    INSERT INTO status_events (request_id, to_status, actor, at) VALUES (1, 'pending', 'old', '2026-01-01T00:00:00Z');
  `);
  old.close();

  const migrated = openStore(file);
  const clinics = migrated.listClinics();
  assert.equal(clinics.length, 1);
  assert.equal(migrated.getUser('old').clinic_id, clinics[0].id);
  assert.equal(migrated.countRequests(clinics[0].id), 1);
  assert.equal(migrated.getEvents(1)[0].kind, 'change');
  migrated.close();
});
