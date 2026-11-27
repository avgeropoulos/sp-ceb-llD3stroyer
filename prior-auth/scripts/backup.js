// Usage: npm run backup -- [output-directory]
//
// Writes a consistent snapshot of the database (safe while the server is running). With
// BACKUP_PASSPHRASE set the snapshot is encrypted (AES-256-GCM); in production that is required.
// Old backups beyond BACKUP_KEEP (default 14) are deleted.

import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { BackupError, createBackup, pruneBackups } from '../src/backup.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
const outDir = path.resolve(process.argv[2] || process.env.BACKUP_DIR || path.join(path.dirname(dbPath), 'backups'));
const passphrase = process.env.BACKUP_PASSPHRASE || '';
const keep = Number(process.env.BACKUP_KEEP || 14);

if (!passphrase && process.env.NODE_ENV === 'production') {
  console.error('Set BACKUP_PASSPHRASE: in production, backups are only written encrypted.');
  process.exit(1);
}
try {
  const b = await createBackup({ dbPath, outDir, passphrase });
  const removed = Number.isInteger(keep) && keep > 0 ? pruneBackups(outDir, keep) : 0;
  console.log(`${b.encrypted ? 'Encrypted backup' : 'Backup (NOT encrypted)'} written to ${b.file} (${Math.ceil(b.bytes / 1024)} KB)`);
  if (removed) console.log(`Removed ${removed} older backup${removed === 1 ? '' : 's'}; keeping the newest ${keep}.`);
  if (!b.encrypted) console.log('Set BACKUP_PASSPHRASE to encrypt backups.');
} catch (err) {
  console.error(err instanceof BackupError ? err.message : `Backup failed: ${err?.message}`);
  process.exit(1);
}
