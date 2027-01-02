// The buttons layout's look drag (game/player.js lockMode 'free', ui/input.js INPUT.dragLook*):
// a drag takes the view off the lock and turns it; the lock returns FREE_HOLD after the lift, only
// to a foe in front of the new view; the gyro's lookYaw still never turns a locked view; a threat
// never yanks the view while a finger drags it.
// node --test odyssey/tests/unit/drag-look.test.mjs
import { register } from 'node:module';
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

const { EventBus } = await import('../../src/main/assets/game/js/core/events.js');
const { createRng } = await import('../../src/main/assets/game/js/core/math.js');
const { INPUT } = await import('../../src/main/assets/game/js/ui/input.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');

const ctx = createHeadlessCtx({ EventBus, createRng });
const h = createHarness(ctx);
ctx.loop(() => h.tick());
const P = () => h.player;
const front = (a, d) => [-Math.sin(a) * d, -Math.cos(a) * d];
const spawnAt = (kind, a, d) => {
  const [x, z] = front(a, d);
  return h.spawn(kind, x, z, { blockChance: 0, hp: 1e6 });
};
const locks = [];
ctx.events.on('lockOn', (e) => locks.push(e));

function buttonsReset() {
  h.reset();
  ctx.input.motion = false;
  ctx.input.grip = null;
  ctx.settings.control = 'buttons';
  ctx.settings.lockAuto = true;
  ctx.input.lockOn = true;
  ctx.input.dragYaw = 0;
  ctx.input.dragPitch = 0;
  ctx.input.dragging = 0;
  locks.length = 0;
}
/** One frame of a finger held on the glass, turning the view by (yaw, pitch) rad. */
function drag(yaw, pitch = 0) {
  ctx.input.dragging = 1;
  ctx.input.dragYaw += yaw;
  ctx.input.dragPitch += pitch;
  h.step(1);
}
const lift = () => { ctx.input.dragging = 0; };

test('a drag takes the view off the lock and turns it by exactly the dragged amount, pitch included', () => {
  buttonsReset();
  const f = spawnAt('levy', 0, 3);
  h.step(2);
  assert.equal(P().lockTarget, f);
  const y0 = P().yaw, p0 = P().pitch;
  drag(0.3, -0.1);
  assert.equal(P().lockMode, 'free');
  assert.equal(P().lockTarget, null);
  assert.ok(Math.abs(P().yaw - (y0 + 0.3)) < 1e-9, `yaw ${P().yaw} vs ${y0 + 0.3}`);
  assert.ok(Math.abs(P().pitch - (p0 - 0.1)) < 1e-9);
  assert.equal(locks.at(-1).reason, 'free');
  for (let i = 0; i < 30; i++) drag(0.05);
  assert.ok(Math.abs(P().yaw - (y0 + 1.8)) < 1e-6, 'the spring never pulls the view back under the finger');
});

test('after the lift the view stays put; no foe in view keeps it free, a foe in view is locked after FREE_HOLD', () => {
  buttonsReset();
  h.step(2);
  drag(Math.PI * 0.6);
  lift();
  const y = P().yaw;
  h.step(180);
  assert.equal(P().lockMode, 'free');
  assert.ok(Math.abs(P().yaw - y) < 1e-9, 'with no foe ahead the view stays where it was left');
  drag(0.1);
  lift();
  const g = spawnAt('levy', P().yaw, 4);
  h.step(30);
  assert.equal(P().lockMode, 'free', 'not before FREE_HOLD');
  h.step(60);
  assert.equal(P().lockTarget, g);
  assert.equal(P().lockMode, 'target');
});

test('holding still with the finger down keeps the view free; the gyro lookYaw never turns a locked view', () => {
  buttonsReset();
  spawnAt('levy', 0, 3);
  h.step(2);
  drag(0.4);
  for (let i = 0; i < 200; i++) drag(0);
  assert.equal(P().lockMode, 'free');
  lift();
  h.step(120);
  assert.equal(P().lockMode, 'target');
  const y = P().yaw;
  ctx.input.lookYaw = 0.5;
  h.step(1);
  assert.equal(P().lockMode, 'target', 'lookYaw (gyro) is not a drag');
  assert.ok(Math.abs(P().yaw - y) < 0.05);
});

