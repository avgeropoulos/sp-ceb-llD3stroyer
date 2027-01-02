/**
 * Sky and atmosphere: the Preetham `Sky`, a CPU port of its scattering model (so fog, sun and
 * hemisphere colours match the rendered sky exactly), time-of-day presets, and the PMREM
 * environment map captured from a sky scene with the sun disc hidden (DESIGN.md §11).
 */
import * as THREE from 'three';
import { Sky } from 'three/addons/Sky.js';
import { clamp, lerp } from '../../core/math.js';

const DEG = Math.PI / 180;

/**
 * Time-of-day presets. The pass runs east–west: −Z is west (the Persians), −X south (the
 * mountain), +X north (the gulf). Sun azimuths are nudged so the cliff never shades the line.
 * az: horizontal direction toward the sun (x, z). Intensities are artistic multipliers.
 */
/** The Sky shader's radiance is scaled by this so the scene sits at ordinary light levels. */
export const SKY_SCALE = 0.2;
const NO_TINT = [1, 1, 1];

/**
 * The sky's shoulder. Preetham's forward glow round a sun that stands in the view is many times
 * the radiance of the blue beside it, and the tone map turns all of it to one white sheet. A
 * preset's `glare` is the luminance (linear, before exposure) the glow may approach but not pass:
 * l' = l / (1 + min(l, GLARE_CAP·glare) / glare), the colour kept. The cap leaves the sun's disc,
 * thousands of times brighter, white. 0 or absent: no shoulder. The same curve is in the Sky's
 * shader, the fog's GLSL twin and skyRadiance, so far hills still fade into the sky they meet.
 */
export const GLARE_CAP = 12;
/** Scale of a sky colour of luminance `l` under a preset's glare. */
export function glareScale(l, glare) {
  return glare > 0 ? 1 / (1 + Math.min(l, GLARE_CAP * glare) / glare) : 1;
}

/** Colour saturation of the sky as captured into the environment map. */
export const ENV_SATURATION = 0.5;

