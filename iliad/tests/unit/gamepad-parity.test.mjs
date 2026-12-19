// Iliad Heroes controller parity (ui/gamepad.js): aimed cuts from the right stick, the d-pad
// choosing a gift of the gods, the third-person lock-on, the aura without a runtime light.
// Run: node --test iliad/tests/unit/gamepad-parity.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { PAD, stickSlashDir, createGamepad } from '../../src/main/assets/game/js/ui/gamepad.js';
import { dirToken, TOKEN_SETS } from '../../src/main/assets/game/js/game/rules.js';
import { COMBOS } from '../../src/main/assets/game/js/game/combos.js';

const src = (rel) => fs.readFileSync(new URL(`../../src/main/assets/game/js/${rel}`, import.meta.url), 'utf8');
const S = Math.SQRT1_2;

// stick vector (x right, y down, as the pad reports it) → the token its cut makes
const STICK_TOKENS = [
  [[1, 0], 'R'],
  [[S, -S], 'UR'],
  [[0, -1], 'U'],
  [[-S, -S], 'UL'],
  [[-1, 0], 'L'],
  [[-S, S], 'DL'],
  [[0, 1], 'D'],
  [[S, S], 'DR'],
];

test('stickSlashDir: the 8 stick directions give all 8 tokens, the cut going the way the stick points', () => {
  const seen = new Set();
  for (const [[x, y], tok] of STICK_TOKENS) {
    const dir = stickSlashDir(x, y);
    assert.equal(dirToken(dir), tok, `stick (${x}, ${y})`);
    // quantised: a whole multiple of 45°
    assert.ok(Math.abs(dir / (Math.PI / 4) - Math.round(dir / (Math.PI / 4))) < 1e-9, `quantised ${dir}`);
    seen.add(tok);
  }
  assert.equal(seen.size, 8);
  // off-axis pushes snap to the nearest of the 8
  assert.equal(dirToken(stickSlashDir(0.9, 0.2)), 'R');
  assert.equal(dirToken(stickSlashDir(0.7, 0.6)), 'DR');
  assert.equal(dirToken(stickSlashDir(-0.2, -0.95)), 'U');
  assert.equal(stickSlashDir(-1, 0), Math.PI);
  assert.equal(stickSlashDir(-1, -1e-9), Math.PI, 'left is always +PI (the backhand)');
});

test('stickSlashDir: within the aim threshold there is no aimed cut', () => {
  assert.equal(stickSlashDir(0, 0), null);
  assert.equal(stickSlashDir(0.3, 0.3), null);
  assert.equal(stickSlashDir(PAD.aimStick, 0), null);
  assert.equal(stickSlashDir(NaN, 0), null);
  assert.notEqual(stickSlashDir(PAD.aimStick + 0.01, 0), null);
});

test('every combo in COMBOS has a controller input path', () => {
  // the pad's inputs → tokens: X with each stick direction, X alone alternating R and L, Y thrust, B bash
  const padTokens = new Set([...STICK_TOKENS.map(([[x, y]]) => dirToken(stickSlashDir(x, y))), 'R', 'L', 'T', 'B']);
  for (const row of COMBOS) {
    for (const [i, step] of row.seq.entries()) {
      const ok = [...step].some((t) => padTokens.has(t));
      assert.ok(ok, `${row.name} step ${i} (${[...step].join('/')}) has a pad input`);
    }
  }
  // the ones that need the stick: Sacker of Cities (up, then down) and the Claws of Scylla
  const cleave = COMBOS.find((r) => r.id === 'cleave');
  assert.ok(cleave.seq[0].has(dirToken(stickSlashDir(0, -1))));
  assert.ok(cleave.seq[1].has(dirToken(stickSlashDir(0, 1))));
  assert.ok(TOKEN_SETS.Dish.has(dirToken(stickSlashDir(S, S))));
  for (const row of COMBOS.filter((r) => r.id === 'xcut')) {
    for (const step of row.seq) assert.ok([[S, S], [-S, S]].some(([x, y]) => step.has(dirToken(stickSlashDir(x, y)))), row.name);
  }
});

