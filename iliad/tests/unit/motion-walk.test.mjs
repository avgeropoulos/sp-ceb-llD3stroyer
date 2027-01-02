// The motion control can walk and never strands the player (ui/input.js, core/motionctl.js,
// game/player.js, ui/menus.js, main.js):
//  - window grip: the off hand's side of the glass is the floating move stick; it is never a
//    shield pointer (no shield, no resting-thumb tip); the hilt grip keeps the whole glass;
//  - Gyro look off: a finger dragged on the shield side turns the view (input.dragYaw), and the
//    player turns by it in motion mode;
//  - the first-fight tip, once per grip (iliad.tips);
//  - the title's probe takes the Android bridge's "no gyroscope" as final;
//  - the watchdog gives up a sensor that sends nothing for 3 s.
// node --test iliad/tests/unit/motion-walk.test.mjs
import { register } from 'node:module';
import fs from 'node:fs';
import test from 'node:test';
import assert from 'node:assert/strict';

const LIB = new URL('../../src/main/assets/game/lib/three/', import.meta.url).href;
const hook = `
const LIB = ${JSON.stringify(LIB)};
export async function resolve(spec, context, next) {
  if (spec === 'three') return { url: LIB + 'three.module.js', shortCircuit: true };
  if (spec.startsWith('three/addons/')) return { url: LIB + 'addons/' + spec.slice(13), shortCircuit: true };
  return next(spec, context);
}`;
register(`data:text/javascript,${encodeURIComponent(hook)}`, import.meta.url);

const JS = '../../src/main/assets/game/js/';
const { EventBus } = await import(JS + 'core/events.js');
const { createRng } = await import(JS + 'core/math.js');
const { probeVerdict, MotionWatchdog, STARVE_S } = await import(JS + 'core/motionctl.js');
const { INPUT, createInput, motionTouchKind, inStickSide, TIPS_KEY, WALK_TIP, WALK_TIP_DRAG, HILT_WALK_TIP, MOTION_TIP } = await import(JS + 'ui/input.js');
const { FIELDS, TEXT } = await import(JS + 'ui/menus.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');
const src = (f) => fs.readFileSync(new URL(JS + f, import.meta.url), 'utf8');

// ---- a DOM just large enough for createInput ----
const VW = 960, VH = 540;
function fakeEl(rect) {
  const classes = new Set();
  const kids = new Map();
  const listeners = {};
  const el = {
    id: '', className: '', innerHTML: '', textContent: '', dataset: {},
    style: { setProperty() {} },
    classList: {
      add: (...c) => c.forEach((x) => classes.add(x)),
      remove: (...c) => c.forEach((x) => classes.delete(x)),
      toggle: (c, on) => ((on === undefined ? !classes.has(c) : on) ? classes.add(c) : classes.delete(c)),
      contains: (c) => classes.has(c),
    },
    appendChild() {},
    querySelector(sel) {
      if (!kids.has(sel)) kids.set(sel, fakeEl(sel === '.ctl-stick-home' ? { left: 26, top: VH - 146, width: 124, height: 124 } : { left: 0, top: 0, width: 0, height: 0 }));
      return kids.get(sel);
    },
    querySelectorAll: () => [],
    addEventListener(type, fn) {
      (listeners[type] = listeners[type] || []).push(fn);
    },
    fire(type, e) {
      for (const fn of listeners[type] || []) fn(e);
    },
    getBoundingClientRect: () => ({ ...rect, right: rect.left + rect.width, bottom: rect.top + rect.height }),
    setPointerCapture() {},
    click() {},
  };
  return el;
}
const winListeners = {};
globalThis.window = { innerWidth: VW, innerHeight: VH, addEventListener: (t, fn) => { winListeners[t] = fn; } };
globalThis.document = {
  createElement: () => fakeEl({ left: 0, top: 0, width: VW, height: VH }),
  addEventListener() {},
  pointerLockElement: null,
  documentElement: fakeEl({ left: 0, top: 0, width: VW, height: VH }),
};
Object.defineProperty(globalThis, 'navigator', { configurable: true, value: { maxTouchPoints: 5 } });

