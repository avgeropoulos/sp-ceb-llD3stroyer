// The epic beats and pacing: the last blow of a fight (game/story.js 'fightCleared' → gfx/fx.js
// slow motion, push-in and sting), the story beat's letterbox hysteresis ('storyBeat'), the
// dissolve through black between the chart and a chapter (ui/hud.js Dissolve, main.js
// ctx.transition), the big moments' haptics and the giant's stomp, and the music's intensity
// (audio.js MUSIC_INTENSITY: gain only at LOW, a low-pass above).
// node --test odyssey/tests/unit/epic-beats.test.mjs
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

const THREE = await import('three');
const { EventBus } = await import('../../src/main/assets/game/js/core/events.js');
const { createStory, createClearWatch, stepBeat, BEAT_HOLD, CLEAR } = await import('../../src/main/assets/game/js/game/story.js');
const { createFx, HAPTICS, LAST_BLOW, STOMP, stompShake, lastBlowPush } = await import('../../src/main/assets/game/js/gfx/fx.js');
const { Dissolve, DISSOLVE, CALM } = await import('../../src/main/assets/game/js/ui/hud.js');
const { MUSIC_INTENSITY, stepIntensity, intensityTarget, intensityGain, intensityTone } = await import('../../src/main/assets/game/js/audio/audio.js');

const DT = 1 / 60;
const foe = (o = {}) => ({ alive: true, team: 'persian', role: 'melee', pos: { x: 0, y: 0, z: -3 }, ...o });

// ---- the last blow: when a clear counts -----------------------------------------------------

test('createClearWatch: one clear per fight of three or more, none for a pair or a straggler', () => {
  const w = createClearWatch();
  const a = [foe(), foe(), foe()];
  assert.equal(w.step(0, a), false);
  a[0].alive = false;
  a[1].alive = false;
  assert.equal(w.step(1, a), false, 'one still standing');
  a[2].alive = false;
  assert.equal(w.step(2, a), true, 'the last of three falls');
  assert.equal(w.step(3, a), false, 'and only once');
  // Two foes: no clear.
  const b = [foe(), foe()];
  w.step(4, b);
  b[0].alive = b[1].alive = false;
  assert.equal(w.step(5, b), false, 'at most two hostiles: no last blow');
  // Three, but the first fell long before the window: the last two alone don't count.
  const c = [foe(), foe(), foe()];
  w.step(10, c);
  c[0].alive = false;
  w.step(11, c);
  w.step(10 + CLEAR.window + 5, c);
  c[1].alive = c[2].alive = false;
  assert.equal(w.step(10 + CLEAR.window + 6, c), false, `older than ${CLEAR.window} s`);
  // Allies, the dead and dummies are not hostiles.
  assert.equal(w.step(40, [foe({ team: 'greek' }), foe({ role: 'dummy' }), foe({ alive: false })]), false);
});