// ---- battle() routing with a fake ctx and the native hooks MainActivity calls ----
function harness(player = { weapon: 'sword', boonOffer: null }) {
  globalThis.window = {};
  globalThis.document = { documentElement: { classList: { toggle() {}, contains: () => false } } };
  const ctx = {
    actions: [],
    input: {},
    time: { now: 10 },
    mode: 'battle',
    transitioning: false,
    player,
    events: { emit() {} },
    setMode() {},
  };
  const gp = createGamepad(ctx);
  const w = globalThis.window;
  const frame = (dt = 1 / 60) => {
    ctx.time.now += dt;
    gp.update(dt);
  };
  const tap = (i) => {
    w.__padButton(i, 1);
    frame();
    w.__padButton(i, 0);
    frame();
  };
  const axes = (rx, ry) => w.__padAxes(0, 0, rx, ry, 0, 0, 0, 0);
  return { ctx, gp, frame, tap, axes };
}

test('battle: X without the stick alternates forehand and backhand; with it, cuts along the stick', () => {
  const h = harness();
  h.axes(0, 0);
  h.tap(2);
  h.tap(7);
  h.tap(2);
  assert.deepEqual(h.ctx.actions.map((a) => [a.type, a.dir]), [['slash', 0], ['slash', Math.PI], ['slash', 0]]);
  h.ctx.actions.length = 0;
  h.axes(0, 1); // stick down: the overhead chop
  h.tap(2);
  h.axes(S, S);
  h.tap(7);
  assert.deepEqual(h.ctx.actions.map((a) => dirToken(a.dir)), ['D', 'DR']);
  // the alternation carries on where it left off
  h.axes(0, 0);
  h.tap(2);
  assert.equal(h.ctx.actions[2].dir, Math.PI);
});

test('battle: an aimed cut stops the right stick looking for a moment', () => {
  const h = harness();
  h.axes(0.9, 0);
  h.frame();
  assert.ok(h.ctx.input.dragYaw < 0, 'the stick looks');
  h.ctx.input.dragYaw = 0;
  window.__padButton(2, 1);
  h.frame();
  assert.equal(h.ctx.actions.length, 1);
  assert.equal(h.ctx.input.dragYaw, 0, 'no look on the frame of the cut');
  for (let t = 0; t < PAD.aimLookHold - 0.05; t += 1 / 60) h.frame();
  assert.equal(h.ctx.input.dragYaw, 0, 'nor while the hold lasts');
  for (let t = 0; t < 0.1; t += 1 / 60) h.frame();
  assert.ok(h.ctx.input.dragYaw < 0, 'then it looks again');
});

test('battle: while gifts are offered the d-pad chooses one and does nothing else', () => {
  const player = { weapon: 'sword', boonOffer: ['a', 'b', 'c'] };
  const h = harness(player);
  h.axes(0, 0);
  h.tap(14);
  h.tap(12);
  h.tap(15);
  assert.deepEqual(h.ctx.actions.map((a) => [a.type, a.index]), [['boon', 0], ['boon', 1], ['boon', 2]]);
  // RB and A keep their jobs
  h.ctx.actions.length = 0;
  h.tap(5);
  h.tap(0);
  assert.deepEqual(h.ctx.actions.map((a) => a.type), ['switchWeapon', 'rage']);
  // no offer: the d-pad is back to weapons and the rage
  player.boonOffer = null;
  h.ctx.actions.length = 0;
  h.tap(14);
  h.tap(12);
  h.tap(15);
  assert.deepEqual(h.ctx.actions.map((a) => a.type), ['switchWeapon', 'rage', 'switchWeapon']);
});

test('battle: R3 switches the locked foe', () => {
  const h = harness();
  h.tap(11);
  assert.deepEqual(h.ctx.actions.map((a) => [a.type, a.dir]), [['switchTarget', 1]]);
});

test('Iliad Heroes runs the lock-on camera; the player takes the lock from ctx.input.lockOn', () => {
  assert.match(src('main.js'), /ctx\.input\.lockOn = grip === 'hilt' \|\| settings\.control === 'buttons' \|\| VIEW === 'third';/);
  assert.match(src('game/player.js'), /const lockControl = \(\) => !!\(ctx\.input && \(ctx\.input\.lockOn === true/);
});

test('thirdperson.js adds no light at runtime (the aura is a sprite, built in prebuild)', () => {
  const tp = src('gfx/thirdperson.js');
  assert.doesNotMatch(tp, /PointLight|SpotLight|DirectionalLight|new THREE\.\w*Light\b/);
  const pre = tp.slice(tp.indexOf('prebuild() {'));
  assert.match(pre, /aura = makeAura\(\);/);
});
