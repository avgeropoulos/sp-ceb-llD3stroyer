/**
 * Set 'ship' (STORY.md ch. 8–9; Od. 12): Odysseus' black ship, the player's deck. A Homeric
 * galley of twenty oars about 19 m long and 3 m in the beam: a hull black with pitch, red-
 * cheeked (miltopareos) with painted eyes at the bow, a ram-like forefoot and a high stern post
 * curling forward; half-decks fore and aft, ten thwarts each side of a central gangway, a mast
 * amidships with yard, square linen sail, forestay, backstay and shrouds, and the steering oar
 * on the starboard quarter. The deck the player stands on is the plane y = 0 (ocean at −1.2);
 * the hull rolls and pitches only a little about it. Oars sweep in update().
 *
 * Draw calls: hull, wood, oars, sail, eyes (+ shadow passes of the hull, wood and sail).
 */
import { makeKit, sstep } from './kit-indoor.js';

const HALF_L = 9.5;
const BEAM = 1.55; // half beam
const MAST_Z = -0.8;
const BENCHES = 10;
const BENCH_Z0 = -5.4;
const BENCH_DZ = 1.2;
const THWART_Y = 0.38;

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
    // Mast, partner and yard.
    b.add(new THREE.CylinderGeometry(0.085, 0.13, 9.6, 10), { pos: [0, 4.2, MAST_Z], color: wc(0.75), ao: (x, y) => 0.7 + 0.3 * sstep(0, 2, y), uvScale: [1, 4] });
    box(0, 0.45, MAST_Z, deckHalf(MAST_Z) * 2, 0.16, 0.3, 0.6);
    b.add(new THREE.CylinderGeometry(0.06, 0.08, 7.6, 8).rotateZ(Math.PI / 2), { pos: [0, 8.25, MAST_Z - 0.12], color: wc(0.72), ao: 0.95, uvScale: [1, 3] });
    // Rigging: forestay, backstay, shrouds, halyards and the brails' leads, as thin ropes.
    const rope = (a, c, r = 0.014) => {
      const A = new THREE.Vector3(...a), C = new THREE.Vector3(...c);
      const len = A.distanceTo(C);
      const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), C.clone().sub(A).normalize());
      b.add(new THREE.CylinderGeometry(r, r, len, 4), { matrix: new THREE.Matrix4().compose(A.clone().add(C).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1)), color: [0.42, 0.34, 0.24], ao: 1 });
    };
    const top = [0, 8.9, MAST_Z];
    rope(top, [0, 2.3, -HALF_L - 0.8], 0.02);
    rope(top, [0, 1.0, HALF_L + 0.6], 0.02);
    for (const sx of [-1, 1]) {
      rope([0, 8.6, MAST_Z], [sx * hullPoint(MAST_Z + 0.6, Math.PI / 2)[0], 0.6, MAST_Z + 0.6], 0.016);
      rope([sx * 3.7, 8.25, MAST_Z - 0.12], [sx * 1.3, 0.6, MAST_Z + 2.2], 0.012); // braces
      rope([sx * 0.06, 8.95, MAST_Z + 0.05], [sx * 0.25, 0.5, MAST_Z + 0.5], 0.012); // halyards
    }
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
      const ph = t * 2.1 - z * 0.05;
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
    }
    oars.instanceMatrix.needsUpdate = true;
  }
  poseOars(0);
  oars.computeBoundingSphere();

  // --- Sail: square linen sail hanging from the yard, bellied by a following wind ---
  const sailPivot = new THREE.Group();
  sailPivot.position.set(0, 8.18, MAST_Z - 0.2);
  hullGroup.add(sailPivot);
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

  // Deck: walkable inside the bulwarks, between the half-decks.
  const ground = (x, z) => (Math.abs(z) <= 8.4 && Math.abs(x) <= deckHalf(z) - 0.05 ? 0 : null);

  return {
    group,
    bounds: { minX: -1.0, maxX: 1.0, minZ: -7, maxZ: 7 },
    actorBounds: { minX: -1.3, maxX: 1.3, minZ: -7.4, maxZ: 7.4 },
    colliders: [{ type: 'box', min: [-0.17, 0, MAST_Z - 0.17], max: [0.17, 9, MAST_Z + 0.17] }],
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
    /** 1 = sail set, 0 = furled to the yard (12.170: they took down the sail before the Sirens). */
    setSail,
    get sail() {
      return sailF;
    },
    update(dt, t) {
      poseOars(t);
      // A gentle roll and pitch about the deck line (the deck stays within ±2 cm of y = 0).
      hullGroup.rotation.set(0.0025 * Math.sin(t * 0.53), 0, 0.009 * Math.sin(t * 0.71 + 0.4));
      hullGroup.position.y = 0.006 * Math.sin(t * 0.9);
      hullGroup.updateMatrix();
    },
  };
}
