/**
 * Save robustness (PURE: no DOM, no three): the validators platform.storage checks a stored value
 * with before it trusts it (a value that fails falls back to the key's '.bak' copy), the local
 * crash log kept under LOG_KEY, and the backup code that carries the progress, the lasting save and
 * the best run from one install to another (Settings › Display).
 *
 * A backup code is 'ILIAD1.' + base64(UTF-8 JSON { v, progress, meta, best }) + '.' + an FNV-1a
 * checksum of that JSON (8 hex digits). decodeBackup() never throws.
 */
import { CHAPTERS, chapterNumber } from './chapters.js';

export const LOG_KEY = 'iliad.log';
/** Entries kept in the crash log. */
export const LOG_MAX = 20;
/** Characters of a stack trace kept per entry. */
export const LOG_STACK = 600;

export const BACKUP_PREFIX = 'ILIAD1';
/** Storage key of each part of a backup. */
export const BACKUP_KEYS = Object.freeze({ progress: 'iliad.progress', meta: 'iliad.meta', best: 'iliad.best' });

const isObj = (o) => !!o && typeof o === 'object' && !Array.isArray(o);

/**
 * iliad.progress ({ chapter, id, done }): a known chapter id, or a chapter number in
 * 1..CHAPTERS.length + 1 (past the last, the poem is done).
 */
export function validProgress(p) {
  if (!isObj(p)) return false;
  if (typeof p.id === 'string' && chapterNumber(p.id) > 0) return true;
  const n = Number(p.chapter);
  return Number.isFinite(n) && n >= 1 && n <= CHAPTERS.length + 1;
}

/** iliad.meta: any object; game/meta.js migrate() makes a well-formed save of it. */
export const validMeta = isObj;
/** iliad.settings: an object (merged over DEFAULT_SETTINGS in main.js). */
export const validSettings = isObj;
/** iliad.best: { score, kills, day }; menus.js reads each field with a numeric fallback. */
export const validBest = isObj;

/** The validator of each guarded key (main.js registers them with platform.storage). */
export const VALIDATORS = Object.freeze({
  'iliad.progress': validProgress,
  'iliad.meta': validMeta,
  'iliad.settings': validSettings,
  'iliad.best': validBest,
});

// ---------------------------------------------------------------- crash log

/**
 * One crash log entry.
 * @param {*} err an Error, a rejection reason or a message
 * @param {{t?:number, version?:string, mode?:string, chapter?:*, quality?:string, view?:string}} [info]
 */
export function logEntry(err, info = {}) {
  let msg = '';
  let stack = '';
  try {
    if (err && typeof err === 'object') {
      msg = String(err.message || err);
      stack = typeof err.stack === 'string' ? err.stack : '';
    } else {
      msg = String(err);
    }
  } catch (e) {
    msg = 'unprintable error';
  }
  return {
    t: Number.isFinite(info.t) ? info.t : 0,
    msg: msg.slice(0, LOG_STACK),
    stack: stack.slice(0, LOG_STACK),
    version: info.version != null ? String(info.version) : '',
    mode: info.mode != null ? String(info.mode) : '',
    chapter: info.chapter != null ? info.chapter : null,
    quality: info.quality != null ? String(info.quality) : '',
    view: info.view != null ? String(info.view) : '',
  };
}

/** A new log: the stored one (anything; non-arrays read as empty) with entry appended, the last LOG_MAX kept. */
export function appendLog(log, entry, max = LOG_MAX) {
  const out = Array.isArray(log) ? log.filter(isObj) : [];
  out.push(entry);
  return out.length > max ? out.slice(out.length - max) : out;
}

// ---------------------------------------------------------------- backup codes

/** FNV-1a over the UTF-16 code units of str, as 8 hex digits. */
export function checksum(str) {
  let h = 0x811c9dc5;
  for (let i = 0; i < str.length; i++) {
    h ^= str.charCodeAt(i);
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h.toString(16).padStart(8, '0');
}

function toBase64(str) {
  const bytes = new TextEncoder().encode(str);
  let bin = '';
  for (let i = 0; i < bytes.length; i++) bin += String.fromCharCode(bytes[i]);
  return btoa(bin);
}

function fromBase64(b64) {
  const bin = atob(b64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return new TextDecoder('utf-8', { fatal: true }).decode(bytes);
}

/**
 * The backup code of { progress, meta, best } (each may be null).
 * @returns {string}
 */
export function encodeBackup({ progress = null, meta = null, best = null } = {}) {
  const json = JSON.stringify({ v: 1, progress, meta, best });
  return `${BACKUP_PREFIX}.${toBase64(json)}.${checksum(json)}`;
}

/**
 * Reads a backup code (whitespace anywhere is ignored, so a code wrapped by a chat app still reads).
 * @returns {{ok: true, data: {progress, meta, best}} | {ok: false, error: string}}
 *   error: 'empty' | 'format' | 'checksum' | 'content'
 */
export function decodeBackup(code) {
  const text = typeof code === 'string' ? code.replace(/\s+/g, '') : '';
  if (!text) return { ok: false, error: 'empty' };
  const parts = text.split('.');
  if (parts.length !== 3 || parts[0] !== BACKUP_PREFIX || !/^[0-9a-f]{8}$/i.test(parts[2])) return { ok: false, error: 'format' };
  let json;
  try {
    json = fromBase64(parts[1]);
  } catch (err) {
    return { ok: false, error: 'format' };
  }
  if (checksum(json) !== parts[2].toLowerCase()) return { ok: false, error: 'checksum' };
  let o;
  try {
    o = JSON.parse(json);
  } catch (err) {
    return { ok: false, error: 'content' };
  }
  if (!isObj(o) || o.v !== 1) return { ok: false, error: 'content' };
  const progress = o.progress == null ? null : o.progress;
  const meta = o.meta == null ? null : o.meta;
  const best = o.best == null ? null : o.best;
  if (progress !== null && !validProgress(progress)) return { ok: false, error: 'content' };
  if (meta !== null && !validMeta(meta)) return { ok: false, error: 'content' };
  if (best !== null && !validBest(best)) return { ok: false, error: 'content' };
  if (progress === null && meta === null && best === null) return { ok: false, error: 'content' };
  return { ok: true, data: { progress, meta, best } };
}
