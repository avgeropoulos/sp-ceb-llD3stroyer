// The world's air (gfx/world/ambient.js, gfx/world/birds.js): set descriptors merge into at most
// two ambient layers and one flock, counts follow the quality budget (none outdoors at low), and
// switching scenes only rewrites uniforms and counts: the one material (and so its program) stays.
// Run: node --test odyssey/tests/unit/world-air.test.mjs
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
const A = await import('../../src/main/assets/game/js/gfx/world/ambient.js');
const B = await import('../../src/main/assets/game/js/gfx/world/birds.js');

const motes = { kind: 'motes', count: 250, anchor: [0, 3, 0], box: [4, 6, 4], beam: { a: [0, 6, 0], b: [1, 0, 0], r: 1.5 } };
const embers = { kind: 'embers', count: 150, anchor: [0, 0.3, 0], box: [1, 3, 1] };
const pollen = { kind: 'pollen', count: 240, box: [14, 4.5, 14] };

test('mergeAmbient: layers in scene order, at most two, unknown kinds dropped', () => {
  assert.deepEqual(A.mergeAmbient([]), []);
  assert.deepEqual(A.mergeAmbient([undefined, null]), []);
  assert.deepEqual(A.mergeAmbient([[motes, embers]]), [motes, embers]);
  assert.deepEqual(A.mergeAmbient([pollen, [motes, embers]]), [pollen, motes]);
  assert.deepEqual(A.mergeAmbient([{ kind: 'snow' }, pollen]), [pollen]);
});

test('ambientLayout: budget per quality, nothing outdoors at low, embers kept indoors at low', () => {
  for (const q of ['low', 'medium', 'high']) {
    const ls = A.ambientLayout([motes, embers], q, true);
    const total = ls.reduce((a, l) => a + l.n, 0);
    assert.ok(total <= A.AMBIENT_BUDGET[q], `${q}: ${total}`);
    assert.ok(ls.some((l) => l.kind === 'embers'), q);
  }
  assert.equal(A.ambientLayout([motes, embers], 'high', true).reduce((a, l) => a + l.n, 0), 400);
  assert.deepEqual(A.ambientLayout([pollen], 'low', false), []);
  assert.ok(A.ambientLayout([pollen], 'medium', false)[0].n > 0);
  // Over-asking is capped at the budget.
  const big = A.ambientLayout([{ ...pollen, count: 900 }, { ...embers, count: 900 }], 'medium', false);
  assert.equal(big.reduce((a, l) => a + l.n, 0), A.AMBIENT_BUDGET.medium);
});

test('ambient: configure switches scenes by uniforms only (same material, no recompile)', () => {
  const amb = A.createAmbient(THREE, { quality: 'medium', time: { value: 0 } });
  const mat = amb.mesh.material;
  const { uuid, version } = mat;
  const vs = mat.vertexShader;
  amb.configure([motes, embers], true);
  assert.equal(amb.mesh.visible, true);
  assert.equal(amb.count, amb.layers[0].n + amb.layers[1].n);
  assert.equal(amb.uniforms.uSplit.value, amb.layers[0].n);
  assert.equal(amb.uniforms.uA.value[1].x, A.AMBIENT_KINDS.embers);
  assert.equal(amb.uniforms.uBeamB.value.w, 0, 'the motes layer reads the beam');
  amb.flicker = 1.1;
  amb.configure([pollen], false);
  assert.equal(amb.uniforms.uBeamB.value.w, -1, 'no beam outdoors');
  assert.equal(amb.uniforms.uFlicker.value, 1, 'flicker resets with the scene');
  assert.equal(amb.uniforms.uA.value[0].x, A.AMBIENT_KINDS.pollen);
  amb.configure([], false);
  assert.equal(amb.count, 0);
  assert.equal(amb.mesh.visible, false);
  assert.equal(mat.uuid, uuid);
  assert.equal(mat.version, version, 'no needsUpdate: the program is kept');
  assert.equal(mat.vertexShader, vs);
  assert.equal(amb.mesh.material, mat);
  // The instance buffer is sized for the quality once: the scene's air plus the storm's rain.
  assert.equal(amb.mesh.geometry.attributes.aSeed.count, A.AMBIENT_BUDGET.medium + A.RAIN_BUDGET.medium);
});

test('ambient: unanchored layers follow the camera, anchored ones stay', () => {
  const amb = A.createAmbient(THREE, { quality: 'high', time: { value: 0 } });
  amb.configure([pollen, embers], false);
  const cam = new THREE.PerspectiveCamera();
  cam.position.set(10, 2, -30);
  cam.updateMatrixWorld();
  amb.update(cam);
  const c0 = amb.uniforms.uC.value[0];
  assert.ok(Math.hypot(c0.x - 10, c0.z + 30) < 14 * 0.31 + 1e-6, 'centred just ahead of the camera');
  assert.deepEqual(amb.uniforms.uC.value[1].toArray().slice(0, 3), [0, 0.3, 0]);
});

test('mergeBirds / birdCount: the last flock wins; counts per quality', () => {
  const gull = { kind: 'gull', centre: [0, 0, 0], radius: 14, height: 10 };
  const bat = { kind: 'bat', centre: [0, 0, 0], radius: 6, height: 3, followCamera: true };
  assert.equal(B.mergeBirds([]), null);
  assert.equal(B.mergeBirds([gull, bat]), bat);
  assert.equal(B.mergeBirds([gull, { kind: 'eagle' }]), gull);
  assert.equal(B.birdCount(gull, 'high'), 16);
  assert.equal(B.birdCount(gull, 'medium'), 10);
  assert.equal(B.birdCount(gull, 'low'), 4);
  assert.equal(B.birdCount({ ...gull, n: 8 }, 'high'), 8);
  assert.equal(B.birdCount(null, 'high'), 0);
  assert.ok('bat' in B.BIRD_KINDS);
});

test('birds: configure keeps the material; followCamera tracks the camera; fog density follows', () => {
  const fog = new THREE.FogExp2(0xffffff, 0.002);
  const birds = B.createBirds(THREE, { quality: 'medium', time: { value: 0 }, fog });
  const mat = birds.mesh.material;
  const { uuid, version } = mat;
  birds.configure({ kind: 'gull', centre: [6, 0, -2], radius: 15, height: 11, n: 14 });
  assert.equal(birds.count, 9);
  assert.equal(birds.mesh.visible, true);
  assert.equal(birds.uniforms.uKind.value, 0);
  birds.configure({ kind: 'bat', centre: [0, 4, 0], radius: 5, height: 2, followCamera: true });
  assert.equal(birds.uniforms.uKind.value, 1);
  const cam = new THREE.PerspectiveCamera();
  cam.position.set(3, 1.6, 7);
  fog.density = 0.01;
  birds.update(cam);
  assert.deepEqual(birds.uniforms.uCentre.value.toArray(), [3, 4, 7]);
  assert.equal(birds.uniforms.uFogDensity.value, 0.01);
  birds.configure(null);
  assert.equal(birds.mesh.visible, false);
  assert.equal(birds.count, 0);
  assert.equal(mat.uuid, uuid);
  assert.equal(mat.version, version);
  assert.equal(birds.mesh.geometry.index.count, 12, 'four triangles');
});
