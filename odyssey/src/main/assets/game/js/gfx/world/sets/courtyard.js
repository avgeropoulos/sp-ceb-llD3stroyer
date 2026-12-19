/**
 * Set 'courtyard' (Od. 17–18): the forecourt of Odysseus' palace on Ithaca. A stone-paved court
 * before the hall: the doorway with its great wooden doors and stone threshold, a porch whose red
 * columns taper downward, a colonnade along one side, the altar of Zeus of the Court, the old dog
 * Argos lying on the dung heap by the gate (17.290–300), and stone blocks where the suitors sit
 * round the ring where the beggar boxes Irus, and the fire pit where the goat paunches stuffed
 * with fat and blood roast for the suppers, the winner's prize (18.44–49).
 */
import { createKit } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 17000);
  const { M, R, gh } = kit;
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.3, name: 'courtStone' });
  const pave = kit.batch(api.mats.wall, { uv: 1.9, name: 'courtPaving' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.4, name: 'courtEarth' });
  const wood = kit.batch(M.timber, { cast: true, name: 'courtWood' });
  const bronze = kit.batch(M.bronze, { name: 'courtBronze' });

  const ring = [0, -6];
  const FZ = -14.6; // the hall's front face
  const SX = 7.6; // the court's side walls
  const GZ = 7.6; // the gate wall
  const [glo, ghi] = kit.groundRange(-SX, FZ - 1, SX, GZ);
  const base = glo - 0.3;

  // --- Paving: flags laid over the whole court ---
  kit.drape(pave, -SX, FZ - 0.2, SX, GZ, { step: 0.8, y: 0.04, uv: 1.9, c: (x, y, z) => {
    const n = 0.5 + 0.5 * kit.N.noise2(x * 0.3, z * 0.3);
    const worn = Math.max(0, 1 - Math.hypot(x - ring[0], z - ring[1]) / 4.5);
    return [0.82 + 0.08 * n - 0.08 * worn, 0.78 + 0.07 * n - 0.08 * worn, 0.72 + 0.06 * n - 0.06 * worn];
  } });
  const py = (x, z) => gh(x, z) + 0.04; // paving level

  // --- The hall front: rubble socle, plastered upper wall with a painted band ---
  const H = 5.4;
  const top = ghi + H;
  const dw = 2.6;
  const dh = 3.4;
  const front = (x0, x1, y0 = base, y1 = top) => {
    stone.add(kit.rbox(x1 - x0, Math.min(y1, ghi + 1.1) - y0, 1.0, 0.03, 0.5), { m: kit.T((x0 + x1) / 2, (Math.min(y1, ghi + 1.1) + y0) / 2, FZ - 0.5), c: [0.9, 0.87, 0.8] });
    if (y1 > ghi + 1.1) earth.add(new THREE.BoxGeometry(x1 - x0, y1 - Math.max(y0, ghi + 1.1), 0.96), { m: kit.T((x0 + x1) / 2, (y1 + Math.max(y0, ghi + 1.1)) / 2, FZ - 0.5), c: [0.9, 0.84, 0.74] });
  };
  front(-10, -dw / 2 - 0.3);
  front(dw / 2 + 0.3, 10);
  front(-dw / 2 - 0.3, dw / 2 + 0.3, ghi + dh + 0.3, top);
  earth.add(new THREE.BoxGeometry(20, 0.45, 1.02), { m: kit.T(0, top - 0.6, FZ - 0.5), c: [0.55, 0.12, 0.08] });
  earth.add(new THREE.BoxGeometry(20, 0.12, 1.03), { m: kit.T(0, top - 0.95, FZ - 0.5), c: [0.12, 0.1, 0.12] });
  kit.col(-10, base, FZ - 1.0, -dw / 2 - 0.3, top, FZ);
  kit.col(dw / 2 + 0.3, base, FZ - 1.0, 10, top, FZ);
  kit.col(-dw / 2 - 0.3, base, FZ - 2.2, dw / 2 + 0.3, top, FZ - 1.1);
  // the hall beyond: a long block with a lantern over the hearth and smoke rising
  earth.add(new THREE.BoxGeometry(19, H + 0.6, 19), { m: kit.T(0.2, ghi + (H + 0.6) / 2 - 0.3, FZ - 10.5), c: [0.86, 0.8, 0.7] });
  earth.add(new THREE.BoxGeometry(19.6, 0.35, 19.6), { m: kit.T(0.2, ghi + H + 0.45, FZ - 10.5), c: [0.7, 0.62, 0.52] });
  earth.add(new THREE.BoxGeometry(3.6, 1.2, 3.6), { m: kit.T(0.2, ghi + H + 1.2, FZ - 9.5), c: [0.82, 0.76, 0.66] });
  wood.add(new THREE.BoxGeometry(3.0, 0.5, 3.0), { m: kit.T(0.2, ghi + H + 2.0, FZ - 9.5), c: [0.36, 0.26, 0.17] });
  kit.smoke(0.2, ghi + H + 2.2, FZ - 9.5, { height: 12, width: 3, n: 18, grey: 0.6, alpha: 0.45 });
  // doorway: stone threshold, posts, lintel, great doors opening inward on the dark hall
  stone.add(new THREE.BoxGeometry(dw + 1.0, 0.24, 1.3), { m: kit.T(0, py(0, FZ) + 0.04, FZ - 0.45), c: [0.95, 0.93, 0.88], uv: 0.9 });
  wood.add(new THREE.PlaneGeometry(dw, dh), { m: kit.T(0, ghi + dh / 2, FZ - 0.98), c: [0.02, 0.016, 0.012], ao: 0.25 });
  for (const sgn of [-1, 1]) {
    wood.add(new THREE.BoxGeometry(0.3, dh + 0.4, 1.06), { m: kit.T(sgn * (dw / 2 + 0.15), ghi + (dh + 0.4) / 2 - 0.1, FZ - 0.5), c: [0.38, 0.24, 0.13] });
    // a leaf swung half open, studded with bronze
    const hingeX = sgn * (dw / 2 - 0.02);
    const a = sgn * 0.9;
    const m = kit.T(hingeX, ghi + dh / 2 - 0.05, FZ - 0.9, a).multiply(kit.T(-sgn * (dw / 4), 0, -0.06));
    wood.add(new THREE.BoxGeometry(dw / 2 - 0.04, dh - 0.15, 0.12), { m, c: [0.5, 0.32, 0.17] });
    for (let k = 0; k < 4; k++) bronze.add(new THREE.SphereGeometry(0.045, 6, 4), { m: m.clone().multiply(kit.T(-sgn * 0.1, -1.2 + k * 0.8, 0.07)), c: [0.95, 0.7, 0.4] });
    bronze.add(new THREE.TorusGeometry(0.09, 0.02, 4, 10), { m: m.clone().multiply(kit.T(-sgn * (dw / 4 - 0.18), 0, 0.08)), c: [0.95, 0.7, 0.4] });
  }
  wood.add(new THREE.BoxGeometry(dw + 1.0, 0.36, 1.1), { m: kit.T(0, ghi + dh + 0.12, FZ - 0.5), c: [0.36, 0.22, 0.12] });

  // --- The porch: antae, two red columns tapering downward, a roof of beams and clay ---
  const PZ = FZ + 3.4;
  const PT = ghi + 4.5;
  for (const sgn of [-1, 1]) {
    const x = sgn * 4.7;
    stone.add(kit.rbox(0.9, Math.min(PT, ghi + 1.1) - base, PZ - FZ, 0.03, 0.5), { m: kit.T(x, (ghi + 1.1 + base) / 2, (FZ + PZ) / 2), c: [0.9, 0.87, 0.8] });
    earth.add(new THREE.BoxGeometry(0.86, PT - ghi - 1.1, PZ - FZ), { m: kit.T(x, (PT + ghi + 1.1) / 2, (FZ + PZ) / 2), c: [0.9, 0.84, 0.74] });
    wood.add(new THREE.BoxGeometry(0.96, PT - base, 0.22), { m: kit.T(x, (PT + base) / 2, PZ - 0.06), c: [0.42, 0.26, 0.14] }); // timber facing of the anta
    kit.col(x - 0.45, base, FZ, x + 0.45, PT, PZ);
    const cx = sgn * 1.9;
    const cz = PZ - 0.5;
    stone.add(new THREE.CylinderGeometry(0.36, 0.4, 0.2, 14), { m: kit.T(cx, py(cx, cz) + 0.08, cz), c: [0.94, 0.92, 0.86], uv: 0.8 });
    wood.add(new THREE.CylinderGeometry(0.27, 0.19, PT - ghi - 0.75, 14), { m: kit.T(cx, ghi + 0.18 + (PT - ghi - 0.75) / 2, cz), c: [0.6, 0.09, 0.05] });
    wood.add(new THREE.CylinderGeometry(0.4, 0.27, 0.3, 14), { m: kit.T(cx, PT - 0.42, cz), c: [0.05, 0.04, 0.04] });
    wood.add(new THREE.BoxGeometry(0.8, 0.16, 0.8), { m: kit.T(cx, PT - 0.2, cz), c: [0.05, 0.04, 0.04] });
    kit.col(cx - 0.3, base, cz - 0.3, cx + 0.3, PT, cz + 0.3);
  }
  wood.add(new THREE.BoxGeometry(10.4, 0.4, 0.5), { m: kit.T(0, PT + 0.08, PZ - 0.5), c: [0.38, 0.24, 0.13] }); // architrave
  for (let i = 0; i < 14; i++) wood.add(new THREE.CylinderGeometry(0.1, 0.1, 0.4, 6), { m: kit.T(-4.9 + i * (9.8 / 13), PT + 0.42, PZ - 0.2, 0, 1, Math.PI / 2), c: [0.36, 0.22, 0.12] });
  earth.add(kit.rbox(10.8, 0.36, PZ - FZ + 0.9, 0.02, 0.8), { m: kit.T(0, PT + 0.62, (FZ + PZ) / 2), c: [0.72, 0.62, 0.5] });
  // the porch floor, a low stylobate of dressed slabs
  stone.add(new THREE.BoxGeometry(10.2, 0.1, PZ - FZ), { m: kit.T(0, py(0, FZ + 1.6) + 0.02, (FZ + PZ) / 2), c: [0.92, 0.9, 0.85], uv: 1.0 });

  // --- Court walls, a colonnade on the left, storerooms on the right, the gate ---
  const wallO = { thick: 0.6, h: 3.2, mud: true, socle: 1.0, plaster: [0.88, 0.8, 0.68] };
  kit.wall(stone, earth, -SX - 0.3, FZ, -SX - 0.3, GZ, wallO);
  kit.wall(stone, earth, SX + 0.3, FZ, SX + 0.3, GZ, wallO);
  kit.wall(stone, earth, -SX - 0.6, GZ + 0.3, -1.9, GZ + 0.3, wallO);
  kit.wall(stone, earth, 1.9, GZ + 0.3, SX + 0.6, GZ + 0.3, wallO);
  // colonnade (aithousa) along the left wall
  for (let z = FZ + 4; z < GZ - 1; z += 3.6) {
    const x = -5.9;
    wood.add(new THREE.CylinderGeometry(0.17, 0.13, 2.95, 10), { m: kit.T(x, py(x, z) + 1.47, z), c: [0.6, 0.1, 0.06] });
    stone.add(new THREE.BoxGeometry(0.45, 0.14, 0.45), { m: kit.T(x, py(x, z) + 0.05, z), c: [0.92, 0.9, 0.85], uv: 0.8 });
    kit.col(x - 0.2, base, z - 0.2, x + 0.2, ghi + 3, z + 0.2);
  }
  wood.add(new THREE.BoxGeometry(0.3, 0.3, GZ - FZ - 3.4), { m: kit.T(-5.9, ghi + 3.05, (FZ + 3.4 + GZ) / 2), c: [0.38, 0.24, 0.13] });
  earth.add(kit.rbox(2.3, 0.22, GZ - FZ - 3.2, 0.02, 0.8), { m: kit.T(-6.75, ghi + 3.3, (FZ + 3.4 + GZ) / 2, 0, 1, 0, 0.08), c: [0.7, 0.6, 0.48] });
  // storeroom doors in the right wall
  for (const z of [-9, -2, 4]) {
    wood.add(new THREE.PlaneGeometry(1.1, 2.1), { m: kit.T(SX - 0.02, py(SX, z) + 1.05, z, -Math.PI / 2), c: [0.03, 0.025, 0.02], ao: 0.3 });
    wood.add(new THREE.BoxGeometry(0.2, 0.2, 1.6), { m: kit.T(SX - 0.05, py(SX, z) + 2.2, z), c: [0.36, 0.22, 0.12] });
  }
  // the gateway with its small porch and doors standing open
  for (const sgn of [-1, 1]) {
    stone.add(kit.rbox(0.8, ghi + 3.3 - base, 1.6, 0.03, 0.5), { m: kit.T(sgn * 2.2, (ghi + 3.3 + base) / 2, GZ + 0.3), c: [0.9, 0.87, 0.8] });
    wood.add(new THREE.BoxGeometry(0.1, 2.7, 1.7), { m: kit.T(sgn * 1.75, py(sgn * 1.75, GZ - 0.6) + 1.35, GZ - 0.6, sgn * 0.12), c: [0.46, 0.3, 0.16] });
  }
  wood.add(new THREE.BoxGeometry(5.2, 0.35, 2.0), { m: kit.T(0, ghi + 3.45, GZ + 0.3), c: [0.38, 0.24, 0.13] });
  earth.add(kit.rbox(5.6, 0.25, 2.4, 0.02, 0.6), { m: kit.T(0, ghi + 3.75, GZ + 0.3), c: [0.72, 0.62, 0.5] });

  // --- The altar of Zeus of the Court ---
  {
    const x = 4.9;
    const z = 1.6;
    const y = py(x, z);
    stone.add(kit.rbox(1.5, 1.0, 1.1, 0.02, 0.4), { m: kit.T(x, y + 0.4, z), c: [0.97, 0.95, 0.9], uv: 0.9 });
    stone.add(new THREE.BoxGeometry(1.75, 0.14, 1.35), { m: kit.T(x, y + 0.95, z), c: [0.97, 0.95, 0.9], uv: 0.9 });
    stone.add(new THREE.BoxGeometry(1.75, 0.12, 1.35), { m: kit.T(x, y + 0.02, z), c: [0.97, 0.95, 0.9], uv: 0.9 });
    earth.add(new THREE.CylinderGeometry(0.45, 0.55, 0.12, 10), { m: kit.T(x, y + 1.06, z, 0, [1.2, 1, 0.9]), c: [0.25, 0.23, 0.22] }); // ash of burnt thighs
    for (const sgn of [-1, 1]) stone.add(new THREE.BoxGeometry(0.16, 0.32, 0.5), { m: kit.T(x + sgn * 0.68, y + 1.15, z, 0, 1, 0, sgn * 0.15), c: [0.97, 0.95, 0.9], uv: 0.9 });
    kit.col(x - 0.9, y - 0.1, z - 0.7, x + 0.9, y + 1.1, z + 0.7);
  }

  // --- Blocks round the ring where the suitors sit and jeer ---
  for (const sgn of [-1, 1]) {
    for (const deg of [-62, -32, 0, 30, 58]) {
      const a = (deg * Math.PI) / 180;
      const x = ring[0] + sgn * Math.cos(a) * 4.9;
      const z = ring[1] + Math.sin(a) * 4.9;
      const ry = sgn > 0 ? -a + Math.PI / 2 : a + Math.PI / 2;
      const y = py(x, z);
      stone.add(kit.rbox(1.0, 0.6, 0.62, 0.03, 0.3), { m: kit.T(x, y + 0.2, z, ry), c: [0.95, 0.92, 0.86], j: 0.1, uv: 1.0 });
      kit.col(x - 0.5, y - 0.1, z - 0.5, x + 0.5, y + 0.48, z + 0.5);
    }
  }
  // a stool, cups and a wine jar the suitors have left about
  kit.jar(earth, -5.0, -11.8, 0.9, { tint: [0.7, 0.42, 0.28] });
  kit.jar(earth, -4.3, -12.4, 0.55, { kind: 'amphora', tilt: 0.1 });
  kit.jar(earth, 6.2, -12.6, 0.85, { tint: [0.66, 0.4, 0.27] });
  for (const [x, z] of [[-4.6, -1.0], [4.7, -9.4], [-3.9, -9.8]]) bronze.add(new THREE.CylinderGeometry(0.07, 0.04, 0.1, 8), { m: kit.T(x, py(x, z) + 0.35, z), c: [0.9, 0.64, 0.36] });

  // --- The dung heap by the gate, and old Argos lying on it ---
  {
    const x = 4.7;
    const z = 5.4;
    const y = py(x, z);
    earth.add(kit.rockGeo(1.25, 0.32), { m: kit.T(x, y - 0.12, z, 0.4), c: [0.2, 0.15, 0.1] });
    earth.add(kit.rockGeo(0.8, 0.35), { m: kit.T(x + 0.9, y - 0.1, z + 0.6, 1.2), c: [0.24, 0.18, 0.12] });
    for (let i = 0; i < 10; i++) earth.add(new THREE.CylinderGeometry(0.02, 0.02, 0.6, 4), { m: kit.T(x + (R.next() - 0.5) * 2, y + 0.25, z + (R.next() - 0.5) * 1.6, R.next() * 6, 1, 0, Math.PI / 2 - 0.2), c: [0.6, 0.52, 0.32] }); // straw
    // Argos, lying head toward the gate, ears down (17.302)
    kit.beast(earth, { kind: 'dog', x: x - 0.1, z: z + 0.1, y: y + 0.26, ry: 0.6, pose: 'lie', size: 1.15, c: [0.34, 0.27, 0.2], hc: [0.32, 0.25, 0.19] });
    kit.col(x - 1.3, y - 0.2, z - 0.9, x + 1.6, y + 0.5, z + 1.3);
  }

  // --- The fire pit by the porch: a stone ring, logs, and two spits of goat paunches (18.44) ---
  const pit = [4.1, -10.7];
  const pitY = py(pit[0], pit[1]);
  {
    const [x, z] = pit;
    for (let i = 0; i < 11; i++) {
      const a = (i / 11) * Math.PI * 2;
      stone.add(kit.rockGeo(0.2, 0.7), { m: kit.T(x + Math.cos(a) * 0.72, pitY + 0.06, z + Math.sin(a) * 0.72, R.next() * 6.28), c: [0.62, 0.58, 0.54], j: 0.15, uv: 1.0 });
    }
    earth.add(new THREE.CylinderGeometry(0.62, 0.66, 0.06, 14), { m: kit.T(x, pitY + 0.02, z), c: [0.16, 0.14, 0.13] }); // ash bed
    for (let i = 0; i < 5; i++) wood.add(new THREE.CylinderGeometry(0.06, 0.07, 0.95, 6), { m: kit.T(x, pitY + 0.12, z, (i / 5) * Math.PI, 1, 0, Math.PI / 2 - 0.25), c: [0.16, 0.11, 0.08] });
    // Forked uprights and the spits across the fire, each with a dark roasting paunch.
    for (const dz of [-0.22, 0.22]) {
      for (const sx of [-1, 1]) wood.add(new THREE.CylinderGeometry(0.035, 0.04, 1.05, 5), { m: kit.T(x + sx * 0.95, pitY + 0.5, z + dz), c: [0.34, 0.24, 0.15] });
      wood.add(new THREE.CylinderGeometry(0.018, 0.018, 2.1, 5), { m: kit.T(x, pitY + 0.98, z + dz, 0, 1, 0, Math.PI / 2), c: [0.3, 0.22, 0.14] });
      earth.add(kit.rockGeo(0.2, 0.75), { m: kit.T(x - 0.1 + dz, pitY + 0.98, z + dz, R.next() * 6.28, [1.5, 1, 1]), c: [0.36, 0.16, 0.1] });
    }
    kit.col(x - 1.05, pitY - 0.1, z - 0.85, x + 1.05, pitY + 1.0, z + 0.85);
    kit.smoke(x, pitY + 1.3, z, { height: 7, width: 1.4, n: 10, grey: 0.55, alpha: 0.35 });
  }

  const group = kit.finish(new THREE.Group());
  const ik = makeKit(api);
  const fl = [];
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    const r = i === 0 ? 0 : 0.26;
    fl.push({ pos: [pit[0] + Math.cos(a) * r, pitY + 0.1, pit[1] + Math.sin(a) * r], w: 0.5 - r * 0.6, h: 0.95 - r * 1.1, seed: i * 2.1 });
  }
  fl.push({ pos: [pit[0], pitY + 0.3, pit[1]], w: 1.9, h: 1.9, glow: true, seed: 5 });
  group.add(ik.flames(fl));
  const fx = api.fireLights;
  const fireCol = new THREE.Color(1.0, 0.6, 0.3);
  // At low the light holds steady (the flame billboards still flicker); the light count never changes.
  const steady = api.quality === 'low';
  return {
    group,
    bounds: { minX: -7, maxX: 7, minZ: -14, maxZ: 6 },
    actorBounds: { minX: -7.2, maxX: 7.2, minZ: -14.2, maxZ: 7 },
    colliders: kit.colliders,
    markers: {
      ring: kit.mark(ring[0], ring[1]),
      irus: kit.mark(ring[0], ring[1] - 3),
      door: kit.mark(0, FZ + 0.4),
      fire: kit.mark(pit[0], pit[1]),
    },
    onShow() {
      fx[0].position.set(pit[0], pitY + 0.8, pit[1]);
      fx[0].color.copy(fireCol);
      fx[0].distance = 14;
      fx[0].decay = 2;
      fx[0].intensity = 16;
    },
    update(dt, t) {
      fx[0].intensity = steady ? 16 : 16 * ik.flicker(t, 1.3);
    },
  };
}