/** A game context with only what the input controller reads, in a battle. */
function rig(settings = {}, stored = null) {
  const saved = {};
  if (stored) saved[TIPS_KEY] = stored;
  const actions = [];
  const overlay = fakeEl({ left: 0, top: 0, width: VW, height: VH });
  let root = null;
  overlay.appendChild = (el) => { root = el; };
  const ctx = {
    input: { moveX: 0, moveZ: 0, lookYaw: 0, lookPitch: 0, dragYaw: 0, dragPitch: 0, dragging: 0, shieldHeld: false, shieldPressedAt: -10 },
    settings: { control: 'motion', grip: 'window', gyroLook: true, leftHanded: false, ...settings },
    overlay,
    platform: { storage: { load: (k, d) => (k in saved ? JSON.parse(JSON.stringify(saved[k])) : d), save: (k, v) => { saved[k] = JSON.parse(JSON.stringify(v)); } } },
    events: new EventBus(),
    time: { now: 0, gnow: 0 },
    actions: { push: (a) => actions.push(a) },
    mode: 'title',
    player: null,
    gestures: { debug: { m: 0 } },
  };
  const ctl = createInput(ctx);
  const surface = root.querySelector('.ctl-surface');
  const tip = root.querySelector('.ctl-tip');
  const api = {
    ctx, ctl, root, actions, saved, tip,
    stickEl: root.querySelector('.ctl-stick'),
    tipText: () => root.querySelector('.ctl-tip span').textContent,
    tipLabel: () => root.querySelector('.ctl-tip b').textContent,
    battle() {
      ctx.mode = 'battle';
      ctx.events.emit('modeChanged', { mode: 'battle', prev: 'title' });
    },
    frames(n = 1, dt = 1 / 60) {
      for (let i = 0; i < n; i++) {
        ctx.time.now += dt;
        ctx.time.gnow += dt;
        ctl.update(dt);
      }
    },
    touch(type, x, y, id = 1, extra = {}) {
      surface.fire(type, { pointerType: 'touch', pointerId: id, clientX: x, clientY: y, timeStamp: ctx.time.now * 1000, width: 20, height: 20, ...extra });
    },
  };
  api.battle();
  api.frames(1);
  return api;
}

// ---- the pure classification ----
test('motionTouchKind: the off hand\'s 42% of the glass is the stick in the window grip, the rest the shield', () => {
  const o = { vw: VW, vh: VH, left: false, hilt: false, radius: 10, stickFree: true };
  assert.equal(INPUT.stickZone, 0.42);
  assert.equal(motionTouchKind(200, 300, o), 'stick');
  assert.equal(motionTouchKind(VW * 0.42 - 1, 300, o), 'stick');
  assert.equal(motionTouchKind(VW * 0.42 + 1, 300, o), 'shield');
  assert.equal(motionTouchKind(800, 300, o), 'shield');
  // mirrored for the left hand
  assert.equal(motionTouchKind(800, 300, { ...o, left: true }), 'stick');
  assert.equal(motionTouchKind(200, 300, { ...o, left: true }), 'shield');
  assert.equal(inStickSide(VW * 0.58 + 1, VW, true), true);
  assert.equal(inStickSide(VW * 0.58 - 1, VW, true), false);
});

test('motionTouchKind: edges and palms still rest; a second thumb on the stick side is a shield; the hilt grip has no stick', () => {
  const o = { vw: VW, vh: VH, left: false, hilt: false, radius: 10, stickFree: true };
  assert.equal(motionTouchKind(5, 300, o), 'rest', 'the edge strip comes first, on the stick side too');
  assert.equal(motionTouchKind(200, VH - 5, o), 'rest');
  assert.equal(motionTouchKind(200, 300, { ...o, radius: INPUT.maxContactRadius + 1 }), 'rest', 'a palm');
  assert.equal(motionTouchKind(200, 300, { ...o, stickFree: false }), 'shield');
  // hilt: portrait, the glass is the shield wherever the fist's strips do not reject the touch
  const h = { vw: 540, vh: 960, left: false, hilt: true, radius: 10, stickFree: true, fingerStrip: 44 };
  assert.equal(motionTouchKind(150, 300, h), 'shield');
  assert.equal(motionTouchKind(300, 700, h), 'shield');
  assert.equal(motionTouchKind(20, 700, h), 'rest', 'the finger strip');
});

