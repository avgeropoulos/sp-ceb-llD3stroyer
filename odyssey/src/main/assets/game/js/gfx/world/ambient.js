/**
 * The ambient layer: dust motes in a sunbeam, embers over a hearth, falling ash, drifting pollen
 * and field dust. One instanced quad mesh with one ShaderMaterial built once by createWorld: all
 * motion is in the vertex shader (uTime plus per-instance seeds), so a frame costs one draw call
 * and a few uniform writes, and switching scenes (configure) only rewrites uniforms and the
 * instance count, never the program.
 *
 * Sets describe what floats in their air with `ambient: layer | [layer, layer]`, where a layer is
 * { kind: 'motes'|'embers'|'ash'|'pollen', box: [x,y,z] m, count (at high quality), colour: [r,g,b],
 * rise m/s, swirl m, size m?, alpha?, anchor?: [x,y,z], beam?: { a:[x,y,z], b:[x,y,z], r } }.
 * Without an anchor the box follows the camera and the particles wrap through it (fract), so they
 * stay put in the world as the player walks; with one it stays where the set put it (a hearth, a
 * sunbeam). Up to two layers share the one draw: instances below uSplit belong to the first.
 */

/** Particles per quality (high is the reference the sets' counts are written for). */
export const AMBIENT_BUDGET = Object.freeze({ low: 60, medium: 220, high: 400 });
/**
 * Rain's own drops per quality, outside AMBIENT_BUDGET: a streak a pixel or two wide costs little
 * fill (the budget is for the soft discs), and at a few dozen drops a downpour reads as nothing.
 */
export const RAIN_BUDGET = Object.freeze({ low: 320, medium: 520, high: 700 });
/** Kind → shader branch id. */
export const AMBIENT_KINDS = Object.freeze({ motes: 0, embers: 1, ash: 2, pollen: 3, rain: 4 });
const MAX_LAYERS = 2;

/** Per-kind defaults, overridden by the set's layer. lit: how much the sky light tints it. */
const DEFAULTS = Object.freeze({
  motes: { colour: [1, 0.9, 0.72], rise: 0.01, swirl: 0.35, size: 0.045, alpha: 1.6, additive: 1, lit: 0 },
  embers: { colour: [0.95, 0.28, 0.05], rise: 0.7, swirl: 0.25, size: 0.07, alpha: 3, additive: 1, lit: 0 },
  ash: { colour: [0.42, 0.4, 0.38], rise: -0.25, swirl: 0.6, size: 0.05, alpha: 0.7, additive: 0, lit: 1 },
  pollen: { colour: [1, 0.94, 0.62], rise: 0.02, swirl: 0.6, size: 0.06, alpha: 1.2, additive: 1, lit: 1 },
  // Rain: thin streaks falling fast, slanted by the wind; size is the streak's width.
  // Half lit, so the streaks stay paler than a dark storm sky behind them.
  rain: { colour: [0.72, 0.76, 0.84], rise: -9, swirl: 0.05, size: 0.016, alpha: 0.6, additive: 0, lit: 0.5 },
});

const budgetFor = (quality) => AMBIENT_BUDGET[quality] ?? AMBIENT_BUDGET.medium;

/**
 * The active sets' ambient descriptors in scene order → at most two layers (later sets' layers
 * after earlier ones). Unknown kinds and empty entries are dropped.
 */
export function mergeAmbient(descs) {
  const out = [];
  for (const d of descs || []) {
    if (!d) continue;
    for (const l of Array.isArray(d) ? d : [d]) {
      if (l && Object.prototype.hasOwnProperty.call(AMBIENT_KINDS, l.kind) && out.length < MAX_LAYERS) out.push(l);
    }
  }
  return out;
}

/**
 * Layers → resolved layers with instance counts for this quality: each layer's count scaled from
 * high by the budget, the total capped at the budget. Outdoors at low the air is empty (every
 * fill-rate millisecond goes to the scene there); indoors at low the hearth still sparks.
 */