export const PRESETS = {
  // Dawn looks west, away from the sun: a pale sky (tint) over a cliff in low, soft light, not a
  // night sky over a noon cliff. Dusk looks into the sun: a warm gradient, not a white blow-out.
  // glare: the sky's shoulder (GLARE_CAP), on every sky whose sun a turned head can look toward.
  dawn: { elev: 3.5, az: [0.5, 0.87], turbidity: 5.2, rayleigh: 2.1, mie: 0.0062, mieG: 0.85, exposure: 2.3, fog: 0.0009, sun: 1.6, hemi: 0.2, env: 0.5, clouds: 0.12, cloudDensity: 0.45, haze: 0.9, tint: [3.38, 2.29, 2.65] },
  morning: { elev: 22, az: [0.36, 0.93], turbidity: 4.4, rayleigh: 1.5, mie: 0.0048, mieG: 0.82, exposure: 1.1, fog: 0.00072, sun: 3.3, hemi: 0.2, env: 0.5, clouds: 0, cloudDensity: 0.38, haze: 0.75, glare: 0.9 },
  noon: { elev: 58, az: [0.5, 0.35], turbidity: 3.6, rayleigh: 1.2, mie: 0.0042, mieG: 0.8, exposure: 0.92, fog: 0.00068, sun: 3.6, hemi: 0.2, env: 0.55, clouds: 0, cloudDensity: 0.35, haze: 0.7, glare: 1.1 },
  afternoon: { elev: 30, az: [0.66, -0.75], turbidity: 4.6, rayleigh: 1.45, mie: 0.0052, mieG: 0.83, exposure: 1.02, fog: 0.00075, sun: 3.4, hemi: 0.2, env: 0.52, clouds: 0, cloudDensity: 0.38, haze: 0.8, glare: 0.9 },
  dusk: { elev: 4, az: [0.42, -0.91], turbidity: 5, rayleigh: 3.4, mie: 0.004, mieG: 0.9, exposure: 1.2, fog: 0.00095, sun: 4.4, hemi: 0.5, env: 1.1, clouds: 0.12, cloudDensity: 0.45, haze: 1, tint: [1.0, 0.74, 0.84], glare: 0.9,
    // Homer's oînops póntos: under the low red sun the deep water turns the colour of dark wine.
    seaShallow: [0.11, 0.05, 0.06], seaDeep: [0.03, 0.006, 0.014], chop: 0.34 },
  // Nightfall (the Night Raid): the sun just under the ridge, a cold blue sky, a dim warm horizon.
  nightfall: { elev: 0.6, az: [0.42, -0.91], turbidity: 5, rayleigh: 3.8, mie: 0.004, mieG: 0.9, exposure: 0.56, fog: 0.0014, sun: 0.9, hemi: 0.3, env: 0.55, clouds: 0.15, cloudDensity: 0.5, haze: 1, tint: [0.55, 0.6, 1.0] },
  // The Iliad, Book 10: the night raid, "the night was far gone, two parts of it past" (10.252-253).
  // A moonlit night bright enough to fight in: the sun far under the ridge, a cold blue sky and
  // fill light, the warm glow only at the horizon and in the camp fires. The direct light is the
  // moon's (`key`): high over the gulf and cold, so men and huts throw short blue shadows and the
  // bronze glints, instead of the red of a sun that has already set.
  moonlit: { elev: 1.2, az: [0.42, -0.91], turbidity: 4, rayleigh: 3.0, mie: 0.003, mieG: 0.85, exposure: 0.95, fog: 0.0016, sun: 0.7, hemi: 0.8, env: 0.95, clouds: 0.1, cloudDensity: 0.45, haze: 1, tint: [0.42, 0.52, 1.0],
    key: { elev: 42, az: [0.62, 0.55], color: [0.4, 0.58, 1.0], intensity: 0.66 } },
  // The Odyssey, Book 12: Zeus' squall off Thrinacia (12.403-406), "the son of Cronos set a dark
  // cloud over the hollow ship, and the sea grew dark beneath it". No sun disc, a low lead-grey sky
  // and close murk; the sea dark green-grey, running high, white-capped. The lightning flashes
  // (world.lightning) are what light it.
  // The lead grey is in the sky itself (a thin-blue, hazed, dimmed sky), not left to the clouds:
  // at low quality the sky draws none. The ship and men are dim under it (little sky fill, a
  // lowered exposure), so each flash shows them.
  storm: {
    elev: 32, az: [0.55, -0.83], turbidity: 12, rayleigh: 0.6, mie: 0.0008, mieG: 0.4, exposure: 0.88, fog: 0.0075, sun: 0.15, litSun: 0.5, disc: 0, hemi: 0.26, env: 0.22,
    clouds: 0.95, cloudDensity: 1, haze: 1, tint: [0.3, 0.32, 0.35], grey: 0.82,
    seaShallow: [0.045, 0.07, 0.07], seaDeep: [0.01, 0.022, 0.026], chop: 0.85, whitecap: 1,
  },
  // The Odyssey, Book 11: the edge of the world by the stream of Ocean, "shrouded in mist and
  // cloud; never does the shining sun look down on them" (11.15-16). A grey-violet murk with no
  // sun at all (disc 0, sun 0: the light is the sky's alone) and close fog. The hidden sun lies
  // just over the sea to the north, thin-aired (low turbidity and mie) so it leaves no glare,
  // only a faint dull-red band low round the horizon; the sea there is wine-dark.
  underworld: {
    elev: 3.5, az: [1, -0.2], turbidity: 4, rayleigh: 1.8, mie: 0.001, mieG: 0.4, exposure: 1.5, fog: 0.014, sun: 0, litSun: 0.8, disc: 0, hemi: 0.9, env: 0.7,
    clouds: 0.5, cloudDensity: 0.8, haze: 1, tint: [0.85, 0.68, 1.0],
    seaShallow: [0.07, 0.035, 0.05], seaDeep: [0.018, 0.005, 0.014], chop: 0.22,
  },
  // Interiors (STORY.md: the Cyclops' cave, the megaron). The sky is hidden and the sets' two
  // firelights carry the scene: only a dim, warm ambient here (tint warms the hemisphere light),
  // almost no sun, and the exposure raised so firelight reads.
  cave: { elev: 40, az: [0.3, 0.9], turbidity: 6, rayleigh: 1.5, mie: 0.005, mieG: 0.8, exposure: 1.55, fog: 0.0004, sun: 0.0, hemi: 0.1, env: 0.1, clouds: 0, cloudDensity: 0.4, haze: 0.4, tint: [1.4, 1.1, 0.85] },
  hall: { elev: 50, az: [0.4, 0.8], turbidity: 5, rayleigh: 1.4, mie: 0.0045, mieG: 0.8, exposure: 1.1, fog: 0.0003, sun: 0.0, hemi: 0.07, env: 0.05, clouds: 0, cloudDensity: 0.4, haze: 0.4, tint: [1.5, 1.1, 0.8] },
};

