/**
 * Set 'ship' (STORY.md ch. 8–9; Od. 12): Odysseus' black ship, the player's deck. A Homeric
 * galley of twenty oars about 19 m long and 3 m in the beam: a hull black with pitch, red-
 * cheeked (miltopareos) with painted eyes at the bow, a ram-like forefoot and a high stern post
 * curling forward; half-decks fore and aft, ten thwarts each side of a central gangway, a mast
 * amidships with yard, square linen sail, forestay, backstay and shrouds, and the steering oar
 * on the starboard quarter. The deck the player stands on is the plane y = 0 (ocean at −1.2);
 * the hull rolls and pitches only a little about it. Oars sweep in update().
 *
 * Draw calls: hull, wood, oars, sail, eyes, wake (+ shadow passes of the hull, wood and sail).
 */
import { makeKit, sstep } from './kit-indoor.js';

const HALF_L = 9.5;
const BEAM = 1.55; // half beam
const MAST_Z = -0.8;
const BENCHES = 10;
const BENCH_Z0 = -5.4;
const BENCH_DZ = 1.2;
const THWART_Y = 0.38;
/** Stroke rate (rad/s of the stroke cycle): the oars, the wake's surge and the oar sounds share it. */
export const STROKE_RATE = 2.1;
/** Phase of the stroke at time t for the oar at z (each bench a little behind the one ahead). */
export const oarPhase = (t, z) => t * STROKE_RATE - z * 0.05;
/** Oar splashes per second at most, per quality: none at low (particles are fill there). */
export const SPLASH_RATE = Object.freeze({ low: 0, medium: 2, high: 3 });

const halfBeam = (z) => BEAM * Math.pow(Math.max(0, 1 - Math.pow(Math.abs(z / HALF_L), 2.2)), 0.7);
const keelY = (z) => -1.85 + 0.6 * Math.pow(Math.abs(z / HALF_L), 2.5);
const gunY = (z) => 0.55 + 0.85 * Math.pow(Math.abs(z / HALF_L), 3.2);
/** A hull section point: phi −π/2 (port gunwale) … 0 (keel) … π/2 (starboard gunwale). */
function hullPoint(z, phi) {
  const w = halfBeam(z);
  const s = Math.sin(phi);
  const x = w * Math.sign(s) * Math.pow(Math.abs(s), 0.75);
  const y = keelY(z) + (gunY(z) - keelY(z)) * (1 - Math.pow(Math.cos(phi), 0.65));
  return [x, y];
}
/** Half width of the hull at deck height (y = 0). */
function deckHalf(z) {
  let lo = 0, hi = Math.PI / 2;
  for (let i = 0; i < 24; i++) {
    const m = (lo + hi) / 2;
    if (hullPoint(z, m)[1] < 0) lo = m; else hi = m;
  }
  return hullPoint(z, lo)[0];
}

function paintEye(g, w, h) {
  g.clearRect(0, 0, w, h);
  g.save();
  g.translate(w / 2, h / 2);
  // Almond of white, outlined black, a red ring and a black pupil.
  const eye = () => { g.beginPath(); g.moveTo(-w * 0.46, 0); g.quadraticCurveTo(0, -h * 0.62, w * 0.46, 0); g.quadraticCurveTo(0, h * 0.62, -w * 0.46, 0); g.closePath(); };
  g.fillStyle = '#f2ead8';
  eye(); g.fill();
  g.fillStyle = '#b3321f';
  g.beginPath(); g.arc(0, 0, h * 0.27, 0, 7); g.fill();
  g.fillStyle = '#111';
  g.beginPath(); g.arc(0, 0, h * 0.15, 0, 7); g.fill();
  g.fillStyle = '#fff';
  g.beginPath(); g.arc(-h * 0.05, -h * 0.06, h * 0.04, 0, 7); g.fill();
  g.strokeStyle = '#111';
  g.lineWidth = h * 0.07;
  eye(); g.stroke();
  // A flick at the corner, as on the vase-painted ships.
  g.beginPath(); g.moveTo(-w * 0.46, 0); g.lineTo(-w * 0.5, h * 0.12); g.stroke();
  g.restore();
}