export function ambientLayout(layers, quality, indoor) {
  const budget = budgetFor(quality);
  // Rain is weather, not decoration: it keeps falling at low (where the outdoor air is otherwise empty).
  if (!indoor && quality === 'low') layers = layers.filter((l) => l.kind === 'rain');
  const scale = budget / AMBIENT_BUDGET.high;
  let left = budget;
  const out = [];
  for (const l of layers) {
    const def = DEFAULTS[l.kind];
    const rain = l.kind === 'rain';
    const n = rain
      ? Math.min(RAIN_BUDGET[quality] ?? RAIN_BUDGET.medium, Math.max(0, Math.round(l.count ?? 600)))
      : Math.min(left, Math.max(0, Math.round((l.count ?? 120) * scale)));
    if (n <= 0) continue;
    if (!rain) left -= n;
    out.push({
      kind: l.kind,
      n,
      box: l.box || [12, 5, 12],
      colour: l.colour || def.colour,
      rise: l.rise ?? def.rise,
      swirl: l.swirl ?? def.swirl,
      size: l.size ?? def.size,
      alpha: l.alpha ?? def.alpha,
      additive: l.additive ?? def.additive,
      lit: l.lit ?? def.lit,
      anchor: l.anchor || null,
      beam: l.beam || null,
    });
  }
  return out;
}

/**
 * @param {typeof import('three')} THREE
 * @param {{ quality: string, time: { value: number }, light?: { value: object } }} opts
 */
