import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { updateView, settingsView } from '../../src/main/assets/game/js/ui/updates.js';

test('update banner: hidden unless the host has an updater and something to offer', () => {
  assert.equal(updateView(null), null);
  assert.equal(updateView({ state: 'available', enabled: false }), null, 'web / local builds');
  for (const state of ['idle', 'checking', 'current']) assert.equal(updateView({ state, enabled: true }), null, state);
});

test('update banner: each state says what happens next', () => {
  const avail = updateView({ state: 'available', enabled: true, name: '1.42' });
  assert.equal(avail.action, 'Update');
  assert.match(avail.text, /1\.42/);
  assert.match(avail.text, /progress is kept/);
  const dl = updateView({ state: 'downloading', enabled: true, progress: 0.375 });
  assert.equal(dl.action, null, 'nothing to tap while downloading');
  assert.equal(dl.text, '38%');
  assert.equal(dl.progress, 0.375);
  assert.equal(updateView({ state: 'downloading', enabled: true, progress: 7 }).progress, 1);
  assert.equal(updateView({ state: 'downloading', enabled: true }).text, '0%');
  assert.equal(updateView({ state: 'ready', enabled: true }).action, 'Install');
  assert.match(updateView({ state: 'permission', enabled: true }).text, /Allow from this source/);
  const err = updateView({ state: 'error', enabled: true, error: 'Download failed.' });
  assert.equal(err.action, 'Retry');
  assert.equal(err.text, 'Download failed.');
});

test('settings row: version, a Check button, and what a check found', () => {
  assert.equal(settingsView({ state: 'idle', enabled: false }), null, 'no row on the web');
  const idle = settingsView({ state: 'idle', enabled: true, installedName: '1.499' });
  assert.equal(idle.text, 'Version 1.499');
  assert.equal(idle.action, 'Check');
  const checking = settingsView({ state: 'checking', enabled: true });
  assert.equal(checking.action, null);
  assert.ok(checking.busy);
  assert.match(settingsView({ state: 'current', enabled: true, installedName: '1.5' }).text, /1\.5 · You have the latest/);
  assert.equal(settingsView({ state: 'available', enabled: true, name: '1.6' }).action, 'Update');
  assert.match(settingsView({ state: 'downloading', enabled: true, progress: 0.5 }).text, /50%/);
  assert.equal(settingsView({ state: 'ready', enabled: true }).action, 'Install');
  const off = settingsView({ state: 'offline', enabled: true, error: 'No signal.' });
  assert.equal(off.text, 'No signal.');
  assert.equal(off.action, 'Check', 'try the check again');
  assert.equal(updateView({ state: 'offline', enabled: true }), null, 'no title banner for a failed check');
});

test('disabled (play and local builds): no banner and no Settings row, whatever else the state says', () => {
  for (const enabled of [true, false]) {
    assert.equal(updateView({ state: 'disabled', enabled }), null, `banner, enabled ${enabled}`);
    assert.equal(settingsView({ state: 'disabled', enabled, installedName: '1.7' }), null, `row, enabled ${enabled}`);
  }
  // What AppUpdater.stateJson reports for a build with an empty update_manifest_url.
  const st = { state: 'disabled', enabled: false, installed: 7, installedName: '1.7', available: 0, name: '', notes: '', progress: 0, error: '' };
  assert.equal(updateView(st), null);
  assert.equal(settingsView(st), null);
});

test('the play flavor has no updater: empty manifest URL, no install permission, no provider, the state is disabled', () => {
  const read = (rel) => readFileSync(new URL(rel, import.meta.url), 'utf8');
  const updater = read('../../src/main/java/com/iliad/AppUpdater.kt');
  assert.match(updater, /STATE_DISABLED = "disabled"/);
  assert.match(updater, /state = if \(manifestUrl != null\) STATE_IDLE else STATE_DISABLED/);
  const bridge = read('../../src/main/java/com/iliad/NativeBridge.kt');
  assert.match(bridge, /if \(u\.enabled\) u\.check\(manual = true\)/);
  assert.match(bridge, /if \(u\.enabled\) u\.install\(\)/);
  const main = read('../../src/main/AndroidManifest.xml');
  const provider = main.match(/<provider[^>]*android:name="\.(\w+)"/)[1];
  const play = read('../../src/play/AndroidManifest.xml');
  assert.match(play, /"android\.permission\.REQUEST_INSTALL_PACKAGES"\s+tools:node="remove"/);
  assert.match(play, new RegExp(`android:name="com\\.iliad\\.${provider}"[^>]*tools:node="remove"`));
  assert.doesNotMatch(play, /android\.permission\.INTERNET/, 'WebView needs INTERNET for its https page loads');
  for (const rel of ['../../build.gradle.kts', '../../../iliad-heroes/build.gradle.kts']) {
    const g = read(rel);
    assert.match(g, /create\("play"\) \{[^}]*resValue\("string", "update_manifest_url", ""\)/, rel);
    assert.match(g, /create\("sideload"\) \{[^}]*resValue\("string", "update_manifest_url", updateManifestUrl\)/, rel);
    assert.match(g, /signingConfig = if \(hasUploadKey\) signingConfigs\.getByName\("upload"\) else null/, rel);
    assert.doesNotMatch(g.match(/release \{[^}]*\}/)[0], /"stable"/, `${rel}: release never names the committed key`);
  }
});