test('a threat from behind never takes the view while the finger drags it, and still does after the lift', () => {
  buttonsReset();
  spawnAt('levy', 0, 3);
  h.step(2);
  drag(0.2);
  const back = spawnAt('levy', Math.PI, 2.5);
  back.state = 'windup';
  back.targetIsPlayer = true;
  ctx.events.emit('enemyWindup', { actor: back, timeToStrike: 1, targetIsPlayer: true });
  drag(0);
  assert.equal(P().lockMode, 'free');
  lift();
  h.step(1);
  ctx.events.emit('enemyWindup', { actor: back, timeToStrike: 1, targetIsPlayer: true });
  h.step(1);
  assert.equal(P().lockTarget, back);
});

test('touch layout (no lock): a drag still turns the view like lookYaw', () => {
  buttonsReset();
  ctx.settings.control = 'touch';
  ctx.input.lockOn = false;
  h.step(2);
  const y0 = P().yaw;
  drag(0.25);
  assert.ok(Math.abs(P().yaw - (y0 + 0.25)) < 1e-9);
  assert.equal(P().lockMode, 'off');
});

test('the look zone is a middle band below the top HUD, kept clear of the controls', () => {
  assert.ok(INPUT.dragLookX0 >= 0.2 && INPUT.dragLookX1 <= 0.8 && INPUT.dragLookX1 > INPUT.dragLookX0);
  assert.ok(Math.abs(INPUT.dragLookX0 - (1 - INPUT.dragLookX1)) < 1e-9, 'symmetric, so left-handed needs no mirror');
  assert.ok(INPUT.dragLookTop >= 0.1);
  assert.ok(INPUT.dragClearPx >= 16);
  assert.ok(INPUT.dragStartPx < INPUT.aimSwipePx && INPUT.dragStartPx >= INPUT.tapMaxPx);
  // A tap on a foe (travel < aimTapPx) must never have become a look drag first: it would drop the lock instead of taking him.
  assert.ok(INPUT.dragStartPx >= INPUT.aimTapPx, 'a look drag starts only beyond a tap');
});

test('once a drag has taken the view, a lock that dies leaves it where it is; a recenter (or no drag) still faces the front', () => {
  buttonsReset();
  h.step(2);
  for (let i = 0; i < 10; i++) drag(0.15);
  lift();
  const f = spawnAt('levy', P().yaw, 4);
  h.step(90);
  assert.equal(P().lockTarget, f);
  const y = P().yaw;
  f.alive = false;
  f.state = 'dead';
  h.step(120);
  assert.equal(P().lockMode, 'free');
  assert.ok(Math.abs(P().yaw - y) < 1e-6, `the view stayed (${P().yaw} vs ${y}), no swing back to the front`);
  // A later foe in view is still acquired.
  const g = spawnAt('levy', P().yaw, 5);
  h.step(2);
  assert.equal(P().lockTarget, g);
  // A recenter hands the view back to the front: a lost lock faces it again.
  P().recenter();
  h.step(120);
  g.alive = false;
  g.state = 'dead';
  h.step(120);
  assert.equal(P().lockMode, 'front');
  assert.ok(Math.abs(P().yaw) < 0.05);

  // Without a drag the lock behaves as before: a dead lock with no other foe faces the front.
  buttonsReset();
  const k = spawnAt('levy', 1.2, 4);
  h.step(2);
  ctx.events.emit('phase', { day: 1, phase: 1 });
  P().switchTarget(1) || P().switchTarget(-1);
  h.step(90);
  assert.equal(P().lockTarget, k);
  k.alive = false;
  k.state = 'dead';
  h.step(150);
  assert.equal(P().lockMode, 'front');
  assert.ok(Math.abs(P().yaw) < 0.05, `no drag: back to the front (${P().yaw})`);
});