export function createAmbient(THREE, { quality = 'medium', time, light } = {}) {
  const max = budgetFor(quality) + (RAIN_BUDGET[quality] ?? RAIN_BUDGET.medium);
  const quad = new THREE.PlaneGeometry(1, 1);
  const geo = new THREE.InstancedBufferGeometry();
  geo.index = quad.index;
  geo.setAttribute('position', quad.attributes.position);
  geo.setAttribute('uv', quad.attributes.uv);
  // Seeds from a fixed LCG, so a scene looks the same on every visit and in every test.
  const seed = new Float32Array(Math.max(1, max) * 4);
  let s = 12345;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  for (let i = 0; i < max; i++) seed.set([rnd(), rnd(), rnd(), i], i * 4);
  geo.setAttribute('aSeed', new THREE.InstancedBufferAttribute(seed, 4));
  geo.instanceCount = 0;

  const vec4s = () => [new THREE.Vector4(), new THREE.Vector4()];
  const uniforms = {
    uTime: time || { value: 0 },
    uSplit: { value: 0 },
    uA: { value: vec4s() }, // kind, rise, swirl, size
    uB: { value: vec4s() }, // box xyz, sky-light mix
    uC: { value: vec4s() }, // centre xyz, alpha
    uCol: { value: vec4s() }, // colour rgb, additive
    uBeamA: { value: new THREE.Vector4() }, // point a, radius
    uBeamB: { value: new THREE.Vector4(0, 0, 0, -1) }, // point b, the layer it lights (-1: none)
    uBeamGain: { value: 1 },
    uFlicker: { value: 1 },
    uLight: light || { value: new THREE.Color(1, 1, 1) },
  };
  const material = new THREE.ShaderMaterial({
    name: 'worldAmbient',
    uniforms,
    vertexShader: /* glsl */ `
      attribute vec4 aSeed;
      uniform float uTime;
      uniform float uSplit;
      uniform vec4 uA[ 2 ];
      uniform vec4 uB[ 2 ];
      uniform vec4 uC[ 2 ];
      uniform vec4 uCol[ 2 ];
      uniform vec4 uBeamA;
      uniform vec4 uBeamB;
      uniform float uBeamGain;
      uniform float uFlicker;
      uniform vec3 uLight;
      varying vec2 vUv;
      varying vec3 vCol;
      varying float vA;
      varying float vAdd;
      void main() {
        int L = aSeed.w < uSplit ? 0 : 1;
        vec4 A = uA[ L ];
        vec3 box = uB[ L ].xyz;
        vec3 c = uC[ L ].xyz;
        vec3 s = aSeed.xyz;
        float t = uTime;
        float a = uC[ L ].w;
        vec3 col = uCol[ L ].rgb;
        vec3 p;
        if ( A.x > 0.5 && A.x < 1.5 ) {
          // Embers: each rises from the anchor on its own clock, spreading, cooling and dimming
          // with the firelight's flicker.
          float sp = 0.6 + 0.8 * fract( s.x * 7.13 + s.z * 3.7 );
          float life = fract( s.y + t * A.y * sp / box.y );
          vec2 d = ( s.xz - 0.5 ) * box.xz * ( 0.25 + life );
          d += A.z * life * vec2( sin( t * 1.7 + s.x * 40.0 ), cos( t * 1.3 + s.z * 40.0 ) );
          p = c + vec3( d.x, life * box.y, d.y );
          a *= smoothstep( 0.0, 0.06, life ) * pow( 1.0 - life, 1.5 ) * uFlicker;
          a *= 0.6 + 0.4 * sin( t * ( 9.0 + s.x * 14.0 ) + s.z * 30.0 );
          col = mix( vec3( 1.0, 0.55, 0.2 ), col, smoothstep( 0.0, 0.4, life ) );
        } else {
          // Motes, ash, pollen: a slow wander plus a steady rise (or fall), wrapped through the box
          // around c so the volume can follow the camera while each particle keeps its world place.
          vec3 w = s * box + A.z * vec3(
            sin( t * ( 0.21 + 0.17 * s.y ) + s.x * 31.0 ),
            sin( t * ( 0.17 + 0.13 * s.z ) + s.y * 17.0 ) * 0.5,
            cos( t * ( 0.19 + 0.11 * s.x ) + s.z * 23.0 ) );
          float rate = 0.7 + 0.6 * s.z;
          w.y += A.y * t * rate;
          // Rain drifts with the wind it slants in (the streak below leans the same way).
          w.xz -= step( 3.5, A.x ) * vec2( 0.15, 0.05 ) * A.y * t * rate;
          vec3 f = fract( ( w - c ) / box + 0.5 );
          p = c + ( f - 0.5 ) * box;
          vec3 e = min( f, 1.0 - f );
          a *= smoothstep( 0.0, 0.12, e.x ) * smoothstep( 0.0, 0.12, e.y ) * smoothstep( 0.0, 0.12, e.z );
          // Pollen and motes catch the light now and then as they turn.
          a *= 0.7 + 0.3 * sin( t * ( 0.8 + s.y ) + s.x * 50.0 );
        }
        if ( uBeamB.w == float( L ) ) {
          // Dust shows only where the light falls through it: by distance to the beam's axis.
          vec3 ab = uBeamB.xyz - uBeamA.xyz;
          float h = clamp( dot( p - uBeamA.xyz, ab ) / dot( ab, ab ), 0.0, 1.0 );
          float r = length( p - uBeamA.xyz - ab * h );
          a *= mix( 0.06, 1.0, 1.0 - smoothstep( uBeamA.w * 0.45, uBeamA.w, r ) ) * uBeamGain;
        }
        col *= mix( vec3( 1.0 ), uLight, uB[ L ].w );
        vec4 mv = viewMatrix * vec4( p, 1.0 );
        float z = -mv.z;
        a *= smoothstep( 0.3, 0.9, z );
        // World size, but never above 1% of the screen height (no near-camera blobs to fill).
        float size = A.w * ( 0.7 + 0.6 * s.z );
        size = min( size, 0.02 * z / projectionMatrix[ 1 ][ 1 ] );
        size *= step( 0.004, a );
        // Sparks streak upward (motion blur of a fast speck); the rest are round.
        float isEmber = step( 0.5, A.x ) * step( A.x, 1.5 );
        if ( A.x > 3.5 ) {
          // Rain: a streak along the fall (world down, leaning with the wind) as the camera sees it,
          // foreshortened when looking up or down it.
          vec2 d = ( viewMatrix * vec4( 0.15, -1.0, 0.05, 0.0 ) ).xy;
          float dl = length( d );
          d = dl > 1e-4 ? d / dl : vec2( 0.0, -1.0 );
          mv.xy += vec2( -d.y, d.x ) * position.x * size + d * position.y * 0.42 * dl;
        } else {
          mv.xy += position.xy * size * vec2( 1.0 - 0.3 * isEmber, 1.0 + 1.2 * isEmber );
        }
        gl_Position = projectionMatrix * mv;
        vUv = uv;
        vCol = col;
        vA = a;
        vAdd = uCol[ L ].w;
      }
    `,
    fragmentShader: /* glsl */ `
      varying vec2 vUv;
      varying vec3 vCol;
      varying float vA;
      varying float vAdd;
      void main() {
        float r = length( vUv - 0.5 ) * 2.0;
        // A soft disc with a full core: at 2–4 px a thin gaussian would vanish.
        float m = smoothstep( 1.0, 0.25, r );
        gl_FragColor = vec4( vCol, 1.0 );
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
        // Premultiplied: alpha 0 adds (sparks, lit dust), alpha a covers (ash).
        float al = min( 1.0, vA * m );
        gl_FragColor = vec4( gl_FragColor.rgb * al, al * ( 1.0 - vAdd ) );
      }
    `,
    transparent: true,
    depthWrite: false,
    blending: THREE.CustomBlending,
    blendEquation: THREE.AddEquation,
    blendSrc: THREE.OneFactor,
    blendDst: THREE.OneMinusSrcAlphaFactor,
    fog: false,
  });
  const mesh = new THREE.Mesh(geo, material);
  mesh.name = 'worldAmbient';
  mesh.frustumCulled = false;
  mesh.matrixAutoUpdate = false;
  mesh.renderOrder = 7;
  mesh.visible = false;

  let layers = [];
  const _fwd = new THREE.Vector3();

  /** Shows the scene's layers (mergeAmbient output); indoor: base 'interior'. Uniforms only. */
  function configure(list, indoor) {
    layers = ambientLayout(list || [], quality, !!indoor);
    let total = 0;
    uniforms.uBeamB.value.w = -1;
    uniforms.uBeamGain.value = 1;
    uniforms.uFlicker.value = 1;
    layers.forEach((l, i) => {
      total += l.n;
      uniforms.uA.value[i].set(AMBIENT_KINDS[l.kind], l.rise, l.swirl, l.size);
      uniforms.uB.value[i].set(l.box[0], l.box[1], l.box[2], l.lit);
      const c = l.anchor || [0, 0, 0];
      uniforms.uC.value[i].set(c[0], c[1], c[2], l.alpha);
      uniforms.uCol.value[i].set(l.colour[0], l.colour[1], l.colour[2], l.additive);
      if (l.beam) {
        uniforms.uBeamA.value.set(l.beam.a[0], l.beam.a[1], l.beam.a[2], l.beam.r);
        uniforms.uBeamB.value.set(l.beam.b[0], l.beam.b[1], l.beam.b[2], i);
      }
    });
    uniforms.uSplit.value = layers.length ? layers[0].n : 0;
    geo.instanceCount = total;
    mesh.visible = total > 0;
  }

  /** Per frame: unanchored layers centre their box a little ahead of the camera. */
  function update(camera) {
    if (!mesh.visible || !camera) return;
    for (let i = 0; i < layers.length; i++) {
      const l = layers[i];
      if (l.anchor) continue;
      camera.getWorldDirection(_fwd);
      const c = uniforms.uC.value[i];
      c.x = camera.position.x + _fwd.x * l.box[0] * 0.3;
      c.y = camera.position.y + _fwd.y * l.box[1] * 0.3;
      c.z = camera.position.z + _fwd.z * l.box[2] * 0.3;
    }
  }

  return {
    mesh,
    material,
    uniforms,
    configure,
    update,
    get layers() {
      return layers;
    },
    get count() {
      return geo.instanceCount;
    },
    /** The fire's flicker (1 = steady): embers brighten and dim with it. */
    set flicker(v) {
      uniforms.uFlicker.value = v;
    },
    /** How much light the beam layer's light source lets through (the cave mouth as the stone rolls). */
    set beamGain(v) {
      uniforms.uBeamGain.value = v;
    },
  };
}
