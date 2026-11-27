// Daily follow-up email and the activity-log export. All data is synthetic.

import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';

const PASSWORD = 'a long enough passphrase';
const outbox = [];
let server, base, store, clinicId, cookie;

const call = async (method, path, body) => {
  const res = await fetch(base + path, {
    method,
    headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}) },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const set = res.headers.get('set-cookie');
  if (set && /pa_session=[0-9a-f]{64}/.test(set)) cookie = set.split(';')[0];
  const text = await res.text();
  try { return { status: res.status, body: JSON.parse(text) }; } catch { return { status: res.status, body: text }; }
};

before(async () => {
  store = openStore(':memory:');
  clinicId = store.createClinic('Digest Clinic');
  store.addUser(clinicId, 'admin@digest.test', PASSWORD, 'admin', { email: 'admin@digest.test' });
  store.addUser(clinicId, 'nomail', PASSWORD, 'staff');
  const app = createApp({
    store,
    deid: createDeidentifier({}),
    drafter: { enabled: false },
    mailer: { enabled: true, send: async (m) => (outbox.push(m), true) },
    config: { appUrl: 'https://app.example.test' },
  });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
  await call('POST', '/api/login', { username: 'admin@digest.test', password: PASSWORD });
});
after(() => server.close());

test('people choose the daily follow-up email; it lists only references, insurers and days waiting', async () => {
  const intake = { confirmNoIdentifiers: true, cpt_code: '72148', payer: 'Aetna', plan_type: 'Commercial', urgency: 'standard', justification: 'Synthetic: radicular pain for ten weeks despite therapy.' };
  const overdue = (await call('POST', '/api/requests', intake)).body;
  await call('POST', '/api/requests', { ...intake, payer: 'Cigna' }); // recent, not overdue
  store.db.prepare('UPDATE status_events SET at = ? WHERE request_id = ?').run(new Date(Date.now() - 9 * 86_400_000).toISOString(), overdue.id);

  const sendDigests = server.listeners('request')[0].locals.sendDigests;
  assert.deepEqual(await sendDigests(), { sent: 0 }, 'nobody has opted in');

  assert.equal((await call('PUT', '/api/profile', { digest: true })).status, 200);
  assert.equal((await call('GET', '/api/session')).body.user.digest, true);
  assert.deepEqual(await sendDigests(), { sent: 1 });
  const mail = outbox.at(-1);
  assert.equal(mail.to, 'admin@digest.test');
  assert.match(mail.subject, /1 prior auth request needs follow-up at Digest Clinic/);
  assert.match(mail.text, new RegExp(`${overdue.ref}  Aetna  waiting 9 days`));
  assert.doesNotMatch(mail.text, /radicular|Cigna/);
  assert.match(mail.text, /https:\/\/app\.example\.test\/app#\/tracker/);

  assert.deepEqual(await sendDigests(), { sent: 0 }, 'at most one a day');
  const tomorrow = new Date(Date.now() + 86_400_000);
  assert.deepEqual(await sendDigests(tomorrow), { sent: 1 });
});

test('someone without an email address cannot turn the digest on', async () => {
  const saved = cookie;
  cookie = null;
  await call('POST', '/api/login', { username: 'nomail', password: PASSWORD });
  // Temporary-password gate does not apply: this user was created directly.
  assert.equal((await call('PUT', '/api/profile', { digest: true })).status, 400);
  cookie = saved;
});

test('admins can download the full activity log as CSV', async () => {
  const res = await call('GET', '/api/audit.csv');
  assert.equal(res.status, 200);
  const lines = res.body.trim().split('\r\n');
  assert.equal(lines[0], 'time_utc,user,action,request,detail');
  assert.ok(lines.some((l) => l.includes(',request_created,')));
  assert.ok(!res.body.includes('radicular'));
});
