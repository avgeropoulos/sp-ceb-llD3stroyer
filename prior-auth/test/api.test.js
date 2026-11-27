import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';
import { templateDraft, templateAppeal } from '../src/ai.js';

let server, base, cookie, store;
const sentToAi = [];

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

async function api(method, path, body) {
  const res = await fetch(base + path, {
    method,
    headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: res.status, body: await res.json(), headers: res.headers };
}

const intake = {
  cpt_code: '72148',
  payer: 'Aetna',
  plan_type: 'Commercial',
  urgency: 'standard',
  icd10: 'M54.16',
  // Invented identifiers, to prove they are stripped.
  justification:
    'Patient Jane Doe, DOB 02/03/1960, MRN 4455667, has 10 weeks of lumbar radicular pain. Failed 6 weeks of PT and NSAIDs.',
};

before(async () => {
  store = openStore(':memory:');
  store.addUser('tester', 'correct horse battery', 'admin');
  const app = createApp({ store, deid: createDeidentifier({}), drafter });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
});
after(() => server.close());

test('API requires sign-in', async () => {
  assert.equal((await api('GET', '/api/requests')).status, 401);
  assert.equal((await api('POST', '/api/login', { username: 'tester', password: 'wrong' })).status, 401);
});

test('sign in', async () => {
  const res = await api('POST', '/api/login', { username: 'tester', password: 'correct horse battery' });
  assert.equal(res.status, 200);
  const set = res.headers.get('set-cookie');
  assert.match(set, /HttpOnly/);
  assert.match(set, /SameSite=Strict/);
  cookie = set.split(';')[0];
});

test('state-changing calls need the app header', async () => {
  const res = await fetch(base + '/api/requests', {
    method: 'POST',
    headers: { 'content-type': 'application/json', cookie },
    body: JSON.stringify(intake),
  });
  assert.equal(res.status, 403);
});

test('intake validates structured fields', async () => {
  const res = await api('POST', '/api/requests', { ...intake, cpt_code: '12', icd10: 'nope' });
  assert.equal(res.status, 400);
  assert.ok(res.body.fields.cpt_code);
  assert.ok(res.body.fields.icd10);
});

let id;
test('identifiers are stripped before storage and before the AI call', async () => {
  const created = await api('POST', '/api/requests', intake);
  assert.equal(created.status, 201);
  id = created.body.id;
  assert.match(created.body.ref, /^PA-[A-Z2-9]{6}$/);
  assert.equal(created.body.status, 'pending');
  assert.deepEqual(created.body.redactions, { NAME: 1, DOB: 1, ID: 1 });

  const drafted = await api('POST', `/api/requests/${id}/draft`);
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

test('status tracker enforces the workflow', async () => {
  assert.equal((await api('POST', `/api/requests/${id}/status`, { status: 'appealed' })).status, 409);
  assert.equal((await api('POST', `/api/requests/${id}/status`, { status: 'denied' })).status, 400);
  assert.equal((await api('POST', `/api/requests/${id}/appeal-draft`)).status, 409);
  const denied = await api('POST', `/api/requests/${id}/status`, { status: 'denied', reason: 'Medical necessity not met', note: 'Spoke with Mr. Lee at payer' });
  assert.equal(denied.body.status, 'denied');
  assert.equal(denied.body.events.at(-1).note, 'Medical necessity not met - Spoke with [NAME] at payer');
  assert.equal(denied.body.denial_reason, 'Medical necessity not met');

  const appeal = await api('POST', `/api/requests/${id}/appeal-draft`);
  assert.match(appeal.body.appeal_draft, /Appeals Department/);
  assert.match(appeal.body.appeal_draft, /Medical necessity not met/);
  assert.match(sentToAi.at(-1), /Spoke with \[NAME\] at payer/);
  const edited = await api('PUT', `/api/requests/${id}/appeal-draft`, { draft: 'Appeal for Jane Doe, see notes.' });
  assert.equal(edited.body.appeal_draft, 'Appeal for [NAME], see notes.');
  assert.equal(edited.body.removedFromEdit, 1);
  assert.ok(denied.body.decided_at);
  const appealed = await api('POST', `/api/requests/${id}/status`, { status: 'appealed' });
  assert.equal(appealed.body.status, 'appealed');
  assert.equal(appealed.body.decided_at, null);
  const approved = await api('POST', `/api/requests/${id}/status`, { status: 'approved' });
  assert.deepEqual(approved.body.nextStatuses, []);
  assert.equal(approved.body.events.length, 4);
});

test('list, filter and dashboard stats', async () => {
  await api('POST', '/api/requests', { ...intake, cpt_code: '73721', payer: 'Cigna' });
  const list = await api('GET', '/api/requests');
  assert.equal(list.body.requests.length, 2);
  assert.deepEqual(list.body.counts, { pending: 1, approved: 1, denied: 0, appealed: 0 });
  assert.equal((await api('GET', '/api/requests?status=pending')).body.requests.length, 1);
  assert.equal((await api('GET', '/api/requests?q=cigna')).body.requests.length, 1);

  const stats = (await api('GET', '/api/stats?range=30')).body;
  assert.equal(stats.total, 2);
  assert.equal(stats.approvalRate, 1);
  assert.equal(stats.openNow, 1);
  assert.equal(stats.series.length, 30);
  assert.equal(stats.series.at(-1).count, 2);
  assert.equal(stats.topPayers.length, 2);
});

test('audit log records actions without content', async () => {
  const audit = (await api('GET', '/api/audit')).body.entries;
  assert.ok(audit.some((e) => e.action === 'request_created' && e.detail === 'identifiers_removed=3'));
  assert.ok(!JSON.stringify(audit).includes('lumbar'));
});

test('follow-up flags overdue open requests', async () => {
  const old = new Date(Date.now() - 9 * 86_400_000).toISOString();
  store.db.prepare("UPDATE status_events SET at = ? WHERE request_id = (SELECT id FROM requests WHERE cpt_code = '73721')").run(old);
  const list = await api('GET', '/api/requests?followup=1');
  assert.equal(list.body.followUpCount, 1);
  assert.equal(list.body.requests.length, 1);
  assert.equal(list.body.requests[0].daysWaiting, 9);
  const stats = (await api('GET', '/api/stats?range=30')).body;
  assert.equal(stats.needFollowUp, 1);
  assert.deepEqual(stats.denialReasons.map((d) => [d.label, d.total]), [['Medical necessity not met', 1]]);
});

test('CSV export is de-identified and guarded against formula injection', async () => {
  store.db.prepare("UPDATE requests SET service = '=HYPERLINK(1)' WHERE cpt_code = '73721'").run();
  const res = await fetch(base + '/api/requests.csv', { headers: { cookie } });
  assert.equal(res.status, 200);
  assert.match(res.headers.get('content-type'), /text\/csv/);
  const csv = await res.text();
  const lines = csv.trim().split('\r\n');
  assert.equal(lines.length, 3);
  assert.match(lines[0], /^reference,cpt_code/);
  assert.ok(csv.includes("'=HYPERLINK(1)"));
  assert.ok(!csv.includes('lumbar'), 'export must not include justification text');
});

test('account and user administration', async () => {
  const made = await api('POST', '/api/users', { username: 'Front.Desk', role: 'staff' });
  assert.equal(made.status, 201);
  assert.equal(made.body.username, 'front.desk');
  assert.equal((await api('POST', '/api/users', { username: 'front.desk' })).status, 409);
  assert.equal((await api('DELETE', '/api/users/tester')).status, 400);

  // The new staff user can sign in but cannot reach admin endpoints.
  const adminCookie = cookie;
  cookie = null;
  const login = await api('POST', '/api/login', { username: 'front.desk', password: made.body.password });
  cookie = login.headers.get('set-cookie').split(';')[0];
  assert.equal((await api('GET', '/api/users')).status, 403);
  assert.equal((await api('GET', '/api/audit')).status, 403);
  assert.equal((await api('POST', '/api/password', { current: made.body.password, next: 'short' })).status, 400);
  assert.equal((await api('POST', '/api/password', { current: made.body.password, next: 'a much longer passphrase' })).status, 200);

  // Removing the user ends their session immediately.
  const staffCookie = cookie;
  cookie = adminCookie;
  assert.equal((await api('DELETE', '/api/users/front.desk')).status, 200);
  cookie = staffCookie;
  assert.equal((await api('GET', '/api/requests')).status, 401);
  cookie = adminCookie;
});
