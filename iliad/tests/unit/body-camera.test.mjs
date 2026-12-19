// The body under the first-person camera: Settings › Camera motion (core/comfort.js), the gait
// (bob, foot plants, the sprint and the breath), its footfalls and the FOV kick, on the real player
// in the headless gameplay harness; plus audio's surface mapping.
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
const { motionScale, floored, handScale, MOTION_SCALE } = await import('../../src/main/assets/game/js/core/comfort.js');
const { sumFovKick, FOV_SPRINT, FOV_KICK_MIN, FOV_KICK_MAX } = await import('../../src/main/assets/game/js/game/player.js');
const { surfaceOf, SURFACE_STEP, LOW_HP } = await import('../../src/main/assets/game/js/audio/audio.js');
const { CHAPTERS } = await import('../../src/main/assets/game/js/game/chapters.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');

const ctx = createHeadlessCtx({ EventBus, createRng });
const h = createHarness(ctx);
ctx.loop(() => h.tick());
const EYE = 1.66;
const OPEN = { minX: -200, maxX: 200, minZ: -200, maxZ: 200 };

function walk({ motion = 'full', quality = 'medium', moveZ = 0.6, moveX = 0, frames = 120 } = {}) {
  h.reset();
  ctx.world.bounds = OPEN;
  ctx.settings.cameraMotion = motion;
  ctx.quality = quality;
  ctx.input.moveZ = moveZ;
  ctx.input.moveX = moveX;
  const out = [];
  for (let i = 0; i < frames; i++) {
    h.step(1);
    const c = ctx.camera;
    out.push({ y: c.position.y, x: c.position.x, roll: c.rotation.z, pitch: c.rotation.x, fov: h.player.fovKick, gait: { ...h.player.gait } });
  }
  ctx.input.moveZ = ctx.input.moveX = 0;
  return out;
}

test('motionScale: full 1, reduced 0.4, off 0; unknown or missing → full', () => {
  assert.equal(motionScale({ cameraMotion: 'full' }), 1);
  assert.equal(motionScale({ cameraMotion: 'reduced' }), 0.4);
  assert.equal(motionScale({ cameraMotion: 'off' }), 0);
  assert.equal(motionScale({}), 1);
  assert.equal(motionScale(null), 1);
  assert.equal(motionScale({ cameraMotion: 'wobbly' }), 1);
  assert.ok(Object.isFrozen(MOTION_SCALE));
  assert.equal(floored(0, 0.3), 0.3);
  assert.equal(floored(0.4, 0.3), 0.4);
  assert.equal(handScale(0), 0.5);
  assert.equal(handScale(1), 1);
});

test('Camera motion Off: walking keeps the eye at exactly eye height, no roll, no bob', () => {
  const run = walk({ motion: 'off', moveZ: 0.6, moveX: 0.3, frames: 150 });
  assert.ok(run.at(-1).gait.amp > 0.5, 'the body is walking');
  for (const f of run.slice(30)) {
    assert.equal(f.y, EYE, 'eye height');
    assert.equal(f.roll, 0, 'roll');
    assert.ok(Math.abs(f.pitch - h.player.pitch) < 1e-12, 'no breath in the pitch');
  }
  // the camera sits straight over the feet: no sideways sway either
  const p = h.player.pos;
  assert.ok(Math.abs(ctx.camera.position.x - p.x) < 1e-12 && Math.abs(ctx.camera.position.z - p.z) < 1e-12);
});

test('Camera motion Full: the head bobs, dipping at the foot plants; Reduced bobs at 40%', () => {
  const full = walk({ motion: 'full', moveZ: 0.6, frames: 150 });
  const red = walk({ motion: 'reduced', moveZ: 0.6, frames: 150 });
  const range = (r) => Math.max(...r.slice(60).map((f) => f.y)) - Math.min(...r.slice(60).map((f) => f.y));
  assert.ok(range(full) > 0.02, `full bob ${range(full)}`);
  assert.ok(Math.abs(range(red) / range(full) - 0.4) < 0.08, `reduced/full ${(range(red) / range(full)).toFixed(2)}`);
});

test('a hurt flinch survives Camera motion Off at 30%', () => {
  h.reset();
  ctx.settings.cameraMotion = 'off';
  h.player.damage(16, { relYaw: 0.5 });
  let peak = 0;
  for (let i = 0; i < 12; i++) {
    h.step(1);
    peak = Math.max(peak, Math.abs(ctx.camera.rotation.x - h.player.pitch));
  }
  ctx.settings.cameraMotion = 'full';
  h.player.damage(16, { relYaw: 0.5 });
  let full = 0;
  for (let i = 0; i < 12; i++) {
    h.step(1);
    full = Math.max(full, Math.abs(ctx.camera.rotation.x - h.player.pitch));
  }
  assert.ok(peak > 0 && Math.abs(peak / full - 0.3) < 0.05, `off/full flinch ${(peak / full).toFixed(2)}`);
});

