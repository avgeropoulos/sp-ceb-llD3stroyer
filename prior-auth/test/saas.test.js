// Subscription product: signup, trials and plan limits, email links, billing webhooks, operator console.
// All data here is invented. No real patient data.

import test, { before, after } from 'node:test';
import assert from 'node:assert/strict';
import Stripe from 'stripe';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { createDeidentifier } from '../src/deid/index.js';
import { templateDraft, templateAppeal } from '../src/ai.js';
import { createBilling } from '../src/billing.js';
import { loadPlans } from '../src/plans.js';
import { codeAt } from '../src/totp.js';

const WEBHOOK_SECRET = 'whsec_test_secret';
const PASSWORD = 'a long enough passphrase';
const DAY = 86_400_000;

let server, base, store;
const outbox = [];
const mailer = { enabled: true, send: async (m) => (outbox.push(m), true) };
const drafter = {
  enabled: true,
  draft: async (r) => ({ draft: templateDraft(r), source: 'ai' }),
  appeal: async (r) => ({ draft: templateAppeal(r), source: 'ai' }),
};
const realBilling = createBilling({
  STRIPE_SECRET_KEY: 'sk_test_dummy',
  STRIPE_WEBHOOK_SECRET: WEBHOOK_SECRET,
  STRIPE_PRICE_STARTER: 'price_starter',
  STRIPE_PRICE_PRACTICE: 'price_practice',
  STRIPE_PRICE_GROUP: 'price_group',
});
const checkoutCalls = [];
const billing = {
  ...realBilling,
  createCheckout: async (args) => (checkoutCalls.push(args), 'https://checkout.stripe.test/session'),
  createPortal: async () => 'https://billing.stripe.test/portal',
};

function client() {
  let cookie = null;
  const call = async (method, path, body, headers = {}) => {
    const res = await fetch(base + path, {
      method,
      redirect: 'manual',
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}), ...headers },
      body: body === undefined ? undefined : typeof body === 'string' ? body : JSON.stringify(body),
    });
    const set = res.headers.get('set-cookie');
    if (set && /pa_session=[0-9a-f]{64}/.test(set)) cookie = set.split(';')[0];
    const text = await res.text();
    let parsed = text;
    try { parsed = JSON.parse(text); } catch { /* html or csv */ }
    return { status: res.status, body: parsed, headers: res.headers };
  };
  call.login = (username, password = PASSWORD, code) => call('POST', '/api/login', { username, password, code });
  call.forget = () => (cookie = null);
  return call;
}