function paintSail(g, w, h) {
  // Linen in sewn strips, weathered, with a faint ochre border.
  g.fillStyle = '#e4d8bd';
  g.fillRect(0, 0, w, h);
  for (let i = 0; i < 9; i++) {
    g.fillStyle = i % 2 ? 'rgba(120,95,60,0.07)' : 'rgba(255,250,235,0.08)';
    g.fillRect((i * w) / 9, 0, w / 9, h);
    g.fillStyle = 'rgba(90,70,45,0.35)';
    g.fillRect((i * w) / 9, 0, 2, h);
  }
  // Brail lines and their rings.
  for (let i = 1; i < 6; i++) {
    g.fillStyle = 'rgba(70,55,35,0.5)';
    g.fillRect((i * w) / 6 - 1, 0, 3, h);
    for (let k = 1; k < 6; k++) { g.beginPath(); g.arc((i * w) / 6, (k * h) / 6, 4, 0, 7); g.fill(); }
  }
  let s = 3;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  for (let k = 0; k < 160; k++) {
    g.fillStyle = 'rgba(110,85,55,0.035)';
    g.beginPath(); g.arc(rnd() * w, rnd() * h, 4 + rnd() * 20, 0, 7); g.fill();
  }
  g.fillStyle = 'rgba(160,100,40,0.5)';
  g.fillRect(0, 0, w, 10);
  g.fillRect(0, h - 10, w, 10);
}

const OCEAN_Y = -1.2;

/** Half width of the hull at the waterline (y = OCEAN_Y). */
function waterHalf(z) {
  if (Math.abs(z) >= HALF_L) return 0;
  if (keelY(z) >= OCEAN_Y) return 0;
  let lo = 0, hi = Math.PI / 2;
  for (let i = 0; i < 20; i++) {
    const m = (lo + hi) / 2;
    if (hullPoint(z, m)[1] < OCEAN_Y) lo = m; else hi = m;
  }
  return hullPoint(z, lo)[0];
}

/**
 * The wake, on the root group (it stays level while the hull rolls): two arms of the bow wave
 * opening astern, white water curling at the cutwater and streaming aft along the sides, and the
 * churned wash behind the stern. One unlit transparent ShaderMaterial over
 * the shore-foam strip (its dense edge is the crest), scrolled aft as fast as the ship makes way;
 * its alpha follows rowing (setRowing(0): the ship lies still and the wake dies away).
 * Strips: uv.x metres along (scrolled), uv.y 0 at the crest … 1 at the trailing edge, aFade the
 * opacity (fading in at the bow and out astern).
 */