test('footfall fires twice per bob cycle, once at each multiple of PI, alternating feet', () => {
  const steps = [];
  const off = ctx.events.on('footfall', (e) => steps.push({ ...e, phase: h.player.gait.phase }));
  try {
    const run = walk({ moveZ: 1, frames: 240 });
    const cycles = run.at(-1).gait.phase / (2 * Math.PI);
    assert.ok(cycles > 4, `${cycles.toFixed(1)} cycles`);
    assert.equal(steps.length, Math.floor(run.at(-1).gait.phase / Math.PI));
    for (let i = 1; i < steps.length; i++) assert.equal(steps[i].foot, -steps[i - 1].foot, 'alternating feet');
    // each lands just past its multiple of PI (within one frame's travel at a sprint)
    for (const s of steps) assert.ok(s.phase % Math.PI < 0.6, `phase ${s.phase}`);
    assert.ok(steps.at(-1).speed > 6, 'the payload carries the sprint speed');
  } finally {
    off();
  }
});

test('the sprint: bigger bob, quicker cadence per metre than a fixed stride would give, the FOV push', () => {
  const jog = walk({ moveZ: 0.6, frames: 120 });
  const sprint = walk({ moveZ: 1, frames: 120 });
  assert.ok(sprint.at(-1).gait.amp > 1.5 && jog.at(-1).gait.amp <= 1.0001, `amp ${sprint.at(-1).gait.amp} vs ${jog.at(-1).gait.amp}`);
  assert.ok(sprint.at(-1).gait.sprint > 0.95 && jog.at(-1).gait.sprint < 0.01);
  assert.ok(Math.abs(sprint.at(-1).fov - FOV_SPRINT) < 0.1, `fov ${sprint.at(-1).fov}`);
  assert.equal(jog.at(-1).fov, 0);
  // eased: no step of more than ~0.5° a frame
  for (let i = 1; i < sprint.length; i++) assert.ok(Math.abs(sprint[i].fov - sprint[i - 1].fov) < 0.5);
  // Off and LOW: no push at all
  assert.equal(walk({ moveZ: 1, motion: 'off', frames: 60 }).at(-1).fov, 0);
  assert.equal(walk({ moveZ: 1, quality: 'low', frames: 60 }).at(-1).fov, 0);
  assert.ok(Math.abs(walk({ moveZ: 1, motion: 'reduced', frames: 120 }).at(-1).fov - 0.4 * FOV_SPRINT) < 0.1);
  ctx.quality = 'medium';
});

test('a sprint cut short by death eases its FOV push out (gameover would otherwise keep it)', () => {
  walk({ moveZ: 1, frames: 120 });
  assert.ok(h.player.fovKick > 3);
  h.player.alive = false;
  for (let i = 0; i < 120; i++) h.step(1);
  assert.ok(h.player.fovKick < 0.05, `fov ${h.player.fovKick}`);
  h.reset();
});

test('exert builds in a sprint, deepens the breath and fades over ~4 s', () => {
  const run = walk({ moveZ: 1, frames: 240 });
  const e = run.at(-1).gait.exert;
  assert.ok(e > 0.9, `exert ${e}`);
  // stand: it falls back over EXERT_FALL (4 s)
  for (let i = 0; i < 120; i++) h.step(1);
  const e2 = h.player.gait.exert;
  assert.ok(e2 < e - 0.3 && e2 > e - 0.6, `after 2 s: ${e2}`);
  for (let i = 0; i < 180; i++) h.step(1);
  assert.equal(h.player.gait.exert, 0);
});

test('fovKick: named channels are summed, scaled and clamped to [-2, +6] degrees', () => {
  assert.equal(FOV_KICK_MIN, -2);
  assert.equal(FOV_KICK_MAX, 6);
  assert.equal(sumFovKick({ sprint: 4, push: 1 }), 5);
  assert.equal(sumFovKick({ sprint: 4, push: 5 }), 6);
  assert.equal(sumFovKick({ sprint: 0, push: -9 }), -2);
  assert.equal(sumFovKick({ sprint: 4, push: 4 }, 0.4), 3.2);
  assert.equal(sumFovKick({ sprint: 4, push: NaN }), 4);
  assert.equal(sumFovKick({ sprint: 4, push: 4 }, 0), 0);
  // through the player: the epic beats' 'push' channel; the sprint channel is the player's own
  h.reset();
  ctx.settings.cameraMotion = 'full';
  h.player.setFovKick('push', 10);
  assert.equal(h.player.fovKick, 6);
  h.player.setFovKick('sprint', 3);
  assert.equal(h.player.fovKick, 6);
  h.player.setFovKick('push', -1.5);
  assert.equal(h.player.fovKick, -1.5);
  ctx.settings.cameraMotion = 'off';
  assert.equal(h.player.fovKick, 0);
  ctx.settings.cameraMotion = 'full';
  h.reset();
  assert.equal(h.player.fovKick, 0, 'reset clears the channels');
});

test('surfaces: every chapter walks on a ground that has its own step', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const want = { ismarus: 'sand', lotus: 'grass', cyclops: 'stone', laestrygonians: 'sand', circe: 'grass', hades: 'sand', sirens: 'wood', scylla: 'wood', thrinacia: 'grass', scheria: 'sand', irus: 'stone', bow: 'stone', laertes: 'grass' };
  for (const c of CHAPTERS) {
    assert.equal(surfaceOf(c.scene), want[c.id], c.id);
    assert.ok(SURFACE_STEP[surfaceOf(c.scene)], c.id);
  }
  assert.equal(surfaceOf(null), null);
  assert.equal(LOW_HP, 0.3);
});
