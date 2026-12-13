/**
 * Birds overhead: gulls wheeling over a shore, bats flitting in a dark place. One InstancedMesh of
 * a 4-triangle V-wing card and one ShaderMaterial built once by createWorld; flapping, orbiting
 * and banking happen in the vertex shader from uTime and a per-instance seed, so a flock costs one
 * draw call and nothing on the CPU, and a scene change only rewrites uniforms and the count.
 *
 * Sets ask for a flock with `birds: { centre: [x,y,z], radius, height, n?, kind: 'gull'|'bat',
 * followCamera? }`: the birds circle `centre` (offset from the camera when followCamera) at
 * `height` above it. They are drawn as near-silhouettes against the sky (shade-dark undersides,
 * a little sky light on top) and fade into the fog like the rest of the world.
 */

/** Birds per quality: the most a flock may hold (sets ask for n up to the high count). */
export const BIRD_BUDGET = Object.freeze({ low: 4, medium: 10, high: 16 });
/** Kind → shader branch id. 'bat' is for the dark scenes (Hades, the ship at night). */
export const BIRD_KINDS = Object.freeze({ gull: 0, bat: 1 });
/** Wingspan (m), orbit speed (m/s), flaps per second. */
const KIND_PARAMS = Object.freeze({
  gull: { span: 1.3, speed: 6, flap: 2.6 },
  bat: { span: 0.4, speed: 5, flap: 11 },
});

/** The active sets' bird descriptors → the one flock shown (the last set that has one), or null. */
export function mergeBirds(descs) {
  let out = null;
  for (const d of descs || []) if (d && Object.prototype.hasOwnProperty.call(BIRD_KINDS, d.kind)) out = d;
  return out;
}

/** How many birds a flock shows at this quality. */
export function birdCount(desc, quality) {
  if (!desc) return 0;
  const cap = BIRD_BUDGET[quality] ?? BIRD_BUDGET.medium;
  const want = Math.round((desc.n ?? BIRD_BUDGET.high) * cap / BIRD_BUDGET.high);
  return Math.max(0, Math.min(cap, want));
}

/**
 * @param {typeof import('three')} THREE
 * @param {{ quality: string, time: { value: number }, light?: object, shade?: object, fog?: object }} opts
 *   light/shade: the world's sky-light uniforms; fog: { color: Color, density: number } (scene.fog)
 */
