/**
 * Set 'hades' (Od. 10.508–540, Book 11): the edge of the world by the stream of Ocean, under the
 * dim red 'underworld' light. Persephone's grove of tall black poplars and willows that shed their
 * fruit, the pit a cubit square dug before the player with dark blood pooled in it, the black ram
 * and ewe slaughtered beside it, scattered bones, faint standing stones and low mist where the
 * shades gather.
 */
import { createKit, meadowMaterial } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 11000);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'hadesWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'hadesEarth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'hadesLeaves' });
  const rock = kit.batch(api.mats.rock, { cast: true, uv: 1.6, name: 'hadesRocks' });
  const wet = kit.batch(M.wet, { name: 'hadesBlood' });
  const floor = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'hadesFloor' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'hadesGrass' });

  const tx = 0.5;
  const tz = -4;
  const ty = gh(tx, tz);

  // ashen, withered ground
  kit.drape(floor, -8.9, -75, 9.3, 22, {
    step: 1.2,
    y: 0.035,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.17, z * 0.17);
      return [0.36 + 0.08 * n, 0.27 + 0.05 * n, 0.25 + 0.03 * n];
    },
  });

  // --- The grove: tall black poplars and willows on both sides ---
  const trees = [];
  let tries = 0;
  while (trees.length < 40 && tries++ < 3000) {
    const x = -8.6 + R.next() * 17.8;
    const z = 6 - R.next() * 70;
    if (Math.hypot(x - tx, z - tz) < 6) continue;
    if (Math.abs(x - 0.5) < 4.2 && z > -36) continue; // the open ground before the trench and the shades' way
    if (trees.some((t) => Math.hypot(t[0] - x, t[1] - z) < 3.4)) continue;
    trees.push([x, z, R.next() < 0.6 ? 'poplar' : 'willow', 0.85 + R.next() * 0.35]);
  }
  for (const [x, z, kind, s] of trees) {
    kit.tree(wood, leaf, kind, x, z, s, {
      col: x > -7.8 && x < 8.6 && z > -32,
      tint: kind === 'poplar' ? [0.22, 0.25, 0.22] : [0.3, 0.36, 0.28],
      bark: [0.09, 0.08, 0.075],
    });
  }
  // fallen fruit and leaves strewn under them
  for (const [x, z] of trees) {
    for (let i = 0; i < 6; i++) {
      const a = R.next() * 6.28;
      const r = 0.4 + R.next() * 2.4;
      const fx = x + Math.cos(a) * r;
      const fz = z + Math.sin(a) * r;
      earth.add(new THREE.CircleGeometry(0.06 + R.next() * 0.05, 5).rotateX(-Math.PI / 2), { m: kit.T(fx, gh(fx, fz) + 0.045, fz, R.next() * 6), c: R.next() < 0.5 ? [0.16, 0.13, 0.08] : [0.3, 0.24, 0.1], ao: 0.9 });
    }
  }
  for (let i = 0; i < 70; i++) {
    const x = -8 + R.next() * 17;
    const z = 8 - R.next() * 50;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.3 + R.next() * 0.3, [0.5, 0.46, 0.4]);
  }

  // --- The trench: a pit a cubit square, the spoil heaped round it, dark blood pooled ---
  const ph = 0.6; // pit width
  for (let i = 0; i < 4; i++) {
    const a = (i / 4) * Math.PI * 2 + Math.PI / 4;
    const ox = Math.cos(a) * 0.55;
    const oz = Math.sin(a) * 0.55;
    earth.add(kit.rbox(0.62, 0.22, 0.62, 0.05, 0.2), { m: kit.T(tx + ox, ty + 0.06, tz + oz, a + Math.PI / 4), c: [0.3, 0.22, 0.15] });
  }
  for (const [ox, oz, w, d] of [[0, -0.42, 0.75, 0.26], [0, 0.42, 0.75, 0.26], [-0.42, 0, 0.26, 0.75], [0.42, 0, 0.26, 0.75]]) {
    earth.add(kit.rbox(w, 0.24, d, 0.04, 0.2), { m: kit.T(tx + ox, ty + 0.07, tz + oz), c: [0.27, 0.2, 0.13] });
  }
  // spoil heap off to one side
  earth.add(kit.rockGeo(0.65, 0.35), { m: kit.T(tx - 1.6, ty - 0.08, tz - 0.6), c: [0.3, 0.22, 0.15] });
  // the blood: a dark pool in the pit, spilt over the lip in places
  wet.add(new THREE.PlaneGeometry(ph, ph, 2, 2).rotateX(-Math.PI / 2), { m: kit.T(tx, ty + 0.1, tz), c: [0.2, 0.01, 0.008], ao: 1 });
  for (let i = 0; i < 7; i++) {
    const a = R.next() * 6.28;
    const r = 0.6 + R.next() * 0.6;
    const x = tx + Math.cos(a) * r;
    const z = tz + Math.sin(a) * r;
    wet.add(new THREE.CircleGeometry(0.08 + R.next() * 0.14, 8).rotateX(-Math.PI / 2), { m: kit.T(x, gh(x, z) + 0.05, z, 0, [1, 1, 0.6 + R.next() * 0.6]), c: [0.1, 0.008, 0.006], ao: 1 });
  }
  kit.col(tx - 0.42, ty - 0.2, tz - 0.42, tx + 0.42, ty + 0.35, tz + 0.42);
  // the black ram and ewe, their throats cut over the pit
  kit.beast(earth, { kind: 'ram', x: tx - 1.25, z: tz + 0.7, ry: -0.5, pose: 'dead', size: 1.1, c: [0.07, 0.06, 0.055], hc: [0.05, 0.045, 0.04] });
  kit.beast(earth, { kind: 'ewe', x: tx + 1.35, z: tz + 0.4, ry: Math.PI + 0.4, pose: 'dead', size: 1.0, c: [0.08, 0.07, 0.06], hc: [0.05, 0.045, 0.04] });
  wet.add(new THREE.CircleGeometry(0.35, 10).rotateX(-Math.PI / 2), { m: kit.T(tx - 0.8, ty + 0.05, tz + 0.55, 0, [1.2, 1, 0.7]), c: [0.1, 0.008, 0.006], ao: 1 });
  // the libations: a jar of honey-milk, a jar of wine, and barley strewn (10.519–520)
  kit.jar(earth, tx + 1.0, tz - 1.0, 0.45, { kind: 'amphora', tint: [0.55, 0.32, 0.22] });
  kit.jar(earth, tx + 1.35, tz - 0.75, 0.4, { kind: 'amphora', tint: [0.4, 0.26, 0.2], tilt: 1.6 });
  for (let i = 0; i < 30; i++) {
    const a = R.next() * 6.28;
    const r = 0.5 + R.next() * 0.8;
    const x = tx + Math.cos(a) * r;
    const z = tz + Math.sin(a) * r;
    earth.add(new THREE.CircleGeometry(0.03, 4).rotateX(-Math.PI / 2), { m: kit.T(x, gh(x, z) + 0.05, z), c: [0.75, 0.66, 0.42], ao: 1 });
  }

  // --- Bones scattered, old and white ---
  const bone = [0.72, 0.68, 0.6];
  for (let i = 0; i < 26; i++) {
    const x = -6 + R.next() * 13.5;
    const z = -6 - R.next() * 34;
    if (Math.abs(x - tx) < 1.5 && Math.abs(z - tz) < 1.5) continue;
    const y = gh(x, z);
    if (R.next() < 0.2) {
      earth.add(new THREE.SphereGeometry(0.1, 7, 5).scale(1, 0.85, 1.2), { m: kit.T(x, y + 0.06, z, R.next() * 6), c: bone });
      earth.add(new THREE.BoxGeometry(0.05, 0.035, 0.05), { m: kit.T(x + 0.04, y + 0.07, z + 0.1), c: [0.05, 0.04, 0.03] });
    } else {
      const l = 0.25 + R.next() * 0.3;
      earth.add(new THREE.CylinderGeometry(0.018, 0.018, l, 5), { m: kit.T(x, y + 0.03, z, R.next() * 6, 1, 0, Math.PI / 2), c: bone });
      for (const e of [-1, 1]) earth.add(new THREE.SphereGeometry(0.032, 5, 4), { m: kit.T(x, y + 0.03, z, R.next() * 6).multiply(kit.T((e * l) / 2, 0, 0)), c: bone });
    }
  }

  // --- Faint standing stones, and the rock where the rivers meet (10.515) ---
  for (const [x, z, h] of [[-5.6, -18, 2.4], [5.8, -22, 2.0], [-4.2, -33, 2.8], [4.6, -38, 2.2], [-6.8, -6, 1.6]]) {
    const g = kit.rockGeo(0.45, h / 0.9);
    rock.add(g, { m: kit.T(x, gh(x, z) - 0.2, z, R.next() * 3, 1, (R.next() - 0.5) * 0.12, (R.next() - 0.5) * 0.12), c: [0.5, 0.48, 0.46], uv: 1.6 });
    if (z > -32) kit.col(x - 0.45, gh(x, z), z - 0.45, x + 0.45, gh(x, z) + h, z + 0.45);
  }
  kit.rock(rock, 2.5, -46, 3.0, { tint: [0.45, 0.42, 0.4], flat: 1.1 });
  for (let i = 0; i < 20; i++) kit.rock(rock, -8.7 + R.next() * 1.8, 8 - R.next() * 60, 0.3 + R.next() * 0.6, { tint: [0.6, 0.58, 0.55] });

  // --- Low mist lying over the ground where the shades gather ---
  const mist = buildMist(api, gh);

  // --- The ship drawn up at Ocean's edge, behind ---
  kit.beached(wood, earth, [{ x: 5.6, z: 16.5, yaw: -Math.PI / 2 - 0.08 }]);

  const group = kit.finish(new THREE.Group());
  group.add(mist);
  return {
    group,
    preset: 'underworld',
    // Ash sifting down through the murk, and bats flitting low and fast over the blood-pit.
    ambient: { kind: 'ash', count: 260, box: [14, 5, 14], colour: [0.36, 0.33, 0.34], rise: -0.18, swirl: 0.7, alpha: 0.8 },
    birds: { kind: 'bat', centre: [tx, gh(tx, tz), tz], radius: 6, height: 3.2, n: 12, speed: 7 },
    bounds: { minX: -7.5, maxX: 8.4, minZ: -30, maxZ: 10 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -42, maxZ: 14 },
    colliders: kit.colliders,
    markers: {
      trench: kit.mark(tx, tz),
      shades: kit.mark(0.5, -30),
      tiresias: kit.mark(0.5, -12),
    },
  };
}

