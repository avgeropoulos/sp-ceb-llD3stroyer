/**
 * Set 'camp' (Il. 2, 18, 23): the camp of the Achaeans by the ships. The black ships are drawn up
 * on the strand in a row along the shore (+X), with more riding at anchor beyond; the huts of the
 * kings (klisiai, Il. 24.448-456: timber walls, roofs of thatch) stand on the land side (−X); the
 * place of assembly is the open ground between them (Il. 2.788-789), with stones to sit on and
 * the hearths of the army. Toward −Z the camp ends at the trench and the palisade the Achaeans
 * built in Book VII (7.436-441), with a gate for the chariots, and beyond it the plain of Troy.
 *
 * Used by Thersites (the army runs from the assembly for the ships), the Trench (Achilles shouts
 * from the ditch), the Games (the footrace to the turning post and back, 23.757-783) and the Ransom
 * (Priam comes in by the gate at night, 24.443-484: setGateOpen, setWagon).
 */
import { createKit, colliderSwitch, meadowMaterial } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';
import { buildWagon, WAGON_BED } from './wagon.js';

/** z of the trench (its middle) and of the palisade on its near side. */
export const TRENCH_Z = -27.5;
export const PALISADE_Z = -25.2;
/** The gate's causeway across the trench: x from GATE_X0 to GATE_X1. */
const GATE_X0 = -0.6;
const GATE_X1 = 2.6;
/** The race course: start and finish, the turning post, and the dung by the altar (23.775-777). */
const COURSE_X = 2.2;
const START_Z = 12;
const POST_Z = -19;
const DUNG_Z = 2.5;
/** Where Priam's wagon stands for Hector's body (24.587-590). */
const WAGON = [3.6, 5.5];

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 2144);
  const ik = makeKit(api);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'campWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'campEarth' });
  const cloth = kit.batch(M.clay, { cast: true, uv: 1.4, name: 'campCloth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'campLeaves' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'campRocks' });
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.3, name: 'campStone' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'campGrass' });
  const bronze = kit.batch(M.bronze, { name: 'campBronze' });
  const ground = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'campGround' });

  // --- Trodden ground of the camp: pale sand toward the ships, darker earth by the huts ---
  kit.drape(ground, -8.6, -24, 9.2, 26, {
    step: 1.4,
    y: 0.03,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.17, z * 0.17);
      const sand = Math.min(1, Math.max(0, (x + 1) / 7));
      const lane = Math.max(0, 1 - Math.abs(x - COURSE_X) / 1.6) * (z < START_Z + 2 && z > POST_Z - 2 ? 0.6 : 0);
      // a camp nine years old: more bare earth than grass, and no one path through it
      return kit.turf(x, z, [0.5 + 0.28 * sand + 0.05 * n + 0.1 * lane, 0.47 + 0.22 * sand + 0.04 * n + 0.08 * lane, 0.3 + 0.2 * sand + 0.06 * lane], { path: 0, worn: 1.25 });
    },
  });

  // --- The black ships, drawn up in a row along the strand (bows to the sea) ---
  const ships = [
    { x: 7.0, z: 21, yaw: -Math.PI / 2 + 0.04 },
    { x: 7.2, z: 6.2, yaw: -Math.PI / 2 - 0.05 },
    { x: 6.9, z: -8.8, yaw: -Math.PI / 2 + 0.03 },
  ];
  kit.beached(wood, earth, ships);
  // props under the hulls, and more ships riding at anchor beyond
  for (const s of ships) {
    for (const dz of [-4, 0, 4]) wood.add(new THREE.CylinderGeometry(0.06, 0.08, 1.6, 5), { m: kit.T(s.x - 1.5, gh(s.x - 1.5, s.z + dz) + 0.5, s.z + dz, 0, 1, 0, 0.7), c: [0.3, 0.22, 0.15] });
  }
  for (const [x, z, yaw] of [[14.5, 14, -1.4], [17.5, -2, -1.7], [15.2, -16, -1.5], [21, 26, -1.3], [22, -24, -1.6]]) {
    kit.ship(wood, earth, { x, z, y: -3.45, yaw, L: 13, onWater: true, mast: 'up' });
  }

  // --- The huts of the kings, on the land side, doors toward the assembly ---
  const huts = [
    { x: -5.6, z: 15, w: 4.2, d: 3.4 },
    { x: -5.9, z: 4.5, w: 4.6, d: 3.6 },
    { x: -5.4, z: -7, w: 4.0, d: 3.2 },
    { x: -5.8, z: -17, w: 4.4, d: 3.4 },
  ];
  const doors = [];
  for (const h of huts) {
    const y = gh(h.x, h.z);
    // timber walls of fir (24.450), a deep thatched roof
    wood.add(kit.rbox(h.w, 2.1, h.d, 0.04, 1.2), { m: kit.T(h.x, y + 1.05, h.z), c: [0.5, 0.38, 0.26], j: 0.08 });
    const roof = new THREE.ConeGeometry(Math.max(h.w, h.d) * 0.78, 1.7, 4, 1).rotateY(Math.PI / 4).scale(h.w / Math.max(h.w, h.d), 1, h.d / Math.max(h.w, h.d));
    earth.add(roof, { m: kit.T(h.x, y + 2.95, h.z), c: [0.66, 0.56, 0.34], j: 0.06, uv: 1.6 });
    // the doorway, dark, toward +x, with a bar
    wood.add(new THREE.PlaneGeometry(1.0, 1.7).rotateY(Math.PI / 2), { m: kit.T(h.x + h.w / 2 + 0.02, y + 0.85, h.z), c: [0.05, 0.04, 0.03] });
    wood.add(new THREE.BoxGeometry(0.12, 1.9, 0.14), { m: kit.T(h.x + h.w / 2 + 0.05, y + 0.95, h.z - 0.6), c: [0.36, 0.26, 0.18] });
    wood.add(new THREE.BoxGeometry(0.12, 1.9, 0.14), { m: kit.T(h.x + h.w / 2 + 0.05, y + 0.95, h.z + 0.6), c: [0.36, 0.26, 0.18] });
    kit.col(h.x - h.w / 2, y, h.z - h.d / 2, h.x + h.w / 2, y + 2.6, h.z + h.d / 2);
    // a fenced yard of stakes behind it
    for (let k = 0; k < 7; k++) {
      const zz = h.z - h.d / 2 - 0.2 + (k / 6) * (h.d + 0.4);
      wood.add(new THREE.CylinderGeometry(0.05, 0.06, 1.3, 5), { m: kit.T(h.x - h.w / 2 - 0.8, gh(h.x - h.w / 2 - 0.8, zz) + 0.62, zz), c: [0.34, 0.26, 0.18] });
    }
    // armour on a stand, a shield leaning by the door
    bronze.add(new THREE.CylinderGeometry(0.42, 0.42, 0.06, 18).rotateZ(Math.PI / 2 - 0.25), { m: kit.T(h.x + h.w / 2 + 0.25, y + 0.5, h.z + 1.2), c: [0.95, 0.72, 0.42] });
    doors.push(kit.mark(h.x + h.w / 2 + 1.0, h.z));
  }

  // --- The place of assembly: stones in a ring, the hearths of the army ---
  const ASSEMBLY = [-0.8, -4.5];
  for (let i = 0; i < 14; i++) {
    const a = Math.PI * 0.15 + (i / 13) * Math.PI * 1.1;
    const x = ASSEMBLY[0] - Math.cos(a) * 5.2;
    const z = ASSEMBLY[1] - Math.sin(a) * 4.2;
    if (x > 4.5) continue;
    stone.add(kit.rockGeo(0.36, 0.55), { m: kit.T(x, gh(x, z) + 0.16, z, R.next() * 6.28, 1, 0, 0), c: [0.92, 0.88, 0.8], j: 0.15, uv: 1.2 });
  }
  const fires = [[-1.6, 9.5], [0.2, -14.5]];
  const fl = [];
  for (const [fx0, fz0] of fires) {
    const y = gh(fx0, fz0);
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * Math.PI * 2;
      kit.rock(rock, fx0 + Math.cos(a) * 0.6, fz0 + Math.sin(a) * 0.6, 0.17, { flat: 0.6 });
    }
    for (let i = 0; i < 5; i++) wood.add(new THREE.CylinderGeometry(0.05, 0.06, 0.9, 5), { m: kit.T(fx0, y + 0.08, fz0, i * 1.2, 1, 0, Math.PI / 2), c: [0.12, 0.09, 0.07] });
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2;
      const r = 0.15 + (i % 2) * 0.12;
      fl.push({ pos: [fx0 + Math.cos(a) * r, y + 0.12, fz0 + Math.sin(a) * r], w: 0.5 - r * 0.5, h: 0.95 - r, seed: i * 2.1 + fx0 });
    }
    fl.push({ pos: [fx0, y + 0.3, fz0], w: 1.8, h: 1.8, glow: true, seed: 5 + fz0 });
    kit.smoke(fx0, y + 1.2, fz0, { height: 9, width: 2.4, n: 14, grey: 0.62, alpha: 0.4 });
  }
  // jars of wine, a heap of firewood, a chariot by a hut
  for (const [x, z] of [[-3.0, 10.8], [-3.4, 11.3], [-2.6, 11.6], [-2.9, -3.0], [-3.2, -2.4]]) kit.jar(earth, x, z, 0.6, { kind: 'amphora', tilt: 0.2, tint: [0.72, 0.44, 0.3] });
  for (let i = 0; i < 10; i++) wood.add(new THREE.CylinderGeometry(0.07, 0.08, 1.6, 5), { m: kit.T(-3.4 + (i % 4) * 0.1, gh(-3.4, 19) + 0.08 + Math.floor(i / 4) * 0.13, 19 + (i % 3) * 0.2, 0.1 * i, 1, 0, Math.PI / 2), c: [0.4, 0.3, 0.2] });
  chariot(-2.6, 0.8, 0.4);
  chariot(-2.4, -21.5, -0.2);

  // --- The race: the turning post, a dry stump with two white stones (23.327-333), the dung ---
  {
    const y = gh(COURSE_X, POST_Z);
    wood.add(new THREE.CylinderGeometry(0.16, 0.22, 1.8, 7), { m: kit.T(COURSE_X, y + 0.9, POST_Z), c: [0.36, 0.3, 0.24] });
    for (const dx of [-0.9, 0.9]) kit.rock(stone, COURSE_X + dx, POST_Z, 0.32, { tint: [1.05, 1.05, 1.0] });
    // start line: a furrow scratched across the sand, and stakes at its ends
    earth.add(new THREE.BoxGeometry(4.2, 0.04, 0.18), { m: kit.T(COURSE_X, gh(COURSE_X, START_Z) + 0.03, START_Z), c: [0.36, 0.28, 0.2] });
    for (const dx of [-2.3, 2.3]) wood.add(new THREE.CylinderGeometry(0.05, 0.05, 1.1, 5), { m: kit.T(COURSE_X + dx, gh(COURSE_X + dx, START_Z) + 0.5, START_Z), c: [0.82, 0.7, 0.5] });
    // the dung of the bulls slaughtered for Patroclus, by the altar
    earth.add(new THREE.CircleGeometry(0.9, 12).rotateX(-Math.PI / 2), { m: kit.T(COURSE_X - 0.3, gh(COURSE_X, DUNG_Z) + 0.045, DUNG_Z), c: [0.2, 0.15, 0.08] });
    stone.add(new THREE.BoxGeometry(1.2, 0.9, 0.9), { m: kit.T(COURSE_X - 2.2, gh(COURSE_X - 2.2, DUNG_Z) + 0.45, DUNG_Z), c: [0.95, 0.92, 0.85] });
    // the prize: a silver mixing bowl on a stand at the finish (23.740-749)
    bronze.add(new THREE.SphereGeometry(0.32, 14, 8, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), { m: kit.T(COURSE_X - 2.8, gh(COURSE_X - 2.8, START_Z + 1) + 1.1, START_Z + 1), c: [0.88, 0.9, 0.95] });
    wood.add(new THREE.CylinderGeometry(0.06, 0.1, 0.8, 6), { m: kit.T(COURSE_X - 2.8, gh(COURSE_X - 2.8, START_Z + 1) + 0.4, START_Z + 1), c: [0.4, 0.3, 0.2] });
  }

  // --- The trench and the palisade (7.436-441), with the gate for the chariots ---
  // its leaves in two groups, standing open or shut and barred (setGateOpen); shut, it has a collider
  const openKit = createKit(api, 7436);
  const shutKit = createKit(api, 24446);
  const leavesOpen = openKit.batch(M.timber, { cast: true, name: 'gateOpen' });
  const leavesShut = shutKit.batch(M.timber, { cast: true, name: 'gateShut' });
  {
    // the rampart: a bank of earth along the near lip
    for (let x = -8.6; x <= 9.4; x += 1.2) {
      if (x > GATE_X0 - 0.6 && x < GATE_X1 + 0.6) continue;
      earth.add(kit.rbox(1.5, 0.9, 1.6, 0.25, 1.5), { m: kit.T(x, gh(x, PALISADE_Z) + 0.2, PALISADE_Z + 0.2, R.next() * 0.2), c: [0.5, 0.4, 0.28], j: 0.1 });
    }
    // the stakes, sharp, set close together
    for (let x = -8.6; x <= 9.4; x += 0.32) {
      if (x > GATE_X0 && x < GATE_X1) continue;
      const lean = -0.2 + (R.next() - 0.5) * 0.08;
      wood.add(new THREE.CylinderGeometry(0.02, 0.08, 2.2 + R.next() * 0.4, 5), { m: kit.T(x, gh(x, PALISADE_Z) + 1.5, PALISADE_Z, 0, 1, lean, 0), c: [0.42, 0.32, 0.22], j: 0.08 });
    }
    // the gate: two posts and a lintel, the leaves standing open
    for (const gx of [GATE_X0, GATE_X1]) wood.add(new THREE.BoxGeometry(0.34, 3.4, 0.34), { m: kit.T(gx, gh(gx, PALISADE_Z) + 1.7, PALISADE_Z), c: [0.36, 0.27, 0.18] });
    wood.add(new THREE.BoxGeometry(GATE_X1 - GATE_X0 + 0.6, 0.3, 0.38), { m: kit.T((GATE_X0 + GATE_X1) / 2, gh(GATE_X0, PALISADE_Z) + 3.3, PALISADE_Z), c: [0.34, 0.25, 0.17] });
    leavesOpen.add(new THREE.BoxGeometry(1.6, 2.6, 0.12), { m: kit.T(GATE_X0 + 0.2, gh(GATE_X0, PALISADE_Z) + 1.35, PALISADE_Z + 0.85, -1.25), c: [0.44, 0.33, 0.22] });
    leavesOpen.add(new THREE.BoxGeometry(1.6, 2.6, 0.12), { m: kit.T(GATE_X1 - 0.2, gh(GATE_X1, PALISADE_Z) + 1.35, PALISADE_Z + 0.85, 1.25), c: [0.44, 0.33, 0.22] });
    for (const s of [-1, 1]) {
      const gx = (GATE_X0 + GATE_X1) / 2 + s * 0.75;
      const gy = gh(gx, PALISADE_Z);
      for (let k = -2; k <= 2; k++) leavesShut.add(new THREE.BoxGeometry(0.28, 2.9, 0.1), { m: kit.T(gx + k * 0.29, gy + 1.5, PALISADE_Z), c: k % 2 ? [0.44, 0.33, 0.22] : [0.38, 0.28, 0.18] });
      for (const by of [0.8, 2.2]) leavesShut.add(new THREE.BoxGeometry(1.46, 0.16, 0.07), { m: kit.T(gx, gy + by, PALISADE_Z - 0.08), c: [0.3, 0.22, 0.14] });
    }
    // the bar Hermes pushes back (24.446-447)
    leavesShut.add(new THREE.BoxGeometry(2.9, 0.2, 0.16), { m: kit.T((GATE_X0 + GATE_X1) / 2, gh(GATE_X0, PALISADE_Z) + 1.5, PALISADE_Z + 0.14), c: [0.34, 0.25, 0.16] });
    shutKit.col(GATE_X0, gh(0, PALISADE_Z) - 0.5, PALISADE_Z - 0.4, GATE_X1, gh(0, PALISADE_Z) + 3, PALISADE_Z + 0.5);
    // the ditch: dark turned earth beyond the rampart, a causeway of packed earth at the gate
    kit.drape(earth, -8.6, TRENCH_Z - 1.6, 9.4, TRENCH_Z + 1.6, {
      step: 0.8,
      y: 0.04,
      c: (x) => (x > GATE_X0 && x < GATE_X1 ? [0.55, 0.45, 0.32] : [0.16, 0.12, 0.08]),
    });
    // stakes planted in the ditch (12.63-64)
    for (let x = -8.4; x <= 9.2; x += 0.9) {
      if (x > GATE_X0 - 0.2 && x < GATE_X1 + 0.2) continue;
      wood.add(new THREE.CylinderGeometry(0.01, 0.05, 1.0, 4), { m: kit.T(x + (R.next() - 0.5) * 0.4, gh(x, TRENCH_Z) + 0.35, TRENCH_Z + (R.next() - 0.5) * 1.6, 0, 1, (R.next() - 0.5) * 0.6, (R.next() - 0.5) * 0.6), c: [0.3, 0.22, 0.15] });
    }
    kit.col(-9, gh(0, PALISADE_Z) - 0.5, PALISADE_Z - 0.4, GATE_X0, gh(0, PALISADE_Z) + 3, PALISADE_Z + 0.5);
    kit.col(GATE_X1, gh(0, PALISADE_Z) - 0.5, PALISADE_Z - 0.4, 9.6, gh(0, PALISADE_Z) + 3, PALISADE_Z + 0.5);
  }

  // --- The plain beyond: Troy far off on its hill, the Trojans' watch-fires ---
  {
    const y = gh(0, -150);
    for (let k = -3; k <= 3; k++) {
      stone.add(kit.rbox(12, 9 + (k % 2) * 3, 8, 0.4, 4), { m: kit.T(k * 11, y + 6, -175 - Math.abs(k) * 4), c: [0.86, 0.8, 0.7] });
    }
    stone.add(kit.rbox(30, 14, 18, 0.6, 6), { m: kit.T(0, y + 14, -185), c: [0.82, 0.76, 0.66] });
  }

  // --- Grass, scrub and stones ---
  for (let i = 0; i < 60; i++) {
    const x = -8 + R.next() * 11;
    const z = 25 - R.next() * 48;
    if (Math.abs(x - COURSE_X) < 1.8) continue;
    if (Math.hypot(x - ASSEMBLY[0], z - ASSEMBLY[1]) < 4) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.35 + R.next() * 0.3, [0.95, 0.92, 0.8]);
  }
  for (let i = 0; i < 22; i++) kit.rock(rock, -8.8 + R.next() * 1.8, 25 - R.next() * 60, 0.25 + R.next() * 0.5);
  for (const [x, z, s] of [[-7.4, -11.5, 0.9], [-7.6, 22.5, 1.0], [-7.0, -2.4, 0.8]]) kit.tree(wood, leaf, 'olive', x, z, s);

  function chariot(x, z, ry) {
    const y = gh(x, z);
    wood.add(new THREE.BoxGeometry(1.0, 0.7, 0.9), { m: kit.T(x, y + 0.85, z, ry), c: [0.46, 0.34, 0.22] });
    for (const s of [-1, 1]) {
      const wx = x + Math.cos(ry) * 0.62 * s;
      const wz = z - Math.sin(ry) * 0.62 * s;
      wood.add(new THREE.TorusGeometry(0.45, 0.05, 6, 16).rotateY(Math.PI / 2 + ry), { m: kit.T(wx, y + 0.47, wz), c: [0.3, 0.22, 0.14] });
      bronze.add(new THREE.CylinderGeometry(0.06, 0.06, 0.14, 8).rotateZ(Math.PI / 2).rotateY(ry), { m: kit.T(wx, y + 0.47, wz), c: [0.9, 0.7, 0.4] });
    }
    wood.add(new THREE.CylinderGeometry(0.04, 0.05, 2.6, 5).rotateX(Math.PI / 2 - 0.2), { m: kit.T(x + Math.sin(ry) * 1.6, y + 0.65, z + Math.cos(ry) * 1.6, ry), c: [0.4, 0.3, 0.2] });
    kit.col(x - 0.8, y, z - 0.8, x + 0.8, y + 1.2, z + 0.8);
  }

  const group = kit.finish(new THREE.Group());
  group.add(ik.flames(fl));
  const gateOpen = openKit.finish(new THREE.Group());
  const gateShut = shutKit.finish(new THREE.Group());
  group.add(gateOpen, gateShut);
  const barGate = colliderSwitch(shutKit.colliders);
  function setGateOpen(open) {
    gateOpen.visible = !!open;
    gateShut.visible = !open;
    barGate(!open);
  }
  // Priam's wagon, by the hut, when they lay Hector on it
  const wagon = buildWagon(api, { x: WAGON[0], z: WAGON[1], ry: 0 });
  wagon.load(false);
  group.add(wagon.group);
  const ransom = () => {
    const c = api.ctx && api.ctx.story && api.ctx.story.chapter;
    return !!c && c.id === 'priam';
  };
  const bounds = { minX: -7.6, maxX: 8.4, minZ: -24.2, maxZ: 22 };
  const boundsRansom = { ...bounds, minZ: -38 }; // Priam comes from outside the gate
  const fxl = api.fireLights;
  const fireCol = new THREE.Color(1.0, 0.6, 0.3);
  const steady = api.quality === 'low';
  const dusky = () => {
    const tod = api.ctx && api.ctx.world && api.ctx.world.timeOfDay;
    return tod === 'dusk' || tod === 'nightfall' || tod === 'moonlit' || tod === 'night';
  };
  return {
    group,
    get bounds() {
      return ransom() ? boundsRansom : bounds;
    },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -90, maxZ: 26 },
    colliders: [...kit.colliders, ...shutKit.colliders, ...wagon.colliders],
    /** The gate of the camp: open (every chapter begins so), or shut and barred. */
    setGateOpen,
    /** Shows Priam's wagon by the hut, or takes it away. */
    setWagon: wagon.show,
    birds: { kind: 'gull', centre: [10, 0, 0], radius: 18, height: 14, n: 14 },
    ambient: { kind: 'motes', count: 160, box: [12, 3, 12], colour: [0.86, 0.76, 0.58], lit: 1, alpha: 0.5, swirl: 0.7, size: 0.05, rise: 0.02 },
    markers: {
      start: kit.mark(0.5, 8),
      assembly: kit.mark(ASSEMBLY[0], ASSEMBLY[1]),
      // between two ships, where Achilles sits by the grey sea (1.348-350); Thetis rises beyond
      shore: kit.mark(7.9, -1.3),
      sea: kit.mark(9.6, -1.3),
      orator: kit.mark(ASSEMBLY[0] - 3.2, ASSEMBLY[1] - 0.6),
      ships: ships.map((s) => kit.mark(s.x - 2.4, s.z)),
      huts: doors,
      // Thersites rails by the hearth nearest the ships.
      thersites: kit.mark(2.4, -2.5),
      trench: kit.mark(1.0, PALISADE_Z + 1.2),
      trenchLine: kit.mark(1.0, TRENCH_Z),
      gate: kit.mark((GATE_X0 + GATE_X1) / 2, PALISADE_Z),
      body: kit.mark(-3.6, PALISADE_Z + 2.6),
      bier: kit.mark(huts[1].x + huts[1].w / 2 + 2.2, huts[1].z - 2),
      trojans: kit.mark(1.0, -46),
      raceStart: kit.mark(COURSE_X, START_Z),
      post: kit.mark(COURSE_X, POST_Z),
      dung: kit.mark(COURSE_X - 0.3, DUNG_Z),
      prize: kit.mark(COURSE_X - 2.8, START_Z + 1),
      crowd: kit.mark(-3.0, 13),
      // outside the gate; Achilles by the fire before his hut; the wagon
      outside: kit.mark(1.0, -34),
      achilles: kit.mark(-3.0, 8.3),
      wagon: kit.mark(WAGON[0], WAGON[1]),
      wagonBed: kit.mark(WAGON[0], WAGON[1], WAGON_BED),
    },
    onShow() {
      setGateOpen(true);
      wagon.show(false);
      const [fx0, fz0] = fires[0];
      fxl[0].position.set(fx0, gh(fx0, fz0) + 0.9, fz0);
      fxl[0].color.copy(fireCol);
      fxl[0].distance = 14;
      fxl[0].decay = 2;
      const [fx1, fz1] = fires[1];
      fxl[1].position.set(fx1, gh(fx1, fz1) + 0.9, fz1);
      fxl[1].color.copy(fireCol);
      fxl[1].distance = 14;
      fxl[1].decay = 2;
    },
    update(dt, t) {
      const k = dusky() ? 14 : 4;
      fxl[0].intensity = steady ? k : k * ik.flicker(t, 1.1);
      fxl[1].intensity = steady ? k : k * ik.flicker(t, 2.9);
    },
  };
}
