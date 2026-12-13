/**
 * Set 'ismarus' (Od. 9.39–61): Ismarus, town of the Cicones. A small walled town of rubble and
 * mudbrick houses with flat roofs toward −Z (z −23 … −51), wine jars, olive trees and sheep pens
 * on the open ground before it, and Odysseus' black ships beached behind the player (+Z). The
 * town is being sacked (9.40): two roofs burn under thick black smoke, and gulls wheel over the
 * strand.
 */
import { createKit } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 9039);
  const { M, R, gh } = kit;
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.4, name: 'ismarusStone' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'ismarusEarth' });
  const wood = kit.batch(M.timber, { cast: true, name: 'ismarusWood' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'ismarusLeaves' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'ismarusRocks' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'ismarusGrass' });

  // --- The black ships, drawn up on the strand behind the player ---
  const ships = [
    { x: 3.7, z: 15.6, yaw: -Math.PI / 2 + 0.05 },
    { x: 7.3, z: 18.8, yaw: -Math.PI / 2 - 0.06 },
  ];
  for (const s of ships) {
    kit.ship(wood, earth, { x: s.x, z: s.z, y: gh(s.x, s.z) - 0.12, yaw: s.yaw, L: 13 });
    kit.col(s.x - 1.35, gh(s.x, s.z) - 0.2, s.z - 6.4, s.x + 1.35, gh(s.x, s.z) + 1.6, s.z + 6.4);
  }
  // a third ship afloat just off the strand
  kit.ship(wood, earth, { x: 13.2, z: 12, y: -3.45, yaw: -0.5, L: 13, onWater: true, mast: 'up' });
  // gear on the beach: amphorae, a hearth ring of stones, stakes
  for (const [x, z] of [[1.4, 9.8], [1.0, 10.5], [1.7, 10.9], [9.0, 11.2]]) kit.jar(earth, x, z, 0.62, { kind: 'amphora', tilt: 0.25, tint: [0.7, 0.42, 0.28] });
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * Math.PI * 2;
    kit.rock(rock, 0.2 + Math.cos(a) * 0.55, 12.5 + Math.sin(a) * 0.55, 0.16, { flat: 0.6 });
  }
  wood.add(new THREE.CylinderGeometry(0.05, 0.05, 1.0, 5), { m: kit.T(0.2, gh(0.2, 12.5) + 0.06, 12.5, 0.6, 1, 0, Math.PI / 2), c: [0.12, 0.1, 0.08] });
  wood.add(new THREE.CylinderGeometry(0.05, 0.05, 0.9, 5), { m: kit.T(0.2, gh(0.2, 12.5) + 0.1, 12.5, -0.8, 1, 0, Math.PI / 2), c: [0.12, 0.1, 0.08] });

  // --- Open ground before the town: olives, sheep pens, grass ---
  const olives = [[-6.3, 3.8, 1.05], [6.9, -6.4, 0.95], [-2.6, -15.2, 1.1], [4.6, -13.6, 0.9], [7.3, -19.4, 1.0], [-6.4, -4.6, 0.85], [-3.6, -37.8, 0.9], [2.6, -49.5, 0.9], [-1.4, 21.5, 1.0]];
  for (const [x, z, s] of olives) {
    kit.tree(wood, leaf, 'olive', x, z, s);
    kit.col(x - 0.3, gh(x, z), z - 0.3, x + 0.3, gh(x, z) + 2, z + 0.3);
  }
  const pen = (cx, cz, r, nSheep) => {
    const n = Math.round(r * 9);
    for (let i = 0; i < n; i++) {
      const a = (i / n) * Math.PI * 2;
      if (Math.abs(a - 0.2) < 0.3) continue; // the opening, toward +x
      for (let c = 0; c < 2; c++) {
        const aa = a + (c ? 0.5 / n : 0) * 6.28;
        const x = cx + Math.cos(aa) * r;
        const z = cz + Math.sin(aa) * r;
        stone.add(kit.rockGeo(0.32 - c * 0.05, 0.75), { m: kit.T(x, gh(x, z) + 0.15 + c * 0.38, z, R.next() * 6.28), c: [0.92, 0.88, 0.8], j: 0.2, uv: 1.2 });
      }
    }
    // brushwood gate leaning on the opening
    wood.add(kit.rbox(1.0, 0.7, 0.08, 0.04, 0.2), { m: kit.T(cx + r + 0.15, gh(cx + r, cz) + 0.35, cz + 0.6, Math.PI / 2 - 0.3), c: [0.42, 0.33, 0.22] });
    for (let i = 0; i < nSheep; i++) {
      const a = R.next() * 6.28;
      const rr = R.next() * (r - 0.8);
      kit.beast(earth, { kind: R.next() < 0.2 ? 'ram' : 'sheep', x: cx + Math.cos(a) * rr, z: cz + Math.sin(a) * rr, ry: R.next() * 6.28, pose: R.next() < 0.3 ? 'lie' : 'stand', size: 0.95 + R.next() * 0.15, c: R.next() < 0.25 ? [0.3, 0.25, 0.2] : [0.86, 0.82, 0.72] });
    }
    kit.col(cx - r - 0.3, gh(cx, cz) - 0.2, cz - r - 0.3, cx + r + 0.3, gh(cx, cz) + 1.0, cz + r + 0.3);
  };
  pen(-4.4, -8.2, 2.3, 6);
  pen(-4.6, -18.6, 2.0, 4);
  // a few strays grazing
  for (const [x, z, ry] of [[-1.5, -10.5, 0.4], [-0.6, -12.2, 2.2], [1.6, -18.0, -1.0], [-2.2, -20.6, 3.0]]) kit.beast(earth, { kind: 'sheep', x, z, ry, size: 1.0 });
  for (let i = 0; i < 46; i++) {
    const x = -7 + R.next() * 15.5;
    const z = 22 - R.next() * 44;
    if (Math.abs(x - 0.3) < 1.6 && z < 8) continue;
    kit.tuft(grass, x, z, 0.7 + R.next() * 0.5, 0.4 + R.next() * 0.35, [0.95, 0.95, 0.85]);
  }
  for (let i = 0; i < 18; i++) kit.rock(rock, -8.6 + R.next() * 1.8, 20 - R.next() * 70, 0.25 + R.next() * 0.45);

  // --- The town wall: rubble socle and mudbrick, a gate with flanking towers ---
  const wallZ = -23;
  const wallOpts = { thick: 1.3, h: 3.4, mud: true, socle: 1.5, plaster: [0.78, 0.62, 0.46] };
  kit.wall(stone, earth, -10.2, wallZ, -2.9, wallZ, wallOpts);
  kit.wall(stone, earth, 3.3, wallZ, 9.7, wallZ, wallOpts);
  const tower = (x, z, w, h) => {
    const [lo, hi] = kit.groundRange(x - w / 2, z - w / 2, x + w / 2, z + w / 2);
    stone.add(kit.rbox(w, hi + 1.8 - lo + 0.3, w, 0.05, 0.45), { m: kit.T(x, (hi + 1.8 + lo - 0.3) / 2, z), c: [0.9, 0.86, 0.78], j: 0.1 });
    earth.add(kit.rbox(w - 0.1, h - 1.8, w - 0.1, 0.03, 0.6), { m: kit.T(x, hi + 1.8 + (h - 1.8) / 2, z), c: [0.8, 0.64, 0.48], j: 0.05 });
    // crenel-like parapet blocks
    for (const [dx, dz] of [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, -1], [0, 1], [-1, 0], [1, 0]]) {
      earth.add(new THREE.BoxGeometry(0.5, 0.45, 0.5), { m: kit.T(x + dx * (w / 2 - 0.25), hi + h + 0.22, z + dz * (w / 2 - 0.25)), c: [0.78, 0.62, 0.46] });
    }
    kit.col(x - w / 2, lo - 0.3, z - w / 2, x + w / 2, hi + h, z + w / 2);
  };
  tower(-3.5, wallZ, 2.4, 4.6);
  tower(3.9, wallZ, 2.4, 4.6);
  // gate leaves standing open against the passage
  wood.add(new THREE.BoxGeometry(0.12, 2.6, 1.5), { m: kit.T(-2.15, gh(-2.15, wallZ - 1) + 1.3, wallZ - 1.0, 0.15), c: [0.4, 0.3, 0.2] });
  wood.add(new THREE.BoxGeometry(0.12, 2.6, 1.5), { m: kit.T(2.55, gh(2.55, wallZ - 1) + 1.3, wallZ - 1.0, -0.15), c: [0.4, 0.3, 0.2] });
  wood.add(new THREE.BoxGeometry(5.0, 0.3, 1.4), { m: kit.T(0.2, gh(0.2, wallZ) + 3.0, wallZ), c: [0.36, 0.27, 0.18] });
  // the far wall and gate (where the Cicones come in)
  const farZ = -51;
  kit.wall(stone, earth, -10.2, farZ, -2.6, farZ, wallOpts);
  kit.wall(stone, earth, 3.0, farZ, 9.7, farZ, wallOpts);
  tower(-3.2, farZ, 2.2, 4.4);
  tower(3.6, farZ, 2.2, 4.4);

  // --- Houses ---
  const houses = [
    { x: -3.9, z: -27.4, w: 3.4, d: 4.0, door: 'e', h: 2.6 },
    { x: -4.5, z: -31.4, w: 4.8, d: 3.0, door: 'e', h: 2.4 },
    { x: -5.0, z: -42.6, w: 5.0, d: 4.4, door: 'e', h: 2.8 },
    { x: -4.4, z: -47.6, w: 4.4, d: 3.4, door: 'e', h: 2.5 },
    { x: 5.6, z: -27.6, w: 5.0, d: 4.4, door: 'w', h: 2.7, plaster: [0.9, 0.84, 0.72] },
    { x: 6.0, z: -33.4, w: 4.4, d: 4.0, door: 'w', h: 3.8 },
    { x: 5.8, z: -39.6, w: 5.0, d: 4.4, door: 'w', h: 2.6, plaster: [0.8, 0.66, 0.5] },
    { x: 5.9, z: -45.4, w: 4.6, d: 4.0, door: 'w', h: 2.9 },
  ];
  const roofs = [];
  for (const h of houses) {
    const r = kit.house(stone, earth, wood, h);
    roofs.push(r.top);
    // a ladder up to the roof on some houses
    if (R.next() < 0.5) {
      const sx = h.door === 'e' ? h.x + h.w / 2 + 0.25 : h.x - h.w / 2 - 0.25;
      const sz = h.z + h.d / 2 - 0.5;
      const y0 = gh(sx, sz);
      for (const dz of [-0.22, 0.22]) wood.add(new THREE.CylinderGeometry(0.035, 0.035, r.top - y0 + 0.6, 4), { m: kit.T(sx, (r.top + y0 + 0.6) / 2, sz + dz, 0, 1, 0, h.door === 'e' ? 0.18 : -0.18), c: [0.5, 0.4, 0.28] });
    }
  }
  // courtyard walls between houses (low, mudbrick)
  kit.wall(stone, earth, -7.0, -35.6, -4.2, -35.6, { thick: 0.5, h: 1.6, mud: true, socle: 0.7, collide: true });
  kit.wall(stone, earth, 8.4, -36.4, 8.4, -42.0, { thick: 0.5, h: 1.5, mud: true, socle: 0.7 });

  // --- Wine and oil in big jars (pithoi), half sunk by the house walls ---
  const jars = [
    [2.6, -25.6, 1.0], [2.5, -26.7, 0.95], [2.65, -28.4, 1.05],
    [3.25, -35.6, 1.0], [3.3, -36.8, 0.9], [3.2, -38.0, 1.05],
    [-2.0, -40.2, 1.0], [-2.1, -44.9, 0.95], [-1.8, -46.3, 0.85],
    [3.0, -43.6, 0.9], [-6.2, -38.6, 0.8],
  ];
  for (const [x, z, s] of jars) kit.jar(earth, x, z, s, { sink: 0.12 });
  for (const [x, z] of [[2.9, -31.0], [3.1, -31.6], [-1.8, -33.4], [-2.0, -33.9]]) kit.jar(earth, x, z, 0.6, { kind: 'amphora', tilt: 0.15 });
  // a small altar in the open place
  const ax = -0.9;
  const az = -36.2;
  stone.add(kit.rbox(1.2, 0.9, 0.9, 0.03, 0.4), { m: kit.T(ax, gh(ax, az) + 0.35, az), c: [0.95, 0.93, 0.88], uv: 1.0 });
  stone.add(new THREE.BoxGeometry(1.4, 0.12, 1.1), { m: kit.T(ax, gh(ax, az) + 0.85, az), c: [0.95, 0.93, 0.88], uv: 1.0 });
  kit.col(ax - 0.65, gh(ax, az) - 0.1, az - 0.5, ax + 0.65, gh(ax, az) + 0.9, az + 0.5);
  // the knoll inside the wall where the archers will stand: tumbled stones
  for (let i = 0; i < 8; i++) kit.rock(rock, -8.4 + R.next() * 2.0, -24.4 - R.next() * 6, 0.3 + R.next() * 0.4);

  // hearth smoke from two roofs
  kit.smoke(5.6, gh(5.6, -39.6) + 2.9, -39.6, { height: 9, width: 2.2, n: 18, grey: 0.6, alpha: 0.45 });
  kit.smoke(-5.0, gh(-5, -42.6) + 3.1, -42.6, { height: 8, width: 2.0, n: 14, grey: 0.6, alpha: 0.4 });

  // --- The sack: two burning roofs, the nearer one lighting the street ---
  const burning = [0, 5].map((i) => ({ x: houses[i].x, z: houses[i].z, y: roofs[i], w: houses[i].w, d: houses[i].d }));
  const fl = [];
  burning.forEach((b, k) => {
    for (let i = 0; i < 7; i++) {
      const fx = b.x + (((i * 37) % 7) / 6 - 0.5) * b.w * 0.6;
      const fz = b.z + (((i * 53) % 7) / 6 - 0.5) * b.d * 0.6;
      const big = i % 3 === 0;
      fl.push({ pos: [fx, b.y - 0.05, fz], w: big ? 1.9 : 1.2, h: big ? 3.6 : 2.3, seed: k * 11 + i * 1.7 });
    }
    fl.push({ pos: [b.x, b.y + 0.8, b.z], w: 6, h: 6, glow: true, seed: k * 3 });
    // Burning thatch and timber: a thick, near-black column (the hearth smoke elsewhere is pale).
    // Each puff is 6 m wide: at low, fewer (blended overdraw fills the screen up close).
    kit.smoke(b.x, b.y + 2.2, b.z, { height: 24, width: 6, n: api.quality === 'low' ? 18 : 30, grey: 0.05, spread: 2, alpha: 1, layer: 'sack' });
  });
  const ik = makeKit(api);
  const fire = new THREE.Color(1.0, 0.55, 0.25);
  const steady = api.quality === 'low'; // at low the light holds steady (the flames still move)
  const fx = api.fireLights;

  const group = kit.finish(new THREE.Group());
  // The roofs catch only once the town is taken (ignite, from the chapter's script): until then the
  // flames draw at nought (kept in the scene so the warm-up compiles them) and the black smoke waits.
  const flames = ik.flames(fl, { intensity: 0 });
  group.add(flames);
  const sackSmoke = kit.smokeLayers.sack;
  const BURN_IN = 4;
  let burnAt = Infinity;
  const unburn = () => {
    burnAt = Infinity;
    flames.material.uniforms.uI.value = 0;
    if (sackSmoke) sackSmoke.material.uniforms.uStart.value = 1e9;
  };
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -46, maxZ: 22 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -60, maxZ: 26 },
    colliders: kit.colliders,
    markers: {
      ships: kit.mark(1.2, 7.4),
      town: kit.mark(0.6, -36.2),
      cicones: kit.mark(0.2, -55),
      archers: kit.mark(-7.5, -26.2),
    },
    // Dust kicked up over the strand and the fields, and gulls over the ships.
    ambient: { kind: 'motes', count: 200, box: [12, 3, 12], colour: [0.78, 0.68, 0.52], lit: 1, alpha: 0.6, swirl: 0.8, size: 0.05, rise: 0.03 },
    birds: { kind: 'gull', centre: [6, 0, -2], radius: 15, height: 11, n: 14 },
    onShow() {
      const b = burning[0];
      fx[0].position.set(b.x, b.y + 1.2, b.z);
      fx[0].color.copy(fire);
      fx[0].distance = 22;
      fx[0].decay = 2;
      fx[0].intensity = 0;
      unburn();
    },
    /** Sets the two roofs alight: the flames grow over BURN_IN s and the smoke climbs from them. */
    ignite() {
      if (burnAt !== Infinity) return;
      burnAt = api.time.value;
      if (sackSmoke) sackSmoke.material.uniforms.uStart.value = burnAt;
    },
    get burning() {
      return burnAt !== Infinity;
    },
    fireAt: [burning[0].x, burning[0].y, burning[0].z],
    update(dt, t) {
      const k = burnAt === Infinity ? 0 : Math.min(1, (t - burnAt) / BURN_IN);
      flames.material.uniforms.uI.value = k;
      fx[0].intensity = k * (steady ? 60 : 60 * ik.flicker(t, 0.7));
    },
  };
}
