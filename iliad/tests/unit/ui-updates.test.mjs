import test from 'node:test';
import assert from 'node:assert/strict';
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
