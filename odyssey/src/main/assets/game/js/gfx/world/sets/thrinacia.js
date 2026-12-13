/**
 * Set 'thrinacia' (Od. 12.260-402): the island of the Sun. A long summer pasture above the
 * beach, where "the broad-browed cattle and the fat flocks of Helios Hyperion" graze (12.262-263),
 * "straight-horned" (12.348); the one black ship left, drawn up on the strand at +Z; the crew's
 * camp fire below it; and up on the rise at the far end, an altar in a hollow sheltered from the
 * wind (12.336), where Odysseus prays and the gods pour sleep on his eyes.
 *
 * The story drives it (game/story.js, thrinacia): the herd grazes (each head on its own neck,
 * lowered and lifted on the CPU); a few gulls wheel low over the beach for the bow (hunt); after
 * the sleep the feast is shown (setFeast: the hides pegged out, the spits over the fire, the best
 * of the near herd gone) and the omen (setOmen): "the hides crawled, and the meat lowed on the
 * spits" (12.395-396).
 */
import { createKit, meadowMaterial } from './kit-coast.js';
import { makeKit, sstep } from './kit-indoor.js';

/** The gulls the bow can bring down over the beach (CPU-driven, unlike the sky's flocks). */
export const HUNT_BIRDS = 4;

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 12260);
  const ik = makeKit(api);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'thrinWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'thrinEarth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'thrinLeaves' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'thrinGrass' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'thrinRocks' });
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.2, name: 'thrinStone' });
  const meadow = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'thrinMeadow' });
  const water = kit.batch(M.wet, { name: 'thrinWater' });
  // A summer pasture going gold at the top, greener in the hollows.
  kit.drape(meadow, -8.9, -85, 9.3, 24, {
    step: 1.2,
    y: 0.035,
    uv: 2.5,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.12, z * 0.12);
      const dry = sstep(-20, 10, z) * 0.5 + 0.25 * n;
      return [0.42 + 0.2 * dry, 0.55 + 0.04 * dry - 0.04 * n, 0.28 + 0.02 * dry];
    },
  });

  const FIRE = [0.4, 7.6];
  const ALTAR = [-3.6, -66.5];
  const HERD = [0.6, -31];
  const HERD2 = [2.8, -53];
  const FLOCK = [-4.6, -45];
  const clear = [[FIRE[0], FIRE[1], 4.2], [ALTAR[0], ALTAR[1], 3.2], [HERD[0], HERD[1], 8.5], [HERD2[0], HERD2[1], 6.5], [FLOCK[0], FLOCK[1], 4.5], [4.6, 15.6, 7]];
  const free = (x, z, pad = 0) => clear.every(([cx, cz, r]) => Math.hypot(x - cx, z - cz) > r + pad);

  // --- The last ship, drawn up on the strand; the camp below it ---
  kit.beached(wood, earth, [{ x: 4.6, z: 15.6, yaw: -Math.PI / 2 + 0.05 }]);
  // Empty jars: "when all the stores were spent from the ship" (12.329).
  for (const [x, z, tilt] of [[1.6, 11.4, 1.35], [2.4, 11.9, 0.2], [-1.6, 10.8, 1.5]]) kit.jar(earth, x, z, 0.62, { kind: 'amphora', tilt });
  // Oars stacked against a trestle, fishing lines and bent hooks hung to dry (12.332).
  for (let i = 0; i < 5; i++) {
    const x = -3.4 + i * 0.12;
    wood.add(new THREE.CylinderGeometry(0.035, 0.035, 4.2, 5).rotateZ(Math.PI / 2 - 0.16), { m: kit.T(x + 1.2, gh(x, 12.6) + 0.5 + i * 0.05, 12.6 + i * 0.1, 0.3), c: [0.55, 0.42, 0.28] });
  }
  for (const sx of [-1, 1]) wood.add(new THREE.CylinderGeometry(0.05, 0.05, 1.3, 5), { m: kit.T(-5.2 + sx * 0.4, gh(-5.2, 9) + 0.6, 9 + sx * 0.3, 0, 1, 0, sx * 0.3), c: [0.45, 0.34, 0.24] });
  wood.add(new THREE.CylinderGeometry(0.03, 0.03, 1.6, 5).rotateX(Math.PI / 2), { m: kit.T(-5.2, gh(-5.2, 9) + 1.15, 9), c: [0.45, 0.34, 0.24] });
  for (let i = 0; i < 4; i++) earth.add(new THREE.CylinderGeometry(0.004, 0.004, 0.9, 3), { m: kit.T(-5.2, gh(-5.2, 9) + 0.7, 8.5 + i * 0.3), c: [0.6, 0.56, 0.48], ao: 1 });

  // --- The camp fire: a ring of beach stones, driftwood, and the crew's seats round it ---
  const fy = gh(FIRE[0], FIRE[1]);
  for (let i = 0; i < 11; i++) {
    const a = (i / 11) * Math.PI * 2;
    kit.rock(rock, FIRE[0] + Math.cos(a) * 0.72, FIRE[1] + Math.sin(a) * 0.72, 0.16 + R.next() * 0.06);
  }
  for (let i = 0; i < 5; i++) {
    const a = (i / 5) * Math.PI * 2 + 0.4;
    wood.add(new THREE.CylinderGeometry(0.06, 0.07, 0.8, 6).rotateZ(Math.PI / 2 - 0.5), {
      m: kit.T(FIRE[0] + Math.cos(a) * 0.22, fy + 0.18, FIRE[1] + Math.sin(a) * 0.22, -a),
      c: [0.2, 0.15, 0.12],
    });
  }
  earth.add(new THREE.CircleGeometry(0.62, 12).rotateX(-Math.PI / 2), { m: kit.T(FIRE[0], fy + 0.04, FIRE[1]), c: [0.12, 0.1, 0.09], ao: 1 });
  const seats = [];
  for (let i = 0; i < 7; i++) {
    // An arc round the fire, open toward the ship (where Odysseus comes and goes).
    const a = -Math.PI * 0.95 + (i / 6) * Math.PI * 1.55;
    const x = FIRE[0] + Math.cos(a) * 1.95;
    const z = FIRE[1] + Math.sin(a) * 1.95;
    seats.push([+x.toFixed(2), +gh(x, z).toFixed(2), +z.toFixed(2)]);
    // a log or a flat stone to sit on
    if (i % 2) kit.rock(rock, x * 1.0 + Math.cos(a) * 0.15, z + Math.sin(a) * 0.15, 0.2);
    else wood.add(new THREE.CylinderGeometry(0.13, 0.14, 0.9, 7).rotateZ(Math.PI / 2), { m: kit.T(x + Math.cos(a) * 0.15, gh(x, z) + 0.1, z + Math.sin(a) * 0.15, -a + Math.PI / 2), c: [0.4, 0.31, 0.22] });
  }
  const fl = [];
  for (let i = 0; i < 6; i++) {
    const a = i * 2.1;
    const r = i === 0 ? 0 : 0.2;
    fl.push({ pos: [FIRE[0] + Math.cos(a) * r, fy + 0.12, FIRE[1] + Math.sin(a) * r], w: 0.55 - r * 0.6, h: 1.05 - r * 1.2, seed: i * 2.3 });
  }
  fl.push({ pos: [FIRE[0], fy + 0.35, FIRE[1]], w: 2.2, h: 2.2, glow: true, seed: 7 });
  kit.smoke(FIRE[0], fy + 1.2, FIRE[1], { height: 9, width: 1.6, n: api.quality === 'low' ? 8 : 14, grey: 0.5, spread: 0.6, alpha: 0.35 });

  // --- The altar on the rise, in a hollow of rocks out of the wind, under an oak ---
  const ay = gh(ALTAR[0], ALTAR[1]);
  stone.add(new THREE.BoxGeometry(1.4, 0.95, 0.95), { m: kit.T(ALTAR[0], ay + 0.47, ALTAR[1], 0.12), c: [0.8, 0.77, 0.7] });
  stone.add(new THREE.BoxGeometry(1.6, 0.12, 1.1), { m: kit.T(ALTAR[0], ay + 1.0, ALTAR[1], 0.12), c: [0.84, 0.81, 0.74] });
  earth.add(new THREE.CircleGeometry(0.4, 9).rotateX(-Math.PI / 2), { m: kit.T(ALTAR[0], ay + 1.07, ALTAR[1]), c: [0.16, 0.14, 0.13], ao: 1 });
  kit.col(ALTAR[0] - 0.8, ay, ALTAR[1] - 0.6, ALTAR[0] + 0.8, ay + 1.1, ALTAR[1] + 0.6);
  // A spring's basin before it: "I washed my hands" (12.336).
  stone.add(new THREE.CylinderGeometry(0.42, 0.36, 0.3, 12), { m: kit.T(ALTAR[0] + 1.6, gh(ALTAR[0] + 1.6, ALTAR[1] + 1.4) + 0.15, ALTAR[1] + 1.4), c: [0.7, 0.68, 0.63] });
  water.add(new THREE.CircleGeometry(0.33, 12).rotateX(-Math.PI / 2), { m: kit.T(ALTAR[0] + 1.6, gh(ALTAR[0] + 1.6, ALTAR[1] + 1.4) + 0.29, ALTAR[1] + 1.4), c: [0.2, 0.28, 0.3], ao: 1 });
  for (let i = 0; i < 9; i++) {
    const a = Math.PI * 0.15 + (i / 8) * Math.PI * 1.1;
    const r = 3.1 + R.next() * 0.6;
    kit.rock(rock, ALTAR[0] + Math.cos(a) * r, ALTAR[1] - Math.sin(a) * r, 0.7 + R.next() * 0.6);
  }
  kit.tree(wood, leaf, 'oak', ALTAR[0] - 3.6, ALTAR[1] - 2.4, 1.05);

  // --- Oaks and wild olives round the pasture's edges ---
  const trees = [];
  let tries = 0;
  while (trees.length < 16 && tries++ < 1500) {
    const x = -8.3 + R.next() * 16.5;
    const z = 2 - R.next() * 80;
    if (!free(x, z, 1.5) || x > 8 || (z > -12 && x > -4)) continue;
    if (Math.abs(x) < 4.5 && z < -14 && z > -60) continue; // the pasture itself stays open
    if (trees.some((t) => Math.hypot(t[0] - x, t[1] - z) < 5)) continue;
    trees.push([x, z, 0.8 + R.next() * 0.4]);
  }
  for (const [x, z, s] of trees) kit.tree(wood, leaf, R.next() < 0.6 ? 'oak' : 'olive', x, z, s, { col: x > -7.6 && x < 8.5 });

  // --- Long grass, thicker on the pasture, a few rocks ---
  for (let i = 0; i < 320; i++) {
    const x = -8 + R.next() * 17.3;
    const z = 22 - R.next() * 104;
    if (x > 9.2 || Math.hypot(x - FIRE[0], z - FIRE[1]) < 3.2) continue;
    const g = 0.7 + R.next() * 0.3;
    const dry = sstep(-30, 10, z) * 0.4;
    kit.tuft(grass, x, z, 0.8 + R.next() * 0.6, 0.35 + R.next() * 0.35, [(0.55 + dry) * g, 0.8 * g, (0.36 - dry * 0.3) * g]);
  }
  for (let i = 0; i < 12; i++) kit.rock(rock, -8.7 + R.next() * 1.8, 20 - R.next() * 86, 0.3 + R.next() * 0.5);

  // --- The herds of the Sun ---
  const cowMat = ik.mat('thrinCattle', { roughness: 0.82 });
  const hornMat = ik.mat('thrinHorn', { roughness: 0.5 });
  const woolMat = ik.mat('thrinWool', { roughness: 1 });
  // Where the neck (and the head on it, one piece) hinges on the body, in the body's frame (-Z ahead).
  const NECK = [0, 1.12, -0.78];
  const HEAD_TILT = 0.45; // the face's droop below the line of the neck

  /**
   * A closed tube through rings: ring = { c: [x, y, z] centre, t: [x, y, z] its direction along the
   * tube, rx, ry: half width and height, up: superellipse power of the upper half (2 round, higher
   * squarer), lo: of the lower }. Each ring lies across t, its width along +X (the tubes here run
   * in the YZ plane, so X is always across). Seamless (the ring wraps by index) and capped at both
   * ends by a fan, so the vertex normals come out smooth all round.
   */
  function loft(rings, segs = 16) {
    const pos = [];
    const idx = [];
    const X = new THREE.Vector3(1, 0, 0);
    const T = new THREE.Vector3(), U = new THREE.Vector3();
    const sp = (v, pw) => Math.sign(v) * Math.pow(Math.abs(v), 2 / pw);
    for (const r of rings) {
      // (X, U, T) right-handed, so every ring winds the same way round its tube; U may point down
      // (a tube running toward -Z), so `top` says which half of the ring is the upper one.
      T.set(...r.t).normalize();
      U.crossVectors(T, X).normalize();
      const top = U.y >= 0 ? 1 : -1;
      for (let j = 0; j < segs; j++) {
        const th = (j / segs) * Math.PI * 2;
        const cy = Math.cos(th), sy = Math.sin(th);
        const pw = sy * top >= 0 ? r.up : r.lo;
        const fx = sp(cy, pw) * r.rx;
        const fy = sp(sy, pw) * r.ry;
        pos.push(r.c[0] + fx, r.c[1] + U.y * fy, r.c[2] + U.z * fy);
      }
    }
    const n = rings.length;
    for (let i = 0; i < n - 1; i++) {
      for (let j = 0; j < segs; j++) {
        const a0 = i * segs + j, a1 = i * segs + ((j + 1) % segs);
        const b0 = a0 + segs, b1 = a1 + segs;
        idx.push(a0, a1, b0, a1, b1, b0);
      }
    }
    const capA = pos.length / 3;
    pos.push(...rings[0].c);
    const capB = capA + 1;
    pos.push(...rings[n - 1].c);
    for (let j = 0; j < segs; j++) {
      const j1 = (j + 1) % segs;
      idx.push(capA, j1, j);
      idx.push(capB, (n - 1) * segs + j, (n - 1) * segs + j1);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setIndex(idx);
    g.computeVertexNormals();
    return g;
  }
  /** Rings across Z (the torso), from a profile of [z, top, bottom, half width]: smoothly between. */
  function zRings(profile, steps, up, lo) {
    const out = [];
    const last = profile.length - 1;
    for (let k = 0; k <= steps; k++) {
      const u = (k / steps) * last;
      const i = Math.min(last - 1, Math.floor(u));
      const f = u - i;
      const w = f * f * (3 - 2 * f);
      const p0 = profile[i], p1 = profile[i + 1];
      const L = (q) => p0[q] + (p1[q] - p0[q]) * w;
      const top = L(1), bot = L(2);
      out.push({ c: [0, (top + bot) / 2, L(0)], t: [0, 0, 1], rx: L(3), ry: (top - bot) / 2, up, lo });
    }
    return out;
  }
  /** A tapered limb between two points (radius r0 at a, r1 at b), as a loft. */
  function limb(a, b, r0, r1, segs = 8) {
    const t = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
    const L = (k) => [a[0] + t[0] * k, a[1] + t[1] * k, a[2] + t[2] * k];
    const rings = [];
    for (const k of [0, 0.02, 0.5, 0.98, 1]) {
      const r = (k === 0 || k === 1 ? 0.45 : 1) * (r0 + (r1 - r0) * k);
      rings.push({ c: L(k), t, rx: r, ry: r, up: 2, lo: 2 });
    }
    return loft(rings, segs);
  }

  // The body: a deep chest and barrel, the belly lowest under the middle, tucked up at the flank,
  // the hips standing square at the hook bones, a level back with the withers a little over it.
  // Rows: [z, top, bottom, half width] from the brisket (-Z) to the tail head.
  const TORSO = [
    [-1.0, 1.08, 0.84, 0.08],
    [-0.88, 1.3, 0.62, 0.22],
    [-0.62, 1.42, 0.57, 0.3],
    [-0.26, 1.38, 0.53, 0.34],
    [0.1, 1.37, 0.54, 0.35],
    [0.4, 1.38, 0.63, 0.31],
    [0.62, 1.4, 0.71, 0.3],
    [0.82, 1.34, 0.8, 0.24],
    [0.97, 1.22, 0.95, 0.1],
  ];
  const hideAO = (x, y) => 0.5 + 0.5 * sstep(0.55, 1.3, y);
  function cowBody() {
    const b = ik.bucket();
    const hide = [1, 1, 1];
    b.add(loft(zRings(TORSO, 16, 3, 2.2), 18), { color: hide, ao: hideAO });
    // Legs: the forearm and the gaskin heavy with muscle, the knee and hock knobbed, then the
    // slender cannon to dark cloven hooves; the hind leg bends back at the hock.
    const shank = (x, y) => (y < 0.3 ? [0.82, 0.8, 0.78] : hide);
    const legAO = (x, y) => 0.45 + 0.55 * sstep(0.05, 0.9, y);
    for (const sx of [-1, 1]) {
      const fx = sx * 0.17;
      b.add(limb([fx, 1.0, -0.62], [fx, 0.46, -0.6], 0.12, 0.075), { color: hide, ao: legAO });
      b.add(new THREE.SphereGeometry(0.068, 8, 6), { pos: [fx, 0.44, -0.6], color: hide, ao: 0.75 });
      b.add(limb([fx, 0.44, -0.6], [fx, 0.1, -0.61], 0.05, 0.045), { color: shank, ao: legAO });
      const hx = sx * 0.18;
      b.add(limb([hx, 1.08, 0.6], [hx, 0.5, 0.76], 0.16, 0.075), { color: hide, ao: legAO });
      b.add(new THREE.SphereGeometry(0.07, 8, 6), { pos: [hx, 0.48, 0.77], color: hide, ao: 0.75 });
      b.add(limb([hx, 0.48, 0.77], [hx, 0.1, 0.69], 0.05, 0.045), { color: shank, ao: legAO });
      for (const [lx, lz] of [[fx, -0.61], [hx, 0.69]]) {
        b.add(new THREE.SphereGeometry(0.05, 7, 5), { pos: [lx, 0.11, lz], color: shank, ao: 0.8 });
        for (const cx of [-0.022, 0.022]) b.add(new THREE.CylinderGeometry(0.03, 0.036, 0.09, 6), { pos: [lx + cx, 0.045, lz - 0.01], color: [0.2, 0.17, 0.15], ao: 0.85 });
      }
    }
    // The tail from the tail head down the buttocks, and its switch.
    b.add(limb([0, 1.24, 0.96], [0, 0.98, 1.06], 0.045, 0.03, 6), { color: hide, ao: 0.9 });
    b.add(limb([0, 0.98, 1.06], [0, 0.5, 1.04], 0.03, 0.018, 6), { color: hide, ao: 0.85 });
    b.add(new THREE.SphereGeometry(1, 7, 6), { pos: [0, 0.4, 1.04], scl: [0.05, 0.14, 0.05], color: [0.32, 0.27, 0.24], ao: 0.9 });
    return b.geometry();
  }

  // The head's axis in the neck-and-head piece: the neck runs ahead along -Z to NECK_LEN, then the
  // face droops HEAD_TILT below it.
  const NECK_LEN = 0.45;
  const HD = [0, -Math.sin(HEAD_TILT), -Math.cos(HEAD_TILT)];
  const H0 = [0, 0.04, -NECK_LEN];
  const onHead = (s, up = 0, x = 0) => {
    // A point s along the face from the poll, `up` across it (toward the brow), `x` to the side.
    const U = [0, Math.cos(HEAD_TILT), -Math.sin(HEAD_TILT)];
    return [x, H0[1] + HD[1] * s + U[1] * up, H0[2] + HD[2] * s + U[2] * up];
  };
  function cowHead() {
    // Origin at NECK (the body's frame), facing -Z; the neck and head turn on it together.
    const b = ik.bucket();
    const hide = [1, 1, 1];
    const neck = [
      [-0.12, 0.22, 0.3, -0.02], [0.08, 0.2, 0.27, -0.02], [0.28, 0.165, 0.215, 0], [NECK_LEN - 0.02, 0.13, 0.17, 0.03], [NECK_LEN + 0.04, 0.09, 0.11, 0.04],
    ].map(([s, rx, ry, dy]) => ({ c: [0, dy, -s], t: [0, 0, -1], rx, ry, up: 2.3, lo: 2.1 }));
    b.add(loft(neck, 14), { color: hide, ao: (x, y) => 0.62 + 0.38 * sstep(-0.3, 0.2, y) });
    // The dewlap hangs in a fold under the throat.
    b.add(new THREE.SphereGeometry(1, 10, 8), { pos: [0, -0.23, -0.2], scl: [0.045, 0.15, 0.23], color: hide, ao: 0.7 });
    // The face: a broad brow tapering to the nose, then the wide, dark, wet muzzle.
    const face = [
      [-0.05, 0.12, 0.15, 0.02], [0.08, 0.135, 0.15, 0.0], [0.25, 0.11, 0.125, -0.01], [0.42, 0.095, 0.105, -0.015], [0.52, 0.105, 0.1, -0.02], [0.585, 0.06, 0.055, -0.02],
    ].map(([s, rx, ry, up]) => ({ c: onHead(s, up), t: HD, rx, ry, up: 2.6, lo: 2.2 }));
    const muzzle = (x, y, z) => {
      // Darker toward the nose (distance along the face from the poll).
      const s = (y - H0[1]) * HD[1] + (z - H0[2]) * HD[2];
      const k = sstep(0.4, 0.5, s);
      return [1 - 0.55 * k, 1 - 0.6 * k, 1 - 0.58 * k];
    };
    b.add(loft(face, 14), { color: muzzle, ao: (x, y, z) => 0.72 + 0.28 * sstep(-0.35, 0.1, y) });
    for (const sx of [-1, 1]) {
      // Eyes under the brow, ears out sideways below the horns, nostrils on the muzzle.
      b.add(new THREE.SphereGeometry(0.022, 6, 5), { pos: onHead(0.12, 0.05, sx * 0.13), color: [0.04, 0.03, 0.03], ao: 1 });
      b.add(new THREE.SphereGeometry(1, 8, 5), { pos: onHead(0.02, 0.06, sx * 0.21), rot: [0, sx * 0.25, sx * -0.35], scl: [0.11, 0.028, 0.06], color: hide, ao: 0.85 });
      b.add(new THREE.SphereGeometry(0.018, 5, 4), { pos: onHead(0.57, 0.03, sx * 0.045), color: [0.08, 0.06, 0.06], ao: 1 });
    }
    return b.geometry();
  }
  function cowHorns() {
    // Lyre-shaped, out from the poll and rising straight up ("straight-horned", 12.348), pale at
    // the root and dark at the tip.
    const b = ik.bucket();
    for (const sx of [-1, 1]) {
      const pts = [onHead(-0.02, 0.13, sx * 0.08), onHead(-0.03, 0.15, sx * 0.23), onHead(-0.06, 0.32, sx * 0.31), onHead(-0.1, 0.52, sx * 0.25)].map((q) => new THREE.Vector3(...q));
      const curve = new THREE.CatmullRomCurve3(pts);
      const g = new THREE.TubeGeometry(curve, 8, 0.034, 6);
      const pa = g.attributes.position;
      const c0 = new THREE.Vector3();
      for (let i = 0; i < pa.count; i++) {
        const seg = Math.floor(i / 7) / 8;
        curve.getPoint(Math.min(1, seg), c0);
        const k = 1 - 0.78 * seg;
        pa.setXYZ(i, c0.x + (pa.getX(i) - c0.x) * k, c0.y + (pa.getY(i) - c0.y) * k, c0.z + (pa.getZ(i) - c0.z) * k);
      }
      g.computeVertexNormals();
      const tipY = pts[3].y;
      b.add(g, { color: (x, y) => (y > tipY - 0.12 ? [0.24, 0.21, 0.17] : [0.86, 0.8, 0.66]), ao: 1 });
    }
    return b.geometry();
  }
  const cows = [];
  const placeCow = (x, z, s, yaw) => cows.push({ x, z, s, yaw, y: gh(x, z), ph: R.next() * 50, rate: 0.6 + R.next() * 0.8, gone: false, col: null });
  // The near herd: the one the hungry men can see from the fire.
  for (let i = 0; i < 18; i++) {
    const a = R.next() * Math.PI * 2;
    const r = Math.sqrt(R.next()) * 6.6;
    placeCow(HERD[0] + Math.cos(a) * r * 0.85, HERD[1] + Math.sin(a) * r, 0.92 + R.next() * 0.16, R.next() * 6.28);
  }
  for (let i = 0; i < 13; i++) {
    const a = R.next() * Math.PI * 2;
    const r = Math.sqrt(R.next()) * 5;
    placeCow(HERD2[0] + Math.cos(a) * r * 0.9, HERD2[1] + Math.sin(a) * r, 0.9 + R.next() * 0.16, R.next() * 6.28);
  }
  // Red-brown for the most part, some cream-white, a few near black: the god's own.
  for (const c of cows) {
    const k = R.next();
    const t = 0.85 + R.next() * 0.2;
    c.col = k < 0.58 ? [0.46 * t, 0.25 * t, 0.15 * t] : k < 0.86 ? [0.86 * t, 0.8 * t, 0.7 * t] : [0.17 * t, 0.12 * t, 0.1 * t];
  }
  const bodyM = cows.map((c) => ik.mtx([c.x, c.y, c.z], [0, c.yaw, 0], c.s));
  const cowBodies = ik.instanced(cowBody(), cowMat, bodyM, cows.map((c) => c.col), { name: 'thrinCattle', cast: true });
  const cowHeads = ik.instanced(cowHead(), cowMat, bodyM, cows.map((c) => c.col), { name: 'thrinCattleHeads', cast: true });
  const hornsM = ik.instanced(cowHorns(), hornMat, bodyM, null, { name: 'thrinHorns' });
  // The best of the near herd, nearest the camp: the ones Eurylochus' men drive off (12.353).
  const taken = cows
    .slice(0, 18)
    .map((c, i) => [i, Math.hypot(c.x - FIRE[0], c.z - FIRE[1])])
    .sort((a, b) => a[1] - b[1])
    .slice(0, 5)
    .map((e) => e[0]);
  // Where a stray is headed: the near edge of the herd.
  const edge = cows
    .slice(0, 18)
    .filter((c, i) => !taken.includes(i))
    .map((c) => [c.x, c.z])
    .sort((a, b) => b[1] - a[1])
    .slice(0, 5)
    .map(([x, z]) => kit.mark(x, z + 1.6));

  // The flocks: ewes and rams together.
  function sheepGeometry() {
    const b = ik.bucket();
    const wool = [0.82, 0.78, 0.7];
    b.add(ik.lumpy(new THREE.SphereGeometry(1, 12, 9), kit.N, 0.08, 3, 2), { pos: [0, 0.62, 0], scl: [0.32, 0.3, 0.52], color: wool, ao: (x, y) => 0.6 + 0.4 * sstep(0.4, 0.9, y) });
    b.add(new THREE.SphereGeometry(1, 8, 6), { pos: [0, 0.78, -0.55], rot: [0.5, 0, 0], scl: [0.11, 0.12, 0.2], color: [0.3, 0.26, 0.22], ao: 1 });
    for (const sx of [-1, 1]) {
      for (const sz of [-1, 1]) b.add(new THREE.CylinderGeometry(0.03, 0.026, 0.42, 5), { pos: [sx * 0.15, 0.21, sz * 0.3], color: [0.28, 0.24, 0.2], ao: (x, y) => 0.6 + 0.4 * sstep(0, 0.4, y) });
    }
    return b.geometry();
  }
  const sheep = [];
  const sheepCols = [];
  for (let i = 0; i < 16; i++) {
    const a = R.next() * Math.PI * 2;
    const r = Math.sqrt(R.next()) * 3.8;
    const x = FLOCK[0] + Math.cos(a) * r;
    const z = FLOCK[1] + Math.sin(a) * r * 1.3;
    sheep.push(ik.mtx([x, gh(x, z), z], [0, R.next() * 6.28, 0], 0.9 + R.next() * 0.25));
    const t = 0.8 + R.next() * 0.25;
    const dark = R.chance(0.12) ? 0.45 : 1;
    sheepCols.push([t * dark, t * dark * 0.97, t * dark * 0.9]);
  }
  const flockMesh = ik.instanced(sheepGeometry(), woolMat, sheep, sheepCols, { name: 'thrinSheep', cast: true });

  // --- The feast (after the sleep): hides pegged out by the fire, meat on the spits ---
  const feast = new THREE.Group();
  feast.name = 'thrinFeast';
  feast.visible = false;
  {
    const b = ik.bucket();
    // Two spits on forked uprights across the fire, loaded with meat.
    for (const off of [-0.25, 0.3]) {
      const z = FIRE[1] + off;
      for (const sx of [-1, 1]) {
        b.add(new THREE.CylinderGeometry(0.035, 0.04, 1.0, 5), { pos: [FIRE[0] + sx * 0.95, fy + 0.48, z], rot: [0, 0, sx * 0.08], color: [0.38, 0.28, 0.2], ao: 0.9 });
        b.add(new THREE.BoxGeometry(0.03, 0.18, 0.03), { pos: [FIRE[0] + sx * 0.95, fy + 1.0, z - 0.05], rot: [0.5, 0, 0], color: [0.38, 0.28, 0.2], ao: 0.9 });
      }
      b.add(new THREE.CylinderGeometry(0.018, 0.018, 2.2, 4).rotateZ(Math.PI / 2), { pos: [FIRE[0], fy + 0.92, z], color: [0.3, 0.24, 0.2], ao: 1 });
      for (let i = 0; i < 6; i++) {
        const x = FIRE[0] - 0.62 + i * 0.25;
        b.add(ik.lumpy(new THREE.IcosahedronGeometry(1, 1), kit.N, 0.18, 3, i + off * 10), { pos: [x, fy + 0.92, z], scl: [0.1, 0.085 + (i % 2) * 0.02, 0.09], color: i % 2 ? [0.42, 0.18, 0.1] : [0.55, 0.24, 0.13], ao: 0.85 });
      }
    }
    // Thigh bones wrapped in fat on the stones, oak leaves strewn for barley (12.357-358).
    for (let i = 0; i < 4; i++) {
      const a = 0.6 + i * 0.5;
      b.add(new THREE.CylinderGeometry(0.04, 0.05, 0.42, 5).rotateZ(Math.PI / 2), { pos: [FIRE[0] + Math.cos(a) * 1.1, fy + 0.06, FIRE[1] - 1.4 + Math.sin(a) * 0.4], rot: [0, a, 0], color: [0.85, 0.8, 0.68], ao: 0.85 });
    }
    for (let i = 0; i < 40; i++) {
      const x = FIRE[0] - 2.5 + R.next() * 5;
      const z = FIRE[1] - 3.5 + R.next() * 2.5;
      b.add(new THREE.CircleGeometry(0.06, 5).rotateX(-Math.PI / 2), { pos: [x, gh(x, z) + 0.03, z], rot: [0, R.next() * 6, 0], scl: [1, 1, 1.6], color: R.next() < 0.6 ? [0.28, 0.36, 0.14] : [0.4, 0.42, 0.16], ao: 1 });
    }
    feast.add(b.mesh(cowMat, { name: 'thrinSpits', cast: true, receive: true }));
  }
  // The hides, each its own mesh: they crawl (setOmen).
  const hideGeo = (() => {
    const g = new THREE.CircleGeometry(1, 20).rotateX(-Math.PI / 2);
    const pa = g.attributes.position;
    for (let i = 1; i < pa.count; i++) {
      const x = pa.getX(i);
      const z = pa.getZ(i);
      const a = Math.atan2(z, x);
      // four legs stretched out and the neck, ragged edges
      const legs = Math.pow(Math.abs(Math.cos(2 * a + 0.35)), 6) * 0.45;
      const r = 0.62 + legs + 0.06 * Math.sin(a * 7);
      pa.setXYZ(i, x * r * 0.75, 0, z * r * 1.1);
    }
    g.computeVertexNormals();
    return ik.prep(g, { color: [1, 1, 1], ao: (x, y, z) => 0.8 + 0.2 * (1 - Math.min(1, Math.hypot(x, z))) });
  })();
  const hides = [];
  // One material per hide colour (red-brown, cream, near black), patched like the rest.
  const hideMats = [[0.5, 0.24, 0.12], [0.86, 0.8, 0.68], [0.22, 0.14, 0.1]].map((c, i) => ik.mat(`thrinHide${i}`, { roughness: 0.95, color: new THREE.Color(c[0], c[1], c[2]) }));
  for (const [dx, dz, yaw, ci] of [[-2.4, -2.0, 0.4, 0], [2.6, -1.6, -0.7, 1], [-1.0, -3.4, 1.9, 2], [1.6, -3.6, 2.6, 0]]) {
    const m = new THREE.Mesh(hideGeo, hideMats[ci]);
    const x = FIRE[0] + dx;
    const z = FIRE[1] + dz;
    m.position.set(x, gh(x, z) + 0.03, z);
    m.rotation.y = yaw;
    m.receiveShadow = true;
    m.userData.home = [x, z, yaw];
    feast.add(m);
    hides.push(m);
  }

  // --- Gulls over the beach, for the bow (12.331: "fish and birds, whatever came to hand") ---
  const birdMat = ik.mat('thrinGull', { roughness: 0.9, side: THREE.DoubleSide });
  const gullBody = (() => {
    const b = ik.bucket();
    b.add(new THREE.SphereGeometry(1, 8, 6), { scl: [0.08, 0.075, 0.26], color: [0.95, 0.95, 0.94], ao: 1 });
    b.add(new THREE.SphereGeometry(1, 7, 5), { pos: [0, 0.04, -0.24], scl: [0.06, 0.055, 0.075], color: [0.96, 0.96, 0.95], ao: 1 });
    b.add(new THREE.ConeGeometry(0.018, 0.08, 4).rotateX(-Math.PI / 2), { pos: [0, 0.03, -0.33], color: [0.9, 0.7, 0.2], ao: 1 });
    b.add(new THREE.BoxGeometry(0.12, 0.012, 0.12), { pos: [0, 0, 0.27], color: [0.92, 0.92, 0.92], ao: 1 });
    return b.geometry();
  })();
  const wingGeo = (side) => {
    const g = new THREE.BufferGeometry();
    const P = [[0.04, 0, -0.09], [0.04, 0, 0.11], [0.32, 0, -0.06], [0.3, 0, 0.09], [0.64, 0, 0.12]].map(([x, y, z]) => [x * side, y, z]);
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P.flat()), 3));
    g.setIndex(side > 0 ? [0, 1, 2, 2, 1, 3, 2, 3, 4] : [0, 2, 1, 2, 3, 1, 2, 4, 3]);
    g.computeVertexNormals();
    return ik.prep(g, { color: (x) => (Math.abs(x) > 0.45 ? [0.18, 0.18, 0.2] : [0.72, 0.74, 0.78]), ao: 1 });
  };
  const hunt = [];
  const birdsBody = new THREE.InstancedMesh(gullBody, birdMat, HUNT_BIRDS);
  const birdsL = new THREE.InstancedMesh(wingGeo(-1), birdMat, HUNT_BIRDS);
  const birdsR = new THREE.InstancedMesh(wingGeo(1), birdMat, HUNT_BIRDS);
  for (const im of [birdsBody, birdsL, birdsR]) {
    im.name = 'thrinGulls';
    im.frustumCulled = false;
    im.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  }
  for (let i = 0; i < HUNT_BIRDS; i++) {
    hunt.push({
      cx: 2.2 + (i % 2) * 1.8 - 1.0,
      cz: 2 - i * 4.5,
      r: 5 + (i % 3) * 1.6,
      h: 4.2 + (i % 2) * 1.5,
      w: (i % 2 ? 1 : -1) * (0.42 + 0.06 * i),
      a0: i * 1.7,
      state: 'fly', // fly | fall | down | gone
      t: 0,
      pos: new THREE.Vector3(),
      vel: new THREE.Vector3(),
      spin: 0,
      yaw: 0,
    });
  }

  const group = kit.finish(new THREE.Group());
  group.add(ik.flames(fl));
  group.add(cowBodies, cowHeads, hornsM, flockMesh, feast, birdsBody, birdsL, birdsR);
  const fx = api.fireLights;
  const fireCol = new THREE.Color(1.0, 0.58, 0.28);
  const steady = api.quality === 'low';

  // --- per-frame work ---
  const _m = new THREE.Matrix4();
  const _n = new THREE.Matrix4();
  const _q = new THREE.Quaternion();
  const _e = new THREE.Euler();
  const _s = new THREE.Vector3();
  const ZERO = new THREE.Matrix4().makeScale(0, 0, 0);
  let lastT = 0;
  let feastOn = false;
  let omen = 0; // 0 still … 1 the hides crawl
  const neckM = new THREE.Matrix4().makeTranslation(...NECK);

  function poseCows(t) {
    for (let i = 0; i < cows.length; i++) {
      const c = cows[i];
      if (c.gone) {
        cowHeads.setMatrixAt(i, ZERO);
        hornsM.setMatrixAt(i, ZERO);
        continue;
      }
      // Mostly grazing, head down; now and then the head comes up to look round and chew.
      const g = Math.sin(t * 0.21 * c.rate + c.ph) + 0.35 * Math.sin(t * 0.53 * c.rate + c.ph * 1.7);
      const up = sstep(0.55, 0.95, g);
      const pitch = -1.12 + 1.2 * up + 0.05 * Math.sin(t * 2.3 + c.ph) * (1 - up);
      const turn = 0.35 * up * Math.sin(t * 0.3 + c.ph * 0.6);
      _e.set(pitch, turn, 0, 'YXZ');
      _q.setFromEuler(_e);
      _n.makeRotationFromQuaternion(_q);
      _m.copy(bodyM[i]).multiply(neckM).multiply(_n);
      cowHeads.setMatrixAt(i, _m);
      hornsM.setMatrixAt(i, _m);
    }
    cowHeads.instanceMatrix.needsUpdate = true;
    hornsM.instanceMatrix.needsUpdate = true;
  }

  function flyBirds(t, dt) {
    for (let i = 0; i < hunt.length; i++) {
      const b = hunt[i];
      let flap = 0;
      if (b.state === 'fly') {
        const a = b.a0 + t * b.w;
        b.pos.set(b.cx + Math.cos(a) * b.r, gh(b.cx, b.cz) + b.h + 0.6 * Math.sin(t * 0.8 + i), b.cz + Math.sin(a) * b.r * 0.8);
        // heading along the circle's tangent
        b.vel.set(-Math.sin(a) * b.w * b.r, 0, Math.cos(a) * b.w * b.r * 0.8);
        b.yaw = Math.atan2(-b.vel.x, -b.vel.z);
        // flap in bursts, glide between
        const burst = Math.sin(t * 0.9 + i * 2.1) > -0.2;
        flap = burst ? 0.55 * Math.sin(t * 15 + i) : 0.12;
        _e.set(0, b.yaw, -Math.sign(b.w) * 0.35, 'YXZ');
      } else if (b.state === 'fall') {
        b.t += dt;
        b.vel.y -= 9.8 * dt;
        b.pos.addScaledVector(b.vel, dt);
        b.spin += dt * 9;
        flap = 0.9 * Math.sin(b.t * 30);
        const gy = gh(b.pos.x, b.pos.z) + 0.06;
        if (b.pos.y <= gy) {
          b.pos.y = gy;
          b.state = 'down';
          b.t = 0;
        }
        _e.set(0.6, b.yaw + b.spin, 1.2, 'YXZ');
      } else if (b.state === 'down') {
        b.t += dt;
        flap = -0.2;
        _e.set(0, b.yaw, 1.4, 'YXZ');
        if (b.t > 7) {
          b.state = 'gone';
          b.t = 0;
        }
      } else {
        b.t += dt;
        if (b.t > 5) {
          b.state = 'fly';
          b.a0 += 2.4;
        }
      }
      if (b.state === 'gone') {
        birdsBody.setMatrixAt(i, ZERO);
        birdsL.setMatrixAt(i, ZERO);
        birdsR.setMatrixAt(i, ZERO);
        continue;
      }
      _q.setFromEuler(_e);
      _s.setScalar(1);
      _m.compose(b.pos, _q, _s);
      birdsBody.setMatrixAt(i, _m);
      _n.makeRotationZ(flap);
      birdsR.setMatrixAt(i, _n.premultiply(_m));
      _n.makeRotationZ(-flap);
      birdsL.setMatrixAt(i, _n.premultiply(_m));
    }
    birdsBody.instanceMatrix.needsUpdate = true;
    birdsL.instanceMatrix.needsUpdate = true;
    birdsR.instanceMatrix.needsUpdate = true;
  }

  function crawl(t) {
    for (let i = 0; i < hides.length; i++) {
      const h = hides[i];
      const [x0, z0, yaw] = h.userData.home;
      if (omen <= 0) {
        h.position.set(x0, gh(x0, z0) + 0.03, z0);
        h.scale.set(1, 1, 1);
        h.rotation.set(0, yaw, 0);
        continue;
      }
      // Like a caterpillar: stretch, gather, inch on; a ripple lifts the hide off the ground.
      const ph = t * 2.2 + i * 1.9;
      const pull = 0.5 + 0.5 * Math.sin(ph);
      const along = omen * (0.18 * (t * 0.35 + i) - 0.06 * Math.cos(ph));
      const x = x0 + Math.sin(yaw) * -along;
      const z = z0 + Math.cos(yaw) * -along;
      h.position.set(x, gh(x, z) + 0.03 + omen * 0.05 * pull, z);
      h.scale.set(1 + 0.05 * omen * pull, 1, 1 - 0.14 * omen * pull);
      h.rotation.set(omen * 0.06 * Math.sin(ph * 1.3), yaw + omen * 0.08 * Math.sin(ph * 0.5), omen * 0.05 * Math.cos(ph));
    }
  }

  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -76, maxZ: 20 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -80, maxZ: 24 },
    colliders: kit.colliders,
    markers: {
      start: kit.mark(FIRE[0] + 1.2, FIRE[1] + 3.2),
      ship: kit.mark(2.2, 12.2),
      fire: kit.mark(...FIRE),
      seats,
      herd: kit.mark(...HERD),
      edge,
      altar: kit.mark(ALTAR[0] + 1.2, ALTAR[1] + 1.6),
      altarStone: kit.mark(...ALTAR),
      flock: kit.mark(...FLOCK),
    },
    // Dust and seed-fluff in the low gold light.
    ambient: { kind: 'motes', count: 160, box: [12, 3, 12], colour: [1.0, 0.82, 0.55], lit: 1, alpha: 0.55, swirl: 0.6, size: 0.045, rise: 0.02 },
    onShow() {
      fx[0].position.set(FIRE[0], fy + 0.9, FIRE[1]);
      fx[0].color.copy(fireCol);
      fx[0].distance = 16;
      fx[0].decay = 2;
      fx[0].intensity = 18;
    },
    update(dt, t) {
      const gd = Number.isFinite(t) ? Math.min(0.25, Math.max(0, t - lastT)) : 0;
      lastT = t;
      fx[0].intensity = steady ? 18 : 18 * ik.flicker(t, 1.7);
      poseCows(t);
      flyBirds(t, gd);
      if (feastOn) crawl(t);
    },
    /** Resets the island to the hungry month: the whole herd grazing, no feast, the gulls up. */
    reset() {
      feastOn = false;
      omen = 0;
      feast.visible = false;
      for (const i of taken) {
        cows[i].gone = false;
        cowBodies.setMatrixAt(i, bodyM[i]);
      }
      cowBodies.instanceMatrix.needsUpdate = true;
      for (const b of hunt) {
        b.state = 'fly';
        b.t = 0;
      }
      crawl(0);
    },
    /** After the sleep: the best of the near herd gone, the hides pegged out, meat on the spits. */
    setFeast(on) {
      feastOn = !!on;
      feast.visible = feastOn;
      for (const i of taken) {
        cows[i].gone = feastOn;
        cowBodies.setMatrixAt(i, feastOn ? ZERO : bodyM[i]);
      }
      cowBodies.instanceMatrix.needsUpdate = true;
    },
    /** 0…1: the hides crawl (12.395). */
    setOmen(f) {
      omen = Math.min(1, Math.max(0, Number(f) || 0));
    },
    /** Where the spits are (the omen's lowing comes from there). */
    spits: [FIRE[0], fy + 0.9, FIRE[1]],
    /** The gulls the bow can hit. */
    hunt: {
      count: HUNT_BIRDS,
      /** The bird (index) the segment p0→p1 passes within `r` of, or -1. */
      hitTest(p0, p1, r = 0.75) {
        let best = -1;
        let bestD = r;
        for (let i = 0; i < hunt.length; i++) {
          const b = hunt[i];
          if (b.state !== 'fly') continue;
          const d = segDist(p0, p1, b.pos);
          if (d < bestD) {
            bestD = d;
            best = i;
          }
        }
        return best;
      },
      /** Brings bird i down; its fall carries on along `dir` a little. */
      shoot(i, dir) {
        const b = hunt[i];
        if (!b || b.state !== 'fly') return false;
        b.state = 'fall';
        b.t = 0;
        b.vel.multiplyScalar(0.25);
        if (dir) b.vel.addScaledVector(dir, 2);
        b.vel.y = 1.2;
        return true;
      },
      pos(i) {
        return hunt[i] ? hunt[i].pos : null;
      },
      flying() {
        return hunt.filter((b) => b.state === 'fly').length;
      },
    },
  };
}

/** Distance from point c to the segment a→b. */
function segDist(a, b, c) {
  const abx = b.x - a.x, aby = b.y - a.y, abz = b.z - a.z;
  const acx = c.x - a.x, acy = c.y - a.y, acz = c.z - a.z;
  const L = abx * abx + aby * aby + abz * abz;
  const t = L > 1e-9 ? Math.min(1, Math.max(0, (acx * abx + acy * aby + acz * abz) / L)) : 0;
  const dx = acx - abx * t, dy = acy - aby * t, dz = acz - abz * t;
  return Math.sqrt(dx * dx + dy * dy + dz * dz);
}
