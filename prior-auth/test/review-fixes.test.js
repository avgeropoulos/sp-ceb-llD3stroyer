// Regression tests for issues found in review. All data is synthetic.

import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';
import { templateDraft, templateAppeal } from '../src/ai.js';

const PASSWORD = 'a long enough passphrase';
let server, base, store, clinicId, admin;
let aiCalls = 0;
// A slow drafter, so parallel requests overlap.
const drafter = {
  enabled: true,
  draft: async (r) => { aiCalls++; await new Promise((res) => setTimeout(res, 150)); return { draft: templateDraft(r), source: 'ai' }; },
  appeal: async (r) => ({ draft: templateAppeal(r), source: 'ai' }),
};

function client() {
  let cookie = null;
  const call = async (method, path, body, headers = {}) => {
    const res = await fetch(base + path, {
      method,
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}), ...headers },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const set = res.headers.get('set-cookie');
    if (set && /pa_session=[0-9a-f]{64}/.test(set)) cookie = set.split(';')[0];
    const text = await res.text();
    let parsed = text;
    try { parsed = JSON.parse(text); } catch { /* csv */ }
    return { status: res.status, body: parsed };
  };
  call.login = (u, p = PASSWORD) => call('POST', '/api/login', { username: u, password: p });
  call.cookie = () => cookie;
  return call;
}
const intake = { confirmNoIdentifiers: true, cpt_code: '72148', payer: 'Aetna', plan_type: 'Commercial', urgency: 'standard', justification: 'Synthetic: ten weeks of radicular pain after failed therapy.' };

before(async () => {
  store = openStore(':memory:');
  clinicId = store.createClinic('Fixes Clinic');
  store.addUser(clinicId, 'boss', PASSWORD, 'admin');
  store.addUser(clinicId, 'helper', PASSWORD, 'staff');
  const app = createApp({ store, deid: createDeidentifier({}), drafter, config: { aiDailyLimit: 3 } });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
  admin = client();
  await admin.login('boss');
});
after(() => server.close());

test('admins cannot use the admin reset tools on their own account', async () => {
  assert.equal((await admin('POST', '/api/users/boss/reset')).status, 400);
  assert.equal((await admin('POST', '/api/users/boss/mfa-reset')).status, 400);
  assert.equal((await admin('GET', '/api/session')).status, 200, 'still signed in, no lockout');
  assert.equal((await admin('POST', '/api/users/helper/reset')).status, 200);
});

test('a malformed cookie from another app on the host does not break the API', async () => {
  const res = await fetch(base + '/api/session', { headers: { cookie: `other=%E0%A4%A; ${admin.cookie()}` } });
  assert.equal(res.status, 200);
});

test('two people changing the same request at once cannot record an impossible change', async () => {
  const r = (await admin('POST', '/api/requests', intake)).body;
  const results = await Promise.all([
    admin('POST', `/api/requests/${r.id}/status`, { status: 'denied', reason: 'Other', note: 'first' }),
    admin('POST', `/api/requests/${r.id}/status`, { status: 'denied', reason: 'Other', note: 'second' }),
  ]);
  assert.deepEqual(results.map((x) => x.status).sort(), [200, 409]);
  const events = (await admin('GET', `/api/requests/${r.id}`)).body.events;
  assert.equal(events.filter((e) => e.to_status === 'denied').length, 1);
});

test('parallel draft requests cannot exceed the daily AI limit', async () => {
  const ids = [];
  for (let i = 0; i < 5; i++) ids.push((await admin('POST', '/api/requests', intake)).body.id);
  aiCalls = 0;
  const drafts = await Promise.all(ids.map((id) => admin('POST', `/api/requests/${id}/draft`)));
  assert.equal(aiCalls, 3, 'limit is 3 per day');
  assert.equal(drafts.filter((d) => d.body.draft_source === 'ai').length, 3);
  assert.equal(drafts.filter((d) => d.body.draft_source === 'template').length, 2);
});

test('correcting a status does not restart the follow-up clock', async () => {
  const r = (await admin('POST', '/api/requests', intake)).body;
  const old = new Date(Date.now() - 10 * 86_400_000).toISOString();
  store.db.prepare('UPDATE status_events SET at = ? WHERE request_id = ?').run(old, r.id);
  await admin('POST', `/api/requests/${r.id}/status`, { status: 'approved' });
  const undone = (await admin('POST', `/api/requests/${r.id}/status/undo`, { note: 'wrong request' })).body;
  assert.equal(undone.status, 'pending');
  assert.equal(undone.daysWaiting, 10);
  assert.equal(undone.followUp, true);
});