/**
 * The sea's look under a preset: body colours (shallows and deep water), chop (the wave normal
 * map's strength) and whitecaps (0 calm .. 1 a fresh breeze). Presets and sets may give any of
 * them (preset fields seaShallow, seaDeep, chop, whitecap, seaEnv; a set's `sea: { shallow, deep,
 * chop, whitecap, env }` wins over the preset); what neither gives falls back to SEA_DEFAULTS, the
 * look the water had before it changed with the hour.
 */
export const SEA_DEFAULTS = Object.freeze({ shallow: [0.05, 0.2, 0.19], deep: [0.006, 0.03, 0.045], chop: 0.3, whitecap: 0, env: 1 });

/**
 * Preset (+ optional set override) → { shallow, deep, chop, whitecap, env }. env weighs the sky's
 * reflection: the place's own weight (env, 1 by default) times a brightness term, since a bright
 * sky mirrored at full strength flattens the water to a white sheet: under one it drops by up to a
 * fifth (skyAvg: the preset's mean sky radiance, exposure applied here).
 * At low quality the whitecaps are off (a uniform at 0: the program is the same at every quality).
 */
export function seaLook(p, override, skyAvg, quality) {
  const o = override || {};
  const pick = (a, b, d) => (a !== undefined ? a : b !== undefined ? b : d);
  const lum = skyAvg ? (0.2126 * skyAvg[0] + 0.7152 * skyAvg[1] + 0.0722 * skyAvg[2]) * (p.exposure || 1) : 0;
  const t = clamp((lum - 0.15) / 0.35, 0, 1);
  return {
    shallow: pick(o.shallow, p.seaShallow, SEA_DEFAULTS.shallow),
    deep: pick(o.deep, p.seaDeep, SEA_DEFAULTS.deep),
    chop: pick(o.chop, p.chop, SEA_DEFAULTS.chop),
    whitecap: quality === 'low' ? 0 : pick(o.whitecap, p.whitecap, SEA_DEFAULTS.whitecap),
    env: pick(o.env, p.seaEnv, SEA_DEFAULTS.env) * (1 - 0.2 * t * t * (3 - 2 * t)),
  };
}

// Constants of three's Sky shader.
const TOTAL_RAYLEIGH = [5.804542996261093e-6, 1.3562911419845635e-5, 3.0265902468824876e-5];
const MIE_CONST = [1.8399918514433978e14, 2.7798023919660528e14, 4.0790479543861094e14];
const CUTOFF = 1.6110731556870734;
const STEEPNESS = 1.5;
const EE = 1000;

/** Sun direction (unit, toward the sun) for a preset. */
export function sunDirectionFor(p, out = [0, 0, 0]) {
  const e = p.elev * DEG;
  const l = Math.hypot(p.az[0], p.az[1]);
  out[0] = (Math.cos(e) * p.az[0]) / l;
  out[1] = Math.sin(e);
  out[2] = (Math.cos(e) * p.az[1]) / l;
  return out;
}