// ---- the controller itself ----
test('motion layout, window grip: a thumb on the stick side walks, raises no shield and is no shield pointer', () => {
  const r = rig();
  r.touch('pointerdown', 180, 320, 1);
  r.touch('pointermove', 180, 320 - INPUT.stickRadius, 1);
  r.frames(2);
  assert.ok(r.ctx.input.moveZ > 0.99, `moveZ ${r.ctx.input.moveZ}`);
  assert.equal(r.ctx.input.moveX, 0);
  assert.equal(r.ctx.input.shieldHeld, false);
  assert.equal(r.ctl.shieldPointers, 0);
  assert.equal(r.ctl.lastShieldDown.t, -1, 'the Palaestra\'s grip check never sees the stick thumb');
  assert.ok(r.stickEl.classList.contains('is-on'));
  // strafing and backing
  r.touch('pointermove', 180 + INPUT.stickRadius, 320, 1);
  r.frames(1);
  assert.ok(r.ctx.input.moveX > 0.99 && Math.abs(r.ctx.input.moveZ) < 1e-9);
  r.touch('pointerup', 180, 320, 1);
  r.frames(1);
  assert.equal(r.ctx.input.moveX, 0);
  assert.equal(r.ctx.input.moveZ, 0);
  assert.ok(!r.stickEl.classList.contains('is-on'));
  assert.deepEqual(r.actions, [], 'the stick pushes no action');
});

test('motion layout, window grip: the other side is still the shield, beside a walking thumb', () => {
  const r = rig();
  r.touch('pointerdown', 180, 320, 1);
  r.touch('pointermove', 180, 320 - 56, 1);
  r.touch('pointerdown', 760, 320, 2);
  r.frames(1);
  assert.equal(r.ctx.input.shieldHeld, true);
  assert.equal(r.ctl.shieldPointers, 1);
  assert.ok(r.ctx.input.moveZ > 0.99, 'walking on under the shield');
  // a second touch on the stick side while the stick is taken: a shield, as the whole glass was
  r.touch('pointerdown', 300, 200, 3);
  assert.equal(r.ctl.shieldPointers, 2);
  r.touch('pointerup', 300, 200, 3);
  r.touch('pointerup', 760, 320, 2);
  r.frames(1);
  assert.equal(r.ctx.input.shieldHeld, false);
  assert.ok(r.ctx.input.moveZ > 0.99);
});

test('a thumb resting on the stick for ten seconds of cuts never trips the resting-thumb tip; a shield thumb still does', () => {
  const r = rig({}, { motion: true });
  r.touch('pointerdown', 180, 320, 1);
  for (let i = 0; i < 5; i++) {
    r.frames(120);
    r.ctx.events.emit('gesture', { type: 'slash', dir: 0, power: 0.8 });
  }
  assert.ok(!r.tip.classList.contains('is-shown'), 'no tip for the stick thumb');
  r.touch('pointerup', 180, 320, 1);
  r.touch('pointerdown', 760, 320, 2);
  for (let i = 0; i < 4; i++) {
    r.frames(120);
    r.ctx.events.emit('gesture', { type: 'slash', dir: 0, power: 0.8 });
  }
  r.frames(2);
  assert.ok(r.tip.classList.contains('is-shown'));
  assert.equal(r.tipText(), MOTION_TIP);
  assert.equal(r.tipLabel(), 'Shield tip');
});

test('left-handed: the stick is on the right of the glass, the shield on the left', () => {
  const r = rig({ leftHanded: true });
  r.touch('pointerdown', 780, 320, 1);
  r.touch('pointermove', 780, 320 - 56, 1);
  r.touch('pointerdown', 180, 320, 2);
  r.frames(1);
  assert.ok(r.ctx.input.moveZ > 0.99);
  assert.equal(r.ctl.shieldPointers, 1);
});

test('the hilt grip is untouched: no stick anywhere, the glass is the shield', () => {
  const r = rig({ grip: 'hilt' });
  window.innerWidth = 540;
  window.innerHeight = 960;
  try {
    winListeners.resize();
    r.touch('pointerdown', 150, 300, 1);
    r.touch('pointermove', 150, 240, 1);
    r.frames(2);
    assert.equal(r.ctx.input.moveZ, 0);
    assert.equal(r.ctx.input.shieldHeld, true);
    assert.equal(r.ctl.shieldPointers, 1);
  } finally {
    window.innerWidth = VW;
    window.innerHeight = VH;
    winListeners.resize();
  }
});