/** Mist layers: [height above the ground (m), opacity]. Lower layers are denser (height falloff). */
const MIST_LAYERS = [[0.3, 0.85], [0.7, 0.6], [1.15, 0.35]];

/**
 * Ground mist: up to three horizontal sheets draped over the ground a little above it, from the
 * open ground before the trench back to the rock where the rivers meet (z −10 … −45). One draw:
 * a tiny ShaderMaterial that scrolls a tiling noise at two scales in world space, fading at the
 * sheets' edges and near the eye (no depth texture: soft enough to hide where sheets meet the
 * ground). It replaces six rising smoke columns, whose camera-facing puffs read as chimneys and
 * overdrew the view; at low quality only the lowest sheet, at half strength.
 */
function buildMist(api, gh) {
  const { THREE } = api;
  const low = api.quality === 'low';
  // Each sheet is a full-width layer of blended fill where the player stands in it: one at low
  // (half strength), two at medium, three at high.
  const layers = low ? [[MIST_LAYERS[0][0], MIST_LAYERS[0][1] * 0.5]] : api.quality === 'high' ? MIST_LAYERS : MIST_LAYERS.slice(0, 2);
  const X0 = -9.5, X1 = 9.8, Z0 = -10, Z1 = -46, STEP = 1.2;
  const nx = Math.ceil((X1 - X0) / STEP) + 1;
  const nz = Math.ceil((Z0 - Z1) / STEP) + 1;
  const pos = [];
  const info = []; // layer opacity × edge fade, layer index (scroll offset)
  const idx = [];
  const sstep = (a, b, v) => {
    const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
    return t * t * (3 - 2 * t);
  };
  layers.forEach(([h, a], li) => {
    const first = pos.length / 3;
    for (let j = 0; j < nz; j++) {
      const z = Z0 - (j / (nz - 1)) * (Z0 - Z1);
      for (let i = 0; i < nx; i++) {
        const x = X0 + (i / (nx - 1)) * (X1 - X0);
        pos.push(x, gh(x, z) + h, z);
        const edge = sstep(X0, X0 + 3, x) * sstep(X1, X1 - 3, x) * sstep(Z0, Z0 - 7, z) * sstep(Z1, Z1 + 5, z);
        info.push(a * edge, li);
      }
    }
    for (let j = 0; j < nz - 1; j++) {
      for (let i = 0; i < nx - 1; i++) {
        const k = first + j * nx + i;
        idx.push(k, k + 1, k + nx, k + 1, k + nx + 1, k + nx); // facing up
      }
    }
  });
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('info', new THREE.Float32BufferAttribute(info, 2));
  g.setIndex(idx);
  g.computeBoundingSphere();
  const m = new THREE.ShaderMaterial({
    name: 'hadesMist',
    // The fog's own colour (scene.fog.color, updated in place by setTimeOfDay): the mist is the
    // murk made visible, a shade paler than the fog it thickens into.
    uniforms: { map: { value: api.tex.get('waterNormal') }, uTime: api.time, uFog: { value: api.ctx.scene.fog.color } },
    transparent: true,
    depthWrite: false,
    fog: false,
    vertexShader: /* glsl */ `
      attribute vec2 info;
      varying float vA;
      varying vec3 vP;
      void main() {
        vA = info.x;
        vP = vec3( position.xz, info.y );
        vec4 mv = modelViewMatrix * vec4( position, 1.0 );
        // Thin out within a few metres of the eye, where a sheet would show as a hard plane.
        vA *= smoothstep( 1.5, 6.0, length( mv.xyz ) );
        gl_Position = projectionMatrix * mv;
      }`,
    fragmentShader: /* glsl */ `
      uniform sampler2D map;
      uniform float uTime;
      uniform vec3 uFog;
      varying float vA;
      varying vec3 vP;
      void main() {
        // Banks and wisps from the sea's tiling wave-normal map (already resident; the cloud
        // sprite is a single puff and tiles into a grid of blobs): a broad slope channel drifting
        // one way, a finer one the other, each sheet offset so the layers never line up.
        vec2 o = vec2( 0.37, 0.61 ) * vP.z;
        float a = texture2D( map, vP.xy * 0.035 + o + uTime * vec2( 0.005, 0.002 ) ).x;
        float b = texture2D( map, vP.xy * 0.11 - o + uTime * vec2( -0.004, 0.008 ) ).y;
        float d = smoothstep( 0.3, 0.72, a * 0.65 + b * 0.35 ) * vA;
        if ( d < 0.004 ) discard;
        // Fog colour is already tone-mapped and is mixed in display space (as three's fog is):
        // no tone mapping or colour-space conversion here.
        gl_FragColor = vec4( uFog * 1.4 + vec3( 0.15, 0.14, 0.18 ), d );
      }`,
  });
  const mesh = new THREE.Mesh(g, m);
  mesh.name = 'hadesMist';
  mesh.renderOrder = 2;
  mesh.matrixAutoUpdate = false;
  return mesh;
}