/** Per-sun scattering coefficients, exactly as the Sky vertex shader computes them. */
export function skyCoefficients(sun, turbidity, rayleigh, mie) {
  const zc = clamp(sun[1], -1, 1);
  const sunE = EE * Math.max(0, 1 - Math.exp(-((CUTOFF - Math.acos(zc)) / STEEPNESS)));
  const sunfade = 1 - clamp(1 - Math.exp(sun[1] / 450000), 0, 1);
  const rc = rayleigh - (1 - sunfade);
  const c = 0.2 * turbidity * 10e-18;
  return {
    sunE,
    betaR: TOTAL_RAYLEIGH.map((v) => v * rc),
    betaM: MIE_CONST.map((v) => 0.434 * c * v * mie),
  };
}

/**
 * Sky radiance (linear, pre-exposure) in a world direction; the Sky fragment shader without
 * clouds or sun disc, times the preset's tint.
 */
export function skyRadiance(dir, sun, coef, mieG, out = [0, 0, 0], tint = NO_TINT, grey = 0, glare = 0) {
  const za = Math.acos(Math.max(0, dir[1]));
  const inv = 1 / (Math.cos(za) + 0.15 * Math.pow(93.885 - za / DEG, -1.253));
  const sR = 8.4e3 * inv;
  const sM = 1.25e3 * inv;
  const ct = dir[0] * sun[0] + dir[1] * sun[1] + dir[2] * sun[2];
  const x = ct * 0.5 + 0.5;
  const rp = 0.05968310365946075 * (1 + x * x);
  const g2 = mieG * mieG;
  const mp = (0.07957747154594767 * (1 - g2)) / Math.pow(1 - 2 * mieG * ct + g2, 1.5);
  const fade = clamp(Math.pow(1 - sun[1], 5), 0, 1);
  const add = [0, 0.0003, 0.00075];
  for (let i = 0; i < 3; i++) {
    const bR = coef.betaR[i];
    const bM = coef.betaM[i];
    const fex = Math.exp(-(bR * sR + bM * sM));
    const base = (coef.sunE * (bR * rp + bM * mp)) / (bR + bM);
    let lin = Math.pow(base * (1 - fex), 1.5);
    lin *= lerp(1, Math.pow(base * fex, 0.5), fade);
    out[i] = ((lin + 0.1 * fex) * 0.04 + add[i]) * SKY_SCALE * tint[i];
  }
  if (grey > 0) {
    // A preset's grey pulls the colour toward its own luminance (the storm's lead-grey overcast).
    const l = 0.2126 * out[0] + 0.7152 * out[1] + 0.0722 * out[2];
    for (let i = 0; i < 3; i++) out[i] += (l - out[i]) * grey;
  }
  if (glare > 0) {
    const k = glareScale(0.2126 * out[0] + 0.7152 * out[1] + 0.0722 * out[2], glare);
    for (let i = 0; i < 3; i++) out[i] *= k;
  }
  return out;
}

/** Atmospheric transmittance toward a direction (the colour of direct sunlight). */
export function transmittance(dir, coef, out = [0, 0, 0]) {
  const za = Math.acos(Math.max(0, dir[1]));
  const inv = 1 / (Math.cos(za) + 0.15 * Math.pow(93.885 - za / DEG, -1.253));
  for (let i = 0; i < 3; i++) out[i] = Math.exp(-(coef.betaR[i] * 8.4e3 * inv + coef.betaM[i] * 1.25e3 * inv));
  return out;
}

/** three's ACESFilmicToneMapping on the CPU (linear in, linear display-referred out). */
export function acesFilmic(c, exposure, out = [0, 0, 0]) {
  const s = exposure / 0.6;
  const r = c[0] * s;
  const g = c[1] * s;
  const b = c[2] * s;
  // ACESInputMat (column-major in GLSL).
  const ir = 0.59719 * r + 0.35458 * g + 0.04823 * b;
  const ig = 0.076 * r + 0.90834 * g + 0.01566 * b;
  const ib = 0.0284 * r + 0.13383 * g + 0.83777 * b;
  const fit = (v) => (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.432951) + 0.238081);
  const fr = fit(ir);
  const fg = fit(ig);
  const fb = fit(ib);
  out[0] = clamp(1.60475 * fr - 0.53108 * fg - 0.07367 * fb, 0, 1);
  out[1] = clamp(-0.10208 * fr + 1.10813 * fg - 0.00605 * fb, 0, 1);
  out[2] = clamp(-0.00327 * fr - 0.07276 * fg + 1.07602 * fb, 0, 1);
  return out;
}