test('touch layout: the stick zone and the swipe side are what they were', () => {
  const r = rig({ control: 'touch' });
  r.touch('pointerdown', VW * 0.42 - 2, 320, 1);
  r.touch('pointermove', VW * 0.42 - 2, 320 - 56, 1);
  r.frames(1);
  assert.ok(r.ctx.input.moveZ > 0.99);
  assert.equal(r.ctx.input.shieldHeld, false);
  // a quick tap on the other side stabs
  r.touch('pointerdown', 760, 300, 2);
  r.ctx.time.now += 0.05;
  r.touch('pointerup', 760, 300, 2);
  assert.deepEqual(r.actions.map((a) => a.type), ['thrust']);
  assert.equal(r.ctl.shieldPointers, 0);
});

// ---- the drag look with Gyro look off ----
test('Gyro look off: a finger dragged on the shield side turns the view by dragLookPerPx, shield up; on, it does not', () => {
  const off = rig({ gyroLook: false });
  off.touch('pointerdown', 700, 300, 2);
  assert.equal(off.ctx.input.shieldHeld, true, 'holding the glass is still the shield');
  off.touch('pointermove', 700 - 10, 300, 2);
  assert.equal(off.ctx.input.dragYaw, 0, `under dragStartPx (${INPUT.dragStartPx} px) a held thumb turns nothing`);
  off.touch('pointermove', 700 - 60, 300, 2);
  assert.ok(Math.abs(off.ctx.input.dragYaw - 60 * INPUT.dragLookPerPx) < 1e-12, 'the travel so far is applied at once');
  off.touch('pointermove', 700 - 100, 300, 2);
  assert.ok(Math.abs(off.ctx.input.dragYaw - 100 * INPUT.dragLookPerPx) < 1e-12);
  assert.equal(off.ctx.input.lookYaw, 0, 'its own channel: not the gyro\'s');
  assert.equal(off.ctx.input.shieldHeld, true);
  off.touch('pointerup', 600, 300, 2);
  assert.equal(off.ctx.input.shieldHeld, false);

  const on = rig({ gyroLook: true });
  on.touch('pointerdown', 700, 300, 2);
  on.touch('pointermove', 600, 300, 2);
  assert.equal(on.ctx.input.dragYaw, 0);
  assert.equal(on.ctx.input.shieldHeld, true);
});

test('Gyro look off: a thumb sliding while the phone swings is no drag; the stick side only walks; the hilt grip never drags', () => {
  const r = rig({ gyroLook: false });
  r.ctx.gestures.debug.m = INPUT.strokeCalm + 1; // the phone is turning fast: a swing
  r.touch('pointerdown', 700, 300, 2);
  r.touch('pointermove', 640, 300, 2);
  assert.equal(r.ctx.input.dragYaw, 0);
  r.ctx.gestures.debug.m = 0;
  r.touch('pointermove', 630, 300, 2);
  assert.ok(Math.abs(r.ctx.input.dragYaw - 70 * INPUT.dragLookPerPx) < 1e-12, 'calm again: the drag starts, from where the thumb first pressed');
  r.ctx.gestures.debug.m = INPUT.strokeCalm + 1;
  r.touch('pointermove', 560, 300, 2);
  assert.ok(Math.abs(r.ctx.input.dragYaw - 70 * INPUT.dragLookPerPx) < 1e-12, 'a swing during the drag adds nothing');
  r.touch('pointerup', 560, 300, 2);
  r.ctx.gestures.debug.m = 0;
  r.ctx.input.dragYaw = 0;
  r.touch('pointerdown', 200, 300, 1);
  r.touch('pointermove', 140, 300, 1);
  r.frames(1);
  assert.equal(r.ctx.input.dragYaw, 0);
  assert.ok(r.ctx.input.moveX < -0.9);

  const h = rig({ gyroLook: false, grip: 'hilt' });
  h.touch('pointerdown', 500, 300, 2);
  h.touch('pointermove', 400, 300, 2);
  assert.equal(h.ctx.input.dragYaw, 0);
});

