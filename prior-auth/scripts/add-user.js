// Usage: npm run add-user -- <username> [--admin] [--clinic <id>]
// Creates the user (or resets their password) and prints a temporary password once.
// The user must choose a new password at first sign-in.

import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { openStore } from '../src/store.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const args = process.argv.slice(2);
const clinicFlag = args.indexOf('--clinic');
const clinicArg = clinicFlag >= 0 ? Number(args.splice(clinicFlag, 2)[1]) : null;
const username = args.find((a) => !a.startsWith('--'))?.trim().toLowerCase();
if (!username || !/^[a-z0-9._-]{3,32}$/.test(username)) {
  console.error('Usage: npm run add-user -- <username> [--admin] [--clinic <id>]   (3-32 chars: a-z 0-9 . _ -)');
  process.exit(1);
}

const store = openStore(dbPath);
const password = randomBytes(12).toString('base64url');
if (store.getUser(username)) {
  store.setPassword(username, password, { mustChange: true });
  store.deleteUserSessions(username);
  console.log(`Password reset for "${username}".`);
} else {
  const clinics = store.listClinics();
  const clinic = clinicArg ? clinics.find((c) => c.id === clinicArg) : clinics.length === 1 ? clinics[0] : null;
  if (!clinic) {
    console.error(clinics.length ? 'Pass --clinic <id>. Clinics:' : 'No clinics yet. Run: npm run add-clinic -- "Clinic name" <admin-username>');
    for (const c of clinics) console.error(`  ${c.id}  ${c.name}`);
    process.exit(1);
  }
  store.addUser(clinic.id, username, password, args.includes('--admin') ? 'admin' : 'staff', { mustChange: true });
  console.log(`Created user "${username}" in ${clinic.name}.`);
}
console.log(`Temporary password (shown once): ${password}`);
