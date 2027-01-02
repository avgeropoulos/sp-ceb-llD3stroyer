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

// player.js updateLook zeroes the drag each frame; any non-zero drag with the lock running is a
// look that drops the lock (freeLook), so these frames copy that reset and count the drags.
function looked(h, n) {
  let drags = 0;
  for (let i = 0; i < n; i++) {
    h.frame();
    if (h.ctx.input.dragYaw || h.ctx.input.dragPitch) drags++;
    h.ctx.input.dragYaw = 0;
    h.ctx.input.dragPitch = 0;
  }
  return drags;
}

test('battle: without the lock-on the stick looks at once; after an aimed cut not until it is centred', () => {
  const h = harness();
  h.axes(0.9, 0);
  h.frame();
  assert.ok(h.ctx.input.dragYaw < 0, 'the stick looks');
  h.ctx.input.dragYaw = 0;
  window.__padButton(2, 1);
  h.frame();
  assert.equal(h.ctx.actions.length, 1);
  assert.equal(h.ctx.input.dragYaw, 0, 'no look on the frame of the cut');
  window.__padButton(2, 0);
  assert.equal(looked(h, 60), 0, 'nor while the stick stays pushed');
  h.axes(0, 0);
  looked(h, 1);
  h.axes(0.9, 0);
  assert.equal(looked(h, 1), 1, 'centred and pushed again, it looks');
});

test('battle: with the lock-on (Iliad Heroes) an aimed cut never makes a look drag, so the lock holds', () => {
  const h = harness({ weapon: 'sword', boonOffer: null, lockTarget: { alive: true } });
  h.ctx.input.lockOn = true;
  // Sacker of Cities: stick up and X, stick down and X, the stick pushed a few frames before each press
  for (const ry of [-1, 1]) {
    h.axes(0, ry * 0.3); // on its way out, inside the aim threshold
    assert.equal(looked(h, 1), 0);
    h.axes(0, ry);
    assert.equal(looked(h, Math.floor(PAD.lockLookDelay * 60) - 3), 0, 'pushed, waiting for X');
    window.__padButton(2, 1);
    assert.equal(looked(h, 1), 0, 'the cut');
    window.__padButton(2, 0);
    assert.equal(looked(h, 30), 0, 'held after the cut');
    h.axes(0, 0);
    assert.equal(looked(h, 2), 0);
  }
  assert.deepEqual(h.ctx.actions.map((a) => dirToken(a.dir)), ['U', 'D']);
  // a stick held with no cut is a look, after the delay
  h.axes(0.9, 0);
  assert.equal(looked(h, Math.floor(PAD.lockLookDelay * 60) - 1), 0);
  assert.ok(looked(h, 10) > 0, 'then it looks');
});

test('battle: with the lock-on running but no foe held, the right stick waits only a moment', () => {
  const h = harness();
  h.ctx.input.lockOn = true;
  h.axes(0.9, 0);
  assert.equal(looked(h, 2), 0, 'long enough for X to follow the stick');
  assert.ok(looked(h, 6) >= 3, 'then it looks: far sooner than with a foe locked');
  assert.ok(PAD.frontLookDelay < PAD.lockLookDelay / 2);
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

test('every combo in COMBOS has a controller input path', () => {
  // the pad's inputs → tokens, through battle(): X with the stick pushed 16 ways, X alone
  // (alternating), Y (thrust: T), B (bash: B)
  const h = harness();
  for (let k = 0; k < 16; k++) {
    const a = (k * Math.PI) / 8;
    h.axes(Math.cos(a), Math.sin(a));
    h.tap(2);
    h.axes(0, 0);
    h.frame();
  }
  h.tap(2);
  h.tap(2);
  h.tap(3);
  h.tap(1);
  const padTokens = new Set();
  for (const a of h.ctx.actions) {
    if (a.type === 'slash') padTokens.add(dirToken(a.dir));
    else if (a.type === 'thrust') padTokens.add('T');
    else if (a.type === 'bash') padTokens.add('B');
  }
  for (const [, tok] of STICK_TOKENS) assert.ok(padTokens.has(tok), `the pad reaches ${tok}`);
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

test('Iliad Heroes runs the lock-on camera; the player takes the lock from ctx.input.lockOn', () => {
  assert.match(src('main.js'), /const cantTurn = grip === 'hilt' \|\| settings\.control === 'buttons';\s+ctx\.input\.lockOn = cantTurn \|\| VIEW === 'third';\s+ctx\.input\.freeTurn = !cantTurn && VIEW === 'third';/);
  // the aids for a body that turns only through the lock stay off where the right stick turns it
  assert.match(src('game/combat.js'), /ctx\.input\.lockOn === true && ctx\.input\.freeTurn !== true/);
  assert.match(src('game/ai.js'), /inp\.lockOn !== true \|\| inp\.freeTurn === true/);
  assert.match(src('game/player.js'), /const lockControl = \(\) => !!\(ctx\.input && \(ctx\.input\.lockOn === true/);
});

test('thirdperson.js adds no light at runtime (the aura is a sprite, built in prebuild)', () => {
  const tp = src('gfx/thirdperson.js');
  assert.doesNotMatch(tp, /PointLight|SpotLight|DirectionalLight|new THREE\.\w*Light\b/);
  const pre = tp.slice(tp.indexOf('prebuild() {'));
  assert.match(pre, /aura = makeAura\(\);/);
});