test('player: in motion mode (window grip) input.dragYaw turns the view, and the stick walks the way it faces', async () => {
  const ctx = createHeadlessCtx({ EventBus, createRng });
  const h = createHarness(ctx);
  ctx.loop(() => h.tick());
  h.reset();
  ctx.settings.control = 'motion';
  ctx.input.motion = true;
  ctx.input.grip = 'window';
  ctx.input.lockOn = false;
  ctx.story = {}; // the campaign: no drift back to a line slot
  h.step(2);
  const y0 = h.player.yaw;
  ctx.input.dragYaw = 0.4;
  h.step(1);
  assert.ok(Math.abs(h.player.yaw - (y0 + 0.4)) < 1e-9, `yaw ${h.player.yaw}`);
  assert.equal(ctx.input.dragYaw, 0, 'consumed');
  const x0 = h.player.pos.x, z0 = h.player.pos.z;
  for (let i = 0; i < 60; i++) {
    ctx.input.moveZ = 1;
    h.step(1);
  }
  ctx.input.moveZ = 0;
  const dx = h.player.pos.x - x0, dz = h.player.pos.z - z0;
  const d = Math.hypot(dx, dz);
  assert.ok(d > 2, `walked ${d} m in a second`);
  // forward = (−sin yaw, −cos yaw)
  assert.ok(Math.abs(dx / d + Math.sin(h.player.yaw)) < 0.05 && Math.abs(dz / d + Math.cos(h.player.yaw)) < 0.05, 'along the view');
  h.step(240);
  const rest = Math.hypot(h.player.pos.x - x0 - dx, h.player.pos.z - z0 - dz);
  assert.ok(rest < 0.5, `he stays where he walked to (moved ${rest} m more)`);
});

// ---- the first-fight tip ----
test('the first motion battle shows the walking tip once, and stores it (iliad.tips.motion)', () => {
  const r = rig();
  r.frames(Math.ceil(INPUT.walkTipDelayS * 60) - 10);
  assert.ok(!r.tip.classList.contains('is-shown'));
  r.frames(20);
  assert.ok(r.tip.classList.contains('is-shown') && r.tip.classList.contains('is-low'));
  assert.equal(r.tipLabel(), 'Motion');
  assert.equal(r.tipText(), WALK_TIP.replace('%s', 'left'));
  assert.match(r.tipText(), /Turn your body/);
  assert.match(r.tipText(), /stick/);
  assert.match(r.tipText(), /Pause, Settings, Controls/);
  assert.equal(r.saved[TIPS_KEY].motion, true);
  r.frames(Math.ceil(INPUT.walkTipS * 60) + 5);
  assert.ok(!r.tip.classList.contains('is-shown'), 'it goes away');
  // the next battle: not again
  r.battle();
  r.frames(600);
  assert.ok(!r.tip.classList.contains('is-shown'));
  // and a new session that has the stored tip never shows it
  const again = rig({}, { motion: true });
  again.frames(600);
  assert.ok(!again.tip.classList.contains('is-shown'));
});

test('the tip waits for a story card, names the hands for a left-hander, and tells a player without gyro look to drag', () => {
  const carded = rig();
  carded.root.classList.add('is-carded');
  carded.frames(600);
  assert.ok(!carded.tip.classList.contains('is-shown'));
  carded.root.classList.remove('is-carded');
  carded.frames(2);
  assert.ok(carded.tip.classList.contains('is-shown'));

  const left = rig({ leftHanded: true });
  left.frames(200);
  assert.equal(left.tipText(), WALK_TIP.replace('%s', 'right'));

  const drag = rig({ gyroLook: false });
  drag.frames(200);
  assert.equal(drag.tipText(), WALK_TIP_DRAG.replace('%s', 'left').replace('%t', 'right'));
  assert.match(drag.tipText(), /drag a finger on the right side/);

  const touch = rig({ control: 'touch' }, { look: true });
  touch.frames(600);
  assert.ok(!touch.tip.classList.contains('is-shown'), 'never in the touch layout');
  assert.equal(touch.saved[TIPS_KEY].motion, undefined);
});

test('the hilt grip is told once that it cannot walk', () => {
  const r = rig({ grip: 'hilt' });
  r.frames(200);
  assert.ok(r.tip.classList.contains('is-shown'));
  assert.equal(r.tipText(), HILT_WALK_TIP);
  assert.equal(r.saved[TIPS_KEY].hiltWalk, true);
  assert.equal(r.saved[TIPS_KEY].motion, undefined, 'the window grip still gets its own');
});

// ---- the probe ----
test('probeVerdict: on Android the bridge is final; on the web a "no" before the permission tap is unknown', () => {
  assert.equal(probeVerdict(true, 'android', true), true);
  assert.equal(probeVerdict(true, 'web', false), true);
  // current Chromium and WebView define DeviceMotionEvent.requestPermission: it must not mask a phone without a gyroscope
  assert.equal(probeVerdict(false, 'android', true), false);
  assert.equal(probeVerdict(false, 'android', false), false);
  assert.equal(probeVerdict(false, 'web', true), null, 'iOS Safari before the tap');
  assert.equal(probeVerdict(false, 'web', false), false);
});

