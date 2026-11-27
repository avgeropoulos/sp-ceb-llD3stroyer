// Usage: npm run backup -- [output-directory]
// Writes a consistent snapshot of the database (safe while the server is running).
// Keep backups on encrypted storage and prune old ones per your retention policy.

import path from 'node:path';
import { mkdirSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { DatabaseSync } from 'node:sqlite';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
const outDir = path.resolve(process.argv[2] || process.env.BACKUP_DIR || path.join(path.dirname(dbPath), 'backups'));
if (!existsSync(dbPath)) {
  console.error(`No database at ${dbPath}`);
  process.exit(1);
}
mkdirSync(outDir, { recursive: true });
const out = path.join(outDir, `prior-auth-${new Date().toISOString().replace(/[:.]/g, '-')}.db`);
const db = new DatabaseSync(dbPath);
db.prepare('VACUUM INTO ?').run(out);
db.close();
console.log(`Backup written to ${out}`);
