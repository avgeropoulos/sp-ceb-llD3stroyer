import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';
import { templateDraft } from '../src/ai.js';

let server, base, cookie, store;
const sentToAi = [];

// Stub drafter: records exactly what would have been sent to the model.
const drafter = {
  enabled: true,
  async draft(request) {
    sentToAi.push(JSON.stringify(request));
    return { draft: templateDraft(request) + '\nContact Dr. Rivera at 555-010-2020.', source: 'ai' };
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
  const denied = await api('POST', `/api/requests/${id}/status`, { status: 'denied', note: 'Spoke with Mr. Lee at payer' });
  assert.equal(denied.body.status, 'denied');
  assert.equal(denied.body.events.at(-1).note, 'Spoke with [NAME] at payer');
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