/** A story with its chapter script stopped, so the test owns the actors and the player. */
function storyRig() {
  const events = new EventBus();
  const player = { alive: true, hp: 100, maxHp: 100, pos: { x: 0, y: 0, z: 0 }, moveLocked: false, weapon: 'sword', gear: {}, setLoadout() {} };
  const ctx = { events, player, actors: [], world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  const story = createStory(ctx);
  story.start(1);
  story._S.main = null;
  story._S.tasks = [];
  const log = [];
  events.on('fightCleared', (e) => log.push(['clear', e.t]));
  events.on('storyBeat', (e) => log.push(['beat', e.on]));
  const step = (n = 1) => {
    for (let i = 0; i < n; i++) story.update(DT);
  };
  return { story, ctx, player, events, log, step };
}

test("story: 'fightCleared' in the frame the last of three falls, never for two", () => {
  const r = storyRig();
  r.ctx.actors.push(foe(), foe(), foe());
  r.step(30);
  r.ctx.actors[0].alive = false;
  r.ctx.actors[1].alive = false;
  r.step(30);
  assert.deepEqual(r.log.filter((e) => e[0] === 'clear'), []);
  r.ctx.actors[2].alive = false;
  r.step(1);
  assert.equal(r.log.filter((e) => e[0] === 'clear').length, 1, 'one clear, that frame');
  r.step(60);
  assert.equal(r.log.filter((e) => e[0] === 'clear').length, 1, 'only one');
  // A second skirmish of two: nothing.
  r.ctx.actors.length = 0;
  r.ctx.actors.push(foe(), foe());
  r.step(30);
  for (const a of r.ctx.actors) a.alive = false;
  r.step(30);
  assert.equal(r.log.filter((e) => e[0] === 'clear').length, 1, 'at most 2 hostiles spawned: no clear');
});

// ---- the last blow: what fx does with it ------------------------------------------------------

function fxRig({ grip, cameraMotion = 'full' } = {}) {
  const fov = [];
  const played = [];
  const ctx = {
    THREE,
    scene: new THREE.Scene(),
    camera: new THREE.PerspectiveCamera(56, 2.2, 0.1, 2000),
    events: new EventBus(),
    time: { now: 0, gnow: 0, dt: 0, gdt: 0, pdt: 0, scale: 1, hitStop: 0, playerRealtime: false },
    settings: { blood: true, cameraMotion },
    input: { motion: grip === 'hilt', phoneSettled: true, grip },
    mode: 'battle',
    actors: [],
    world: { groundHeight: () => 0, colliders: [] },
    player: { pos: new THREE.Vector3(0, 0, 0), yaw: 0, alive: true, hp: 100, weapon: 'sword', setFovKick: (k, d) => fov.push([k, d]) },
    platform: { haptics: { pulse: (ms, s) => played.push(['pulse', ms, s]), pattern: (a) => played.push(['pattern', ...a]) } },
    audio: { play: (name, o) => played.push(['sound', name, o]) },
  };
  ctx.camera.rotation.order = 'YXZ';
  const fx = createFx(ctx);
  const t = ctx.time;
  const step = (n = 1) => {
    for (let i = 0; i < n; i++) {
      t.dt = DT;
      t.now += DT;
      if (t.hitStop > 0) t.hitStop = Math.max(0, t.hitStop - DT);
      t.gdt = t.hitStop > 0 ? 0 : DT * t.scale;
      fx.update(DT, t.gdt);
    }
  };
  const target = (o = {}) => ({ kind: 'levy', team: 'persian', alive: false, facing: 0, pos: new THREE.Vector3(0, 0, -2), ...o });
  /** combat's killing blow (hit, then kill), then the story's clear in the same frame. */
  const lastBlow = (tg = target(), { clear = true } = {}) => {
    ctx.events.emit('hit', { target: tg, attacker: 'player', damage: 40, kind: 'slash', dir: { x: 0, z: -1 }, point: null, killed: true, byPlayer: true, critical: false });
    ctx.events.emit('kill', { target: tg, attacker: 'player', byPlayer: true, kind: 'slash', spear: false, cause: 'weapon' });
    if (clear) ctx.events.emit('fightCleared', { t: 0 });
  };
  return { ctx, fx, t, step, fov, played, lastBlow, target };
}

/** Seconds (real) the time scale stays at or under `s` from now, stepping frames. */
function slowFor(r, s = 0.31, max = 3) {
  let n = 0;
  while (n * DT < max) {
    r.step(1);
    if (r.t.scale > s) break;
    n++;
  }
  return n * DT;
}

test('last blow: time scale 0.3 for ~0.7 s with the hero at full speed, the push-in and the sting', () => {
  const r = fxRig();
  r.step(2);
  r.lastBlow();
  assert.equal(r.t.scale, LAST_BLOW.scale);
  assert.equal(r.t.playerRealtime, true);
  const held = slowFor(r);
  assert.ok(held > 0.5 && held <= 0.7, `held ${held.toFixed(2)} s`);
  r.step(60);
  assert.equal(r.t.scale, 1);
  const pushes = r.fov.filter((f) => f[0] === 'push').map((f) => f[1]);
  assert.ok(Math.min(...pushes) <= -3.9 && Math.min(...pushes) >= -4, `push ${Math.min(...pushes)}`);
  assert.equal(pushes[pushes.length - 1], 0, 'the field of view comes back');
  assert.equal(r.played.filter((p) => p[0] === 'sound' && p[1] === 'comboSting').length, 1);
  assert.equal(lastBlowPush(0), 0);
  assert.equal(lastBlowPush(LAST_BLOW.seconds), 0);
  assert.equal(lastBlowPush(0.3), LAST_BLOW.push);
});

test('last blow: only on the frame of a player kill, never under the spear cam or after a death', () => {
  const r = fxRig();
  r.step(2);
  r.ctx.events.emit('fightCleared', { t: 0 });
  assert.equal(r.t.scale, 1, 'no kill this frame');
  r.lastBlow(r.target(), { clear: false });
  r.step(1);
  r.ctx.events.emit('fightCleared', { t: 0 });
  assert.equal(r.t.scale, 1, 'the kill was last frame');
  r.ctx.player.alive = false;
  r.lastBlow();
  assert.equal(r.t.scale, 1, 'the player has fallen');
});

test('last blow: one slow-mo per clear, merged with the hilt slow-mo, never stacked', () => {
  const r = fxRig({ grip: 'hilt' });
  r.step(2);
  // A captain's kill is a heavy hilt slow-mo (0.3 for 0.3 s); the clear takes the longer remainder.
  r.lastBlow(r.target({ kind: 'captain' }));
  r.ctx.events.emit('fightCleared', { t: 0 }); // the same clear reported twice
  const held = slowFor(r);
  assert.ok(held > 0.5 && held <= 0.7, `held ${held.toFixed(2)} s (not 0.3 + 0.7, nor 0.7 + 0.7)`);
});

test('last blow with Camera motion Off: the slow motion stays, the push is scaled away by the player', () => {
  const r = fxRig({ cameraMotion: 'off' });
  r.step(2);
  r.lastBlow();
  assert.equal(r.t.scale, LAST_BLOW.scale);
  // fx writes the channel; player.fovKick scales every channel by Camera motion (0 at Off).
});

// ---- big moments and the giant's stomp --------------------------------------------------------

test('fx.feel plays the big moments; the stomp shakes by distance and ticks only close by', () => {
  const r = fxRig();
  for (const k of ['cyclopsRoar', 'thunderbolt', 'aegis', 'snatch']) {
    r.played.length = 0;
    r.fx.feel(k);
    assert.deepEqual(r.played, [['pattern', ...HAPTICS[k]]], k);
  }
  assert.ok(stompShake(13) <= 0.006 && stompShake(30) > 0 && stompShake(31) === 0);
  assert.equal(stompShake(1), STOMP.amp);
  r.played.length = 0;
  r.ctx.events.emit('stomp', { pos: { x: 0, y: 0, z: -20 } });
  assert.deepEqual(r.played, [], 'no tick at 20 m');
  r.ctx.events.emit('stomp', { pos: { x: 0, y: 0, z: -6 } });
  assert.deepEqual(r.played, [['pulse', ...HAPTICS.stomp]]);
  r.step(1);
  assert.ok(r.fx.shakeOffset.x !== 0 || r.fx.shakeOffset.y !== 0 || r.fx.shakeOffset.z !== 0, 'the ground shakes');
  const off = fxRig({ cameraMotion: 'off' });
  off.ctx.events.emit('stomp', { pos: { x: 0, y: 0, z: -3 } });
  off.step(1);
  assert.equal(off.fx.shakeOffset.x + off.fx.shakeOffset.y + off.fx.shakeOffset.z, 0, 'Camera motion Off: no shake');
});

// ---- the story beat ---------------------------------------------------------------------------

test(`stepBeat: the letterbox follows its condition only after ${BEAT_HOLD} s`, () => {
  const st = { on: false, t: 0 };
  assert.equal(stepBeat(st, true, 0.3), false);
  assert.equal(stepBeat(st, false, 0.1), false, 'a flicker resets the count');
  assert.equal(stepBeat(st, true, 0.3), false);
  assert.equal(stepBeat(st, true, 0.1), true);
  assert.equal(st.on, true);
  assert.equal(stepBeat(st, false, 0.39), false);
  assert.equal(stepBeat(st, true, 0.2), false);
  assert.equal(stepBeat(st, false, 0.4), true);
  assert.equal(st.on, false);
});

test("story: 'storyBeat' when the player is held, after the hysteresis, and off at the chapter's end", () => {
  const r = storyRig();
  r.step(5);
  r.log.length = 0;
  r.player.moveLocked = true;
  r.step(Math.floor(0.3 / DT));
  assert.deepEqual(r.log, [], 'not yet');
  r.step(Math.ceil(0.15 / DT));
  assert.deepEqual(r.log, [['beat', true]]);
  r.player.moveLocked = false;
  r.step(Math.ceil(0.45 / DT));
  assert.deepEqual(r.log, [['beat', true], ['beat', false]]);
  // Bound with the bow drawn (the axes): the shot needs the screen.
  r.player.moveLocked = true;
  r.player.weapon = 'bow';
  r.step(60);
  assert.equal(r.log.length, 2);
  r.player.weapon = 'sword';
  r.step(60);
  assert.deepEqual(r.log[2], ['beat', true]);
  r.story.stop();
  assert.deepEqual(r.log[3], ['beat', false], 'stop() lifts the letterbox');
});

test("story: no letterbox for a told line while a scripted threat lives (the blind Cyclops groping)", { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const events = new EventBus();
  const player = { alive: true, hp: 100, maxHp: 100, pos: { x: 0, y: 0, z: 0 }, moveLocked: false, weapon: 'sword', gear: {}, setLoadout() {} };
  const npcs = [];
  const ai = { spawnNpc: (kind, x, z, o = {}) => { const a = { kind, alive: true, team: o.team || 'neutral', role: 'npc', pos: { x, y: 0, z } }; npcs.push(a); return a; }, playClip() {} };
  const ctx = { events, player, actors: [], ai, rng: { next: () => 0.5 }, world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  const story = createStory(ctx);
  const log = [];
  events.on('storyBeat', (e) => log.push(e.on));
  // A persian story character (role 'npc', not counted by hostilesAlive) stands in the scene.
  const cyc = { kind: 'cyclops', alive: true, team: 'persian', role: 'npc', pos: { x: 0, y: 0, z: -4 } };
  ctx.actors.push(cyc);
  story.start(2); // the Lotus-Eaters open on two told lines
  for (let i = 0; i < 240; i++) story.update(DT);
  assert.deepEqual(log, [], 'a threat stands by: the HUD stays');
  cyc.alive = false;
  for (let i = 0; i < 60; i++) story.update(DT);
  assert.deepEqual(log, [true], 'nobody to fight: the line is a beat');
  story.stop();
});

// ---- the dissolve -----------------------------------------------------------------------------

test('Dissolve: skipped in manual mode and when instant', () => {
  const writes = [];
  let ran = 0;
  const d = new Dissolve((o, b) => writes.push([o, b]), { manual: true });
  assert.equal(d.start(() => ran++), false);
  assert.equal(ran, 1);
  assert.equal(d.active, false);
  const e = new Dissolve((o, b) => writes.push([o, b]));
  assert.equal(e.start(() => ran++, { instant: true }), false);
  assert.equal(ran, 2);
  assert.deepEqual(writes, [], 'no black at all');
});

test('Dissolve: out, fn at full black, one frame behind it, then hold and in; input blocked throughout', () => {
  const writes = [];
  let ran = 0;
  let opAtRun = -1;
  const d = new Dissolve((o, b) => writes.push([o, b]));
  assert.equal(d.start(() => {
    ran++;
    opAtRun = writes[writes.length - 1][0];
  }), true);
  assert.equal(d.start(() => ran++), false, 'a second tap is dropped');
  let frames = 0;
  while (!ran && frames < 100) {
    d.update(DT);
    frames++;
  }
  assert.equal(ran, 1);
  assert.equal(opAtRun, 1, 'fn runs at full black');
  assert.ok(Math.abs(frames * DT - DISSOLVE.out) < 2 * DT, `after ${(frames * DT).toFixed(2)} s`);
  const n = writes.length;
  d.update(DT); // the new scene's first frame renders behind the black
  assert.equal(writes.length, n, 'held for one frame');
  let mid = null;
  while (d.active) {
    d.update(DT);
    const w = writes[writes.length - 1];
    if (w[1]) assert.ok(w[0] >= 0 && w[0] <= 1);
    if (mid === null && w[0] < 0.6) mid = w[0];
  }
  assert.deepEqual(writes[writes.length - 1], [0, false], 'clear and touchable again');
  assert.ok(writes.slice(0, -1).every((w) => w[1] === true), 'input blocked until the end');
  assert.ok(mid !== null);
});

// ---- the music's intensity --------------------------------------------------------------------

test('music intensity: 0.3 s attack, 6 s release, gain 0.8..1.15 and the tone from 2.2 kHz to open', () => {
  const I = MUSIC_INTENSITY;
  let up = 0;
  for (let i = 0; i < 18; i++) up = stepIntensity(up, 1, 1 / 60);
  assert.ok(Math.abs(up - (1 - Math.exp(-1))) < 0.02, `one attack constant: ${up}`);
  let down = 1;
  for (let i = 0; i < 60 * 6; i++) down = stepIntensity(down, 0, 1 / 60);
  assert.ok(Math.abs(down - Math.exp(-1)) < 0.02, `one release constant: ${down}`);
  assert.equal(stepIntensity(0.5, 1, 0), 0.5);
  assert.equal(intensityTarget(0, 0), 0);
  assert.equal(intensityTarget(I.full, 0), 1);
  assert.equal(intensityTarget(20, 1), 1);
  assert.equal(intensityGain(0), 0.8);
  assert.equal(intensityGain(1), 1.15);
  assert.equal(intensityTone(0, 20000), 2200);
  assert.ok(Math.abs(intensityTone(1, 20000) - 20000) < 1e-6);
});

test('music intensity at LOW: the gain only, no low-pass; MEDIUM: both, rising with foes near', async () => {
  const { installFakes, settle } = await import('./fake-webaudio.mjs');
  const { createAudio } = await import('../../src/main/assets/game/js/audio/audio.js');
  installFakes();
  const make = (quality) => {
    const ctx = {
      settings: { master: 0.9, music: 0.55, sfx: 1, voice: true }, events: new EventBus(), mode: 'battle', quality, time: { scale: 1 },
      camera: null, platform: { voice: { say() {}, stop() {} } }, input: {}, actors: [],
      player: { weapon: 'sword', hasSpearInHand: false, pos: { x: 0, y: 0, z: 0 } }, fx: { cameraOverridden: false },
    };
    return { ctx, audio: createAudio(ctx) };
  };
  const low = make('low');
  const med = make('medium');
  await settle();
  for (const r of [low, med]) {
    const ac = r.audio.context;
    if (ac.state !== 'running') ac.state = 'running';
  }
  assert.equal(low.audio.musicIntensity.tone, null, 'LOW: no music biquad');
  assert.equal(typeof med.audio.musicIntensity.tone, 'number');
  const filtersLow = low.audio.context.gains.length;
  assert.ok(filtersLow > 0);
  for (const r of [low, med]) {
    for (let i = 0; i < 4; i++) r.ctx.actors.push({ alive: true, team: 'persian', role: 'melee', pos: { x: 0, y: 0, z: -3 - i } });
    for (let i = 0; i < 120; i++) r.audio.update(1 / 60);
    const m = r.audio.musicIntensity;
    assert.ok(m.level > 0.9, `level ${m.level}`);
    assert.ok(m.lift > 1.1, `lift ${m.lift}`);
  }
  assert.ok(med.audio.musicIntensity.tone > 10000, 'open in the melee');
  assert.ok(CALM.range === 15 && CALM.quiet === 4);
});