test('changes recorded before corrections existed are not undone with blank values', async () => {
  const r = (await admin('POST', '/api/requests', intake)).body;
  await admin('POST', `/api/requests/${r.id}/status`, { status: 'denied', reason: 'Other' });
  store.db.prepare("UPDATE status_events SET has_prev = 0 WHERE request_id = ? AND to_status = 'denied'").run(r.id);
  const detail = (await admin('GET', `/api/requests/${r.id}`)).body;
  assert.equal(detail.canUndo, false);
  assert.equal((await admin('POST', `/api/requests/${r.id}/status/undo`, { note: 'try' })).status, 409);
  assert.equal((await admin('GET', `/api/requests/${r.id}`)).body.denial_reason, 'Other');
});

test('over-long text is refused with a clear message instead of being cut off', async () => {
  const long = await admin('POST', '/api/requests', { ...intake, justification: 'x'.repeat(2001) });
  assert.equal(long.status, 400);
  assert.match(long.body.fields.justification, /2,000 characters/);
  const r = (await admin('GET', '/api/requests?limit=1')).body.requests[0];
  assert.equal((await admin('PUT', `/api/requests/${r.id}/draft`, { draft: 'y'.repeat(12001) })).status, 400);
});

test('paging by cursor does not skip or repeat when new requests arrive', async () => {
  const first = (await admin('GET', '/api/requests?limit=3')).body;
  const last = first.requests.at(-1);
  await admin('POST', '/api/requests', intake); // arrives between pages
  const second = (await admin('GET', `/api/requests?limit=3&before=${encodeURIComponent(`${last.created_at}|${last.id}`)}`)).body;
  const seen = new Set(first.requests.map((r) => r.id));
  assert.ok(second.requests.every((r) => !seen.has(r.id)));
  assert.ok(second.requests.every((r) => r.created_at <= last.created_at));
});

test('a clinic can protect clinical phrases from de-identification', async () => {
  const bad = await admin('PUT', '/api/clinic', { name: 'Fixes Clinic', deidAllow: ['MRN 1234567'] });
  assert.equal(bad.status, 400);
  const ok = await admin('PUT', '/api/clinic', { name: 'Fixes Clinic', deidAllow: ['Hoffa fat pad', ' Hoffa  fat pad '] });
  assert.deepEqual(ok.body.deidAllow, ['Hoffa fat pad']);
  const created = (await admin('POST', '/api/requests', { ...intake, justification: 'Synthetic: MRI shows Hoffa fat pad edema after injury.' })).body;
  assert.match(created.justification, /Hoffa fat pad edema/);
});

test('search also finds the service description, and counts follow the search', async () => {
  await admin('POST', '/api/requests', { ...intake, cpt_code: '70553', service: 'MRI brain with contrast' });
  const res = (await admin('GET', '/api/requests?q=brain')).body;
  assert.equal(res.total, 1);
  assert.equal(Object.values(res.counts).reduce((a, b) => a + b, 0), 1);
});

test('turning on two-factor from the account page needs the password', async () => {
  assert.equal((await admin('POST', '/api/mfa/setup')).status, 400);
  assert.equal((await admin('POST', '/api/mfa/setup', { password: 'wrong password here' })).status, 400);
  const ok = await admin('POST', '/api/mfa/setup', { password: PASSWORD });
  assert.equal(ok.status, 200);
  assert.match(ok.body.qr, /^data:image\/png/);
});

test('wrong two-factor codes are limited per account', async () => {
  const { codeAt } = await import('../src/totp.js');
  store.addUser(clinicId, 'coder', PASSWORD, 'staff');
  const c = client();
  await c.login('coder');
  const setup = await c('POST', '/api/mfa/setup', { password: PASSWORD });
  await c('POST', '/api/mfa/enable', { code: codeAt(setup.body.secret, Math.floor(Date.now() / 30_000)) });
  const attempt = () => fetch(base + '/api/login', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app' },
    body: JSON.stringify({ username: 'coder', password: PASSWORD, code: '000000' }),
  }).then((r) => r.status);
  const statuses = [];
  for (let i = 0; i < 6; i++) statuses.push(await attempt());
  assert.deepEqual(statuses, [401, 401, 401, 401, 401, 429]);
});

test('resetting someone’s two-factor signs them out everywhere', async () => {
  const { codeAt } = await import('../src/totp.js');
  store.addUser(clinicId, 'phoneless', PASSWORD, 'staff');
  const c = client();
  await c.login('phoneless');
  const setup = await c('POST', '/api/mfa/setup', { password: PASSWORD });
  await c('POST', '/api/mfa/enable', { code: codeAt(setup.body.secret, Math.floor(Date.now() / 30_000)) });
  assert.equal((await admin('POST', '/api/users/phoneless/mfa-reset')).status, 200);
  assert.equal((await c('GET', '/api/session')).status, 401);
});

test('ICD-10 codes typed without the dot are accepted', async () => {
  const created = await admin('POST', '/api/requests', { ...intake, icd10: 'm5416, G4733' });
  assert.equal(created.status, 201);
  assert.equal(created.body.icd10, 'M54.16, G47.33');
});
