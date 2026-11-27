// Subscription product: signup, trials and plan limits, email links, billing, operator console.
// Stripe is replaced by an in-memory fake that holds subscription state, because the app fetches the
// current state from Stripe on every webhook. Webhook signatures are real Stripe signatures.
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
const PRICES = { starter: 'price_starter', practice: 'price_practice', group: 'price_group' };

let server, base, store;
const outbox = [];
const mailer = { enabled: true, send: async (m) => (outbox.push(m), true) };
const drafter = {
  enabled: true,
  draft: async (r) => ({ draft: templateDraft(r), source: 'ai' }),
  appeal: async (r) => ({ draft: templateAppeal(r), source: 'ai' }),
};

// ---- fake Stripe: subscriptions live here; webhooks only say "this one changed"
const fake = { subs: new Map(), customers: 0, sessions: 0, canceled: [], checkouts: [] };
const fakeSub = (id, { customer, clinicId, status = 'active', plan = 'practice', created = Date.now() }) => {
  fake.subs.set(id, { id, customerId: customer, clinicId, status, plan, amountCents: { starter: 9900, practice: 24900, group: 59900 }[plan], created: new Date(created).toISOString(), currentPeriodEnd: new Date(Date.now() + 30 * DAY).toISOString() });
};
const realBilling = createBilling({
  STRIPE_SECRET_KEY: 'sk_test_dummy',
  STRIPE_WEBHOOK_SECRET: WEBHOOK_SECRET,
  STRIPE_PRICE_STARTER: PRICES.starter,
  STRIPE_PRICE_PRACTICE: PRICES.practice,
  STRIPE_PRICE_GROUP: PRICES.group,
});
const billing = {
  enabled: true,
  availablePlans: realBilling.availablePlans,
  parseWebhook: realBilling.parseWebhook,
  ensureCustomer: async ({ clinic }) => clinic.stripe_customer_id ?? `cus_${++fake.customers}`,
  liveSubscriptions: async (customerId) => [...fake.subs.values()].filter((s) => s.customerId === customerId && ['active', 'trialing', 'past_due'].includes(s.status)),
  fetchSubscription: async (id) => {
    const s = fake.subs.get(id);
    if (!s) throw new Error('no such subscription');
    return { ...s };
  },
  cancelSubscription: async (id) => {
    fake.canceled.push(id);
    fake.subs.get(id).status = 'canceled';
  },
  createCheckout: async (args) => {
    fake.checkouts.push(args);
    await new Promise((r) => setTimeout(r, 30));
    return { id: `cs_${++fake.sessions}`, url: 'https://checkout.stripe.test/session' };
  },
  createPortal: async () => 'https://billing.stripe.test/portal',
};

let eventN = 0;
function webhook(type, subscriptionId, extra = {}) {
  const object = type === 'checkout.session.completed'
    ? { object: 'checkout.session', mode: 'subscription', subscription: subscriptionId, customer: fake.subs.get(subscriptionId)?.customerId, metadata: {}, ...extra }
    : { object: 'subscription', id: subscriptionId, customer: fake.subs.get(subscriptionId)?.customerId, metadata: {}, ...extra };
  const payload = JSON.stringify({ id: extra.eventId ?? `evt_${++eventN}`, object: 'event', type, data: { object } });
  const signature = Stripe.webhooks.generateTestHeaderString({ payload, secret: WEBHOOK_SECRET });
  return fetch(base + '/webhooks/stripe', { method: 'POST', headers: { 'content-type': 'application/json', 'stripe-signature': signature }, body: payload });
}

