// Saves that cannot be lost: platform.storage writes every key twice (key and key + '.bak') and
// load() falls back to the copy when the main value is missing, does not parse or fails its key's
// validator (game/saves.js VALIDATORS); the crash log keeps the last 20 entries; a backup code
// round-trips and a damaged one is rejected; core/grip.js migrateSettings never throws. main.js and
// ui/menus.js are checked as source text for the battle guard, the error handlers and the rows.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createPlatform } from '../../src/main/assets/game/js/platform.js';
import {
  VALIDATORS, LOG_KEY, LOG_MAX, LOG_STACK, BACKUP_KEYS, validProgress, logEntry, appendLog, checksum, encodeBackup, decodeBackup,
} from '../../src/main/assets/game/js/game/saves.js';
import { CHAPTERS, progressRecord } from '../../src/main/assets/game/js/game/chapters.js';
import { migrate, META_KEY } from '../../src/main/assets/game/js/game/meta.js';
import { migrateSettings } from '../../src/main/assets/game/js/core/grip.js';

const src = (p) => readFileSync(new URL(`../../src/main/assets/game/js/${p}`, import.meta.url), 'utf8');

/** A localStorage over a Map; `full` makes every setItem throw (QuotaExceededError). */
function fakeStorage({ full = false } = {}) {
  const map = new Map();
  return {
    map,
    getItem: (k) => (map.has(k) ? map.get(k) : null),
    setItem: (k, v) => {
      if (full && k !== '__iliad_probe') throw new Error('QuotaExceededError');
      map.set(k, String(v));
    },
    removeItem: (k) => map.delete(k),
  };
}

function platformWith(ls) {
  const win = new EventTarget();
  win.document = new EventTarget();
  win.navigator = {};
  win.localStorage = ls;
  const p = createPlatform({ window: win, now: () => 0 });
  for (const key of Object.keys(VALIDATORS)) p.storage.validator(key, VALIDATORS[key]);
  return p;
}

test('storage: save writes the key and its .bak copy', () => {
  const ls = fakeStorage();
  const p = platformWith(ls);
  p.storage.save('iliad.settings', { control: 'motion' });
  assert.equal(ls.map.get('iliad.settings'), '{"control":"motion"}');
  assert.equal(ls.map.get('iliad.settings.bak'), '{"control":"motion"}');
  assert.deepEqual(p.storage.load('iliad.settings', {}), { control: 'motion' });
});

test('storage: a corrupt main key falls back to .bak', () => {
  const ls = fakeStorage();
  const p = platformWith(ls);
  const rec = progressRecord(4);
  p.storage.save('iliad.progress', rec);
  ls.map.set('iliad.progress', '{"chapter":4,"id":"do'); // a write cut short
  assert.deepEqual(p.storage.load('iliad.progress', null), rec);
  // A missing main key reads the copy too.
  ls.map.delete('iliad.progress');
  assert.deepEqual(p.storage.load('iliad.progress', null), rec);
});

test('storage: a main value that fails its validator falls back to .bak', () => {
  const ls = fakeStorage();
  const p = platformWith(ls);
  p.storage.save('iliad.progress', progressRecord(3));
  ls.map.set('iliad.progress', JSON.stringify({ chapter: 99 }));
  assert.equal(p.storage.load('iliad.progress', null).chapter, 3);
  ls.map.set('iliad.progress', '"garbage"');
  assert.equal(p.storage.load('iliad.progress', null).chapter, 3);

  p.storage.save('iliad.settings', { voice: false });
  ls.map.set('iliad.settings', '[1,2]');
  assert.deepEqual(p.storage.load('iliad.settings', {}), { voice: false });

  // An explicit validator wins over the registered one; one that throws counts as a failure.
  p.storage.save('k', { n: 1 });
  assert.equal(p.storage.load('k', 'fb', () => false), 'fb');
  assert.equal(p.storage.load('k', 'fb', () => { throw new Error('bad'); }), 'fb');
  assert.deepEqual(p.storage.load('k', 'fb', (v) => v.n === 1), { n: 1 });
});

