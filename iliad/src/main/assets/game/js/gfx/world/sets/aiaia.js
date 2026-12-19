/**
 * Set 'aiaia' (Od. 10.133–574): Circe's island. A path from the beached ship (+Z) through thick
 * oak wood and brushwood (10.150) to a clearing with Circe's house of polished stone (10.210-211):
 * a stone hall with a porch and shining doors, smoke rising, pig sties beside it, and wolves and
 * mountain lions lying tame about the house (10.212–219).
 */
import { createKit, meadowMaterial } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 10133);
  const { M, R, gh } = kit;
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.2, name: 'aiaiaStone' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'aiaiaEarth' });
  const wood = kit.batch(M.timber, { cast: true, name: 'aiaiaWood' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'aiaiaLeaves' });
  const scrub = kit.batch(api.mats.scrub, { sway: true, name: 'aiaiaScrub' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'aiaiaGrass' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'aiaiaRocks' });
  const floor = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'aiaiaFloor' });

  const pathX = (z) => 0.6 + 0.9 * Math.sin(z * 0.13);
  const house = { x: 0.5, z0: -33, z1: -41, w: 9 };
  const clearing = [0.5, -30.5, 8];
  const onPath = (x, z, pad) => z > -26 && z < 10 && Math.abs(x - pathX(z)) < pad;
  const inClearing = (x, z, pad = 0) => Math.hypot(x - clearing[0], (z - clearing[1]) * 0.85) < clearing[2] + pad;

  // forest floor: dark leafy green, browner along the trodden path
  kit.drape(floor, -8.9, -80, 9.3, 24, {
    step: 1.2,
    y: 0.035,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.2, z * 0.2);
      const trod = onPath(x, z, 1.2) || inClearing(x, z, -3) ? 1 : 0;
      return trod ? [0.5, 0.44, 0.32] : [0.3 + 0.1 * n, 0.4 + 0.06 * n, 0.22];
    },
  });

  // --- The ship (the only one left), beached behind ---
  kit.beached(wood, earth, [{ x: 5.4, z: 17.5, yaw: -Math.PI / 2 + 0.1 }]);

  // --- Oaks, thick on both sides of the path ---
  const trees = [];
  let tries = 0;
  while (trees.length < 52 && tries++ < 4000) {
    const x = -8.6 + R.next() * 17.8;
    const z = 12 - R.next() * 74;
    if (onPath(x, z, 3.0) || inClearing(x, z, 2)) continue;
    if (z < -41 && z > -46 && Math.abs(x - 0.5) < 7) continue; // room behind the house
    if (z > 9 && x > 1.5) continue; // the ship
    if (trees.some((t) => Math.hypot(t[0] - x, t[1] - z) < 3.6)) continue;
    trees.push([x, z, 0.8 + R.next() * 0.4]);
  }
  for (const [x, z, s] of trees) kit.tree(wood, leaf, 'oak', x, z, s, { col: x > -7.8 && x < 8.6 && z < 12 && z > -44 });
  // brushwood thickets
  for (let i = 0; i < 170; i++) {
    const x = -8.4 + R.next() * 17.6;
    const z = 11 - R.next() * 70;
    if (onPath(x, z, 1.9) || inClearing(x, z, 0.5)) continue;
    if (z > 8 && x > 1.5) continue;
    kit.tuft(scrub, x, z, 1.1 + R.next() * 0.9, 0.9 + R.next() * 0.8, [0.78, 0.9, 0.72], 3);
  }
  for (let i = 0; i < 140; i++) {
    const x = -8 + R.next() * 17;
    const z = 12 - R.next() * 60;
    if (inClearing(x, z, -2.5) && z < -26) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.35 + R.next() * 0.35, [0.62, 0.85, 0.45]);
  }
  for (let i = 0; i < 12; i++) kit.rock(rock, -8.7 + R.next() * 1.6, 10 - R.next() * 60, 0.3 + R.next() * 0.5, { tint: [0.75, 0.78, 0.7] });

  // --- Circe's house of polished stone ---
  const { x: hx, z0, z1, w } = house;
  const [lo, hi] = kit.groundRange(hx - w / 2, z1, hx + w / 2, z0 + 2.4);
  const base = lo - 0.2;
  const fl = hi + 0.25; // the floor of porch and hall, a step up
  const top = fl + 4.0;
  const smooth = [0.95, 0.93, 0.88];
  // platform / stylobate
  stone.add(kit.rbox(w + 0.6, fl - base, z0 - z1 + 3.2, 0.01, 0.8), { m: kit.T(hx, (fl + base) / 2, (z0 + 2.6 + z1 - 0.3) / 2), c: [0.9, 0.88, 0.84] });
  // the hall's walls of dressed stone
  const wallT = 0.7;
  // ashlar: the clay map's courses read as dressed blocks at this scale
  const seg = (x0, x1, za, zb, y0, y1, c = smooth) => earth.add(new THREE.BoxGeometry(x1 - x0, y1 - y0, zb - za), { m: kit.T((x0 + x1) / 2, (y0 + y1) / 2, (za + zb) / 2), c, uv: 3.2 });
  seg(hx - w / 2, hx + w / 2, z1, z1 + wallT, fl, top); // back
  seg(hx - w / 2, hx - w / 2 + wallT, z1, z0 + 2.3, fl, top); // left wall, running on as the anta
  seg(hx + w / 2 - wallT, hx + w / 2, z1, z0 + 2.3, fl, top); // right wall and anta
  const dw = 1.9;
  const dh = 2.8;
  seg(hx - w / 2 + wallT, hx - dw / 2 - 0.25, z0 - wallT, z0, fl, top); // front, left of the door
  seg(hx + dw / 2 + 0.25, hx + w / 2 - wallT, z0 - wallT, z0, fl, top);
  seg(hx - dw / 2 - 0.25, hx + dw / 2 + 0.25, z0 - wallT, z0, fl + dh + 0.25, top);
  // a band of blue-black and red paint under the eaves (a frieze)
  earth.add(new THREE.BoxGeometry(w + 0.04, 0.35, z0 - z1 + 2.35), { m: kit.T(hx, top - 0.5, (z0 + 2.3 + z1) / 2), c: [0.42, 0.14, 0.1], uv: 3.2 });
  // roof: flat, clay over beams, with a smoke hole
  earth.add(kit.rbox(w + 0.8, 0.3, z0 - z1 + 3.2, 0.02, 0.8), { m: kit.T(hx, top + 0.15, (z0 + 2.6 + z1 - 0.4) / 2), c: [0.72, 0.62, 0.5] });
  stone.add(new THREE.BoxGeometry(1.0, 0.6, 1.0), { m: kit.T(hx, top + 0.6, (z0 + z1) / 2 - 1), c: [0.85, 0.82, 0.76] });
  for (let i = 0; i < 12; i++) wood.add(new THREE.CylinderGeometry(0.09, 0.09, 0.4, 6), { m: kit.T(hx - w / 2 + 0.4 + i * ((w - 0.8) / 11), top - 0.05, z0 + 2.75, 0, 1, Math.PI / 2), c: [0.4, 0.28, 0.18] });
  // the door: threshold, shining doors (one ajar)
  stone.add(new THREE.BoxGeometry(dw + 0.6, 0.18, 0.9), { m: kit.T(hx, fl + 0.02, z0 - 0.3), c: [0.95, 0.93, 0.88], uv: 0.8 });
  wood.add(new THREE.PlaneGeometry(dw, dh), { m: kit.T(hx, fl + dh / 2 + 0.1, z0 - wallT + 0.05), c: [0.02, 0.015, 0.01], ao: 0.3 });
  wood.add(new THREE.BoxGeometry(dw / 2 - 0.02, dh, 0.1), { m: kit.T(hx - dw / 4, fl + dh / 2 + 0.1, z0 - 0.05), c: [0.62, 0.38, 0.18] });
  wood.add(new THREE.BoxGeometry(dw / 2 - 0.02, dh, 0.1), { m: kit.T(hx + dw / 2 - 0.05 + 0.02, fl + dh / 2 + 0.1, z0 - 0.45, Math.PI / 2 - 0.5, 1).multiply(kit.T(-(dw / 4), 0, 0)), c: [0.62, 0.38, 0.18] });
  for (const sgn of [-1, 1]) wood.add(new THREE.BoxGeometry(0.2, dh + 0.3, 0.3), { m: kit.T(hx + sgn * (dw / 2 + 0.12), fl + (dh + 0.3) / 2, z0 + 0.02), c: [0.42, 0.26, 0.14] });
  wood.add(new THREE.BoxGeometry(dw + 0.7, 0.28, 0.34), { m: kit.T(hx, fl + dh + 0.3, z0 + 0.02), c: [0.42, 0.26, 0.14] });
  // two columns in the porch, red, tapering downward, black capitals
  for (const cx of [hx - 1.6, hx + 1.6]) {
    const cz = z0 + 2.0;
    stone.add(new THREE.CylinderGeometry(0.34, 0.34, 0.16, 12), { m: kit.T(cx, fl + 0.08, cz), c: [0.9, 0.88, 0.84] });
    wood.add(new THREE.CylinderGeometry(0.24, 0.18, 2.8, 12), { m: kit.T(cx, fl + 0.16 + 1.4, cz), c: [0.62, 0.1, 0.06] });
    wood.add(new THREE.CylinderGeometry(0.36, 0.24, 0.24, 12), { m: kit.T(cx, fl + 3.08, cz), c: [0.06, 0.05, 0.05] });
    wood.add(new THREE.BoxGeometry(0.72, 0.12, 0.72), { m: kit.T(cx, fl + 3.26, cz), c: [0.06, 0.05, 0.05] });
    kit.col(cx - 0.3, fl - 0.2, cz - 0.3, cx + 0.3, top, cz + 0.3);
  }
  // steps up to the porch
  stone.add(new THREE.BoxGeometry(4.2, fl - base, 0.5), { m: kit.T(hx, (fl + base) / 2 - 0.12, z0 + 2.65), c: [0.92, 0.9, 0.85], uv: 0.8 });
  // colliders: back, sides with antae, front walls beside the door
  kit.col(hx - w / 2, base, z1, hx + w / 2, top, z1 + wallT);
  kit.col(hx - w / 2, base, z1, hx - w / 2 + wallT, top, z0 + 2.3);
  kit.col(hx + w / 2 - wallT, base, z1, hx + w / 2, top, z0 + 2.3);
  kit.col(hx - w / 2, base, z0 - wallT - 0.1, hx - dw / 2 - 0.1, top, z0);
  kit.col(hx + dw / 2 + 0.1, base, z0 - wallT - 0.1, hx + w / 2, top, z0);
  kit.col(hx - dw / 2, base, z0 - wallT - 1.2, hx + dw / 2, top, z0 - wallT - 0.4); // the hall beyond the door
  kit.smoke(hx, top + 0.9, (z0 + z1) / 2 - 1, { height: 10, width: 2.4, n: 18, grey: 0.6, alpha: 0.5 });
  // a stone seat and a big jar beside the porch
  kit.jar(earth, hx - w / 2 - 0.7, z0 + 1.2, 1.0, { tint: [0.68, 0.42, 0.3] });
  kit.jar(earth, hx + w / 2 + 0.7, z0 + 0.8, 0.9, { tint: [0.7, 0.44, 0.3] });

  // --- Pig sties beside the house ---
  const sx0 = 4.6;
  const sx1 = 8.4;
  const sz0 = -21.5;
  const sz1 = -27.0;
  const sty = { thick: 0.45, h: 1.05, amp: 0.06 };
  kit.wall(stone, earth, sx0, sz0, sx1, sz0, { ...sty, collide: false });
  kit.wall(stone, earth, sx0, sz1, sx1, sz1, { ...sty, collide: false });
  kit.wall(stone, earth, sx1, sz0, sx1, sz1, { ...sty, collide: false });
  kit.wall(stone, earth, sx0, sz0, sx0, sz0 - 1.8, { ...sty, collide: false });
  kit.wall(stone, earth, sx0, sz1 + 1.6, sx0, sz1, { ...sty, collide: false });
  kit.col(sx0 - 0.3, gh(sx0, sz0) - 0.2, sz1 - 0.3, sx1 + 0.3, gh(sx0, sz0) + 1.2, sz0 + 0.3);
  // a lean-to over the back half
  for (const pz of [sz0 - 0.3, sz1 + 0.3]) wood.add(new THREE.CylinderGeometry(0.07, 0.08, 1.9, 6), { m: kit.T(sx1 - 1.7, gh(sx1 - 1.7, pz) + 0.95, pz), c: [0.42, 0.32, 0.22] });
  earth.add(kit.rbox(2.1, 0.14, sz0 - sz1 + 0.6, 0.03, 0.5), { m: kit.T(sx1 - 0.8, gh(sx1, sz0) + 1.75, (sz0 + sz1) / 2, 0, 1, 0, -0.18), c: [0.55, 0.47, 0.3] });
  for (let i = 0; i < 6; i++) {
    const x = sx0 + 0.6 + R.next() * (sx1 - sx0 - 1.2);
    const z = sz1 + 0.6 + R.next() * (sz0 - sz1 - 1.2);
    kit.beast(earth, { kind: 'pig', x, z, ry: R.next() * 6.28, size: 0.9 + R.next() * 0.25, pose: R.next() < 0.3 ? 'lie' : 'stand', c: R.next() < 0.5 ? [0.5, 0.36, 0.3] : [0.3, 0.22, 0.18] });
  }
  // trough
  wood.add(new THREE.BoxGeometry(0.4, 0.25, 1.6), { m: kit.T(sx0 + 0.6, gh(sx0, (sz0 + sz1) / 2) + 0.12, (sz0 + sz1) / 2), c: [0.4, 0.3, 0.2] });

  // --- Wolves and lions, lying tame about the house ---
  const beasts = [
    { kind: 'wolf', x: -3.4, z: -26.8, ry: -0.4 },
    { kind: 'wolf', x: -5.6, z: -29.6, ry: 0.3 },
    { kind: 'lion', x: -5.4, z: -24.2, ry: -0.2 },
    { kind: 'lion', x: 4.6, z: -30.2, ry: Math.PI + 0.3 },
    { kind: 'wolf', x: 3.6, z: -28.0, ry: Math.PI - 0.5 },
  ];
  for (const b of beasts) {
    kit.beast(earth, { ...b, pose: 'lie' });
    kit.col(b.x - 0.7, gh(b.x, b.z), b.z - 0.7, b.x + 0.7, gh(b.x, b.z) + 0.5, b.z + 0.7);
  }

  const group = kit.finish(new THREE.Group());
  const door = [hx, +(fl + 0.02).toFixed(2), z0 + 0.4];
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -42, maxZ: 12 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -46, maxZ: 16 },
    colliders: kit.colliders,
    markers: {
      ships: kit.mark(1.4, 7.5),
      hermes: kit.mark(pathX(-14), -14),
      house: door,
      circe: kit.mark(hx, z0 + 4.2),
    },
    // Motes hanging gold in the low dusk light under the oaks.
    ambient: { kind: 'pollen', count: 160, box: [10, 3.5, 10], colour: [1, 0.78, 0.45], swirl: 0.4, alpha: 1 },
  };
}