function client() {
  let cookie = null;
  const call = async (method, path, body) => {
    const res = await fetch(base + path, {
      method,
      redirect: 'manual',
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    const set = res.headers.get('set-cookie');
    if (set && /pa_session=[0-9a-f]{64}/.test(set)) cookie = set.split(';')[0];
    const text = await res.text();
    let parsed = text;
    try { parsed = JSON.parse(text); } catch { /* html or csv */ }
    return { status: res.status, body: parsed, headers: res.headers };
  };
  call.login = (username, password = PASSWORD, code) => call('POST', '/api/login', { username, password, code });
  return call;
}

const linkToken = (mail) => mail.text.match(/#\/(?:invite|reset|verify|confirm)\/([A-Za-z0-9_-]+)/)[1];
const intake = { confirmNoIdentifiers: true, cpt_code: '72148', payer: 'Aetna', plan_type: 'Commercial', urgency: 'standard', icd10: 'M54.16', justification: 'Synthetic: 10 weeks of radicular pain after failed physical therapy.' };

/** Signs a clinic up through the email-confirmed flow and returns its signed-in admin. */
async function signUp(clinicName, email) {
  const c = client();
  const res = await c('POST', '/api/signup', { clinicName, name: 'Pat Admin', email, password: PASSWORD, acceptTerms: true });
  assert.equal(res.status, 202, JSON.stringify(res.body));
  const mail = outbox.findLast((m) => m.to === email);
  assert.equal((await c('POST', '/api/signup/confirm', { token: linkToken(mail) })).status, 201);
  c.clinicId = store.getUser(email).clinic_id;
  return c;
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
  assert.deepEqual((await anon('GET', '/api/public')).body.plans.map((p) => p.key), ['starter', 'practice', 'group']);
});

let owner;
test('signup waits for the email to be confirmed before creating anything', async () => {
  const c = client();
  const bad = await c('POST', '/api/signup', { clinicName: 'x', email: 'nope', password: 'short' });
  assert.equal(bad.status, 400);
  assert.deepEqual(Object.keys(bad.body.fields).sort(), ['acceptTerms', 'clinicName', 'email', 'name', 'password']);
  assert.equal((await c('POST', '/api/signup', { clinicName: 'Visit www.example.com', name: 'Pat', email: 'a@b.test', password: PASSWORD, acceptTerms: true })).status, 400, 'no web addresses in names');

  const res = await c('POST', '/api/signup', { clinicName: 'Riverside Family Practice', name: 'Pat Admin', email: 'Owner@Example.test', password: PASSWORD, acceptTerms: true });
  assert.equal(res.status, 202);
  assert.deepEqual(res.body, { pending: true, email: 'owner@example.test' });
  assert.equal(store.getUser('owner@example.test'), undefined, 'nothing created yet');
  assert.equal((await c('GET', '/api/session')).status, 401, 'not signed in yet');
  assert.equal(store.listClinics().length, 0);

  const mail = outbox.at(-1);
  assert.equal(mail.to, 'owner@example.test');
  assert.match(mail.text, /“Riverside Family Practice”/);
  const token = linkToken(mail);
  assert.equal((await c('POST', '/api/signup/confirm', { token })).status, 201);
  assert.equal((await c('POST', '/api/signup/confirm', { token })).status, 400, 'single use');
  owner = c;
  const session = (await c('GET', '/api/session')).body;
  assert.equal(session.user.username, 'owner@example.test');
  assert.equal(session.user.emailVerified, true);
  assert.equal(session.access.status, 'trialing');
  assert.equal(session.access.trialDaysLeft, 14);
  const clinic = store.getClinic(store.getUser('owner@example.test').clinic_id);
  assert.equal(clinic.terms_accepted_by, 'owner@example.test');
  assert.equal((await client()('POST', '/api/signup', { clinicName: 'Dup', name: 'Dup', email: 'owner@example.test', password: PASSWORD, acceptTerms: true })).status, 409);
});

test('mistakes on the signup form do not lock a clinic out', async () => {
  const c = client();
  for (let i = 0; i < 6; i++) assert.equal((await c('POST', '/api/signup', { clinicName: 'Typo Clinic', name: 'Pat', email: 'typo@example.test', password: 'short', acceptTerms: true })).status, 400);
  assert.equal((await c('POST', '/api/signup', { clinicName: 'Typo Clinic', name: 'Pat', email: 'typo@example.test', password: PASSWORD, acceptTerms: true })).status, 202);
});

test('sign in with email address, case-insensitively', async () => {
  const c = client();
  assert.equal((await c.login('OWNER@example.test')).status, 200);
  assert.equal((await c('GET', '/api/session')).body.clinic.name, 'Riverside Family Practice');
});

test('invite by email: limited, needs a confirmed sender, and the invitee joins from the link', async () => {
  const before = outbox.length;
  const res = await owner('POST', '/api/users', { username: 'Nurse@Example.test', role: 'staff', name: 'Sam Nurse' });
  assert.equal(res.status, 201);
  assert.equal(res.body.invited, true);
  const invite = outbox.slice(before).find((m) => m.to === 'nurse@example.test');
  assert.match(invite.subject, /“Riverside Family Practice”/);
  assert.match(invite.text, /“Pat Admin” has invited you/);
  assert.equal((await owner('POST', '/api/users/nurse@example.test/invite')).status, 429, 'no immediate re-send');

  // An email with a pending invitation is told so at signup.
  const signup = await client()('POST', '/api/signup', { clinicName: 'Elsewhere', name: 'Sam', email: 'nurse@example.test', password: PASSWORD, acceptTerms: true });
  assert.equal(signup.status, 409);
  assert.match(signup.body.error, /pending invitation/);

  assert.equal((await client().login('nurse@example.test', 'anything at all here')).status, 401);
  const token = linkToken(invite);
  const anon = client();
  assert.deepEqual((await anon('POST', '/api/tokens/check', { kind: 'invite', token })).body, { valid: true, username: 'nurse@example.test', clinicName: 'Riverside Family Practice' });
  assert.equal((await anon('POST', '/api/invite/accept', { token, password: PASSWORD })).status, 200);
  assert.equal((await anon('GET', '/api/session')).body.user.role, 'staff');
  assert.equal((await client()('POST', '/api/invite/accept', { token, password: PASSWORD })).status, 400);
});

test('an admin who has not confirmed their email cannot send invitations', async () => {
  const clinicId = store.createClinic('Unconfirmed Clinic', { status: 'trialing', trialEndsAt: new Date(Date.now() + DAY).toISOString() });
  store.addUser(clinicId, 'unconfirmed@example.test', PASSWORD, 'admin', { email: 'unconfirmed@example.test' });
  const c = client();
  await c.login('unconfirmed@example.test');
  const res = await c('POST', '/api/users', { username: 'friend@example.test' });
  assert.equal(res.status, 403);
  assert.match(res.body.error, /Confirm your own email/);
});

test('forgot password: a single-use link that signs out other sessions; unknown emails look the same', async () => {
  const nurse = client();
  await nurse.login('nurse@example.test');
  const anon = client();
  const before = outbox.length;
  assert.deepEqual((await anon('POST', '/api/password/forgot', { email: 'nobody@example.test' })).body, { ok: true, mailEnabled: true });
  assert.equal(outbox.length, before);
  await anon('POST', '/api/password/forgot', { email: 'nurse@example.test' });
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
  assert.equal((await owner('PUT', '/api/users/nurse@example.test/role', { role: 'staff' })).status, 200);
});

test('per-clinic follow-up reminders', async () => {
  const res = await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice', followUp: { standard: 5, expedited: 2, appealed: 21 } });
  assert.deepEqual(res.body.followUp, { standard: 5, expedited: 2, appealed: 21 });
  assert.equal((await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice', followUp: { standard: 0, expedited: 2, appealed: 21 } })).status, 400);
  assert.deepEqual((await owner('PUT', '/api/clinic', { name: 'Riverside Family Practice' })).body.followUp, { standard: 5, expedited: 2, appealed: 21 });
});

test('trials have smaller AI and request allowances than paid plans', async () => {
  const usage = (await owner('GET', '/api/billing')).body.usage;
  assert.equal(usage.aiLimit, 30);
  assert.equal(usage.requestLimit, 150);
  assert.equal(usage.seatLimit, 10);
});

test('plan limits: monthly requests, seats, and staying within seats after a downgrade', async () => {
  const clinicId = store.getUser('owner@example.test').clinic_id;
  store.updateSubscription(clinicId, { status: 'active', plan: 'starter' });
  for (let i = 0; i < 100; i++) store.createRequest(clinicId, { ...intake, redactions: {} }, 'owner@example.test');
  const over = await owner('POST', '/api/requests', intake);
  assert.equal(over.status, 402);
  assert.match(over.body.error, /Starter plan includes 100 requests a month/);

  store.db.prepare('DELETE FROM status_events WHERE request_id IN (SELECT id FROM requests WHERE clinic_id = ?)').run(clinicId);
  store.db.prepare('DELETE FROM requests WHERE clinic_id = ?').run(clinicId);
  await owner('POST', '/api/users', { username: 'third.person', role: 'staff' });
  const seat = await owner('POST', '/api/users', { username: 'fourth.person', role: 'staff' });
  assert.equal(seat.status, 402);
  assert.equal(seat.body.limit, 'seats');

  // Back on Practice they add more people, then move down to Starter: writes pause until they fit.
  store.updateSubscription(clinicId, { plan: 'practice' });
  await owner('POST', '/api/users', { username: 'fourth.person', role: 'staff' });
  store.updateSubscription(clinicId, { plan: 'starter' });
  const blocked = await owner('POST', '/api/requests', intake);
  assert.equal(blocked.status, 402);
  assert.equal(blocked.body.limit, 'seats_over');
  assert.deepEqual((await owner('GET', '/api/session')).body.seatsOver, { seats: 4, limit: 3 });
  await owner('DELETE', '/api/users/fourth.person');
  assert.equal((await owner('POST', '/api/requests', intake)).status, 201);
  store.updateSubscription(clinicId, { status: 'trialing', plan: 'practice' });
});

test('when the trial ends the clinic is read-only but can still view and export everything', async () => {
  const clinicId = store.getUser('owner@example.test').clinic_id;
  store.updateSubscription(clinicId, { trialEndsAt: new Date(Date.now() - DAY).toISOString() });
  const session = (await owner('GET', '/api/session')).body;
  assert.equal(session.access.mode, 'readonly');
  assert.equal(session.access.reason, 'trial_ended');
  assert.equal((await owner('POST', '/api/requests', intake)).body.readonly, 'trial_ended');
  const someId = (await owner('GET', '/api/requests?limit=1')).body.requests[0].id;
  assert.equal((await owner('POST', `/api/requests/${someId}/status`, { status: 'approved' })).status, 402);
  assert.equal((await owner('GET', `/api/requests/${someId}`)).status, 200);
  const full = await owner('GET', '/api/export.json');
  assert.equal(full.status, 200);
  assert.ok(full.body.requests.length >= 1);
  assert.ok(full.body.activityLog.some((e) => e.action === 'clinic_signup'), 'activity log included');
  assert.deepEqual(full.body.settings.followUpDays, { standard: 5, expedited: 2, appealed: 21 });
  for (const secret of ['pw_hash', 'scrypt$', 'totp_secret', 'token_hash']) assert.ok(!JSON.stringify(full.body).includes(secret), secret);
});

test('checkout: one customer per clinic, keeps the rest of a trial, never two subscriptions', async () => {
  const c = await signUp('Checkout Clinic', 'pay@checkout.test');
  // Two clicks at once: only one checkout is prepared.
  const [a, b] = await Promise.all([c('POST', '/api/billing/checkout', { plan: 'practice' }), c('POST', '/api/billing/checkout', { plan: 'practice' })]);
  assert.deepEqual([a.status, b.status].sort(), [200, 409]);
  const args = fake.checkouts.at(-1);
  assert.equal(args.customerId, 'cus_1');
  assert.ok(args.trialEnd, 'the remaining trial is kept');
  assert.equal(store.getClinic(c.clinicId).stripe_customer_id, 'cus_1');

  // They pay, but the webhook is late: a second checkout is refused and the clinic is brought up to date.
  fakeSub('sub_A', { customer: 'cus_1', clinicId: c.clinicId, status: 'trialing', plan: 'practice' });
  const again = await c('POST', '/api/billing/checkout', { plan: 'group' });
  assert.equal(again.status, 409);
  const clinic = store.getClinic(c.clinicId);
  assert.equal(clinic.stripe_subscription_id, 'sub_A');
  assert.equal(clinic.sub_status, 'active');
  assert.equal((await c('GET', '/api/billing')).body.stripeTrialing, true);
  assert.deepEqual((await c('POST', '/api/billing/portal')).body, { url: 'https://billing.stripe.test/portal' });
});

test('webhooks apply Stripe’s current state, whatever order events arrive in', async () => {
  const c = await signUp('Webhook Clinic', 'hooks@clinic.test');
  const bad = await fetch(base + '/webhooks/stripe', { method: 'POST', headers: { 'stripe-signature': 't=1,v1=bad' }, body: '{}' });
  assert.equal(bad.status, 400);

  fakeSub('sub_W', { customer: 'cus_W', clinicId: c.clinicId, status: 'active', plan: 'group' });
  await webhook('checkout.session.completed', 'sub_W', { metadata: { clinic_id: String(c.clinicId) } });
  let clinic = store.getClinic(c.clinicId);
  assert.equal(clinic.sub_status, 'active');
  assert.equal(clinic.plan, 'group');
  assert.equal(clinic.amount_cents, 59900);

  // Canceled in Stripe; then a late retry of an older "past_due" event arrives. It cannot revive it.
  fake.subs.get('sub_W').status = 'canceled';
  await webhook('customer.subscription.deleted', 'sub_W');
  await webhook('customer.subscription.updated', 'sub_W');
  assert.equal(store.getClinic(c.clinicId).sub_status, 'canceled');
  assert.equal((await c('GET', '/api/session')).body.access.mode, 'readonly');

  // Resubscribing on a different plan adopts the new subscription and its plan.
  fakeSub('sub_W2', { customer: 'cus_W', clinicId: c.clinicId, status: 'active', plan: 'starter' });
  await webhook('customer.subscription.created', 'sub_W2');
  clinic = store.getClinic(c.clinicId);
  assert.equal(clinic.stripe_subscription_id, 'sub_W2');
  assert.equal(clinic.plan, 'starter');
  assert.equal(clinic.sub_status, 'active');

  // A second live subscription is flagged for the operator instead of silently replacing the first.
  fakeSub('sub_W3', { customer: 'cus_W', clinicId: c.clinicId, status: 'active', plan: 'group' });
  await webhook('customer.subscription.created', 'sub_W3');
  clinic = store.getClinic(c.clinicId);
  assert.equal(clinic.stripe_subscription_id, 'sub_W2');
  assert.equal(clinic.billing_alert, 'sub_W3');

  // A subscription whose customer does not match the clinic is ignored.
  fakeSub('sub_X', { customer: 'cus_someone_else', clinicId: c.clinicId, status: 'active', plan: 'group' });
  await webhook('customer.subscription.updated', 'sub_X');
  assert.equal(store.getClinic(c.clinicId).stripe_subscription_id, 'sub_W2');

  // The same event id is applied once.
  const first = await (await webhook('customer.subscription.updated', 'sub_W2', { eventId: 'evt_same' })).json();
  const second = await (await webhook('customer.subscription.updated', 'sub_W2', { eventId: 'evt_same' })).json();
  assert.equal(first.duplicate, undefined);
  assert.equal(second.duplicate, true);
});

test('operator console: protected, needs a two-factor sign-in, overrides survive webhooks, deletes cancel billing', async () => {
  const vendorClinic = store.createClinic('Vendor HQ');
  store.addUser(vendorClinic, 'ops@vendor.test', PASSWORD, 'admin', { email: 'ops@vendor.test', emailVerified: true });
  store.addUser(vendorClinic, 'sales@vendor.test', PASSWORD, 'admin', { email: 'sales@vendor.test', emailVerified: true });
  const ops = client();
  await ops.login('ops@vendor.test');
  assert.equal((await ops('GET', '/api/operator/clinics')).status, 404, 'not an operator yet');
  store.setOperator('ops@vendor.test', true);
  assert.equal((await ops('GET', '/api/operator/clinics')).status, 403, 'needs two-factor');

  // Another admin in the vendor clinic cannot take over the operator account.
  const sales = client();
  await sales.login('sales@vendor.test');
  assert.equal((await sales('POST', '/api/users/ops@vendor.test/reset')).status, 403);
  assert.equal((await sales('POST', '/api/users/ops@vendor.test/mfa-reset')).status, 403);
  assert.equal((await sales('PUT', '/api/users/ops@vendor.test/role', { role: 'staff' })).status, 403);
  assert.equal((await sales('DELETE', '/api/users/ops@vendor.test')).status, 403);

  const setup = await ops('POST', '/api/mfa/setup', { password: PASSWORD });
  const step = Math.floor(Date.now() / 30_000);
  await ops('POST', '/api/mfa/enable', { code: codeAt(setup.body.secret, step) });
  // The code was just used in this session, so the console opens.
  const list = await ops('GET', '/api/operator/clinics');
  assert.equal(list.status, 200);
  const hooks = list.body.clinics.find((c) => c.name === 'Webhook Clinic');
  assert.equal(hooks.stripeLive, true);
  assert.ok(list.body.totals.alerts >= 1);
  assert.equal(list.body.totals.mrr, 99, 'Starter at its real price; the card-on-file trial is not revenue yet');
  assert.equal(list.body.totals.cardOnFileTrials, 1);
  assert.ok(!JSON.stringify(list.body).includes('radicular'), 'no request content');

  // A session opened with the password alone does not get in, even with two-factor turned on.
  const passwordOnly = client();
  store.createSession('a'.repeat(64), 'ops@vendor.test');
  const res = await fetch(base + '/api/operator/clinics', { headers: { cookie: `pa_session=${'a'.repeat(64)}` } });
  assert.equal(res.status, 403);

  // Stripe-billed clinics: plan and status follow Stripe; pausing and free upgrades are kept separately.
  assert.equal((await ops('PUT', `/api/operator/clinics/${hooks.id}`, { extendTrialDays: 14 })).status, 409);
  assert.equal((await ops('PUT', `/api/operator/clinics/${hooks.id}`, { suspended: true, planOverride: 'group' })).status, 200);
  await webhook('customer.subscription.updated', 'sub_W2');
  const after = store.getClinic(hooks.id);
  assert.equal(after.suspended, 1, 'pause survives the next webhook');
  assert.equal(after.plan_override, 'group');
  await ops('PUT', `/api/operator/clinics/${hooks.id}`, { suspended: false });

  // Deleting cancels the Stripe subscription first, and the id is never reused.
  assert.equal((await ops('DELETE', `/api/operator/clinics/${hooks.id}`, { confirmName: 'nope' })).status, 400);
  assert.equal((await ops('DELETE', `/api/operator/clinics/${hooks.id}`, { confirmName: 'Webhook Clinic' })).status, 200);
  assert.ok(fake.canceled.includes('sub_W2'));
  const next = await signUp('Brand New Clinic', 'new@clinic.test');
  assert.notEqual(next.clinicId, hooks.id);
  // A late event for the deleted clinic's subscription does not land on anyone.
  fake.subs.get('sub_W2').status = 'active';
  await webhook('customer.subscription.updated', 'sub_W2');
  assert.equal(store.getClinic(next.clinicId).stripe_subscription_id, null);
  assert.equal((await ops('DELETE', `/api/operator/clinics/${vendorClinic}`, { confirmName: 'Vendor HQ' })).status, 400, 'not your own clinic');
  void passwordOnly;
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
  s.close();
});

test('without email, signup creates the clinic at once', async () => {
  const st = openStore(':memory:');
  const app = createApp({ store: st, deid: createDeidentifier({}), drafter, config: {} });
  const s = app.listen(0, '127.0.0.1');
  await new Promise((r) => s.once('listening', r));
  const res = await fetch(`http://127.0.0.1:${s.address().port}/api/signup`, {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app' },
    body: JSON.stringify({ clinicName: 'No Mail Clinic', name: 'Pat', email: 'nomail@clinic.test', password: PASSWORD, acceptTerms: true }),
  });
  assert.equal(res.status, 201);
  assert.ok(st.getUser('nomail@clinic.test'));
  s.close();
});
