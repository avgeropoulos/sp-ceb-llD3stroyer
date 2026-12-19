/**
 * Set 'lotus' (Od. 9.82–104): the land of the Lotus-Eaters. A sunlit grove of lotus trees (a
 * jujube-like shrub with pale flowers and honey-sweet amber fruit) in soft green grass, garlands
 * and low tables of fruit where the gentle natives sit, and the black ships beached at +Z.
 * Three dazed crewmen sit deep in the grove (markers men1–3).
 */
import { createKit, meadowMaterial } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 9082);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'lotusWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'lotusEarth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'lotusLeaves' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'lotusGrass' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'lotusRocks' });
  const meadow = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'lotusMeadow' });
  kit.drape(meadow, -8.9, -85, 9.3, 24, {
    step: 1.2,
    y: 0.035,
    uv: 2.5,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.15, z * 0.15);
      return [0.46 + 0.12 * n, 0.6 + 0.06 * n, 0.32 + 0.04 * n];
    },
  });

  const men = [[-4.8, -12.5], [5.6, -25.5], [-4.2, -39.5]];
  const natives = [0.2, -29.5];
  const clear = [...men.map((m) => [m[0], m[1], 2.2]), [natives[0], natives[1], 4.2], [1.2, 6, 3.5]];
  const free = (x, z, pad = 0) => clear.every(([cx, cz, r]) => Math.hypot(x - cx, z - cz) > r + pad);

  // --- The ships ---
  kit.beached(wood, earth, [
    { x: 3.8, z: 15.4, yaw: -Math.PI / 2 + 0.07 },
    { x: 7.4, z: 18.6, yaw: -Math.PI / 2 - 0.04 },
  ]);
  kit.ship(wood, earth, { x: 13.4, z: 11.5, y: -3.45, yaw: -0.45, L: 13, onWater: true, mast: 'up' });
  for (const [x, z] of [[1.4, 9.8], [1.0, 10.4], [9.0, 11.0]]) kit.jar(earth, x, z, 0.62, { kind: 'amphora', tilt: 0.25 });

  // --- The lotus grove: rows that wander, thick toward the cliff and the far end ---
  const trees = [];
  let tries = 0;
  while (trees.length < 44 && tries++ < 2000) {
    const x = -8.2 + R.next() * 17;
    const z = 2 - R.next() * 50;
    if (!free(x, z, 1.2)) continue;
    // keep a loose open way from the ships into the grove
    if (z > -10 && Math.abs(x - 1) < 2.2) continue;
    if (trees.some((t) => Math.hypot(t[0] - x, t[1] - z) < 3.2)) continue;
    if (x > 9 && z > -6) continue;
    trees.push([x, z, 0.85 + R.next() * 0.45]);
  }
  for (const [x, z, s] of trees) kit.tree(wood, leaf, 'lotus', x, z, s, { col: x > -7.6 && x < 8.5, dense: 1.1 });
  // fallen fruit and blossom under the trees
  for (const [x, z] of trees.slice(0, 26)) {
    for (let i = 0; i < 4; i++) {
      const a = R.next() * 6.28;
      const r = 0.3 + R.next() * 1.2;
      const fx = x + Math.cos(a) * r;
      const fz = z + Math.sin(a) * r;
      earth.add(new THREE.SphereGeometry(0.045, 5, 4), { m: kit.T(fx, gh(fx, fz) + 0.03, fz), c: R.next() < 0.5 ? [0.62, 0.26, 0.08] : [0.85, 0.5, 0.15] });
    }
  }

  // --- Soft grass everywhere, lush and green ---
  for (let i = 0; i < 300; i++) {
    const x = -8 + R.next() * 17.3;
    const z = 22 - R.next() * 70;
    if (x > 9.2) continue;
    const g = 0.75 + R.next() * 0.25;
    kit.tuft(grass, x, z, 0.8 + R.next() * 0.6, 0.35 + R.next() * 0.3, [0.5 * g, 0.86 * g, 0.36 * g]);
  }
  for (let i = 0; i < 10; i++) kit.rock(rock, -8.7 + R.next() * 1.5, 20 - R.next() * 66, 0.3 + R.next() * 0.4);

  // --- Where the Lotus-Eaters sit: mats, low tables of fruit, garlands, bowls ---
  const [nx, nz] = natives;
  const mats = [[-1.6, 0.6, 0.3, [0.62, 0.2, 0.1]], [1.9, -0.4, -0.2, [0.75, 0.55, 0.22]], [0.2, -2.2, 1.4, [0.55, 0.34, 0.16]], [0.4, 2.2, 1.6, [0.7, 0.62, 0.45]]];
  for (const [dx, dz, ry, c] of mats) {
    const x = nx + dx;
    const z = nz + dz;
    earth.add(new THREE.BoxGeometry(1.6, 0.04, 1.0), { m: kit.T(x, gh(x, z) + 0.03, z, ry), c, ao: 0.9 });
  }
  const table = (x, z, ry, w = 1.2) => {
    const y = gh(x, z);
    wood.add(new THREE.BoxGeometry(w, 0.07, 0.6), { m: kit.T(x, y + 0.42, z, ry), c: [0.5, 0.36, 0.22] });
    for (const [lx, lz] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
      const ox = lx * (w / 2 - 0.08);
      const oz = lz * 0.22;
      wood.add(new THREE.CylinderGeometry(0.035, 0.03, 0.4, 5), { m: kit.T(x + ox * Math.cos(ry) + oz * Math.sin(ry), y + 0.2, z - ox * Math.sin(ry) + oz * Math.cos(ry)), c: [0.45, 0.32, 0.2] });
    }
    // bowls heaped with lotus fruit, a jug
    for (const k of [-0.3, 0.3]) {
      const bx = x + k * w * Math.cos(ry);
      const bz = z - k * w * Math.sin(ry);
      earth.add(new THREE.SphereGeometry(0.16, 9, 5, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), { m: kit.T(bx, y + 0.6, bz), c: [0.7, 0.38, 0.24] });
      for (let i = 0; i < 7; i++) {
        const a = R.next() * 6.28;
        const r = R.next() * 0.1;
        earth.add(new THREE.SphereGeometry(0.045, 6, 4), { m: kit.T(bx + Math.cos(a) * r, y + 0.62 + R.next() * 0.05, bz + Math.sin(a) * r), c: R.next() < 0.6 ? [0.7, 0.3, 0.08] : [0.88, 0.6, 0.2] });
      }
    }
  };
  table(nx - 0.2, nz + 0.1, 0.25, 1.4);
  table(nx + 2.6, nz - 2.6, -0.5, 1.0);
  table(men[1][0] + 1.4, men[1][1] - 0.6, 1.2, 0.9);
  for (const [x, z] of [[nx + 1.6, nz + 1.2], [nx - 1.8, nz - 1.4], [men[0][0] + 1.1, men[0][1] + 0.6], [men[2][0] - 1.0, men[2][1] + 0.8]]) kit.jar(earth, x, z, 0.5, { kind: 'amphora', tint: [0.72, 0.4, 0.26] });

  // garlands of flowers looped between the trees nearest the natives
  const near = trees.filter((t) => Math.hypot(t[0] - nx, t[1] - nz) < 9).slice(0, 5);
  const garland = (a, b, y0) => {
    const ya = gh(a[0], a[1]) + y0;
    const yb = gh(b[0], b[1]) + y0;
    const mid = [(a[0] + b[0]) / 2, Math.min(ya, yb) - 0.6, (a[1] + b[1]) / 2];
    const curve = new THREE.CatmullRomCurve3([new THREE.Vector3(a[0], ya, a[1]), new THREE.Vector3(...mid), new THREE.Vector3(b[0], yb, b[1])]);
    const n = Math.round(curve.getLength() / 0.09);
    for (let i = 0; i <= n; i++) {
      const p = curve.getPointAt(i / n);
      const k = i % 4;
      const c = k === 0 ? [0.95, 0.92, 0.68] : k === 2 ? [0.9, 0.42, 0.3] : [0.22, 0.5, 0.14];
      earth.add(new THREE.IcosahedronGeometry(k % 2 ? 0.05 : 0.065, 0), { m: kit.T(p.x, p.y, p.z, R.next() * 6), c, ao: 1 });
    }
  };
  for (let i = 0; i + 1 < near.length; i++) garland(near[i], near[i + 1], 1.5);
  // a garland laid on the main table and petals scattered
  for (let i = 0; i < 40; i++) {
    const a = R.next() * 6.28;
    const r = 0.5 + R.next() * 3.5;
    const x = nx + Math.cos(a) * r;
    const z = nz + Math.sin(a) * r;
    earth.add(new THREE.CircleGeometry(0.05, 5).rotateX(-Math.PI / 2), { m: kit.T(x, gh(x, z) + 0.02, z), c: R.next() < 0.7 ? [0.95, 0.92, 0.7] : [0.9, 0.5, 0.4], ao: 1 });
  }

  const group = kit.finish(new THREE.Group());
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -44, maxZ: 20 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -50, maxZ: 24 },
    colliders: kit.colliders,
    markers: {
      ships: kit.mark(1.2, 7.4),
      men1: kit.mark(...men[0]),
      men2: kit.mark(...men[1]),
      men3: kit.mark(...men[2]),
      natives: kit.mark(...natives),
    },
    // The grove's drowsy air: pollen and seed fluff drifting in the noon light.
    ambient: { kind: 'pollen', count: 240, box: [10, 3.5, 10] },
  };
}
