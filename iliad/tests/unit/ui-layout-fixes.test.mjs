// The on-screen controls' layout key that #hud publishes as data-ctl (style.css keeps the landscape
// subtitles in the lane between the control clusters, and the motion health bar clear of RAGE).
import test from 'node:test';
import assert from 'node:assert/strict';
import { ctlLayoutKey } from '../../src/main/assets/game/js/ui/hud.js';

const cl = (...names) => ({ contains: (c) => names.includes(c) });

test('ctlLayoutKey: touch and buttons, mirrored for the left hand', () => {
  assert.equal(ctlLayoutKey(cl('ctl-touch', 'ctl-hastouch', 'is-active')), 'touch');
  assert.equal(ctlLayoutKey(cl('ctl-touch', 'ctl-hastouch', 'ctl-left')), 'touch-left');
  assert.equal(ctlLayoutKey(cl('ctl-buttons', 'ctl-hastouch')), 'buttons');
  assert.equal(ctlLayoutKey(cl('ctl-buttons', 'ctl-hastouch', 'ctl-left')), 'buttons-left');
});

test('ctlLayoutKey: motion ignores the hand; the hilt grip is its own layout', () => {
  assert.equal(ctlLayoutKey(cl('ctl-motion', 'ctl-hastouch', 'ctl-left')), 'motion');
  assert.equal(ctlLayoutKey(cl('ctl-motion', 'ctl-hilt', 'ctl-hastouch')), 'hilt');
});

test('ctlLayoutKey: the touch layout draws nothing without a touch screen', () => {
  assert.equal(ctlLayoutKey(cl('ctl-touch', 'is-active')), 'none');
  assert.equal(ctlLayoutKey(null), 'none');
  // The buttons layout is drawn either way (style.css shows its pad without ctl-hastouch).
  assert.equal(ctlLayoutKey(cl('ctl-buttons')), 'buttons');
});
