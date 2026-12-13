// Regression tests for the CPU/stall fixes: world materials share a shader program whenever their
// patch options give the same GLSL (gfx/world/shaders.js), and only then.
// Run: node --test odyssey/tests/unit/perf-cpu.test.mjs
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
const { patchMaterial, worldProgramKey } = await import('../../src/main/assets/game/js/gfx/world/shaders.js');

const fog = { uniforms: {} };
const glsl = (opts) => {
  const m = patchMaterial(new THREE.MeshStandardMaterial(), opts);
  const sh = { vertexShader: THREE.ShaderLib.standard.vertexShader, fragmentShader: THREE.ShaderLib.standard.fragmentShader, uniforms: {} };
  m.onBeforeCompile(sh);
  return { key: m.customProgramCacheKey(), src: sh.vertexShader + '\n//--\n' + sh.fragmentShader };
};

test('world program key: materials that differ only by name share a program', () => {
  const a = glsl({ key: 'set-hallFloor', fog, ao: true });
  const b = glsl({ key: 'coastTimber', fog, ao: true });
  assert.equal(a.key, b.key);
  assert.equal(a.src, b.src);
  // uniform-only options (wind amplitude, fog scale, ground mean) do not split programs either
  const w1 = glsl({ key: 'grass', fog: { uniforms: {}, scale: 1 }, ao: true, foliage: true, wind: { time: { value: 0 }, amp: 1 } });
  const w2 = glsl({ key: 'coastLeaves', fog: { uniforms: {}, scale: 2 }, ao: true, foliage: true, wind: { time: { value: 0 }, amp: 0.55 } });
  assert.equal(w1.key, w2.key);
  assert.equal(w1.src, w2.src);
});

test('world program key: every option that changes the GLSL changes the key', () => {
  const variants = [
    { key: 'a' },
    { key: 'a', fog },
    { key: 'a', fog: { uniforms: {}, perFragment: true } },
    { key: 'a', fog, ao: true },
    { key: 'a', fog, ao: true, aoDirect: 0.75 }, // aoDirect is a literal in the source
    { key: 'a', fog, ground: { mean: 0.3 } },
    { key: 'a', fog, ground: { mean: 0.3, splatMap: new THREE.Texture() } },
    { key: 'a', fog, wind: { time: { value: 0 } } },
    { key: 'a', fog, foliage: true },
  ];
  const out = variants.map(glsl);
  assert.equal(new Set(out.map((o) => o.src)).size, variants.length);
  assert.equal(new Set(out.map((o) => o.key)).size, variants.length);
  // the default aoDirect is the same program as writing it out
  assert.equal(worldProgramKey({ key: 'x', ao: true }), worldProgramKey({ key: 'y', ao: true, aoDirect: 0.3 }));
});

test('world program key: an `extra` patch is arbitrary code, so it keeps a key of its own', () => {
  const extra = () => {};
  assert.notEqual(worldProgramKey({ key: 'sea', fog, extra }), worldProgramKey({ key: 'horde', fog, extra }));
  assert.notEqual(worldProgramKey({ key: 'sea', fog, extra }), worldProgramKey({ key: 'sea', fog }));
});

const GAME = '../../src/main/assets/game/js/';
const { createBones } = await import(GAME + 'gfx/characters/rig.js');
const { Animator } = await import(GAME + 'gfx/characters/anim.js');
const { buildModel } = await import(GAME + 'gfx/characters/models.js');
const { variantFor, KINDS } = await import(GAME + 'gfx/characters/kinds.js');
const { atlasRects } = await import(GAME + 'gfx/characters/atlas.js');

test('animator: bone writes skip the throwaway Euler; the pose itself is unchanged', () => {
  const rects = atlasRects('low');
  const { spec } = variantFor('spartan', {}, 3);
  const model = buildModel(spec, { ...rects.cloth, ...rects.metal }, 'low');
  const pose = (keepCallback) => {
    const { bones } = createBones(model.rest);
    const mesh = new THREE.Object3D();
    mesh.add(bones[0]);
    const root = new THREE.Group();
    root.add(mesh);
    root.rotation.y = 0.7;
    const an = new Animator({ bones, rest: model.rest, style: KINDS.spartan.style, mesh, root, seed: 3, right: 'spear', left: 'aspis' });
    if (keepCallback) for (const b of bones) b.quaternion._onChange(() => b.rotation.setFromQuaternion(b.quaternion, undefined, false));
    an.setGuard(true);
    an.play('thrust', { duration: 0.6 });
    for (let i = 0; i < 25; i++) an.update(1 / 60);
    root.updateMatrixWorld(true);
    return { bones, root, q: bones.flatMap((b) => b.quaternion.toArray()), p: bones.flatMap((b) => b.matrixWorld.elements) };
  };
  const fast = pose(false);
  const ref = pose(true);
  assert.deepEqual(fast.q, ref.q);
  assert.deepEqual(fast.p, ref.p);
  // the root (whose rotation.y the animator reads) keeps three's quaternion <-> rotation sync
  fast.root.quaternion.setFromAxisAngle(new THREE.Vector3(0, 1, 0), 1.2);
  assert.ok(Math.abs(fast.root.rotation.y - 1.2) < 1e-9);
});