const linkToken = (mail) => mail.text.match(/#\/(?:invite|reset|verify)\/([A-Za-z0-9_-]+)/)[1];
const intake = { cpt_code: '72148', payer: 'Aetna', plan_type: 'Commercial', icd10: 'M54.16', justification: 'Synthetic: 10 weeks of radicular pain after failed physical therapy.' };

function webhook(event) {
  const payload = JSON.stringify({ id: event.id, object: 'event', type: event.type, data: { object: event.object } });
  const signature = Stripe.webhooks.generateTestHeaderString({ payload, secret: WEBHOOK_SECRET });
  return fetch(base + '/webhooks/stripe', { method: 'POST', headers: { 'content-type': 'application/json', 'stripe-signature': signature }, body: payload });
}

before(async () => {
  store = openStore(':memory:');
  const app = createApp({
    store,
    deid: createDeidentifier({}),
    drafter,
    billing,
    mailer,
    config: { appUrl: 'https://app.example.test', plans: loadPlans({}), trialDays: 14, supportEmail: 'help@example.test' },
  });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
});
after(() => server.close());

test('landing page shows live plan prices; app and legal pages are served', async () => {
  const anon = client();
  const landing = await anon('GET', '/');
  assert.equal(landing.status, 200);
  assert.match(landing.body, /Start your 14-day free trial/);
  assert.match(landing.body, /\$249/);
  assert.doesNotMatch(landing.body, /<script/);
  assert.doesNotMatch(landing.body, /HIPAA compliant/i);
  assert.match((await anon('GET', '/app')).body, /<script type="module" src="\/app.js">/);
  assert.match((await anon('GET', '/legal/baa')).body, /placeholder/i);
  assert.equal((await anon('GET', '/legal/nope')).status, 404);
  const pub = (await anon('GET', '/api/public')).body;
  assert.equal(pub.trialDays, 14);
  assert.deepEqual(pub.plans.map((p) => p.key), ['starter', 'practice', 'group']);
});

let owner;
test('self-serve signup creates a trial clinic and signs the admin in', async () => {
  owner = client();
  const bad = await owner('POST', '/api/signup', { clinicName: 'x', email: 'nope', password: 'short' });
  assert.equal(bad.status, 400);
  assert.deepEqual(Object.keys(bad.body.fields).sort(), ['acceptTerms', 'clinicName', 'email', 'name', 'password']);

  const ok = await owner('POST', '/api/signup', { clinicName: 'Riverside Family Practice', name: 'Pat Admin', email: 'Owner@Example.test', password: PASSWORD, acceptTerms: true });
  assert.equal(ok.status, 201);
  const session = (await owner('GET', '/api/session')).body;
  assert.equal(session.user.username, 'owner@example.test');
  assert.equal(session.user.role, 'admin');
  assert.equal(session.user.emailVerified, false);
  assert.equal(session.access.status, 'trialing');
  assert.equal(session.access.mode, 'full');
  assert.equal(session.access.trialDaysLeft, 14);
  assert.deepEqual(session.onboarding, { providers: false, team: false, mfa: false, firstRequest: false, plan: false });
  const clinic = store.getClinic(store.getUser('owner@example.test').clinic_id);
  assert.equal(clinic.terms_accepted_by, 'owner@example.test');

  // Confirmation email, then the link confirms the address once.
  const verify = outbox.find((m) => m.to === 'owner@example.test' && /Confirm/.test(m.subject));
  assert.ok(verify);
  assert.match(verify.text, /^https:\/\/app\.example\.test\/app#\/verify\//m);
  const token = linkToken(verify);
  assert.equal((await owner('POST', '/api/email/verify', { token })).status, 200);
  assert.equal((await owner('POST', '/api/email/verify', { token })).status, 400);
  assert.equal((await owner('GET', '/api/session')).body.user.emailVerified, true);

  assert.equal((await client()('POST', '/api/signup', { clinicName: 'Dup', name: 'Dup', email: 'owner@example.test', password: PASSWORD, acceptTerms: true })).status, 409);
});

test('sign in with email address, case-insensitively', async () => {
  const c = client();
  assert.equal((await c.login('OWNER@example.test')).status, 200);
  assert.equal((await c('GET', '/api/session')).body.clinic.name, 'Riverside Family Practice');
});

test('invite by email: the invitee sets a password from the link and is signed in', async () => {
  const before = outbox.length;
  const res = await owner('POST', '/api/users', { username: 'Nurse@Example.test', role: 'staff', name: 'Sam Nurse' });
  assert.equal(res.status, 201);
  assert.equal(res.body.invited, true);
  assert.equal(res.body.password, undefined);
  const invite = outbox.slice(before).find((m) => m.to === 'nurse@example.test');
  assert.match(invite.subject, /Riverside Family Practice/);
  assert.match(invite.text, /Pat Admin has invited you/);

  // Cannot sign in before accepting.
  assert.equal((await client().login('nurse@example.test', 'anything at all here')).status, 401);
  const token = linkToken(invite);
  const anon = client();
  const check = await anon('POST', '/api/tokens/check', { kind: 'invite', token });
  assert.deepEqual(check.body, { valid: true, username: 'nurse@example.test', clinicName: 'Riverside Family Practice' });
  assert.equal((await anon('POST', '/api/invite/accept', { token, password: 'short' })).status, 400);
  assert.equal((await anon('POST', '/api/invite/accept', { token, password: PASSWORD })).status, 200);
  assert.equal((await anon('GET', '/api/session')).body.user.role, 'staff');
  assert.equal((await client()('POST', '/api/invite/accept', { token, password: PASSWORD })).status, 400);
  const listed = (await owner('GET', '/api/users')).body;
  assert.equal(listed.users.find((u) => u.username === 'nurse@example.test').invitePending, false);
  assert.equal(listed.seats, 2);
});

test('forgot password: a single-use link that signs out other sessions; unknown emails look the same', async () => {
  const nurse = client();
  await nurse.login('nurse@example.test');
  const anon = client();
  const before = outbox.length;
  assert.deepEqual((await anon('POST', '/api/password/forgot', { email: 'nobody@example.test' })).body, { ok: true, mailEnabled: true });
  assert.equal(outbox.length, before);
  assert.deepEqual((await anon('POST', '/api/password/forgot', { email: 'nurse@example.test' })).body, { ok: true, mailEnabled: true });
  const reset = outbox.at(-1);
  assert.equal(reset.to, 'nurse@example.test');
  const token = linkToken(reset);
  assert.equal((await anon('POST', '/api/password/reset', { token, password: 'brand new passphrase' })).status, 200);
  assert.equal((await anon('POST', '/api/password/reset', { token, password: 'another new passphrase' })).status, 400);
  assert.equal((await nurse('GET', '/api/session')).status, 401, 'existing sessions end');
  assert.equal((await client().login('nurse@example.test', 'brand new passphrase')).status, 200);
});

test('a clinic always keeps at least one admin', async () => {
  assert.equal((await owner('PUT', '/api/users/owner@example.test/role', { role: 'staff' })).status, 400);
  assert.equal((await owner('PUT', '/api/users/nurse@example.test/role', { role: 'admin' })).status, 200);
  assert.equal((await owner('PUT', '/api/users/owner@example.test/role', { role: 'staff' })).status, 200);
  const nurse = client();
  await nurse.login('nurse@example.test', 'brand new passphrase');
  assert.equal((await nurse('PUT', '/api/users/owner@example.test/role', { role: 'admin' })).status, 200);
});

test('per-clinic follow-up reminders', async () => {
  const res = await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice', followUp: { standard: 5, expedited: 2, appealed: 21 } });
  assert.deepEqual(res.body.followUp, { standard: 5, expedited: 2, appealed: 21 });
  assert.equal((await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice', followUp: { standard: 0, expedited: 2, appealed: 21 } })).status, 400);
  // Saving other settings without followUp keeps the custom values.
  assert.deepEqual((await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice' })).body.followUp, { standard: 5, expedited: 2, appealed: 21 });
});

test('plan limits: requests per month and staff seats', async () => {
  const clinicId = store.getUser('owner@example.test').clinic_id;
  store.updateSubscription(clinicId, { plan: 'starter' });
  const limits = loadPlans({}).starter;
  // Fill the month's allowance directly, then the next request is refused with a clear message.
  for (let i = 0; i < limits.requestsPerMonth; i++) store.createRequest(clinicId, { ...intake, urgency: 'standard', redactions: {} }, 'owner@example.test');
  const over = await owner('POST', '/api/requests', intake);
  assert.equal(over.status, 402);
  assert.equal(over.body.limit, 'requests');
  assert.match(over.body.error, /Starter plan includes 100 requests a month/);

  await owner('POST', '/api/users', { username: 'third.person', role: 'staff' });
  const seat = await owner('POST', '/api/users', { username: 'fourth.person', role: 'staff' });
  assert.equal(seat.status, 402);
  assert.equal(seat.body.limit, 'seats');
  const usage = (await owner('GET', '/api/billing')).body.usage;
  assert.equal(usage.seats, 3);
  assert.equal(usage.seatLimit, 3);
  assert.equal(usage.requestsThisMonth, 100);
  store.updateSubscription(clinicId, { plan: 'practice' });
});

test('when the trial ends the clinic is read-only but can still view and export', async () => {
  const clinicId = store.getUser('owner@example.test').clinic_id;
  store.updateSubscription(clinicId, { trialEndsAt: new Date(Date.now() - DAY).toISOString() });
  const session = (await owner('GET', '/api/session')).body;
  assert.equal(session.access.mode, 'readonly');
  assert.equal(session.access.reason, 'trial_ended');
  const blocked = await owner('POST', '/api/requests', intake);
  assert.equal(blocked.status, 402);
  assert.equal(blocked.body.readonly, 'trial_ended');
  const someId = (await owner('GET', '/api/requests?limit=1')).body.requests[0].id;
  assert.equal((await owner('POST', `/api/requests/${someId}/status`, { status: 'approved' })).status, 402);
  assert.equal((await owner('POST', `/api/requests/${someId}/draft`)).status, 402);
  assert.equal((await owner('GET', `/api/requests/${someId}`)).status, 200);
  assert.equal((await owner('GET', '/api/requests.csv')).status, 200);
  const full = await owner('GET', '/api/export.json');
  assert.equal(full.status, 200);
  assert.equal(full.body.requests.length, 100);
  assert.ok(full.body.requests[0].events.length >= 1);
  assert.ok(!JSON.stringify(full.body).includes('pw_hash'));
  assert.ok(!JSON.stringify(full.body).includes('scrypt$'));
});

test('checkout and the billing portal', async () => {
  const res = await owner('POST', '/api/billing/checkout', { plan: 'practice' });
  assert.deepEqual(res.body, { url: 'https://checkout.stripe.test/session' });
  assert.equal(checkoutCalls.at(-1).plan, 'practice');
  assert.equal(checkoutCalls.at(-1).email, 'owner@example.test');
  assert.equal((await owner('POST', '/api/billing/checkout', { plan: 'platinum' })).status, 400);
  assert.equal((await owner('POST', '/api/billing/portal')).status, 400, 'no customer yet');
  const nurse = client();
  await nurse.login('nurse@example.test', 'brand new passphrase');
  await owner('PUT', '/api/users/nurse@example.test/role', { role: 'staff' });
  assert.equal((await nurse('POST', '/api/billing/checkout', { plan: 'practice' })).status, 403, 'admins only');
});

test('Stripe webhooks: signature checked, applied once, keep the clinic in sync', async () => {
  const clinicId = store.getUser('owner@example.test').clinic_id;
  const bad = await fetch(base + '/webhooks/stripe', { method: 'POST', headers: { 'stripe-signature': 't=1,v1=bad' }, body: '{}' });
  assert.equal(bad.status, 400);

  const completed = { id: 'evt_1', type: 'checkout.session.completed', object: { object: 'checkout.session', mode: 'subscription', client_reference_id: String(clinicId), customer: 'cus_1', subscription: 'sub_1', metadata: { clinic_id: String(clinicId) } } };
  assert.equal((await webhook(completed)).status, 200);
  let clinic = store.getClinic(clinicId);
  assert.equal(clinic.sub_status, 'active');
  assert.equal(clinic.stripe_customer_id, 'cus_1');
  assert.equal((await owner('GET', '/api/session')).body.access.mode, 'full', 'writable again');

  const periodEnd = Math.floor(Date.now() / 1000) + 30 * 86400;
  const updated = { id: 'evt_2', type: 'customer.subscription.updated', object: { object: 'subscription', id: 'sub_1', customer: 'cus_1', status: 'active', metadata: { clinic_id: String(clinicId) }, items: { data: [{ price: { id: 'price_group' }, current_period_end: periodEnd }] } } };
  await webhook(updated);
  clinic = store.getClinic(clinicId);
  assert.equal(clinic.plan, 'group');
  assert.equal(clinic.current_period_end, new Date(periodEnd * 1000).toISOString());

  // A replayed event is ignored, even if the clinic changed since.
  store.updateSubscription(clinicId, { plan: 'starter' });
  assert.equal((await (await webhook(updated)).json()).duplicate, true);
  assert.equal(store.getClinic(clinicId).plan, 'starter');
  store.updateSubscription(clinicId, { plan: 'group' });

  // A late cancellation of some other, older subscription does not cancel the current one.
  await webhook({ id: 'evt_3', type: 'customer.subscription.deleted', object: { object: 'subscription', id: 'sub_old', customer: 'cus_1', status: 'canceled', metadata: { clinic_id: String(clinicId) }, items: { data: [] } } });
  assert.equal(store.getClinic(clinicId).sub_status, 'active');

  await webhook({ id: 'evt_4', type: 'customer.subscription.updated', object: { object: 'subscription', id: 'sub_1', customer: 'cus_1', status: 'past_due', metadata: {}, items: { data: [{ price: { id: 'price_group' } }] } } });
  const pastDue = (await owner('GET', '/api/session')).body.access;
  assert.equal(pastDue.mode, 'full');
  assert.equal(pastDue.warning, 'past_due');

  assert.equal((await owner('POST', '/api/billing/checkout', { plan: 'starter' })).status, 409, 'already subscribed');
  assert.deepEqual((await owner('POST', '/api/billing/portal')).body, { url: 'https://billing.stripe.test/portal' });

  await webhook({ id: 'evt_5', type: 'customer.subscription.deleted', object: { object: 'subscription', id: 'sub_1', customer: 'cus_1', status: 'canceled', metadata: {}, items: { data: [] } } });
  assert.equal(store.getClinic(clinicId).sub_status, 'canceled');
  assert.equal((await owner('GET', '/api/session')).body.access.reason, 'canceled');

  const audit = (await owner('GET', '/api/audit')).body.entries;
  assert.ok(audit.some((e) => e.actor === 'billing' && e.action === 'subscription_started'));
});

test('operator console: hidden from customers, needs 2FA, shows metadata only', async () => {
  // A separate clinic for the vendor's own staff.
  const vendorClinic = store.createClinic('Vendor HQ');
  store.addUser(vendorClinic, 'ops@vendor.test', PASSWORD, 'admin', { email: 'ops@vendor.test' });
  const ops = client();
  await ops.login('ops@vendor.test');
  assert.equal((await ops('GET', '/api/operator/clinics')).status, 404, 'not an operator yet');
  store.setOperator('ops@vendor.test', true);
  assert.equal((await ops('GET', '/api/operator/clinics')).status, 403, 'needs two-factor');

  const setup = await ops('POST', '/api/mfa/setup', { password: PASSWORD });
  await ops('POST', '/api/mfa/enable', { code: codeAt(setup.body.secret, Math.floor(Date.now() / 30_000)) });
  const list = await ops('GET', '/api/operator/clinics');
  assert.equal(list.status, 200);
  assert.equal(list.body.totals.clinics, 1, 'the vendor clinic is not a customer');
  assert.equal(list.body.clinics.find((c) => c.name === 'Vendor HQ').internal, true);
  const riverside = list.body.clinics.find((c) => c.name === 'Riverside Family Practice');
  assert.equal(riverside.requests, 100);
  assert.equal(riverside.users, 3);
  assert.equal(riverside.sub_status, 'canceled');
  assert.ok(!JSON.stringify(list.body).includes('radicular'), 'no request content');
  assert.equal((await owner('GET', '/api/operator/clinics')).status, 404, 'customers cannot see it');

  // Extend a trial, and the customer's own audit log shows who did it.
  assert.equal((await ops('PUT', `/api/operator/clinics/${riverside.id}`, { extendTrialDays: 7 })).status, 200);
  const access = (await owner('GET', '/api/session')).body.access;
  assert.equal(access.status, 'trialing');
  assert.equal(access.trialDaysLeft, 7);
  assert.ok((await owner('GET', '/api/audit')).body.entries.some((e) => e.actor === 'operator:ops@vendor.test'));
  assert.equal((await ops('PUT', `/api/operator/clinics/${riverside.id}`, { plan: 'platinum' })).status, 400);

  // Deleting a clinic needs its exact name and removes everything.
  assert.equal((await ops('DELETE', `/api/operator/clinics/${riverside.id}`, { confirmName: 'riverside' })).status, 400);
  assert.equal((await ops('DELETE', `/api/operator/clinics/${vendorClinic}`, { confirmName: 'Vendor HQ' })).status, 400, 'not your own clinic');
  assert.equal((await ops('DELETE', `/api/operator/clinics/${riverside.id}`, { confirmName: 'Riverside Family Practice' })).status, 200);
  assert.equal(store.getUser('owner@example.test'), undefined);
  assert.equal(store.db.prepare('SELECT COUNT(*) AS n FROM requests').get().n, 0);
  assert.equal((await owner('GET', '/api/session')).status, 401);
});

test('signup can be turned off and the landing page replaced by the app', async () => {
  const app = createApp({ store: openStore(':memory:'), deid: createDeidentifier({}), drafter, config: { signupEnabled: false, landing: false } });
  const s = app.listen(0, '127.0.0.1');
  await new Promise((r) => s.once('listening', r));
  const url = `http://127.0.0.1:${s.address().port}`;
  const home = await fetch(url + '/', { redirect: 'manual' });
  assert.equal(home.status, 302);
  assert.equal(home.headers.get('location'), '/app');
  const signup = await fetch(url + '/api/signup', { method: 'POST', headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app' }, body: '{}' });
  assert.equal(signup.status, 404);
  const forgot = await fetch(url + '/api/password/forgot', { method: 'POST', headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app' }, body: '{"email":"a@b.test"}' });
  assert.equal((await forgot.json()).mailEnabled, false);
  s.close();
});
