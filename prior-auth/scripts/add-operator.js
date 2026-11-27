// Usage: npm run add-operator -- <username-or-email> [--remove]
// Operators run the business: they can see every clinic's plan, status and usage counts, change plans,
// extend trials and delete clinics. They never see request content. They must turn on two-factor
// sign-in before the operator console will open.

import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { openStore } from '../src/store.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
const args = process.argv.slice(2);
const login = args.find((a) => !a.startsWith('--'));
if (!login) {
  console.error('Usage: npm run add-operator -- <username-or-email> [--remove]');
  process.exit(1);
}
const store = openStore(dbPath);
const user = store.getUserByLogin(login);
if (!user) {
  console.error(`No user "${login}". Create the account first (sign up, or npm run add-clinic).`);
  process.exit(1);
}
const on = !args.includes('--remove');
store.setOperator(user.username, on);
// Your own company's clinic is not a customer: it never runs on a trial clock.
const clinic = store.getClinic(user.clinic_id);
if (on && clinic && clinic.sub_status !== 'active') {
  store.updateSubscription(clinic.id, { status: 'active' });
  console.log(`"${clinic.name}" is now active (your company's clinic does not need a trial or a subscription).`);
}
console.log(on ? `"${user.username}" is now an operator. They need two-factor sign-in on to open the console.` : `"${user.username}" is no longer an operator.`);