export function createBirds(THREE, { quality = 'medium', time, light, shade, fog } = {}) {
  const max = BIRD_BUDGET[quality] ?? BIRD_BUDGET.medium;
  // The V card: body nose/tail on the axis (a short root chord, so it reads as a slender wing and
  // not a delta), the wrist forward, the tip swept back; an inner and an outer panel per wing.
  // aWing.x is the signed span position (the outer panel bends further on the stroke), aWing.y the
  // chord side.
  const P = [
    [0, 0, 0.14], [0, 0, -0.16], [-0.42, 0, 0.12], [-1, 0, -0.26], [0.42, 0, 0.12], [1, 0, -0.26],
  ];
  const pos = new Float32Array(P.flat());
  const wing = new Float32Array(P.flatMap((p) => [p[0], p[2]]));
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  geo.setAttribute('aWing', new THREE.BufferAttribute(wing, 2));
  geo.setIndex([0, 2, 1, 2, 3, 1, 0, 1, 4, 4, 1, 5]);
  const seed = new Float32Array(max * 4);
  let s = 4242;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  for (let i = 0; i < max; i++) seed.set([rnd() * 6.2832, 0.55 + 0.45 * rnd(), rnd(), rnd() < 0.3 ? -1 : 1], i * 4);
  geo.setAttribute('aBird', new THREE.InstancedBufferAttribute(seed, 4));

  const uniforms = {
    uTime: time || { value: 0 },
    uKind: { value: 0 },
    uCentre: { value: new THREE.Vector3() },
    uOrbit: { value: new THREE.Vector4(20, 12, 6, 1.3) }, // radius, height, speed, span
    uFlap: { value: 2.6 },
    uLight: light || { value: new THREE.Color(1, 1, 1) },
    uShade: shade || { value: new THREE.Color(0.6, 0.65, 0.7) },
    uFogColor: { value: fog ? fog.color : new THREE.Color(0.7, 0.75, 0.8) },
    uFogDensity: { value: fog ? fog.density : 0 },
  };
  const material = new THREE.ShaderMaterial({
    name: 'worldBirds',
    uniforms,
    vertexShader: /* glsl */ `
      attribute vec2 aWing;
      attribute vec4 aBird; // phase, orbit radius share, height/variety, direction (±1)
      uniform float uTime;
      uniform float uKind;
      uniform vec3 uCentre;
      uniform vec4 uOrbit;
      uniform float uFlap;
      uniform vec3 uLight;
      uniform vec3 uShade;
      varying vec3 vCol;
      varying float vFogDepth;
      void main() {
        float t = uTime;
        float bat = step( 0.5, uKind );
        float r = uOrbit.x * aBird.y;
        // Each bird on its own circle, drifting in and out (gulls) or jinking (bats).
        float w = aBird.w * uOrbit.z / r;
        float ang = aBird.x + t * w;
        r *= 1.0 + 0.18 * sin( t * 0.13 + aBird.x * 3.0 ) + bat * 0.25 * sin( t * 2.3 + aBird.x * 7.0 );
        vec3 c = uCentre + vec3( cos( ang ) * r, uOrbit.y + ( aBird.z - 0.5 ) * uOrbit.y * 0.5, sin( ang ) * r );
        c.y += sin( t * 0.4 + aBird.x * 5.0 ) * 1.2 + bat * sin( t * 3.1 + aBird.x * 11.0 ) * 0.6;
        // Heading along the circle; bank into the turn.
        vec3 fwd = normalize( vec3( -sin( ang ), 0.0, cos( ang ) ) * aBird.w );
        vec3 side = vec3( fwd.z, 0.0, -fwd.x );
        float bank = clamp( aBird.w * uOrbit.z * uOrbit.z / ( r * 9.8 ), -0.9, 0.9 ) + bat * 0.4 * sin( t * 4.0 + aBird.x );
        vec3 up = vec3( 0.0, 1.0, 0.0 ) * cos( bank ) + side * sin( bank );
        side = cross( up, fwd );
        // Gulls beat a few times then glide; bats never stop.
        float glide = mix( smoothstep( -0.2, 0.4, sin( t * 0.45 + aBird.x * 2.0 ) ), 1.0, bat );
        float beat = sin( t * uFlap * 6.2832 * ( 0.9 + 0.2 * aBird.z ) + aBird.x * 9.0 );
        float span = abs( aWing.x );
        float lift = ( span * 0.35 + max( 0.0, span - 0.42 ) * 0.9 ) * beat * glide;
        // At rest a gull holds its wings in a shallow M (outer panels down), a bat in a cup.
        lift += mix( 0.12 * span - 0.25 * max( 0.0, span - 0.42 ), 0.15 * span, bat );
        vec3 local = vec3( aWing.x, lift, aWing.y ) * uOrbit.w * 0.5;
        vec3 p = c + side * local.x + up * local.y + fwd * local.z;
        // Near-silhouette: the undersides seen from below are the sky's shade, the stroke catches light.
        vec3 body = mix( vec3( 0.9, 0.9, 0.88 ), vec3( 0.06, 0.05, 0.05 ), bat );
        float topLit = clamp( 0.5 + lift * 1.5, 0.0, 1.0 );
        vCol = body * mix( uShade * 0.3, uLight * 0.42, topLit * 0.7 * ( 1.0 - bat ) );
        vec4 mv = viewMatrix * vec4( p, 1.0 );
        vFogDepth = -mv.z;
        gl_Position = projectionMatrix * mv;
      }
    `,
    fragmentShader: /* glsl */ `
      uniform vec3 uFogColor;
      uniform float uFogDensity;
      varying vec3 vCol;
      varying float vFogDepth;
      void main() {
        gl_FragColor = vec4( vCol, 1.0 );
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
        float fd = uFogDensity * vFogDepth;
        gl_FragColor.rgb = mix( gl_FragColor.rgb, uFogColor, 1.0 - exp( -fd * fd ) );
      }
    `,
    side: THREE.DoubleSide,
    fog: false,
  });
  const mesh = new THREE.InstancedMesh(geo, material, max);
  mesh.name = 'worldBirds';
  // Placed by the shader: the instance matrices stay identity and the bounds mean nothing.
  mesh.frustumCulled = false;
  mesh.matrixAutoUpdate = false;
  mesh.count = 0;
  mesh.visible = false;

  let desc = null;
  const _c = new THREE.Vector3();

  /** Shows the scene's flock (mergeBirds output) or none. Uniforms and count only. */
  function configure(d) {
    desc = d || null;
    const n = birdCount(desc, quality);
    mesh.count = n;
    mesh.visible = n > 0;
    if (!n) return;
    const kp = KIND_PARAMS[desc.kind];
    uniforms.uKind.value = BIRD_KINDS[desc.kind];
    const c = desc.centre || [0, 0, 0];
    uniforms.uCentre.value.set(c[0], c[1], c[2]);
    uniforms.uOrbit.value.set(desc.radius ?? 20, desc.height ?? 12, desc.speed ?? kp.speed, desc.span ?? kp.span);
    uniforms.uFlap.value = kp.flap;
  }

  /** Per frame: a following flock keeps its centre over the camera; fog density tracks the scene's. */
  function update(camera) {
    if (!mesh.visible) return;
    if (fog) uniforms.uFogDensity.value = fog.density;
    if (desc && desc.followCamera && camera) {
      const c = desc.centre || [0, 0, 0];
      _c.set(camera.position.x + c[0], c[1], camera.position.z + c[2]);
      uniforms.uCentre.value.copy(_c);
    }
  }

  return {
    mesh,
    material,
    uniforms,
    configure,
    update,
    get count() {
      return mesh.count;
    },
    get kind() {
      return desc ? desc.kind : null;
    },
  };
}
