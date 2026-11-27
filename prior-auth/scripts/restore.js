// Usage: npm run restore -- <backup-file> [--to <database-path>] [--force]
//
// Decrypts a backup (BACKUP_PASSPHRASE), checks it is a healthy database, and puts it in place.
// Stop the server first. Without --to it restores to DB_PATH; it never replaces an existing
// database unless you pass --force.

import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BackupError, restoreBackup } from '../src/backup.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const force = args.includes('--force');
const toAt = args.indexOf('--to');
const to = toAt >= 0 ? args[toAt + 1] : null;
const file = args.find((a, i) => !a.startsWith('--') && i !== toAt + 1);
if (!file || (toAt >= 0 && !to)) {
  console.error('Usage: npm run restore -- <backup-file> [--to <database-path>] [--force]');
  process.exit(1);
}
const outPath = path.resolve(to || process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db'));
try {
  const r = await restoreBackup({ file: path.resolve(file), passphrase: process.env.BACKUP_PASSPHRASE || '', outPath, force });
  console.log(`Restored to ${r.file} (${Math.ceil(r.bytes / 1024)} KB). The database passed its integrity check.`);
} catch (err) {
  console.error(err instanceof BackupError ? err.message : `Restore failed: ${err?.message}`);
  process.exit(1);
}
