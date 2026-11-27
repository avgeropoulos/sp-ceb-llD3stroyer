// Usage:
//   npm run add-user -- <email-or-username> [--admin] [--clinic <id>]     add someone to a clinic
//   npm run add-user -- <email-or-username> --reset-password [--reset-mfa] support: account recovery
//
// Prints a temporary password once; the person chooses their own at next sign-in.
// --reset-mfa also turns off two-factor sign-in, for someone (often a clinic's only admin) who lost their phone.
// Every recovery action is recorded in that clinic's activity log.

import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { openStore } from '../src/store.js';

const EMAIL_RE = /^[^\s@]{1,64}@[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,24}$/;
const validLogin = (s) => /^[a-z0-9._-]{3,32}$/.test(s) || (s.length <= 254 && EMAIL_RE.test(s));

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const args = process.argv.slice(2);
const clinicFlag = args.indexOf('--clinic');
const clinicArg = clinicFlag >= 0 ? Number(args.splice(clinicFlag, 2)[1]) : null;
if (clinicFlag >= 0 && !(Number.isInteger(clinicArg) && clinicArg > 0)) {
  console.error('--clinic needs a clinic number. See: npm run add-clinic -- --list');
  process.exit(1);
}
const login = args.find((a) => !a.startsWith('--'))?.trim().toLowerCase();
const resetPassword = args.includes('--reset-password');
const resetMfa = args.includes('--reset-mfa');
if (!login || !validLogin(login)) {
  console.error('Usage: npm run add-user -- <email-or-username> [--admin] [--clinic <id>]');
  console.error('       npm run add-user -- <email-or-username> --reset-password [--reset-mfa]');
  process.exit(1);
}

const store = openStore(dbPath);
const password = randomBytes(12).toString('base64url');
const existing = store.getUserByLogin(login);

if (existing) {
  const clinic = store.getClinic(existing.clinic_id);
  if (clinicArg && clinicArg !== existing.clinic_id) {
    console.error(`"${existing.username}" already belongs to clinic ${existing.clinic_id} (${clinic?.name}), not clinic ${clinicArg}. Nothing changed.`);
    process.exit(1);
  }
  if (!resetPassword && !resetMfa) {
    console.error(`"${existing.username}" already exists in ${clinic?.name}. To recover their account, add --reset-password (and --reset-mfa for a lost phone).`);
    process.exit(1);
  }
  if (resetMfa) {
    store.setTotp(existing.username, { secret: null, enabled: false });
    store.audit(existing.clinic_id, 'support', 'mfa_reset', null, existing.username);
    console.log(`Two-factor sign-in turned off for "${existing.username}". They will be asked to set it up again if the clinic requires it.`);
  }
  if (resetPassword) {
    store.setPassword(existing.username, password, { mustChange: true });
    store.deleteUserSessions(existing.username);
    store.audit(existing.clinic_id, 'support', 'password_reset', null, existing.username);
    console.log(`Password reset for "${existing.username}" in ${clinic?.name}.`);
    console.log(`Temporary password (shown once): ${password}`);
  }
  process.exit(0);
}

const clinics = store.listClinics();
const clinic = clinicArg ? clinics.find((c) => c.id === clinicArg) : clinics.length === 1 ? clinics[0] : null;
if (!clinic) {
  console.error(clinics.length ? 'Pass --clinic <id>. Clinics:' : 'No clinics yet. Run: npm run add-clinic -- "Clinic name" <admin-email>');
  for (const c of clinics) console.error(`  ${c.id}  ${c.name}`);
  process.exit(1);
}
store.addUser(clinic.id, login, password, args.includes('--admin') ? 'admin' : 'staff', { mustChange: true, email: login.includes('@') ? login : null });
store.audit(clinic.id, 'support', 'user_created', null, login);
console.log(`Created user "${login}" in ${clinic.name}.`);
console.log(`Temporary password (shown once): ${password}`);