function buildWake(api) {
  const { THREE } = api;
  const low = api.quality === 'low';
  const pos = [];
  const uv = [];
  const fade = [];
  const idx = [];
  const Y = OCEAN_Y + 0.025;
  const strip = (pts) => {
    // pts: [[xa, za, xb, zb, along, fade, ya?, yb?]...], a = crest edge, b = trailing edge.
    const first = pos.length / 3;
    for (const [xa, za, xb, zb, d, f, ya = Y, yb = Y] of pts) {
      pos.push(xa, ya, za, xb, yb, zb);
      uv.push(d, 0, d, 1);
      fade.push(f, f * 0.6);
    }
    for (let i = 0; i < pts.length - 1; i++) {
      const a = first + i * 2;
      idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2);
    }
  };
  const Z0 = -HALF_L - 0.9; // the cutwater at the waterline
  const L = low ? 30 : 46;
  // The arms' crests open at about 29° to the track: the divergent crests of a fast hull, a
  // little wider than the 19.5° Kelvin cusp line, so they clear the bulwarks and the oar tips
  // and are seen from the deck, not only by leaning over the side.
  const K = 0.55;
  for (const sx of [-1, 1]) {
    // The bow wave's arm: crest outside, foam trailing in toward the hull.
    const arm = [];
    for (let d = 0; d <= L; d += d < 6 ? 1 : 3) {
      const z = Z0 + d;
      const xo = 0.2 + K * d;
      const w = 0.6 + 0.12 * d;
      const xi = Math.max(waterHalf(z) + 0.15, xo - w);
      const f = sstep(0, 2.5, d) * (1 - sstep(L * 0.45, L, d)) * (0.85 - 0.25 * d / L);
      arm.push([sx * xo, z, sx * xi, z, d, f]);
    }
    strip(arm);
    // The curl and the wash along the side: white water standing against the planks at the
    // cutwater, then streaming aft past the oars wide enough to be seen over the bulwarks.
    const curl = [];
    for (let z = Z0 + 0.3; z <= HALF_L + 0.5; z += 0.6) {
      const h = Math.max(waterHalf(z), 0.05);
      const bow = 1 - sstep(Z0 + 2, 2, z);
      const f = sstep(Z0 + 0.3, Z0 + 1.2, z) * (1 - sstep(HALF_L - 3, HALF_L + 0.5, z)) * (0.5 + 0.4 * bow);
      curl.push([sx * (h + 0.02), z, sx * (h + 1.5 + 0.5 * bow), z, z - Z0, f, Y + 0.06 * bow, Y]);
    }
    strip(curl);
  }
  if (!low) {
    // Wash astern: churned water spreading behind the stern, between the arms.
    for (const sx of [-1, 1]) {
      const wash = [];
      for (let z = HALF_L - 1.5; z <= HALF_L + 26; z += 2) {
        const d = z - (HALF_L - 1.5);
        const hw = Math.max(waterHalf(z), 0.4) + 0.12 * d;
        wash.push([sx * hw, z, 0, z, z - Z0, sstep(0, 3, d) * (1 - sstep(10, 27.5, d)) * 0.6]);
      }
      strip(wash);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setAttribute('aFade', new THREE.Float32BufferAttribute(fade, 1));
  g.setIndex(idx);
  g.computeBoundingSphere();
  const uniforms = {
    map: { value: api.tex.get('foam') },
    uScroll: { value: 0 },
    uRow: { value: 1 },
    uLight: api.lit.light,
    uShade: api.lit.shade,
  };
  const m = new THREE.ShaderMaterial({
    name: 'shipWake',
    uniforms,
    side: THREE.DoubleSide, // the strips of both sides share one winding
    transparent: true,
    depthWrite: false,
    fog: false,
    polygonOffset: true,
    polygonOffsetFactor: -1,
    polygonOffsetUnits: -2,
    vertexShader: /* glsl */ `
      attribute float aFade;
      varying vec2 vUv;
      varying float vF;
      void main() {
        vUv = uv;
        vF = aFade;
        gl_Position = projectionMatrix * modelViewMatrix * vec4( position, 1.0 );
      }`,
    fragmentShader: /* glsl */ `
      uniform sampler2D map;
      uniform float uScroll;
      uniform float uRow;
      uniform vec3 uLight;
      uniform vec3 uShade;
      varying vec2 vUv;
      varying float vF;
      void main() {
        // The foam strip runs along u; the water slides aft past the hull at the ship's speed.
        float a = texture2D( map, vec2( ( vUv.x - uScroll ) * 0.09, vUv.y * 0.95 ) ).a * vF * uRow;
        if ( a < 0.004 ) discard;
        gl_FragColor = vec4( mix( uShade, uLight, 0.65 ), a );
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  });
  const mesh = new THREE.Mesh(g, m);
  mesh.name = 'shipWake';
  mesh.renderOrder = -8; // over the ocean (−10), under everything else transparent
  mesh.matrixAutoUpdate = false;
  let row = 1;
  return {
    mesh,
    update(dt, rowing, t) {
      const d = Number.isFinite(dt) ? dt : 0;
      // The way on her rises and falls with the stroke (a surge at each catch) and dies away
      // over a few seconds when the oars stop.
      row += (rowing - row) * Math.min(1, d * (rowing > row ? 1.2 : 0.5));
      if (row < 0.002) row = 0;
      uniforms.uRow.value = row;
      mesh.visible = row > 0;
      uniforms.uScroll.value += d * row * (2.6 + 0.6 * Math.sin(oarPhase(t, 0)));
      if (uniforms.uScroll.value > 1e4) uniforms.uScroll.value -= 1e4;
    },
  };
}

/** The mast's foot (the partner's top) and how far it swings when it falls aft (radians). */
const MAST_FOOT_Y = 0.45;
const MAST_FALL = 1.47;

export function build(api) {
  const { THREE } = api;
  const kit = makeKit(api);
  const group = new THREE.Group();
  const hullGroup = new THREE.Group();
  group.add(hullGroup);

  const hullMat = kit.mat('shipHull', { roughness: 0.55, side: THREE.DoubleSide, map: kit.woodTex('#5a5550', '#2a2622', '#7a746c') });
  const woodMat = kit.mat('shipWood', { roughness: 0.85, map: kit.woodTex('#8a6a46', '#4a3420', '#a88a62') });
  const sailTex = kit.canvasTex(512, 512, paintSail);
  const sailMat = kit.mat('shipSail', { map: sailTex, roughness: 0.95, side: THREE.DoubleSide, vertexColors: true }, { ao: true });
  const eyeTex = kit.canvasTex(256, 128, paintEye);
  eyeTex.wrapS = eyeTex.wrapT = THREE.ClampToEdgeWrapping;
  const eyeMat = kit.mat('shipEye', { map: eyeTex, transparent: true, alphaTest: 0.3, roughness: 0.6, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });

  // --- Hull: lofted sections, pitch black, red-cheeked toward the bow ---
  {
    const NZ = 64;
    const NP = 24;
    const pos = [];
    const uv = [];
    for (let j = 0; j <= NZ; j++) {
      const z = -HALF_L + (2 * HALF_L * j) / NZ;
      for (let i = 0; i <= NP; i++) {
        const phi = -Math.PI / 2 + (Math.PI * i) / NP;
        const [x, y] = hullPoint(z, phi);
        pos.push(x, y, z);
        uv.push(z / 2.2, (phi * 1.6) / 2.2);
      }
    }
    const idx = [];
    for (let j = 0; j < NZ; j++) {
      for (let i = 0; i < NP; i++) {
        const a = j * (NP + 1) + i;
        idx.push(a, a + 1, a + NP + 1, a + 1, a + NP + 2, a + NP + 1);
      }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    const b = kit.bucket();
    const hullCol = (x, y, z) => {
      // Red-ochre cheeks at the bow above the waterline; a pale wale strake under the gunwale.
      const cheek = sstep(-5.8, -7.4, z) * sstep(-0.9, -0.5, y) * (1 - sstep(0.35, 0.5, y));
      const wale = sstep(0.28, 0.33, y) * (1 - sstep(0.4, 0.45, y)) * 0.6;
      const base = [0.11, 0.1, 0.1];
      return [base[0] + cheek * 0.5 + wale * 0.25, base[1] + cheek * 0.12 + wale * 0.2, base[2] + cheek * 0.06 + wale * 0.15];
    };
    b.add(g, { color: hullCol, ao: (x, y) => 0.6 + 0.4 * sstep(-1.6, 0.3, y) });
    // The forefoot (ram-like cutwater) at the waterline, and the stem post.
    {
      const f = new THREE.ConeGeometry(0.22, 2.0, 6).rotateX(-Math.PI / 2);
      b.add(f, { pos: [0, -1.05, -HALF_L - 0.7], scl: [0.6, 1.5, 1], color: [0.1, 0.09, 0.09], ao: 0.8 });
      const stem = new THREE.CatmullRomCurve3([
        new THREE.Vector3(0, keelY(-HALF_L), -HALF_L + 0.2), new THREE.Vector3(0, -0.4, -HALF_L - 0.05), new THREE.Vector3(0, 0.8, -HALF_L - 0.15),
        new THREE.Vector3(0, 1.8, -HALF_L - 0.45), new THREE.Vector3(0, 2.4, -HALF_L - 0.9),
      ]);
      b.add(new THREE.TubeGeometry(stem, 20, 0.12, 6), { color: [0.11, 0.1, 0.1], ao: 0.85 });
      // The high stern post, curving up and forward over the steersman (aphlaston).
      const stern = new THREE.CatmullRomCurve3([
        new THREE.Vector3(0, keelY(HALF_L), HALF_L - 0.2), new THREE.Vector3(0, 0.3, HALF_L + 0.15), new THREE.Vector3(0, 1.6, HALF_L + 0.7),
        new THREE.Vector3(0, 3.0, HALF_L + 1.0), new THREE.Vector3(0, 4.1, HALF_L + 0.75), new THREE.Vector3(0, 4.6, HALF_L + 0.1),
        new THREE.Vector3(0, 4.45, HALF_L - 0.45), new THREE.Vector3(0, 4.15, HALF_L - 0.55),
      ]);
      const sg = new THREE.TubeGeometry(stern, 40, 0.16, 7);
      // Taper toward the tip.
      const pa = sg.attributes.position;
      const pts = stern.getSpacedPoints(40);
      for (let i = 0; i < pa.count; i++) {
        const seg = Math.floor(i / 8);
        const c = pts[Math.min(seg, 40)];
        const k = 1 - 0.65 * (seg / 40);
        pa.setXYZ(i, c.x + (pa.getX(i) - c.x) * k, c.y + (pa.getY(i) - c.y) * k, c.z + (pa.getZ(i) - c.z) * k);
      }
      sg.computeVertexNormals();
      b.add(sg, { color: [0.11, 0.1, 0.1], ao: 0.9 });
    }
    const hull = b.mesh(hullMat, { name: 'shipHull', cast: true, receive: true });
    hullGroup.add(hull);
  }

  // --- Wood: deck, half-decks, thwarts, mast, yard, rigging, steering oar ---
  const rowers = [];
  const oarPivots = [];
  {
    const b = kit.bucket();
    const wc = (t) => [t, t * 0.95, t * 0.9];
    const box = (x, y, z, sx, sy, sz, t = 0.8, rot = [0, 0, 0]) => b.add(new THREE.BoxGeometry(sx, sy, sz), { pos: [x, y, z], rot, color: wc(t), ao: 0.9, uvScale: [Math.max(sx, sz) / 2, 0.3] });
    // Deck planking at y = 0, following the hull.
    {
      const NZ = 40;
      const pos = [];
      const uv = [];
      const z0 = -8.4, z1 = 8.4;
      for (let j = 0; j <= NZ; j++) {
        const z = z0 + ((z1 - z0) * j) / NZ;
        const w = deckHalf(z);
        pos.push(-w, 0.0, z, w, 0.0, z);
        uv.push(-w * 2, z / 2, w * 2, z / 2);
      }
      const idx = [];
      for (let j = 0; j < NZ; j++) { const a = j * 2; idx.push(a, a + 2, a + 1, a + 1, a + 2, a + 3); }
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
      g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
      g.setIndex(idx);
      g.computeVertexNormals();
      b.add(g, { color: (x) => wc(0.62 - 0.08 * Math.abs(x)), ao: (x) => 0.75 + 0.25 * sstep(1.4, 0.6, Math.abs(x)) });
    }
    // Half-decks (ikria) at bow and stern, a step up.
    for (const [za, zb] of [[-9.0, -7.2], [7.2, 9.0]]) {
      const zc = (za + zb) / 2;
      box(0, 0.42, zc, deckHalf(zc) * 2 - 0.1, 0.08, zb - za, 0.7);
      box(0, 0.2, za < 0 ? zb : za, deckHalf(zc) * 2 - 0.1, 0.4, 0.06, 0.55);
    }
    // Thwarts, with the gangway clear down the middle; rowers sit outboard on them.
    for (let i = 0; i < BENCHES; i++) {
      const z = BENCH_Z0 + i * BENCH_DZ;
      const w = deckHalf(z);
      for (const sx of [-1, 1]) {
        const x0 = 0.55, x1 = w + 0.12;
        box(sx * (x0 + x1) / 2, THWART_Y, z, x1 - x0, 0.06, 0.24, 0.8);
        box(sx * (x0 + 0.05), THWART_Y / 2, z, 0.06, THWART_Y, 0.2, 0.6);
        rowers.push([sx * 0.95, THWART_Y, z + 0.05]);
        const [hx] = hullPoint(z, (sx * Math.PI) / 2);
        oarPivots.push([hx - sx * 0.03, gunY(z) + 0.04, z + 0.35, sx]);
        // Tholepin.
        b.add(new THREE.CylinderGeometry(0.025, 0.03, 0.2, 5), { pos: [hx - sx * 0.03, gunY(z) + 0.1, z + 0.45], color: wc(0.6), ao: 0.9 });
      }
    }
    // Gunwale rail.
    {
      for (const sx of [-1, 1]) {
        const pts = [];
        for (let k = 0; k <= 30; k++) {
          const z = -8.8 + (17.6 * k) / 30;
          const [hx] = hullPoint(z, (sx * Math.PI) / 2);
          pts.push(new THREE.Vector3(hx, gunY(z) + 0.02, z));
        }
        b.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 60, 0.05, 5), { color: [0.18, 0.15, 0.13], ao: 0.9 });
      }
    }
    // The mast partner across the deck (the mast and yard are their own piece below: it falls).
    box(0, 0.45, MAST_Z, deckHalf(MAST_Z) * 2, 0.16, 0.3, 0.6);
    // The steering oar on the starboard quarter, with its tiller.
    {
      const A = new THREE.Vector3(1.3, 1.1, 7.4);
      const C = new THREE.Vector3(1.75, -1.6, 9.6);
      const len = A.distanceTo(C);
      const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), C.clone().sub(A).normalize());
      b.add(new THREE.CylinderGeometry(0.07, 0.07, len, 8), { matrix: new THREE.Matrix4().compose(A.clone().add(C).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1)), color: wc(0.7), ao: 0.9, uvScale: [1, 2] });
      const bladeC = A.clone().lerp(C, 0.85);
      b.add(new THREE.BoxGeometry(0.05, 1.5, 0.42), { matrix: new THREE.Matrix4().compose(bladeC, q, new THREE.Vector3(1, 1, 1)), color: wc(0.6), ao: 0.9 });
      b.add(new THREE.CylinderGeometry(0.035, 0.035, 1.0, 6).rotateZ(Math.PI / 2), { pos: [0.85, 1.05, 7.45], color: wc(0.7), ao: 0.9 });
    }
    hullGroup.add(b.mesh(woodMat, { name: 'shipWood', cast: true, receive: true }));
  }

  // --- Mast and yard, and the rigging: their own pivot at the mast's foot, so the mast can fall aft
  // (12.409-411: the forestays snapped, "the mast fell backward, and all its tackle was strewn in the
  // bilge"). The ropes are a mesh of their own, hidden once the stays have snapped.
  const mastPivot = new THREE.Group();
  mastPivot.position.set(0, MAST_FOOT_Y, MAST_Z);
  hullGroup.add(mastPivot);
  let rigging;
  {
    const wc = (t) => [t, t * 0.95, t * 0.9];
    const rel = (p) => [p[0], p[1] - MAST_FOOT_Y, p[2] - MAST_Z];
    const b = kit.bucket();
    b.add(new THREE.CylinderGeometry(0.085, 0.13, 9.6, 10), { pos: rel([0, 4.2, MAST_Z]), color: wc(0.75), ao: (x, y) => 0.7 + 0.3 * sstep(-MAST_FOOT_Y, 2 - MAST_FOOT_Y, y), uvScale: [1, 4] });
    b.add(new THREE.CylinderGeometry(0.06, 0.08, 7.6, 8).rotateZ(Math.PI / 2), { pos: rel([0, 8.25, MAST_Z - 0.12]), color: wc(0.72), ao: 0.95, uvScale: [1, 3] });
    mastPivot.add(b.mesh(woodMat, { name: 'shipMast', cast: true, receive: true }));
    // Rigging: forestay, backstay, shrouds, halyards and the brails' leads, as thin ropes.
    const r = kit.bucket();
    const rope = (a, c, rad = 0.014) => {
      const A = new THREE.Vector3(...rel(a)), C = new THREE.Vector3(...rel(c));
      const len = A.distanceTo(C);
      const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), C.clone().sub(A).normalize());
      r.add(new THREE.CylinderGeometry(rad, rad, len, 4), { matrix: new THREE.Matrix4().compose(A.clone().add(C).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1)), color: [0.42, 0.34, 0.24], ao: 1 });
    };
    const top = [0, 8.9, MAST_Z];
    rope(top, [0, 2.3, -HALF_L - 0.8], 0.02);
    rope(top, [0, 1.0, HALF_L + 0.6], 0.02);
    for (const sx of [-1, 1]) {
      rope([0, 8.6, MAST_Z], [sx * hullPoint(MAST_Z + 0.6, Math.PI / 2)[0], 0.6, MAST_Z + 0.6], 0.016);
      rope([sx * 3.7, 8.25, MAST_Z - 0.12], [sx * 1.3, 0.6, MAST_Z + 2.2], 0.012); // braces
      rope([sx * 0.06, 8.95, MAST_Z + 0.05], [sx * 0.25, 0.5, MAST_Z + 0.5], 0.012); // halyards
    }
    rigging = r.mesh(woodMat, { name: 'shipRigging', cast: true, receive: true });
    mastPivot.add(rigging);
  }

  // --- Oars: twenty, sweeping ---
  const OAR_IN = 1.05;
  const OAR_OUT = 3.7;
  let oars;
  {
    const b = kit.bucket();
    const len = OAR_IN + OAR_OUT;
    b.add(new THREE.CylinderGeometry(0.035, 0.04, len, 6).rotateZ(-Math.PI / 2), { pos: [(OAR_OUT - OAR_IN) / 2, 0, 0], color: [0.75, 0.6, 0.42], ao: 0.95 });
    b.add(new THREE.BoxGeometry(0.9, 0.025, 0.2), { pos: [OAR_OUT - 0.4, 0, 0], color: [0.62, 0.5, 0.36], ao: 0.95 });
    const g = b.geometry();
    oars = new THREE.InstancedMesh(g, woodMat, oarPivots.length);
    oars.name = 'shipOars';
    oars.castShadow = true;
    oars.receiveShadow = true;
    oars.frustumCulled = false;
    hullGroup.add(oars);
  }
  const _m = new THREE.Matrix4();
  const _q = new THREE.Quaternion();
  const _e = new THREE.Euler(0, 0, 0, 'YXZ');
  const _p = new THREE.Vector3();
  const _s = new THREE.Vector3(1, 1, 1);
  // Dip: the blade reaches the water (y −1.2) from the tholepin at the stroke's catch.
  const DIP = Math.asin((gunY(0) + 1.25) / OAR_OUT);
  let rowing = 1;
  function poseOars(t) {
    for (let i = 0; i < oarPivots.length; i++) {
      const [x, y, z, sx] = oarPivots[i];
      const ph = oarPhase(t, z);
      const sweep = Math.sin(ph) * 0.38 * rowing;
      const lift = (Math.cos(ph) > 0 ? 0.0 : 0.14 * -Math.cos(ph)) * rowing;
      // Yaw about the pin (blade swings fore and aft), then the oar's droop toward the sea.
      _e.set(0, sx > 0 ? -sweep : Math.PI + sweep, 0);
      _q.setFromEuler(_e);
      const droop = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), -(DIP - lift));
      _q.multiply(droop);
      _p.set(x, y, z);
      _m.compose(_p, _q, _s);
      oars.setMatrixAt(i, _m);
      // The catch: the blade drops into the sea as the lift ends (cos ph turns positive). One
      // stroke in four per oar throws a splash, through the world's fx, rate-limited.
      const k = Math.floor((ph + Math.PI / 2) / (Math.PI * 2));
      if (k !== catches[i]) {
        if (catches[i] !== undefined && splashRate > 0 && rowing > 0.3 && ((k + i * 3) & 3) === 0) splashAt(_q, x, y, z);
        catches[i] = k;
      }
    }
    oars.instanceMatrix.needsUpdate = true;
  }
  const catches = [];
  const splashRate = SPLASH_RATE[api.quality] ?? SPLASH_RATE.medium;
  let splashBudget = 1;
  let lastT = 0;
  const _b = new THREE.Vector3();
  const _w = { x: 0, y: 0, z: 0 };
  function splashAt(q, x, y, z) {
    if (splashBudget < 1) return;
    const fx = api.ctx && api.ctx.fx;
    if (!fx || !fx.splash || !group.visible) return;
    splashBudget -= 1;
    // The blade's centre, in the root group's (unrolled) frame, set on the water.
    _b.set(OAR_OUT - 0.4, 0, 0).applyQuaternion(q);
    _b.x += x;
    _b.z += z;
    _b.y = OCEAN_Y;
    _b.applyMatrix4(group.matrixWorld);
    _w.x = _b.x;
    _w.y = _b.y;
    _w.z = _b.z;
    fx.splash(_w, 0.3);
  }
  poseOars(0);
  oars.computeBoundingSphere();

  // --- Wake: the bow wave's V, the curl at the waterline, the wash astern (one draw) ---
  const wake = buildWake(api);
  group.add(wake.mesh);

  // --- Sail: square linen sail hanging from the yard, bellied by a following wind ---
  const sailPivot = new THREE.Group();
  sailPivot.position.set(0, 8.18 - MAST_FOOT_Y, -0.2);
  mastPivot.add(sailPivot);
  let sail;
  {
    const W = 6.8, Hs = 5.2;
    const g = new THREE.PlaneGeometry(W, Hs, 16, 12);
    g.translate(0, -Hs / 2, 0);
    const pa = g.attributes.position;
    for (let i = 0; i < pa.count; i++) {
      const x = pa.getX(i) / (W / 2);
      const y = -pa.getY(i) / Hs;
      pa.setZ(i, -0.9 * (1 - x * x) * Math.sin(Math.PI * Math.min(1, y * 0.9 + 0.1)));
    }
    g.computeVertexNormals();
    const b = kit.bucket();
    b.add(g, { color: [1, 1, 1], ao: (x, y) => 0.85 + 0.15 * sstep(-5, 0, y) });
    sail = b.mesh(sailMat, { name: 'shipSail', cast: true, receive: true });
    sail.matrixAutoUpdate = true;
    sailPivot.add(sail);
  }
  let sailF = 1;
  function setSail(f) {
    sailF = Math.min(1, Math.max(0.06, Number(f)));
    sail.scale.set(1, sailF, 1 + 0.2 * (1 - sailF));
    sail.updateMatrix();
  }

  // --- Eyes on the bows ---
  {
    const b = kit.bucket();
    for (const sx of [-1, 1]) {
      const z = -8.0, y = -0.15;
      // Hull surface point and tangent at the eye.
      let lo = 0, hi = Math.PI / 2;
      for (let i = 0; i < 24; i++) { const m = (lo + hi) / 2; if (hullPoint(z, m)[1] < y) lo = m; else hi = m; }
      const [hx] = hullPoint(z, lo);
      const dz = 0.2;
      const hx2 = hullPoint(z + dz, lo)[0];
      const yaw = Math.atan2(hx2 - hx, dz);
      const g = new THREE.PlaneGeometry(0.75, 0.38);
      b.add(g, { pos: [sx * (hx + 0.02), y, z], rot: [0, sx > 0 ? Math.PI / 2 - yaw : -Math.PI / 2 + yaw, 0], scl: [sx > 0 ? -1 : 1, 1, 1], color: [1, 1, 1], ao: 1 });
    }
    hullGroup.add(b.mesh(eyeMat, { name: 'shipEyes' }));
  }

  hullGroup.traverse((o) => { if (o !== hullGroup) o.updateMatrix?.(); });

  // The mast's collider (a live object: the world's list holds it, so the fall can move it away).
  const mastCol = { type: 'box', min: [-0.17, 0, MAST_Z - 0.17], max: [0.17, 9, MAST_Z + 0.17] };
  let mastF = 0;
  /** 0 = standing, 1 = fallen aft onto the stern (gravity's ease is the caller's). */
  function setMastFall(f) {
    mastF = Math.min(1, Math.max(0, Number(f) || 0));
    mastPivot.rotation.x = mastF * MAST_FALL;
    mastPivot.updateMatrix();
    rigging.visible = mastF <= 0;
    // Once it is down it lies along the gangway aft of the partner: no pillar left to walk into.
    if (mastF > 0.5) {
      mastCol.min[1] = -20;
      mastCol.max[1] = -19;
    } else {
      mastCol.min[1] = 0;
      mastCol.max[1] = 9;
    }
  }
  // Storm: 0 a gentle roll, 1 the West Wind's squall (a heavier roll, pitch and heave). The deck
  // the game walks on stays at y = 0; the player's camera follows `tilt` (the hull's own motion).
  let storm = 0;
  const tilt = { roll: 0, pitch: 0, heave: 0 };

  // Deck: walkable inside the bulwarks, between the half-decks.
  const ground = (x, z) => (Math.abs(z) <= 8.4 && Math.abs(x) <= deckHalf(z) - 0.05 ? 0 : null);

  return {
    group,
    bounds: { minX: -1.0, maxX: 1.0, minZ: -7, maxZ: 7 },
    actorBounds: { minX: -1.3, maxX: 1.3, minZ: -7.4, maxZ: 7.4 },
    colliders: [mastCol],
    ground,
    markers: {
      mast: [0, 0, MAST_Z + 0.45],
      mastFoot: [0, 0, MAST_Z],
      bow: [0, 0, -7],
      stern: [0, 0, 7],
      helm: [0.85, 0, 7.6],
      start: [0, 0, 3.2],
      rowers,
    },
    /** 1 = the crew rowing (oars sweep), 0 = oars still and level (shipped at rest). */
    setRowing(f) {
      rowing = Math.min(1, Math.max(0, Number(f) || 0));
    },
    /**
     * The stroke as the oars draw it (cross-module contract with the audio's oar sounds): phase =
     * oarPhase(t, 0) on the world clock (a catch each time it passes a multiple of 2π), rowing 0…1.
     */
    get stroke() {
      return { phase: oarPhase(lastT, 0), rowing };
    },
    /** Birds: a few gulls keep company with the ship wherever it rows (the Sirens' set has none). */
    birds: { kind: 'gull', followCamera: true, centre: [0, 0, 6], radius: 16, height: 11, n: 5 },
    /** 1 = sail set, 0 = furled to the yard (12.170: they took down the sail before the Sirens). */
    setSail,
    setMastFall,
    get mastFall() {
      return mastF;
    },
    /** 0…1: how hard the sea runs (Thrinacia's storm). The hull rolls with it; read `tilt`. */
    setStorm(f) {
      storm = Math.min(1, Math.max(0, Number(f) || 0));
    },
    /** The hull's roll (about z), pitch (about x) and heave this frame. */
    tilt,
    /** Puts an object on the deck (it rolls with the hull): deck coordinates, y = 0 the planking. */
    attach(o) {
      hullGroup.add(o);
    },
    detach(o) {
      if (o && o.parent === hullGroup) hullGroup.remove(o);
    },
    /** A deck point (hull coordinates) → world, as the hull lies now. */
    deckToWorld(v) {
      hullGroup.updateMatrixWorld();
      return hullGroup.localToWorld(v);
    },
    /** Back to calm: the mast up, the stays rigged, no storm. */
    reset() {
      setMastFall(0);
      storm = 0;
    },
    get sail() {
      return sailF;
    },
    update(dt, t) {
      // Game-time step (0 while paused or in hit-stop): the wake and the splash budget follow the
      // world clock, as the oars do, so nothing keeps moving behind the pause menu.
      const gd = Number.isFinite(t) ? Math.min(0.25, Math.max(0, t - lastT)) : 0;
      lastT = t;
      splashBudget = Math.min(1, splashBudget + gd * splashRate);
      poseOars(t);
      wake.update(gd, rowing, t);
      // A gentle roll and pitch about the deck line (the deck stays within ±2 cm of y = 0); in the
      // storm a heavier, irregular one (still within ±6 cm at the thwarts, where the rowers sit).
      tilt.pitch = (0.0025 + 0.022 * storm) * Math.sin(t * 0.53) + 0.006 * storm * Math.sin(t * 1.37 + 1);
      tilt.roll = (0.009 + 0.045 * storm) * Math.sin(t * 0.71 + 0.4) + 0.012 * storm * Math.sin(t * 1.9 + 2);
      tilt.heave = (0.006 + 0.03 * storm) * Math.sin(t * 0.9);
      hullGroup.rotation.set(tilt.pitch, 0, tilt.roll);
      hullGroup.position.y = tilt.heave;
      hullGroup.updateMatrix();
    },
  };
}