test('storage: both copies corrupt gives the fallback (null)', () => {
  const ls = fakeStorage();
  const p = platformWith(ls);
  ls.map.set('iliad.progress', '{');
  ls.map.set('iliad.progress.bak', '{"chapter":"x"}');
  assert.equal(p.storage.load('iliad.progress', null), null);
  ls.map.set(META_KEY, 'not json');
  ls.map.set(META_KEY + '.bak', '');
  assert.equal(p.storage.load(META_KEY, null), null);
  // ...and the lasting save still migrates from that.
  assert.equal(migrate(p.storage.load(META_KEY, null), null).kleos, 0);
});

test('storage: localStorage full or missing keeps both copies in memory', () => {
  const p = platformWith(fakeStorage({ full: true }));
  p.storage.save('iliad.best', { score: 5 });
  assert.deepEqual(p.storage.load('iliad.best', null), { score: 5 });
  const q = createPlatform({ window: null });
  q.storage.save('x', [1]);
  assert.deepEqual(q.storage.load('x', null), [1]);
});

test('validProgress: a known chapter id, or a chapter number in 1..CHAPTERS.length + 1', () => {
  assert.equal(validProgress(progressRecord(1)), true);
  assert.equal(validProgress(progressRecord(CHAPTERS.length + 1)), true);
  assert.equal(validProgress({ chapter: CHAPTERS.length + 1 }), true);
  assert.equal(validProgress({ id: CHAPTERS[2].id }), true);
  assert.equal(validProgress({ chapter: 0 }), false);
  assert.equal(validProgress({ chapter: CHAPTERS.length + 2 }), false);
  assert.equal(validProgress({ id: 'nowhere' }), false);
  assert.equal(validProgress(null), false);
  assert.equal(validProgress([3]), false);
  assert.equal(validProgress(3), false);
});

test('crash log: entries are trimmed and only the last LOG_MAX are kept', () => {
  const err = new Error('boom');
  err.stack = 'x'.repeat(2000);
  const e = logEntry(err, { t: 12, version: '1.2', mode: 'battle', chapter: 3, quality: 'low', view: 'first' });
  assert.equal(e.msg, 'boom');
  assert.equal(e.stack.length, LOG_STACK);
  assert.deepEqual({ t: e.t, version: e.version, mode: e.mode, chapter: e.chapter, quality: e.quality, view: e.view },
    { t: 12, version: '1.2', mode: 'battle', chapter: 3, quality: 'low', view: 'first' });
  assert.equal(logEntry('plain text').msg, 'plain text');
  assert.equal(logEntry(undefined).msg, 'undefined');

  let log = 'corrupt';
  for (let i = 0; i < LOG_MAX + 5; i++) log = appendLog(log, logEntry(`e${i}`));
  assert.equal(log.length, LOG_MAX);
  assert.equal(log[0].msg, 'e5');
  assert.equal(log[LOG_MAX - 1].msg, `e${LOG_MAX + 4}`);
});

test('backup: encode/decode round trip', () => {
  const meta = migrate({ kleos: 120, chapters: { quarrel: { best: 900, clears: 2 } } }, null);
  const data = { progress: progressRecord(5), meta, best: { score: 900, kills: 40, day: 5, note: 'Ἀχιλλεύς' } };
  const code = encodeBackup(data);
  assert.match(code, /^ILIAD1\.[A-Za-z0-9+/=]+\.[0-9a-f]{8}$/);
  const res = decodeBackup(code);
  assert.equal(res.ok, true);
  assert.deepEqual(res.data, JSON.parse(JSON.stringify(data)));
  // A code wrapped or indented by a chat app still reads.
  const wrapped = `  ${code.slice(0, 20)}\n${code.slice(20, 50)} \n${code.slice(50)}\n`;
  assert.deepEqual(decodeBackup(wrapped), res);
  // A partial backup is fine.
  assert.equal(decodeBackup(encodeBackup({ progress: progressRecord(2) })).ok, true);
});

