// Encrypted database backups.
//
// A backup is a consistent snapshot of the SQLite file (safe to take while the server is running),
// encrypted with AES-256-GCM under a key derived from a passphrase with scrypt. Without the passphrase
// the file is unreadable, so keep the passphrase somewhere other than the server (a password manager).
//
// File layout:  "PAB1" | salt (16 bytes) | iv (12 bytes) | ciphertext | authentication tag (16 bytes)

import { createCipheriv, createDecipheriv, randomBytes, scrypt } from 'node:crypto';
import {
  closeSync, createReadStream, createWriteStream, existsSync, mkdirSync, openSync, readSync, readdirSync,
  renameSync, rmSync, statSync,
} from 'node:fs';
import path from 'node:path';
import { Transform } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { DatabaseSync } from 'node:sqlite';

const MAGIC = Buffer.from('PAB1');
const SALT_BYTES = 16;
const IV_BYTES = 12;
const TAG_BYTES = 16;
const HEADER_BYTES = MAGIC.length + SALT_BYTES + IV_BYTES;
const NAME_RE = /^prior-auth-(\d{4}-\d{2}-\d{2}T\d{2}-\d{2}-\d{2}-\d{3}Z)\.db(\.enc)?$/;

export const MIN_PASSPHRASE = 16;

export class BackupError extends Error {}

const deriveKey = (passphrase, salt) =>
  new Promise((resolve, reject) => {
    scrypt(passphrase, salt, 32, { N: 2 ** 15, r: 8, p: 1, maxmem: 128 * 1024 * 1024 }, (err, key) => (err ? reject(err) : resolve(key)));
  });

export function checkPassphrase(passphrase) {
  if (typeof passphrase !== 'string' || passphrase.length < MIN_PASSPHRASE) {
    throw new BackupError(`The backup passphrase must be at least ${MIN_PASSPHRASE} characters. A few random words work well.`);
  }
}

async function encryptFile(source, dest, passphrase) {
  const salt = randomBytes(SALT_BYTES);
  const iv = randomBytes(IV_BYTES);
  const cipher = createCipheriv('aes-256-gcm', await deriveKey(passphrase, salt), iv);
  cipher.setAAD(MAGIC);
  const out = createWriteStream(dest, { mode: 0o600 });
  out.write(Buffer.concat([MAGIC, salt, iv]));
  // The tag only exists once the cipher has finished, so it is appended as the stream flushes.
  const appendTag = new Transform({
    transform: (chunk, _enc, done) => done(null, chunk),
    flush(done) {
      this.push(cipher.getAuthTag());
      done();
    },
  });
  await pipeline(createReadStream(source), cipher, appendTag, out);
}

async function decryptFile(source, dest, passphrase) {
  const size = statSync(source).size;
  if (size <= HEADER_BYTES + TAG_BYTES) throw new BackupError('That file is not a backup made by this app.');
  const head = Buffer.alloc(HEADER_BYTES);
  const tag = Buffer.alloc(TAG_BYTES);
  const fd = openSync(source, 'r');
  try {
    readSync(fd, head, 0, HEADER_BYTES, 0);
    readSync(fd, tag, 0, TAG_BYTES, size - TAG_BYTES);
  } finally {
    closeSync(fd);
  }
  if (!head.subarray(0, MAGIC.length).equals(MAGIC)) throw new BackupError('That file is not a backup made by this app.');
  const salt = head.subarray(MAGIC.length, MAGIC.length + SALT_BYTES);
  const decipher = createDecipheriv('aes-256-gcm', await deriveKey(passphrase, salt), head.subarray(MAGIC.length + SALT_BYTES));
  decipher.setAAD(MAGIC);
  decipher.setAuthTag(tag);
  try {
    await pipeline(createReadStream(source, { start: HEADER_BYTES, end: size - TAG_BYTES - 1 }), decipher, createWriteStream(dest, { mode: 0o600 }));
  } catch (err) {
    rmSync(dest, { force: true });
    // GCM refuses to finish when the key is wrong or the file was altered.
    if (/authenticate|auth/i.test(String(err?.message))) throw new BackupError('Wrong passphrase, or the backup file is damaged.');
    throw err;
  }
}