test('menus.js: the probe decides through probeVerdict with the platform kind; a "no" reverts to touch', () => {
  const m = src('ui/menus.js');
  const at = m.indexOf('function probeMotion()');
  const body = m.slice(at, m.indexOf('function notice(', at));
  assert.match(body, /probeVerdict\(!!ok, ctx\.platform\.kind, needsGesture\)/);
  assert.match(body, /verdict === false && settings\.control === 'motion'[\s\S]*setSetting\('control', 'touch'\)[\s\S]*toast\(TEXT\.noMotion\)/);
  assert.ok(!/!needsGesture/.test(body), 'no bare requestPermission test decides any more');
});

// ---- the watchdog ----
test('MotionWatchdog: trips once after 3 s without a sample; any sample re-arms it', () => {
  assert.equal(STARVE_S, 3);
  const w = new MotionWatchdog();
  const dt = 1 / 60;
  let trips = 0;
  for (let i = 0; i < 600; i++) if (w.step(dt, 2)) trips++;
  assert.equal(trips, 0, 'a live sensor never trips it');
  let at = -1;
  for (let i = 0; i < 600; i++) {
    if (w.step(dt, 0)) {
      trips++;
      if (at < 0) at = (i + 1) * dt;
    }
  }
  assert.equal(trips, 1, 'once');
  assert.ok(at >= 3 && at < 3.05, `after ${at} s`);
  // a short gap (a stalled frame, a re-registration) is not a dead sensor
  w.reset();
  for (let k = 0; k < 20; k++) {
    for (let i = 0; i < 170; i++) assert.equal(w.step(dt, 0), false);
    assert.equal(w.step(dt, 1), false);
  }
  // reset re-arms a tripped one
  for (let i = 0; i < 200; i++) w.step(dt, 0);
  assert.equal(w.tripped, true);
  w.reset();
  assert.equal(w.starved, 0);
  assert.equal(w.tripped, false);
  assert.equal(w.step(-1, 0), false, 'a negative dt adds nothing');
  assert.equal(w.starved, 0);
});

test('main.js: a starved battle pauses and hands over to the menus; demos and hand-stepped scripts are exempt', () => {
  const m = src('main.js');
  const at = m.indexOf('function pumpMotion(dt)');
  const body = m.slice(at, m.indexOf('// ---- The battle guard', at));
  assert.match(body, /watchdog\.step\(dt, raw\.length\)/);
  assert.match(body, /ctx\.mode !== 'battle' \|\| ctx\.motionDemo \|\| !motionWanted\(\)\) watchdog\.reset\(\)/);
  assert.match(body, /ctx\.setMode\('paused'\);\s*if \(ctx\.menus\.motionLost\) ctx\.menus\.motionLost\(\)/);
  assert.match(m, /const WATCHDOG = params\.has\('watchdog'\) \? params\.get\('watchdog'\) === '1' : !MANUAL/);
  const menus = src('ui/menus.js');
  assert.match(menus, /motionLost\(\) \{\s*setSetting\('control', 'touch'\);\s*notice\('Touch controls', TEXT\.motionLost, false\);/);
  assert.match(TEXT.motionLost, /touch controls/);
});

// ---- what the menus say ----
test('the Gyro look hint is true, and the Grip choice waits for the hilt grip\'s release', () => {
  const f = FIELDS.find((x) => x.key === 'gyroLook');
  assert.match(f.hint, /turn your body/);
  assert.match(f.hint, /Off: drag a finger on the glass to turn/);
  const m = src('ui/menus.js');
  assert.match(m, /const gripOffer = \(\) => released\(\) \|\| settings\.grip === 'hilt'/);
  assert.match(m, /classList\.toggle\('is-motion', motion && offer\)/);
  const css = fs.readFileSync(new URL('../../src/main/assets/game/style.css', import.meta.url), 'utf8');
  assert.match(css, /\.mn-settings\.is-nogrip \.mn-field\[data-key='grip'\], \.mn-howto\.is-nogrip \.mn-howgrip \{ display: none; \}/);
  assert.match(css, /#controls\.ctl-motion\.ctl-hastouch:not\(\.ctl-hilt\) \.ctl-stick \{ display: block; \}/);
  // How to play and the safety notice name the stick
  assert.match(m, /<b>Walk<\/b> with your other thumb/);
  assert.match(m, /Your other thumb walks, on the stick side of the glass/);
});