test('backup: a bad checksum or a malformed code is rejected', () => {
  const code = encodeBackup({ progress: progressRecord(3), meta: migrate(null, null), best: { score: 1 } });
  const [pre, body, sum] = code.split('.');
  const flipped = sum.replace(/^./, (c) => (c === '0' ? '1' : '0'));
  assert.deepEqual(decodeBackup(`${pre}.${body}.${flipped}`), { ok: false, error: 'checksum' });
  // A changed payload with the old checksum.
  const json = JSON.stringify({ v: 1, progress: progressRecord(8), meta: null, best: null });
  const forged = `${pre}.${Buffer.from(json).toString('base64')}.${sum}`;
  assert.deepEqual(decodeBackup(forged), { ok: false, error: 'checksum' });
  // The same payload with its own checksum passes.
  assert.equal(decodeBackup(`${pre}.${Buffer.from(json).toString('base64')}.${checksum(json)}`).ok, true);

  assert.equal(decodeBackup('').error, 'empty');
  assert.equal(decodeBackup(null).error, 'empty');
  assert.equal(decodeBackup('hello').error, 'format');
  assert.equal(decodeBackup(`OTHER.${body}.${sum}`).error, 'format');
  assert.equal(decodeBackup(`${pre}.%%%.${sum}`).error, 'format');
  // Valid framing around content that is not a save.
  const bad = JSON.stringify({ v: 1, progress: { chapter: 99 }, meta: null, best: null });
  assert.equal(decodeBackup(`${pre}.${Buffer.from(bad).toString('base64')}.${checksum(bad)}`).error, 'content');
  const none = JSON.stringify({ v: 1, progress: null, meta: null, best: null });
  assert.equal(decodeBackup(`${pre}.${Buffer.from(none).toString('base64')}.${checksum(none)}`).error, 'content');
  assert.deepEqual(Object.values(BACKUP_KEYS), ['iliad.progress', 'iliad.meta', 'iliad.best']);
});

test('migrateSettings never throws', () => {
  const frozen = Object.freeze({ control: 'motion' });
  assert.equal(migrateSettings(frozen), frozen);
  const getter = { get control() { throw new Error('bad getter'); } };
  assert.equal(migrateSettings(getter), getter);
  assert.equal(migrateSettings('text'), 'text');
});

test('main.js: error handlers feed the crash log; the battle update is guarded and rethrows under ?debug/?manual', () => {
  const main = src('main.js');
  assert.match(main, /addEventListener\('error'[\s\S]{0,200}noteError\(/);
  assert.match(main, /addEventListener\('unhandledrejection'[\s\S]{0,200}noteError\(/);
  assert.match(main, /platform\.storage\.save\(LOG_KEY, appendLog\(/);
  assert.match(main, /const RETHROW = params\.has\('debug'\) \|\| params\.has\('manual'\)/);
  assert.match(main, /if \(ctx\.mode === 'battle'\) \{\s*try \{[\s\S]{0,200}ctx\.waves\.update\(t\.gdt\);\s*\} catch \(err\) \{\s*battleFault\(err\);/);
  assert.match(main, /function battleFault\(err\) \{\s*if \(RETHROW\) throw err;/);
  assert.match(main, /const faultAt = new Float64Array\(3\);/);
  assert.match(main, /platform\.storage\.validator\(key, VALIDATORS\[key\]\)/);
});

test('menus.js: Display has the diagnostic, backup and restore rows; the fault notice offers retry and title', () => {
  const menus = src('ui/menus.js');
  for (const act of ['diag-copy', 'backup', 'restore', 'restore-apply', 'fault-retry']) {
    assert.ok(menus.includes(`case '${act}'`), `act ${act}`);
  }
  assert.match(menus, /data-act="restore-apply" data-confirm=/);
  assert.match(menus, /rb\.dataset\.confirm = /);
  assert.match(menus, /Retry from checkpoint/);
  assert.match(menus, /ctx\.setMode\('battle', \{ day: \(ctx\.waves && ctx\.waves\.day\) \|\| 1, retry: true \}\)/);
  assert.equal(LOG_KEY, 'iliad.log');
});