/** GLSL twin of skyRadiance, used by the sky-matched fog on world materials. */
export const SKY_GLSL = /* glsl */ `
uniform vec3 wSunDir;
uniform vec3 wBetaR;
uniform vec3 wBetaM;
uniform float wSunE;
uniform float wMieG;
uniform vec3 wSkyTint;
uniform float wSkyGrey;
uniform float wSkyGlare;
vec3 wSkyRadiance( vec3 dir ) {
  float za = acos( max( 0.0, dir.y ) );
  float inv = 1.0 / ( cos( za ) + 0.15 * pow( 93.885 - za * 57.2957795, -1.253 ) );
  vec3 fex = exp( -( wBetaR * ( 8.4e3 * inv ) + wBetaM * ( 1.25e3 * inv ) ) );
  float ct = dot( dir, wSunDir );
  float x = ct * 0.5 + 0.5;
  float rp = 0.0596831037 * ( 1.0 + x * x );
  float g2 = wMieG * wMieG;
  float mp = 0.0795774715 * ( 1.0 - g2 ) / pow( 1.0 - 2.0 * wMieG * ct + g2, 1.5 );
  vec3 base = wSunE * ( wBetaR * rp + wBetaM * mp ) / ( wBetaR + wBetaM );
  vec3 lin = pow( base * ( 1.0 - fex ), vec3( 1.5 ) );
  lin *= mix( vec3( 1.0 ), pow( base * fex, vec3( 0.5 ) ), clamp( pow( 1.0 - wSunDir.y, 5.0 ), 0.0, 1.0 ) );
  vec3 c = ( ( lin + 0.1 * fex ) * 0.04 + vec3( 0.0, 0.0003, 0.00075 ) ) * ${SKY_SCALE.toFixed(4)} * wSkyTint;
  c = mix( c, vec3( dot( c, vec3( 0.2126, 0.7152, 0.0722 ) ) ), wSkyGrey );
  return c / ( 1.0 + min( dot( c, vec3( 0.2126, 0.7152, 0.0722 ) ) * wSkyGlare, ${GLARE_CAP.toFixed(1)} ) );
}
`;

/**
 * A Preetham Sky whose output is multiplied by SKY_SCALE (patched once, before compilation).
 * With `saturation` < 1 (the environment-capture copy) the colour is pulled toward its own
 * luminance: Preetham skylight is far bluer than real skylight, and lighting with it turns every
 * shadow cyan.
 */
function scaledSky(saturation = 1) {
  const s = new Sky();
  const m = s.material;
  // skyTint stands in for what Preetham leaves out (chiefly ozone absorption, without which a
  // twilight sky turns teal); it is a uniform, so presets change it freely.
  m.uniforms.skyTint = { value: new THREE.Vector3(1, 1, 1) };
  // skyGrey: a preset's pull toward grey (the storm), a uniform like the tint.
  m.uniforms.skyGrey = { value: 0 };
  // skyGlare: 1 / the preset's glare (0: no shoulder); see GLARE_CAP.
  m.uniforms.skyGlare = { value: 0 };
  const grey = `vec3 skyC = texColor * ${SKY_SCALE.toFixed(4)} * skyTint;
      skyC = mix( skyC, vec3( dot( skyC, vec3( 0.2126, 0.7152, 0.0722 ) ) ), skyGrey );
      skyC /= 1.0 + min( dot( skyC, vec3( 0.2126, 0.7152, 0.0722 ) ) * skyGlare, ${GLARE_CAP.toFixed(1)} );`;
  const out = saturation < 1
    ? `${grey}
      gl_FragColor = vec4( mix( vec3( dot( skyC, vec3( 0.2126, 0.7152, 0.0722 ) ) ), skyC, ${saturation.toFixed(3)} ), 1.0 );`
    : `${grey}
      gl_FragColor = vec4( skyC, 1.0 );`;
  m.fragmentShader = `uniform vec3 skyTint;\nuniform float skyGrey;\nuniform float skyGlare;\n${m.fragmentShader.replace('gl_FragColor = vec4( texColor, 1.0 );', out)}`;
  if (!m.fragmentShader.includes(`* ${SKY_SCALE.toFixed(4)}`)) console.warn('world: Sky shader patch did not apply');
  return s;
}

