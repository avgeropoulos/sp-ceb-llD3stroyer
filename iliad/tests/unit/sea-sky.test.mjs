// Sea and sky (gfx/world/sky.js seaLook, gfx/world/sea.js applySeaLook, the ship's stroke): the
// sea's look falls back to the water's old constants when a preset says nothing, sets override
// presets, whitecaps are off at low quality, the look changes only uniforms (never the program),
// and the ship's stroke phase is the one its oars are posed with.
// Run: node --test odyssey/tests/unit/sea-sky.test.mjs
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
const { PRESETS, SEA_DEFAULTS, seaLook } = await import('../../src/main/assets/game/js/gfx/world/sky.js');
const { makeWaterMaterial, applySeaLook } = await import('../../src/main/assets/game/js/gfx/world/sea.js');
const { oarPhase, STROKE_RATE, SPLASH_RATE } = await import('../../src/main/assets/game/js/gfx/world/sets/ship.js');

/** The water material with a stand-in for world.js's patch: records the shader hook. */
function water() {
  let extra = null;
  const mat = makeWaterMaterial(new THREE.Texture(), { value: 0 }, (m, opts) => {
    extra = opts.extra;
  });
  return { mat, extra };
}
const rgb = (c) => [c.r, c.g, c.b].map((v) => +v.toFixed(4));

test('seaLook: a preset without sea fields gives the water its old constants', () => {
  const { mat } = water();
  const u = mat.userData.seaUniforms;
  const look = seaLook(PRESETS.morning, null, null, 'medium');
  assert.deepEqual(look.shallow, SEA_DEFAULTS.shallow);
  assert.deepEqual(look.deep, SEA_DEFAULTS.deep);
  assert.equal(look.chop, SEA_DEFAULTS.chop);
  assert.equal(look.whitecap, 0);
  assert.equal(look.env, 1, 'no sky given: full reflection');
  // The defaults are what makeWaterMaterial starts with (the look before presets had a say).
  assert.deepEqual(rgb(u.wShallow.value), SEA_DEFAULTS.shallow.map((v) => +v.toFixed(4)));
  assert.deepEqual(rgb(u.wDeep.value), SEA_DEFAULTS.deep.map((v) => +v.toFixed(4)));
  assert.equal(mat.normalScale.x, SEA_DEFAULTS.chop);
  assert.equal(u.wWhitecap.value, 0);
});

test('seaLook: set override beats preset beats default, field by field', () => {
  const p = { ...PRESETS.noon, seaDeep: [0.1, 0, 0], chop: 0.5, whitecap: 0.4 };
  const look = seaLook(p, { deep: [0, 0.1, 0], whitecap: 0.9 }, null, 'medium');
  assert.deepEqual(look.deep, [0, 0.1, 0], 'set wins');
  assert.equal(look.whitecap, 0.9, 'set wins');
  assert.equal(look.chop, 0.5, 'preset where the set is silent');
  assert.deepEqual(look.shallow, SEA_DEFAULTS.shallow, 'default where both are silent');
  assert.equal(seaLook(p, { whitecap: 0.9 }, null, 'low').whitecap, 0, 'no whitecaps at low quality');
  assert.equal(seaLook(p, { env: 0.6 }, null, 'medium').env, 0.6);
});

test('seaLook: a bright sky is mirrored a little less, a dark one at full strength', () => {
  const bright = seaLook(PRESETS.afternoon, null, [0.6, 0.6, 0.6], 'medium').env;
  const dark = seaLook(PRESETS.afternoon, null, [0.01, 0.01, 0.01], 'medium').env;
  assert.equal(dark, 1);
  assert.ok(bright < 1 && bright >= 0.8, `bright-sky env ${bright}`);
});

test('presets: wine-dark at dusk and in the underworld; no sun over Hades', () => {
  for (const [name, p] of Object.entries(PRESETS)) {
    const l = seaLook(p, null, [0.2, 0.2, 0.2], 'high');
    for (const v of [...l.shallow, ...l.deep, l.chop, l.whitecap, l.env]) assert.ok(Number.isFinite(v) && v >= 0, `${name}: ${v}`);
  }
  for (const name of ['dusk', 'underworld']) {
    const d = seaLook(PRESETS[name], null, null, 'medium').deep;
    assert.ok(d[0] > d[1] && d[0] > d[2], `${name} deep water is red-dominant: ${d}`);
  }
  const u = PRESETS.underworld;
  assert.equal(u.disc, 0, 'the sun disc is hidden');
  assert.equal(u.sun, 0, 'no direct sun');
  assert.ok(u.fog >= 0.01, 'close fog');
  assert.equal(PRESETS.noon.disc, undefined, 'other skies keep their disc (default 1)');
});

test('applySeaLook: uniforms and material values change, the program does not', () => {
  const { mat, extra } = water();
  // The sea's shader patch applies to the stock physical shader (whitecaps included).
  const sh = { uniforms: {}, vertexShader: THREE.ShaderLib.physical.vertexShader, fragmentShader: THREE.ShaderLib.physical.fragmentShader };
  extra(sh);
  assert.ok(sh.uniforms.wWhitecap, 'whitecap uniform bound');
  assert.match(sh.fragmentShader, /uniform float wWhitecap;/);
  assert.match(sh.fragmentShader, /wCap = min\( 1\.0, wWhitecap/);
  assert.match(sh.fragmentShader, /max\( body, fres \) \+ 0\.08, wCap \)/);
  const version = mat.version;
  const key = mat.customProgramCacheKey();
  const before = mat.onBeforeCompile;
  applySeaLook(mat, seaLook(PRESETS.dusk, { whitecap: 0.8 }, [0.3, 0.3, 0.3], 'medium'));
  const u = mat.userData.seaUniforms;
  assert.deepEqual(rgb(u.wDeep.value), PRESETS.dusk.seaDeep.map((v) => +v.toFixed(4)));
  assert.equal(u.wWhitecap.value, 0.8);
  assert.equal(mat.normalScale.x, PRESETS.dusk.chop);
  assert.ok(mat.envMapIntensity < 1);
  applySeaLook(mat, seaLook(PRESETS.dusk, { whitecap: 0.8 }, null, 'low'));
  assert.equal(u.wWhitecap.value, 0, 'low: whitecaps off through the uniform');
  assert.equal(mat.version, version, 'no needsUpdate: no recompile');
  assert.equal(mat.customProgramCacheKey(), key);
  assert.equal(mat.onBeforeCompile, before);
});

test('ship stroke: the phase the oars use, a catch every 2π; no splashes at low', () => {
  assert.equal(STROKE_RATE, 2.1);
  for (const t of [0, 0.37, 12.5, 333.3]) {
    assert.equal(oarPhase(t, 0), t * 2.1, 'stroke.phase = t·2.1 (the oar at z = 0)');
    assert.equal(oarPhase(t, 4), t * 2.1 - 4 * 0.05, 'benches behind lag a little');
  }
  assert.equal(SPLASH_RATE.low, 0);
  assert.ok(SPLASH_RATE.medium <= 2);
});
