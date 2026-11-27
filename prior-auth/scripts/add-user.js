// Usage: npm run add-user -- <username> [--admin]
// Creates the user (or resets their password) and prints a generated password once.

import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { openStore } from '../src/store.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const args = process.argv.slice(2);
const username = args.find((a) => !a.startsWith('--'))?.trim().toLowerCase();
if (!username || !/^[a-z0-9._-]{3,32}$/.test(username)) {
  console.error('Usage: npm run add-user -- <username> [--admin]   (3-32 chars: a-z 0-9 . _ -)');
  process.exit(1);
}

const store = openStore(dbPath);
const password = process.env.USER_PASSWORD || randomBytes(12).toString('base64url');
if (store.getUser(username)) {
  store.setPassword(username, password);
  console.log(`Password reset for "${username}".`);
} else {
  store.addUser(username, password, args.includes('--admin') ? 'admin' : 'staff');
  console.log(`Created user "${username}".`);
}
if (!process.env.USER_PASSWORD) console.log(`Password (shown once): ${password}`);