/** Throws unless the file is a healthy SQLite database. */
function verifyDatabase(file) {
  let db;
  try {
    db = new DatabaseSync(file, { readOnly: true });
    const result = db.prepare('PRAGMA integrity_check').get();
    if (Object.values(result)[0] !== 'ok') throw new BackupError('The restored database failed its integrity check.');
  } catch (err) {
    if (err instanceof BackupError) throw err;
    throw new BackupError('The restored file is not a readable database.');
  } finally {
    db?.close();
  }
}

/**
 * Writes a snapshot of the database into outDir. With a passphrase the snapshot is encrypted and the
 * plain copy is removed; without one a plain copy is written (development only).
 * @returns {Promise<{file: string, bytes: number, encrypted: boolean}>}
 */
export async function createBackup({ dbPath, outDir, passphrase = '', now = new Date() }) {
  if (!existsSync(dbPath)) throw new BackupError(`No database at ${dbPath}`);
  if (passphrase) checkPassphrase(passphrase);
  mkdirSync(outDir, { recursive: true, mode: 0o700 });
  const stamp = now.toISOString().replace(/[:.]/g, '-');
  const plain = path.join(outDir, `prior-auth-${stamp}.db`);
  const snapshot = passphrase ? `${plain}.tmp` : plain;
  rmSync(snapshot, { force: true });
  const db = new DatabaseSync(dbPath);
  try {
    db.exec('PRAGMA busy_timeout = 5000;');
    db.prepare('VACUUM INTO ?').run(snapshot);
  } finally {
    db.close();
  }
  if (!passphrase) return { file: plain, bytes: statSync(plain).size, encrypted: false };
  const file = `${plain}.enc`;
  try {
    await encryptFile(snapshot, `${file}.part`, passphrase);
    renameSync(`${file}.part`, file);
  } finally {
    rmSync(snapshot, { force: true });
    rmSync(`${file}.part`, { force: true });
  }
  return { file, bytes: statSync(file).size, encrypted: true };
}

/**
 * Restores a backup to outPath after checking it is a healthy database. Never overwrites an existing
 * file unless `force` is set.
 */
export async function restoreBackup({ file, passphrase = '', outPath, force = false }) {
  if (!existsSync(file)) throw new BackupError(`No backup at ${file}`);
  if (existsSync(outPath) && !force) throw new BackupError(`${outPath} already exists. Move it away first, or pass --force to replace it.`);
  const tmp = `${outPath}.restoring`;
  rmSync(tmp, { force: true });
  mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
  try {
    if (file.endsWith('.enc')) {
      if (!passphrase) throw new BackupError('This backup is encrypted. Set BACKUP_PASSPHRASE to the passphrase it was made with.');
      await decryptFile(file, tmp, passphrase);
    } else {
      await pipeline(createReadStream(file), createWriteStream(tmp, { mode: 0o600 }));
    }
    verifyDatabase(tmp);
    // Leftovers from the database being replaced would otherwise be replayed over the restored one.
    for (const suffix of ['-wal', '-shm']) rmSync(`${outPath}${suffix}`, { force: true });
    renameSync(tmp, outPath);
  } finally {
    rmSync(tmp, { force: true });
  }
  return { file: outPath, bytes: statSync(outPath).size };
}

/** Backups in a directory, newest first. */
export function listBackups(outDir) {
  if (!existsSync(outDir)) return [];
  return readdirSync(outDir)
    .map((name) => {
      const m = NAME_RE.exec(name);
      if (!m) return null;
      const [date, time] = m[1].split('T');
      const at = new Date(`${date}T${time.slice(0, 8).replace(/-/g, ':')}.${time.slice(9, 12)}Z`);
      const file = path.join(outDir, name);
      return { file, name, at: at.toISOString(), bytes: statSync(file).size, encrypted: Boolean(m[2]) };
    })
    .filter(Boolean)
    .sort((a, b) => (a.at < b.at ? 1 : -1));
}

/** Deletes all but the newest `keep` backups, and any half-written files. */
export function pruneBackups(outDir, keep) {
  if (!existsSync(outDir)) return 0;
  for (const name of readdirSync(outDir)) {
    if (/^prior-auth-.*\.(tmp|part)$/.test(name)) rmSync(path.join(outDir, name), { force: true });
  }
  const extra = listBackups(outDir).slice(Math.max(1, keep));
  for (const b of extra) rmSync(b.file, { force: true });
  return extra.length;
}