/**
 * Creates the sky meshes, the env-capture scene and the shared atmosphere uniforms.
 * @returns {object} sky system; see the returned fields.
 */
export function createSky(ctx) {
  const { renderer } = ctx;
  const quality = ctx.quality || 'medium';

  const sky = scaledSky();
  sky.name = 'sky';
  sky.scale.setScalar(3000);
  sky.frustumCulled = false;
  // Drawn after all opaque geometry: its depth is the far plane, so only uncovered pixels shade.
  sky.renderOrder = 100000;
  sky.matrixAutoUpdate = false;
  sky.updateMatrix();

  // Environment capture: a second Sky without the sun disc, plus coarse proxies of the ground,
  // the cliff and the sea so bronze reflects the place instead of an endless horizon.
  const envScene = new THREE.Scene();
  const envSky = scaledSky(ENV_SATURATION);
  envSky.scale.setScalar(900);
  envSky.material.uniforms.showSunDisc.value = 0;
  envScene.add(envSky);
  const proxyMat = (c) => new THREE.MeshBasicMaterial({ color: c, side: THREE.DoubleSide, fog: false });
  const groundMat = proxyMat(0x7a6a55);
  const ground = new THREE.Mesh(new THREE.CircleGeometry(700, 32).rotateX(-Math.PI / 2), groundMat);
  ground.position.y = -1.7;
  envScene.add(ground);
  const seaMat = proxyMat(0x203040);
  const sea = new THREE.Mesh(new THREE.PlaneGeometry(690, 1400).rotateX(-Math.PI / 2), seaMat);
  sea.position.set(9.5 + 345, -1.65, 0);
  envScene.add(sea);
  const cliffMat = proxyMat(0x908878);
  const cliff = new THREE.Mesh(new THREE.PlaneGeometry(1400, 160).rotateY(Math.PI / 2), cliffMat);
  cliff.position.set(-9.5, 78, 0);
  envScene.add(cliff);

  let pmrem = new THREE.PMREMGenerator(renderer);
  let envRT = null;
  const envSize = quality === 'high' ? 256 : 128;

  // Shared uniforms of the sky-matched fog (patched world materials reference these objects).
  const fogUniforms = {
    wSunDir: { value: new THREE.Vector3(0, 1, 0) },
    wBetaR: { value: new THREE.Vector3() },
    wBetaM: { value: new THREE.Vector3() },
    wSunE: { value: 0 },
    wMieG: { value: 0.8 },
    wSkyTint: { value: new THREE.Vector3(1, 1, 1) },
    wSkyGrey: { value: 0 },
    wSkyGlare: { value: 0 },
  };

  const state = {
    sunDir: [0, 1, 0],
    keyDir: [0, 1, 0], // where the direct light comes from: the sun, or a preset's `key` (the moon)
    coef: null,
    preset: PRESETS.morning,
    sunColor: new THREE.Color(),
    sunIntensity: 3,
    hemiSky: new THREE.Color(),
    hemiGround: new THREE.Color(),
    fogColor: new THREE.Color(),
    horizon: new THREE.Color(),
    skyAvg: [0, 0, 0],
  };

  function applyUniforms(s, p, sun) {
    const u = s.material.uniforms;
    u.turbidity.value = p.turbidity;
    u.rayleigh.value = p.rayleigh;
    u.mieCoefficient.value = p.mie;
    u.mieDirectionalG.value = p.mieG;
    u.sunPosition.value.set(sun[0], sun[1], sun[2]);
    u.cloudCoverage.value = quality === 'low' ? 0 : p.clouds;
    u.cloudDensity.value = p.cloudDensity;
    u.cloudElevation.value = 0.75;
    u.cloudScale.value = 0.0003;
    u.cloudSpeed.value = 0.00002;
    const t = p.tint || NO_TINT;
    u.skyTint.value.set(t[0], t[1], t[2]);
    u.skyGrey.value = p.grey || 0;
    u.skyGlare.value = p.glare > 0 ? 1 / p.glare : 0;
    // The sun disc (a float uniform: no recompile). The env capture never shows it (it would
    // print a hot spot into every reflection); the visible sky hides it where the preset says
    // the sun never looks down (disc: 0, the underworld).
    if (s !== envSky) u.showSunDisc.value = p.disc ?? 1;
  }

  /** Recomputes everything derived from a preset (no GPU work except uniforms). */
  function compute(p) {
    const sun = sunDirectionFor(p, state.sunDir);
    const coef = skyCoefficients(sun, p.turbidity, p.rayleigh, p.mie);
    state.coef = coef;
    state.preset = p;
    applyUniforms(sky, p, sun);
    applyUniforms(envSky, p, sun);
    fogUniforms.wSunDir.value.set(sun[0], sun[1], sun[2]);
    fogUniforms.wBetaR.value.fromArray(coef.betaR);
    fogUniforms.wBetaM.value.fromArray(coef.betaM);
    fogUniforms.wSunE.value = coef.sunE;
    fogUniforms.wMieG.value = p.mieG;
    const tint = p.tint || NO_TINT;
    const grey = p.grey || 0;
    fogUniforms.wSkyTint.value.set(tint[0], tint[1], tint[2]);
    fogUniforms.wSkyGrey.value = grey;
    const glare = p.glare || 0;
    fogUniforms.wSkyGlare.value = glare > 0 ? 1 / glare : 0;

    // Direct sun: transmittance along the sun ray (golden at low elevations).
    // Raised to a power < 1 so a very low sun stays golden rather than blood red.
    const tr = transmittance(sun, coef).map((v) => Math.pow(v, 0.38));
    const tmax = Math.max(tr[0], tr[1], tr[2], 1e-6);
    state.sunColor.setRGB(tr[0] / tmax, tr[1] / tmax, tr[2] / tmax, THREE.LinearSRGBColorSpace);
    state.sunIntensity = p.sun;
    // A preset may light the ground from elsewhere than its sun (`key`: the moon of a moonlit
    // night, high and cold, while the sun under the ridge still colours the sky's edge).
    const key = p.key ? sunDirectionFor(p.key, state.keyDir) : ((state.keyDir[0] = sun[0]), (state.keyDir[1] = sun[1]), (state.keyDir[2] = sun[2]), state.keyDir);
    if (p.key) {
      state.sunColor.setRGB(p.key.color[0], p.key.color[1], p.key.color[2], THREE.LinearSRGBColorSpace);
      state.sunIntensity = p.key.intensity;
    }

    // Average sky radiance over the upper hemisphere (for the hemisphere light and proxies).
    const avg = [0, 0, 0];
    const tmp = [0, 0, 0];
    let n = 0;
    for (let i = 0; i < 6; i++) {
      const el = (8 + i * 14) * DEG;
      for (let j = 0; j < 12; j++) {
        const a = (j / 12) * Math.PI * 2;
        const w = Math.sin(el + 0.1);
        skyRadiance([Math.cos(el) * Math.cos(a), Math.sin(el), Math.cos(el) * Math.sin(a)], sun, coef, p.mieG, tmp, tint, grey, glare);
        avg[0] += tmp[0] * w;
        avg[1] += tmp[1] * w;
        avg[2] += tmp[2] * w;
        n += w;
      }
    }
    avg[0] /= n;
    avg[1] /= n;
    avg[2] /= n;
    state.skyAvg = avg;
    const hl = Math.max(avg[0], avg[1], avg[2], 1e-6);
    state.hemiSky.setRGB(lerp(1, avg[0] / hl, 0.35), lerp(1, avg[1] / hl, 0.35), lerp(1, avg[2] / hl, 0.35), THREE.LinearSRGBColorSpace);

    // Ground bounce: dusty limestone soil lit by sun and sky.
    const albedo = [0.36, 0.3, 0.22];
    const eSun = state.sunIntensity * Math.max(0, key[1]);
    const eSky = Math.PI * (avg[0] + avg[1] + avg[2]) / 3;
    const g = [0, 0, 0];
    for (let i = 0; i < 3; i++) g[i] = (albedo[i] * (eSun * state.sunColor.toArray()[i] + eSky * 1.6)) / Math.PI;
    groundMat.color.setRGB(g[0], g[1], g[2], THREE.LinearSRGBColorSpace);
    const gl = Math.max(g[0], g[1], g[2], 1e-6);
    state.hemiGround.setRGB(g[0] / gl, g[1] / gl, g[2] / gl, THREE.LinearSRGBColorSpace);
    // Cliff face (faces +X): lit by the sun when it is over the gulf.
    const rock = [0.5, 0.46, 0.4];
    const eCliff = state.sunIntensity * Math.max(0, key[0]) * 0.8 + eSky;
    cliffMat.color.setRGB((rock[0] * eCliff) / Math.PI, (rock[1] * eCliff) / Math.PI, (rock[2] * eCliff) / Math.PI, THREE.LinearSRGBColorSpace);
    // Fog colour for unpatched materials: the tone-mapped forward horizon (fog mixes after tone mapping).
    const hz = skyRadiance([0, 0.03, -1], sun, coef, p.mieG, [0, 0, 0], tint, grey, glare);
    // Sea seen at a grazing angle mirrors the horizon; water reflections that dip below the
    // horizon must not pick up something darker.
    const hzR = skyRadiance([1, 0.02, 0], sun, coef, p.mieG, [0, 0, 0], tint, grey, glare);
    seaMat.color.setRGB(hzR[0] * 0.8, hzR[1] * 0.82, hzR[2] * 0.85, THREE.LinearSRGBColorSpace);
    state.horizon.setRGB(hz[0], hz[1], hz[2], THREE.LinearSRGBColorSpace);
    const tm = acesFilmic(hz, p.exposure);
    state.fogColor.setRGB(tm[0], tm[1], tm[2], THREE.LinearSRGBColorSpace);
    return state;
  }

  /** Captures the PMREM environment (call after compute). Disposes the previous one. */
  function captureEnvironment() {
    const old = envRT;
    envRT = pmrem.fromScene(envScene, 0, 0.1, 1000, { size: envSize });
    envRT.texture.name = 'worldEnv';
    if (old) old.dispose();
    return envRT.texture;
  }

  /** After a WebGL context restore: fresh generator and capture. */
  function rebuild() {
    try {
      pmrem.dispose();
    } catch {
      /* context was lost; nothing to free */
    }
    pmrem = new THREE.PMREMGenerator(renderer);
    if (envRT) {
      try {
        envRT.dispose();
      } catch {
        /* ignore */
      }
      envRT = null;
    }
    return captureEnvironment();
  }

  /**
   * What the environment map mirrors besides the sky (STORY.md scenes): 'coast' the pass (ground,
   * gulf and cliff), 'sea' open water all round, 'interior' dark earth and rock all round.
   */
  const groundColor = new THREE.Color(0x7a6a55);
  function setSurroundings(base) {
    cliff.visible = base === 'coast';
    sea.visible = base === 'coast';
    groundMat.color.set(base === 'sea' ? 0x203040 : base === 'interior' ? 0x2a2018 : groundColor);
    ground.position.y = base === 'sea' ? -1.2 : -1.7;
  }

  return {
    sky,
    envSky,
    setSurroundings,
    fogUniforms,
    state,
    compute,
    captureEnvironment,
    rebuild,
    get envTexture() {
      return envRT ? envRT.texture : null;
    },
  };
}
