// Checks the desktop updater without Electron: node desktop/test/updater.test.js
'use strict';
const assert = require('assert');
const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'mb-upd-'));
const files = {};
const serve = obj => ({ ok: true, status: 200, headers: { get: () => null }, json: async () => obj,
  body: { getReader() { let sent = false; return { read: async () => sent ? { done: true } : (sent = true, { done: false, value: Buffer.from(JSON.stringify(obj)) }) }; } } });
const fakeFetch = async url => {
  const name = url.split('?')[0].split('/').pop();
  return files[name] ? serve(files[name]) : { ok: false, status: 404 };
};
process.env.MOUTHBAND_UPDATE_URL = 'https://example.invalid/mouth-band';
const { Updater } = require('../updater.js');

const bundled = path.join(tmp, 'bundled'); fs.mkdirSync(bundled); fs.writeFileSync(path.join(bundled, 'index.html'), 'old');
const u = new Updater({ dataDir: path.join(tmp, 'data'), bundledDir: bundled, info: { web: 5, shell: 1 }, fetch: fakeFetch });
const pack = (version, html, needsShell = 1, badHash = false) => {
  const data = Buffer.from(html);
  return { version, needsShell, files: { 'index.html': { b64: data.toString('base64'), sha256: badHash ? '0'.repeat(64) : crypto.createHash('sha256').update(data).digest('hex') } } };
};

(async () => {
  assert.deepStrictEqual(u.current(), { version: 5, dir: bundled });

  files['mouthband-desktop.json'] = { web: 6, shell: 1, needsShell: 1 };
  let c = await u.check();
  assert.ok(c.webUpdate && !c.shellUpdate);

  files['mouthband-web.json'] = pack(6, 'new', 1, true);
  await assert.rejects(u.installWeb(() => {}), /damaged/);
  assert.strictEqual(u.current().version, 5, 'a damaged pack is not used');

  files['mouthband-web.json'] = pack(6, 'new');
  assert.strictEqual(await u.installWeb(() => {}), 6);
  assert.strictEqual(u.current().version, 6);
  assert.strictEqual(fs.readFileSync(path.join(u.current().dir, 'index.html'), 'utf8'), 'new');

  files['mouthband-desktop.json'] = { web: 7, shell: 2, needsShell: 2 };
  c = await u.check();
  assert.ok(c.shellUpdate && !c.webUpdate, 'a pack for a newer app waits for the app update');
  files['mouthband-web.json'] = pack(7, 'newer', 2);
  await assert.rejects(u.installWeb(() => {}), /needs the new app/);

  // Instrument recordings: fetched only when their hash changes, checked, and served over the bundled ones.
  const sb = Buffer.from('{"notes":{}}'), good = { 'key-piano.json': { b64: sb.toString('base64'), sha256: crypto.createHash('sha256').update(sb).digest('hex') } };
  const su = new Updater({ dataDir: path.join(tmp, 'sdata'), bundledDir: bundled, info: { web: 5, shell: 2, sounds: 'aaa' }, fetch: fakeFetch });
  assert.deepStrictEqual(su.soundsDir(), { hash: 'aaa', dir: path.join(bundled, 'sounds') });
  assert.strictEqual(await su.installSounds({ web: 6, sounds: 'aaa' }, () => {}), false, 'same recordings: nothing to fetch');
  files['mouthband-sounds.json'] = { hash: 'bbb', files: { '../evil.json': good['key-piano.json'] } };
  await assert.rejects(su.installSounds({ web: 6, sounds: 'bbb' }, () => {}), /bad file name/);
  files['mouthband-sounds.json'] = { hash: 'bbb', files: { 'key-piano.json': Object.assign({}, good['key-piano.json'], { sha256: '0'.repeat(64) }) } };
  await assert.rejects(su.installSounds({ web: 6, sounds: 'bbb' }, () => {}), /damaged/);
  assert.strictEqual(su.soundsDir().hash, 'aaa');
  files['mouthband-sounds.json'] = { hash: 'bbb', files: good };
  assert.strictEqual(await su.installSounds({ web: 6, sounds: 'bbb' }, () => {}), true);
  assert.strictEqual(su.soundsDir().hash, 'bbb');
  assert.ok(fs.existsSync(path.join(su.soundsDir().dir, 'key-piano.json')));
  const reinstalled = new Updater({ dataDir: path.join(tmp, 'sdata'), bundledDir: bundled, info: { web: 8, shell: 2, sounds: 'ccc' }, fetch: fakeFetch });
  assert.strictEqual(reinstalled.soundsDir().hash, 'ccc', 'a newer app uses its own recordings over an older download');
  console.log('desktop sounds ok');

  const newApp = new Updater({ dataDir: path.join(tmp, 'data'), bundledDir: bundled, info: { web: 9, shell: 2 }, fetch: fakeFetch });
  assert.deepStrictEqual(newApp.current(), { version: 9, dir: bundled }, 'a newer app uses its own studio over an older download');
  console.log('desktop updater ok');
  fs.rmSync(tmp, { recursive: true, force: true });
})().catch(e => { console.error(e); process.exit(1); });
