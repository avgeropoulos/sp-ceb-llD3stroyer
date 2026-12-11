/**
 * Set 'orchard' (Od. 24.205–412): Laertes' farm. A terraced orchard of pear, fig and apple trees
 * and rows of vines behind low dry-stone walls (24.226–247, 336–344), the farmhouse with the shed
 * running round it where the servants ate and slept (24.206–210), and the open lane down which
 * the kinsmen of the suitors come (−Z).
 */
import { createKit, meadowMaterial } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 24205);
  const { M, R, gh } = kit;
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.2, name: 'orchardStone' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.4, name: 'orchardEarth' });
  const wood = kit.batch(M.timber, { cast: true, name: 'orchardWood' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'orchardLeaves' });
  const field = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'orchardField' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'orchardGrass' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'orchardRocks' });

  const laneX = 0.5;
  const inLane = (x, pad = 0) => Math.abs(x - laneX) < 2.6 + pad;

  // --- Ground: grass in the orchard, dug earth under the trees, a trodden lane ---
  kit.drape(field, -8.9, -75, 9.3, 20, {
    step: 1.2,
    y: 0.035,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.18, z * 0.18);
      const lane = Math.max(0, 1 - Math.abs(x - laneX) / 1.6);
      return [0.5 + 0.08 * n + 0.2 * lane, 0.56 + 0.05 * n + 0.08 * lane, 0.32 + 0.1 * lane];
    },
  });

  // --- Terrace walls of dry stone, broken by the lane ---
  const terraces = [-7, -17, -27];
  for (const z of terraces) {
    for (const [x0, x1] of [[-9, laneX - 2.4], [laneX + 2.4, 9.3]]) {
      const n = Math.round((x1 - x0) / 0.55);
      for (let i = 0; i < n; i++) {
        const x = x0 + (i + 0.5) * ((x1 - x0) / n);
        for (let c = 0; c < 2; c++) {
          const xx = x + (c ? 0.27 : 0);
          stone.add(kit.rockGeo(0.3 - c * 0.04, 0.72), { m: kit.T(xx, gh(xx, z) + 0.12 + c * 0.32, z + (R.next() - 0.5) * 0.1, R.next() * 6.28), c: [0.92, 0.88, 0.8], j: 0.2, uv: 1.2 });
        }
      }
      kit.col(Math.min(x0, x1), gh(x0, z) - 0.2, z - 0.35, Math.max(x0, x1), gh(x0, z) + 0.7, z + 0.35);
    }
  }

  // --- Fruit trees in rows: pears and apples, figs; olives at the margins ---
  const rows = [-3.5, -11, -14, -21, -24, -31.5, -35];
  rows.forEach((z, k) => {
    for (let x = -7.6 + (k % 2) * 1.6; x < 9; x += 3.4) {
      if (inLane(x, 0.6)) continue;
      if (z > -8 && x < -1) continue; // Laertes' patch and the vines
      const kind = k % 3 === 1 ? 'fig' : 'fruit';
      const xx = x + (R.next() - 0.5) * 0.4;
      kit.tree(wood, leaf, kind, xx, z + (R.next() - 0.5) * 0.4, 0.85 + R.next() * 0.25, { col: xx > -7.7 && xx < 8.6 });
      // dug ring round the foot (24.227 'digging about a plant')
      earth.add(new THREE.CylinderGeometry(0.75, 0.85, 0.06, 10), { m: kit.T(xx, gh(xx, z) + 0.02, z), c: [0.42, 0.32, 0.22], ao: 0.85 });
    }
  });
  for (const [x, z] of [[-8.2, 6], [8.4, -5], [-8.3, -22], [8.3, -30]]) kit.tree(wood, leaf, 'olive', x, z, 0.9);

  // --- Vines on props, rows running down the slope on the left ---
  for (const vx of [-6.8, -4.6, -2.6]) {
    const z0 = -0.5;
    const z1 = -6.2;
    for (let z = z0; z >= z1 - 0.01; z -= 1.9) {
      const y = gh(vx, z);
      wood.add(new THREE.CylinderGeometry(0.04, 0.05, 1.6, 5), { m: kit.T(vx, y + 0.75, z, 0, 1, (R.next() - 0.5) * 0.08, (R.next() - 0.5) * 0.08), c: [0.5, 0.4, 0.28] });
      // the vine stock twisting up the prop
      wood.add(new THREE.CylinderGeometry(0.035, 0.05, 1.3, 5), { m: kit.T(vx + 0.08, y + 0.62, z + 0.05, 0, 1, 0.1, -0.08), c: [0.3, 0.22, 0.15] });
    }
    wood.add(new THREE.CylinderGeometry(0.03, 0.03, z0 - z1 + 0.6, 5), { m: kit.T(vx, gh(vx, (z0 + z1) / 2) + 1.5, (z0 + z1) / 2, 0, 1, Math.PI / 2), c: [0.52, 0.42, 0.3] });
    kit.canopy(leaf, vx, gh(vx, (z0 + z1) / 2) + 1.35, (z0 + z1) / 2, 0.55, 0.35, (z0 - z1) / 2 + 0.3, 1, { n: 16, size: 0.9, tint: [0.9, 1.05, 0.75], up: 0.8 });
    // bunches of dark grapes hanging
    for (let i = 0; i < 12; i++) {
      const z = z1 + R.next() * (z0 - z1);
      const x = vx + (R.next() - 0.5) * 0.6;
      const y = gh(x, z) + 1.0 + R.next() * 0.25;
      for (let g = 0; g < 6; g++) earth.add(new THREE.IcosahedronGeometry(0.035, 0), { m: kit.T(x + (R.next() - 0.5) * 0.07, y - g * 0.03, z + (R.next() - 0.5) * 0.07), c: [0.16, 0.06, 0.16], ao: 0.8 });
    }
    kit.col(vx - 0.25, gh(vx, z0) - 0.1, z1 - 0.2, vx + 0.25, gh(vx, z0) + 1.6, z0 + 0.2);
  }

  // Laertes' patch: a young pear in a freshly dug ring, his mattock and a basket
  {
    const x = -3.4;
    const z = 1.4;
    kit.tree(wood, leaf, 'fruit', x, z, 0.55);
    earth.add(new THREE.CylinderGeometry(0.9, 1.0, 0.08, 12), { m: kit.T(x, gh(x, z) + 0.03, z), c: [0.36, 0.26, 0.18], ao: 0.8 });
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * 6.28;
      earth.add(kit.rockGeo(0.16, 0.6), { m: kit.T(x + Math.cos(a) * 1.05, gh(x, z), z + Math.sin(a) * 1.05), c: [0.36, 0.27, 0.19] });
    }
    wood.add(new THREE.CylinderGeometry(0.025, 0.025, 1.2, 5), { m: kit.T(x + 1.3, gh(x, z) + 0.08, z - 0.4, 0.7, 1, 0, Math.PI / 2 - 0.05), c: [0.5, 0.38, 0.25] });
    stone.add(new THREE.BoxGeometry(0.06, 0.28, 0.16), { m: kit.T(x + 1.85, gh(x, z) + 0.1, z - 0.85, 0.7), c: [0.5, 0.45, 0.4] });
    wood.add(new THREE.CylinderGeometry(0.26, 0.2, 0.32, 10, 1, true), { m: kit.T(x - 1.3, gh(x, z) + 0.16, z + 0.6), c: [0.62, 0.5, 0.3] });
  }

  // --- The farmhouse and the shed that runs round it ---
  const hx = -4.8;
  const hz = 9.3;
  const house = kit.house(stone, earth, wood, { x: hx, z: hz, w: 5.4, d: 4.0, door: 'n', h: 2.7, plaster: [0.84, 0.74, 0.6] });
  // the shed: posts and a sloping roof along the front and round the east end
  const shedPosts = [[-7.4, 6.4], [-6.0, 6.4], [-3.4, 6.4], [-1.4, 6.4], [-1.4, 8.6], [-1.4, 10.8]];
  for (const [x, z] of shedPosts) {
    wood.add(new THREE.CylinderGeometry(0.08, 0.09, 2.2, 6), { m: kit.T(x, gh(x, z) + 1.1, z), c: [0.42, 0.32, 0.22] });
    kit.col(x - 0.15, gh(x, z), z - 0.15, x + 0.15, gh(x, z) + 2, z + 0.15);
  }
  const roofY = house.top - 0.35;
  earth.add(kit.rbox(6.6, 0.14, 1.9, 0.02, 0.5), { m: kit.T(-4.6, roofY, 6.9 + 0.3, 0, 1, 0.22), c: [0.6, 0.5, 0.34] });
  earth.add(kit.rbox(1.9, 0.14, 5.0, 0.02, 0.5), { m: kit.T(-1.6 + 0.3, roofY, 8.9, 0, 1, 0, -0.22), c: [0.6, 0.5, 0.34] });
  for (const x of [-7.4, -6.0, -3.4, -1.4]) wood.add(new THREE.BoxGeometry(0.12, 0.12, 2.0), { m: kit.T(x, roofY - 0.2, 7.0), c: [0.38, 0.28, 0.18] });
  // under the shed: a bench, jars, baskets, a plough
  wood.add(new THREE.BoxGeometry(2.2, 0.08, 0.45), { m: kit.T(-5.2, gh(-5.2, 7.0) + 0.45, 7.0), c: [0.5, 0.38, 0.25] });
  for (const bx of [-6.1, -4.3]) wood.add(new THREE.BoxGeometry(0.1, 0.45, 0.4), { m: kit.T(bx, gh(bx, 7) + 0.22, 7.0), c: [0.45, 0.34, 0.22] });
  kit.jar(earth, -2.2, 9.6, 0.9);
  kit.jar(earth, -2.25, 10.5, 0.8);
  kit.jar(earth, -6.8, 6.9, 0.55, { kind: 'amphora' });
  wood.add(new THREE.CylinderGeometry(0.3, 0.22, 0.4, 10, 1, true), { m: kit.T(-3.6, gh(-3.6, 7.2) + 0.2, 7.2), c: [0.62, 0.5, 0.3] });
  wood.add(new THREE.CylinderGeometry(0.04, 0.04, 2.4, 5), { m: kit.T(-0.6, gh(-0.6, 9.8) + 0.25, 9.8, 0.2, 1, 0, Math.PI / 2 - 0.15), c: [0.5, 0.38, 0.25] });
  wood.add(new THREE.BoxGeometry(0.12, 0.6, 0.12), { m: kit.T(0.5, gh(0.5, 9.95) + 0.2, 9.95, 0.2, 1, 0, 0.5), c: [0.45, 0.34, 0.22] });
  // a well-head with a stone ring
  {
    const x = 3.6;
    const z = 8.2;
    const y = gh(x, z);
    for (let i = 0; i < 10; i++) {
      const a = (i / 10) * 6.28;
      stone.add(kit.rbox(0.45, 0.6, 0.3, 0.02, 0.3), { m: kit.T(x + Math.cos(a) * 0.62, y + 0.2, z + Math.sin(a) * 0.62, -a), c: [0.9, 0.86, 0.8] });
    }
    wood.add(new THREE.CircleGeometry(0.5, 10).rotateX(-Math.PI / 2), { m: kit.T(x, y + 0.3, z), c: [0.03, 0.03, 0.04], ao: 0.4 });
    kit.col(x - 0.85, y, z - 0.85, x + 0.85, y + 0.55, z + 0.85);
  }
  // low boundary wall along the lane's end behind the farm
  kit.wall(stone, earth, -1.0, 12.6, 9.2, 12.6, { thick: 0.55, h: 0.9 });

  // --- Grass, stones ---
  for (let i = 0; i < 110; i++) {
    const x = -8.4 + R.next() * 17.6;
    const z = 12 - R.next() * 60;
    if (inLane(x, -1.2)) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.3 + R.next() * 0.35, [0.62, 0.8, 0.48]);
  }
  for (let i = 0; i < 12; i++) kit.rock(rock, -8.7 + R.next() * 1.6, 12 - R.next() * 60, 0.3 + R.next() * 0.5);

  const group = kit.finish(new THREE.Group());
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -36, maxZ: 12 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -46, maxZ: 12.4 },
    colliders: kit.colliders,
    markers: {
      start: kit.mark(1, 3),
      laertes: kit.mark(-1.4, 2.6),
      kinsmen: kit.mark(laneX, -41),
      house: house.door.map((v) => +v.toFixed(2)),
    },
    // Pollen and gnats over the orchard rows in the afternoon sun.
    ambient: { kind: 'pollen', count: 200, box: [10, 3.5, 10], colour: [1, 0.9, 0.6], swirl: 0.5 },
  };
}