test("the discus leaves along a dragged view's pitch; under the lock it keeps the steady motionPitch", async () => {
  const { WEAPONS } = await import('../../src/main/assets/game/js/game/rules.js');
  const D = WEAPONS.discus;
  const elev = [];
  const onDiscus = (e) => {
    if (e.phase !== 'thrown') return;
    const v = e.projectile.vel;
    elev.push(Math.atan2(v.y, Math.hypot(v.x, v.z)));
  };
  ctx.events.on('discus', onDiscus);
  try {
    buttonsReset();
    P().setLoadout({ sword: false, spears: 0, discus: true, weapon: 'discus' });
    h.step(2);
    assert.notEqual(P().lockMode, 'free');
    h.action({ type: 'throw', power: 1 });
    h.stepTime(8); // windup, flight, landing, a fresh discus
    assert.equal(elev.length, 1);
    assert.ok(Math.abs(elev[0] - D.motionPitch) < 1e-6, `locked: ${elev[0]} vs ${D.motionPitch}`);
    drag(0, 0.3);
    lift();
    assert.equal(P().lockMode, 'free');
    const pitch = P().pitch;
    h.action({ type: 'throw', power: 1 });
    h.stepTime(0.8);
    assert.equal(elev.length, 2);
    assert.ok(Math.abs(elev[1] - (pitch + D.lift)) < 1e-6, `free: ${elev[1]} vs ${pitch + D.lift}`);
  } finally {
    ctx.events.off('discus', onDiscus);
  }
});

// ---- Iliad Heroes on the touch screen: the lock-on camera must not swallow the touch look ----
// (main.js sets lockOn and freeTurn for the third-person view; the touch layout's look drag
// writes lookYaw, which a locked view otherwise ignores: the hero could not be turned at all.)
function heroesTouchReset() {
  h.reset();
  ctx.input.motion = false;
  ctx.input.grip = null;
  ctx.settings.control = 'touch';
  ctx.input.lockOn = true;
  ctx.input.freeTurn = true;
  ctx.input.dragYaw = ctx.input.dragPitch = ctx.input.lookYaw = ctx.input.lookPitch = 0;
  ctx.input.dragging = 0;
  h.step(2);
}
const turned = (chan, steps = 60, per = 0.03) => {
  const y0 = P().yaw;
  for (let i = 0; i < steps; i++) {
    ctx.input[chan] = (ctx.input[chan] || 0) + per;
    h.step(1);
  }
  return Math.atan2(Math.sin(P().yaw - y0), Math.cos(P().yaw - y0));
};

test('Iliad Heroes, touch: a look drag turns the hero with no foe about, and the view stays turned', () => {
  heroesTouchReset();
  const d = turned('lookYaw', 40, 0.03);
  assert.ok(Math.abs(d - 1.2) < 0.05, `turned ${d} of 1.2 asked`);
  h.step(120);
  assert.ok(Math.abs(P().yaw - d) < 0.05, 'the view does not swing back to the front');
  ctx.input.lockOn = false;
  ctx.input.freeTurn = false;
});

test('Iliad Heroes, touch: a look drag turns the hero away from a locked foe too', () => {
  heroesTouchReset();
  spawnAt('levy', 0, 3);
  h.step(30);
  const d = turned('lookYaw', 30, 0.03);
  assert.ok(d > 0.7, `turned ${d} of 0.9 asked while a foe holds the lock`);
  ctx.input.lockOn = false;
  ctx.input.freeTurn = false;
});

test('the hilt grip and the buttons (no freeTurn) still ignore the gyro look while locked', () => {
  heroesTouchReset();
  ctx.input.freeTurn = false;
  const d = turned('lookYaw', 40, 0.03);
  assert.ok(Math.abs(d) < 0.05, `a locked view without freeTurn must not turn by lookYaw (turned ${d})`);
  ctx.input.lockOn = false;
});
