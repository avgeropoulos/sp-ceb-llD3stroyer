/**
 * Set 'scheria' (Od. 8.97–255): the Phaeacian games. A level field by the sea, the throwing line
 * at z ≈ 0 with the discus thrown toward −Z, the Phaeacians' marks staked at 22, 25 and 28 m,
 * stone benches for the crowd, and far down the shore the walled town and Alcinous' palace with
 * its bronze walls (7.86–90), the Phaeacians' ships drawn up by the harbour.
 */
import { createKit, meadowMaterial } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 8097);
  const { M, R, gh } = kit;
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.3, name: 'scheriaStone' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.4, name: 'scheriaEarth' });
  const wood = kit.batch(M.timber, { cast: true, name: 'scheriaWood' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'scheriaLeaves' });
  const bronze = kit.batch(M.bronze, { name: 'scheriaBronze' });
  const field = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'scheriaField' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'scheriaGrass' });

  const lineZ = -0.7;
  const laneX = 0.5;

  // --- The field: short turf, worn pale down the throwing lane ---
  kit.drape(field, -8.9, -70, 9.3, 18, {
    step: 1.2,
    y: 0.035,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.2, z * 0.2);
      const lane = Math.max(0, 1 - Math.abs(x - laneX) / 4) * (z < 2 && z > -34 ? 1 : 0);
      const g = [0.5 + 0.08 * n, 0.57 + 0.05 * n, 0.33];
      return [g[0] + 0.22 * lane, g[1] + 0.1 * lane, g[2] + 0.14 * lane];
    },
  });

  // --- The throwing line: a timber sill bedded in the turf, white stones at its ends ---
  wood.add(new THREE.BoxGeometry(5.5, 0.1, 0.16), { m: kit.T(laneX, gh(laneX, lineZ) + 0.04, lineZ), c: [0.55, 0.42, 0.28] });
  for (const ex of [-2.9, 2.9]) kit.rock(stone, laneX + ex, lineZ, 0.22, { tint: [1, 1, 0.97] });
  // distance pegs down the side of the lane, every 5 m
  for (let d = 5; d <= 35; d += 5) {
    const x = laneX + 4.2;
    const z = lineZ - d;
    stone.add(kit.rockGeo(0.12, 0.8), { m: kit.T(x, gh(x, z) + 0.03, z), c: [1, 1, 0.96], uv: 1 });
  }

  // --- The Phaeacians' marks: stakes in small cairns, each with a coloured fillet ---
  const marks = [[22, -0.4, [0.62, 0.12, 0.08]], [25, 1.0, [0.75, 0.55, 0.15]], [28, 0.2, [0.2, 0.25, 0.55]]].map(([d, dx, col]) => {
    const x = laneX + dx;
    const z = lineZ - d;
    const y = gh(x, z);
    wood.add(new THREE.CylinderGeometry(0.04, 0.06, 1.4, 6), { m: kit.T(x, y + 0.6, z), c: [0.6, 0.48, 0.32] });
    earth.add(new THREE.CylinderGeometry(0.07, 0.07, 0.16, 6), { m: kit.T(x, y + 1.25, z), c: col });
    earth.add(new THREE.BoxGeometry(0.03, 0.55, 0.12), { m: kit.T(x + 0.07, y + 1.0, z, 0.3, 1, 0, 0.15), c: col });
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * 6.28;
      kit.rock(stone, x + Math.cos(a) * 0.16, z + Math.sin(a) * 0.16, 0.1, { tint: [0.95, 0.93, 0.9] });
    }
    return [+x.toFixed(2), +y.toFixed(2), +z.toFixed(2)];
  });

  // --- Seats of polished stone for the crowd, and Alcinous' chair ---
  for (const [x, h, w] of [[-5.0, 0.45, 0.6], [-5.75, 0.75, 0.6], [-6.5, 1.05, 0.62]]) {
    for (let z0 = 8; z0 > -13; z0 -= 7) {
      const z = z0 - 3.4;
      const [lo] = kit.groundRange(x - 0.3, z - 3.4, x + 0.3, z + 3.4);
      earth.add(new THREE.BoxGeometry(w, h + 0.3, 6.6), { m: kit.T(x, lo + (h - 0.3) / 2, z), c: [0.96, 0.94, 0.9], uv: 3.0 });
    }
  }
  // back terrace wall
  kit.wall(stone, earth, -7.1, 8.5, -7.1, -14, { thick: 0.6, h: 1.1, collide: false });
  kit.col(-7.3, gh(-6, 0) - 0.2, -13.6, -4.65, gh(-6, 0) + 0.8, 8.3);
  // a chair for the king, cushioned, and a seat for the bard Demodocus with a lyre-peg column
  {
    const x = -4.6;
    const z = 9.2;
    const y = gh(x, z);
    wood.add(new THREE.BoxGeometry(0.7, 0.5, 0.65), { m: kit.T(x, y + 0.25, z), c: [0.42, 0.24, 0.14] });
    wood.add(new THREE.BoxGeometry(0.7, 0.9, 0.1), { m: kit.T(x, y + 0.85, z + 0.3), c: [0.42, 0.24, 0.14] });
    earth.add(new THREE.BoxGeometry(0.66, 0.08, 0.6), { m: kit.T(x, y + 0.54, z), c: [0.65, 0.12, 0.1] });
    bronze.add(new THREE.BoxGeometry(0.74, 0.05, 0.12), { m: kit.T(x, y + 1.3, z + 0.3), c: [0.95, 0.75, 0.42] });
    kit.col(x - 0.4, y, z - 0.4, x + 0.4, y + 1.3, z + 0.4);
    const cx = -3.6;
    const cz = 11.4;
    wood.add(new THREE.CylinderGeometry(0.14, 0.12, 2.6, 10), { m: kit.T(cx, gh(cx, cz) + 1.3, cz), c: [0.62, 0.12, 0.07] });
    // the lyre hung on its peg (8.67)
    wood.add(new THREE.TorusGeometry(0.2, 0.025, 5, 10, Math.PI), { m: kit.T(cx + 0.18, gh(cx, cz) + 1.7, cz, Math.PI / 2, 1, 0, Math.PI), c: [0.5, 0.34, 0.2] });
  }
  // tripods and cauldrons set out as prizes
  for (const [x, z] of [[-3.9, 4.2], [-3.9, 2.6]]) {
    const y = gh(x, z);
    bronze.add(new THREE.SphereGeometry(0.28, 12, 6, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), { m: kit.T(x, y + 0.95, z, 0, 1, Math.PI), c: [0.9, 0.62, 0.36] });
    for (let k = 0; k < 3; k++) {
      const a = (k / 3) * Math.PI * 2;
      bronze.add(new THREE.CylinderGeometry(0.02, 0.025, 1.05, 5), { m: kit.T(x + Math.cos(a) * 0.2, y + 0.5, z + Math.sin(a) * 0.2, 0, 1, Math.sin(a) * 0.15, -Math.cos(a) * 0.15), c: [0.85, 0.58, 0.34] });
      bronze.add(new THREE.TorusGeometry(0.1, 0.015, 4, 10), { m: kit.T(x + Math.cos(a) * 0.22, y + 1.08, z + Math.sin(a) * 0.22, -a + Math.PI / 2), c: [0.9, 0.62, 0.36] });
    }
    kit.col(x - 0.32, y, z - 0.32, x + 0.32, y + 1.1, z + 0.32);
  }

  // --- Edge of the field: a few poplars and olives, grass at the margins ---
  for (const [x, z, k, s] of [[-7.4, -16, 'poplar', 0.9], [-7.6, -24, 'olive', 1.0], [-7.2, -34, 'poplar', 1.0], [7.8, -40, 'olive', 0.9], [-7.6, 14, 'olive', 1.0], [7.6, 12, 'poplar', 0.85]]) {
    kit.tree(wood, leaf, k, x, z, s, k === 'poplar' ? { tint: [0.75, 0.85, 0.7] } : {});
  }
  for (let i = 0; i < 90; i++) {
    const x = -8.4 + R.next() * 17.6;
    const z = 16 - R.next() * 70;
    if (Math.abs(x - laneX) < 5 && z < 4 && z > -36) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.3 + R.next() * 0.3, [0.68, 0.85, 0.5]);
  }

  // --- The Phaeacians' ships, drawn up and riding by the harbour far down the shore ---
  for (const [x, z, yaw] of [[15.5, -52, 0.2], [16.2, -57, 0.15], [15.2, -62, 0.25], [16.8, -68, 0.1]]) {
    kit.ship(wood, earth, { x, z, y: -3.45, yaw, L: 13, onWater: true, mast: 'up' });
  }

  // --- The walled town and the palace of Alcinous, far toward −Z ---
  const T0 = -112;
  const T1 = -158;
  const wallH = 7;
  const tw = { thick: 2, h: wallH, amp: 0.12, step: 2.2, collide: false, c: [0.96, 0.92, 0.84] };
  kit.wall(stone, earth, -12, T0, -2.5, T0, tw);
  kit.wall(stone, earth, 3.5, T0, 13, T0, tw);
  kit.wall(stone, earth, -12, T0, -13, T1, tw);
  kit.wall(stone, earth, 13, T0, 15, T1, tw);
  const tower = (x, z) => {
    const [lo, hi] = kit.groundRange(x - 2, z - 2, x + 2, z + 2);
    stone.add(kit.rbox(4, hi + wallH + 2.2 - lo + 0.5, 4, 0.1, 2.0), { m: kit.T(x, (hi + wallH + 2.2 + lo - 0.5) / 2, z), c: [0.95, 0.9, 0.82] });
  };
  for (const [x, z] of [[-3.6, T0], [4.6, T0], [-12, T0], [13, T0]]) tower(x, z);
  // a coping of bronze plates along the gate front, catching the sun
  bronze.add(new THREE.BoxGeometry(9.6, 0.35, 2.1), { m: kit.T(-7.3, gh(-7.3, T0) + wallH + 0.2, T0), c: [0.92, 0.66, 0.38] });
  bronze.add(new THREE.BoxGeometry(9.6, 0.35, 2.1), { m: kit.T(8.3, gh(8.3, T0) + wallH + 0.2, T0), c: [0.92, 0.66, 0.38] });
  // gate leaves (bronze-faced) standing open
  bronze.add(new THREE.BoxGeometry(0.2, 5, 3), { m: kit.T(-2.3, gh(-2.3, T0 - 2) + 2.5, T0 - 1.9, 0.35), c: [0.85, 0.6, 0.35] });
  bronze.add(new THREE.BoxGeometry(0.2, 5, 3), { m: kit.T(3.3, gh(3.3, T0 - 2) + 2.5, T0 - 1.9, -0.35), c: [0.85, 0.6, 0.35] });
  // houses climbing behind the wall
  for (let i = 0; i < 26; i++) {
    const x = -10 + R.next() * 22;
    const z = T0 - 6 - R.next() * 38;
    if (Math.abs(x) < 6 && z < T0 - 22 && z > T0 - 40) continue; // the palace precinct
    const w = 3 + R.next() * 3;
    const d = 3 + R.next() * 3;
    const y = gh(x, z);
    const h = 4 + R.next() * 4 + (T0 - z) * 0.08;
    earth.add(new THREE.BoxGeometry(w, h, d), { m: kit.T(x, y + h / 2 - 0.5, z, (R.next() - 0.5) * 0.2), c: R.next() < 0.5 ? [0.92, 0.86, 0.76] : [0.85, 0.72, 0.56] });
  }
  // the palace: a great hall raised on a terrace, its walls sheathed in bronze with a frieze of
  // blue enamel (kyanos), golden doors, silver posts on a bronze threshold (7.86–90)
  {
    const px = 0.5;
    const pz = T0 - 31;
    const y = gh(px, pz);
    stone.add(kit.rbox(18, 4.5, 20, 0.08, 2.5), { m: kit.T(px, y + 1.5, pz), c: [0.98, 0.95, 0.88] });
    const fy = y + 3.75;
    bronze.add(new THREE.BoxGeometry(12, 7, 15), { m: kit.T(px, fy + 3.5, pz - 1), c: [0.95, 0.7, 0.42] });
    earth.add(new THREE.BoxGeometry(12.2, 0.9, 15.2), { m: kit.T(px, fy + 6.2, pz - 1), c: [0.12, 0.2, 0.55] });
    earth.add(new THREE.BoxGeometry(13.4, 0.6, 16.4), { m: kit.T(px, fy + 7.3, pz - 1), c: [0.85, 0.8, 0.72] });
    // porch columns and golden doors
    for (let k = -2; k <= 2; k++) {
      if (k === 0) continue;
      wood.add(new THREE.CylinderGeometry(0.42, 0.3, 6.2, 10), { m: kit.T(px + k * 2.5, fy + 3.1, pz + 8.3), c: [0.62, 0.1, 0.06] });
    }
    earth.add(new THREE.BoxGeometry(12.6, 0.8, 3.2), { m: kit.T(px, fy + 6.6, pz + 7.8), c: [0.85, 0.8, 0.72] });
    bronze.add(new THREE.BoxGeometry(3, 4.4, 0.2), { m: kit.T(px, fy + 2.2, pz + 6.45), c: [1.0, 0.82, 0.35] });
    // stair up the terrace
    stone.add(new THREE.BoxGeometry(6, 3.9, 4), { m: kit.T(px, y + 1.3, pz + 11.4, 0, 1, 0.45), c: [0.98, 0.95, 0.9] });
    kit.smoke(px, fy + 7.6, pz - 4, { height: 14, width: 4, n: 16, grey: 0.6, alpha: 0.45 });
  }

  const group = kit.finish(new THREE.Group());
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -8, maxZ: 10 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -40, maxZ: 14 },
    colliders: kit.colliders,
    markers: {
      throwLine: kit.mark(laneX, 0),
      marks,
      crowd: kit.mark(-4.1, -2),
    },
    // Dust off the trodden field, and gulls wheeling between the field and the harbour.
    ambient: { kind: 'motes', count: 200, box: [12, 3, 12], colour: [0.82, 0.74, 0.58], lit: 1, alpha: 0.55, swirl: 0.8, size: 0.05, rise: 0.03 },
    birds: { kind: 'gull', centre: [9, 0, -16], radius: 14, height: 12, n: 12 },
  };
}
