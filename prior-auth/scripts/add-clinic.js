// Usage: npm run add-clinic -- "Clinic name" <admin-email-or-username> [--active [plan]]
//        npm run add-clinic -- --list
// Onboards a clinic: creates it with its first admin and prints a temporary password once.

import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { openStore } from '../src/store.js';
import { PLAN_KEYS, TRIAL_PLAN, trialDays } from '../src/plans.js';

const EMAIL_RE = /^[^\s@]{1,64}@[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,24}$/;
const validLogin = (s) => /^[a-z0-9._-]{3,32}$/.test(s) || (s.length <= 254 && EMAIL_RE.test(s));

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });
const store = openStore(dbPath);

const argv = process.argv.slice(2);
const activeFlag = argv.indexOf('--active');
const activePlan = activeFlag >= 0 ? (argv[activeFlag + 1] && !argv[activeFlag + 1].startsWith('--') ? argv.splice(activeFlag, 2)[1] : (argv.splice(activeFlag, 1), 'practice')) : null;
const [name, rawUser] = argv;
if (name === '--list') {
  for (const c of store.listClinics()) console.log(`${c.id}\t${c.name}\t${c.users} users\t${c.requests} requests`);
  process.exit(0);
}
const username = rawUser?.trim().toLowerCase();
if (!name || name.trim().length < 2 || !username || !validLogin(username)) {
  console.error('Usage: npm run add-clinic -- "Clinic name" <admin-email-or-username>');
  process.exit(1);
}
if (store.getUser(username) || store.emailInUse(username)) {
  console.error(`Username "${username}" is already taken.`);
  process.exit(1);
}
const password = randomBytes(12).toString('base64url');
if (activePlan && !PLAN_KEYS.includes(activePlan)) {
  console.error(`Unknown plan "${activePlan}". Plans: ${PLAN_KEYS.join(', ')}`);
  process.exit(1);
}
// A free trial by default. --active [plan] is for a clinic you invoice yourself, outside Stripe.
const clinicId = store.createClinic(name.trim().slice(0, 80), activePlan
  ? { plan: activePlan, status: 'active' }
  : { plan: TRIAL_PLAN, status: 'trialing', trialEndsAt: new Date(Date.now() + trialDays() * 86_400_000).toISOString() });
// The operator vouches for this address, so it counts as confirmed.
store.addUser(clinicId, username, password, 'admin', { mustChange: true, email: username.includes('@') ? username : null, emailVerified: username.includes('@') });
console.log(`Created clinic ${clinicId} "${name.trim()}" with admin "${username}" (${activePlan ? `active, ${activePlan} plan, invoiced outside Stripe` : `free trial, ${trialDays()} days`}).`);
console.log(`Temporary password (shown once): ${password}`);
