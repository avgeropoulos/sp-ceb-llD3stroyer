/**
 * Set 'walls' (Il. 22): before the walls of Troy. The great wall of the city runs along the
 * player's left (−X), a battered socle of fitted limestone under a mudbrick upper course, with
 * towers; the Scaean gate stands in it, its two towers flanking the wooden doors (shut, 22.1-6:
 * the Trojans have fled inside), and the beech tree of Zeus by the gate (6.237). Along the foot
 * of the wall runs the wagon road (22.146), past the lookout and the wind-blown fig tree (22.145),
 * to the two springs of Scamander, one warm and steaming, one cold as snow, with their broad
 * stone washing-troughs (22.147-156).
 *
 * Hector waits at the gate (22.5-6, 22.92-97); Achilles comes up the road from the plain (+Z).
 * The chase runs down the road to the springs and back past the gate: three times.
 */
import { createKit, meadowMaterial } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';

const WALL_X = -6.4;
const GATE_Z = -6;
const FIG_Z = -22;
const SPRINGS_Z = -40;

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 2214);
  const ik = makeKit(api);
  const { M, R, gh } = kit;
  const wall = kit.batch(api.mats.wall, { cast: true, uv: 0.9, name: 'troyWall' });
  const brick = kit.batch(M.clay, { cast: true, uv: 1.6, name: 'troyBrick' });
  const wood = kit.batch(M.timber, { cast: true, name: 'troyWood' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'troyLeaves' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'troyRocks' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'troyGrass' });
  const bronze = kit.batch(M.bronze, { name: 'troyBronze' });
  const field = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'troyField' });
  const wet = kit.batch(M.wet, { name: 'troyWater' });

  // --- The ground: the wagon road worn pale along the wall, the meadow beyond ---
  kit.drape(field, -8.6, -64, 9.2, 32, {
    step: 1.3,
    y: 0.03,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.18, z * 0.18);
      const road = Math.max(0, 1 - Math.abs(x + 2.6) / 2.2);
      // the road is the path here; the wall's own side is the cliff's
      return kit.turf(x, z, [0.46 + 0.08 * n + 0.22 * road, 0.48 + 0.06 * n + 0.14 * road, 0.28 + 0.16 * road], { path: 0 });
    },
  });

  // --- The wall: a sloping socle of fitted stone, a mudbrick course on top, crenellations ---
  const base = (z) => Math.min(gh(WALL_X, z), gh(WALL_X + 1.5, z));
  const SOCLE_H = 5.6;
  const BRICK_H = 2.6;
  const segs = [];
  for (let z = 34; z > -64; z -= 4) {
    const zc = z - 2;
    if (Math.abs(zc - GATE_Z) < 4) continue; // the gate
    segs.push(zc);
    const y = base(zc);
    // the battered face leans back toward the city
    wall.add(kit.rbox(2.4, SOCLE_H, 4.05, 0.05, 1), { m: kit.T(WALL_X - 0.4, y + SOCLE_H / 2 - 0.3, zc, 0, 1, 0, -0.12), c: [0.93, 0.88, 0.78], j: 0.05 });
    brick.add(kit.rbox(1.9, BRICK_H, 4.05, 0.03, 1), { m: kit.T(WALL_X - 1.0, y + SOCLE_H + BRICK_H / 2 - 0.35, zc), c: [0.74, 0.6, 0.44], j: 0.05 });
    for (let k = 0; k < 2; k++) brick.add(kit.rbox(1.9, 0.7, 1.2, 0.03, 1), { m: kit.T(WALL_X - 1.0, y + SOCLE_H + BRICK_H + 0.0, zc - 1 + k * 2), c: [0.72, 0.58, 0.42] });
  }
  // the coursing: thin dark joints scored across the socle
  for (const zc of segs) {
    const y = base(zc);
    for (let r = 1; r < 6; r++) wall.add(new THREE.BoxGeometry(0.04, 0.04, 4.04), { m: kit.T(WALL_X + 0.82 - r * 0.135, y + r * 0.95 - 0.3, zc), c: [0.6, 0.56, 0.5] });
  }
  kit.col(WALL_X - 3, -5, -66, WALL_X + 0.9, 20, 36);
  // towers along the wall, every 16 m
  for (const tz of [26, 10, -22, -38, -54]) tower(tz, 4.2, SOCLE_H + BRICK_H + 3.2);

  // --- The Scaean gate: two towers and the double doors, shut ---
  {
    const y = base(GATE_Z);
    tower(GATE_Z + 3.4, 3.2, SOCLE_H + BRICK_H + 4.5);
    tower(GATE_Z - 3.4, 3.2, SOCLE_H + BRICK_H + 4.5);
    // lintel over the passage
    wall.add(kit.rbox(3.6, 2.2, 3.8, 0.05, 1), { m: kit.T(WALL_X - 0.6, y + SOCLE_H + 1.4, GATE_Z), c: [0.9, 0.85, 0.75] });
    brick.add(kit.rbox(3.0, BRICK_H, 3.8, 0.03, 1), { m: kit.T(WALL_X - 1.0, y + SOCLE_H + 3.6, GATE_Z), c: [0.74, 0.6, 0.44] });
    // the doors of planks with bronze bosses
    for (const s of [-1, 1]) {
      wood.add(kit.rbox(0.25, 4.6, 1.75, 0.02, 1), { m: kit.T(WALL_X + 0.1, y + 2.3, GATE_Z + s * 0.9), c: [0.42, 0.3, 0.2] });
      for (let r = 0; r < 4; r++) for (let c = 0; c < 2; c++) bronze.add(new THREE.SphereGeometry(0.07, 8, 6), { m: kit.T(WALL_X + 0.26, y + 0.8 + r * 1.1, GATE_Z + s * (0.45 + c * 0.8)), c: [0.95, 0.72, 0.4] });
    }
    // the threshold and the paving before it
    wall.add(new THREE.BoxGeometry(3, 0.2, 5), { m: kit.T(WALL_X + 1.4, y + 0.06, GATE_Z), c: [0.86, 0.82, 0.74] });
    kit.col(WALL_X - 3, y - 2, GATE_Z - 2.2, WALL_X + 0.4, y + 9, GATE_Z + 2.2);
    // the beech of Zeus by the gate (6.237, 9.354)
    kit.tree(wood, leaf, 'oak', WALL_X + 4.6, GATE_Z + 6.5, 0.7);
  }

  // --- The lookout (a rise by the road) and the wind-blown fig tree (22.145) ---
  kit.tree(wood, leaf, 'fig', WALL_X + 5.4, FIG_Z, 1.2);
  for (let i = 0; i < 8; i++) kit.rock(rock, WALL_X + 7 + R.next() * 3, FIG_Z - 3 + R.next() * 6, 0.4 + R.next() * 0.6);

  // --- The two springs and their stone troughs (22.147-156) ---
  const springs = [[WALL_X + 3.0, SPRINGS_Z + 1.8], [WALL_X + 3.0, SPRINGS_Z - 2.4]];
  for (const [sx, sz] of springs) {
    const y = gh(sx, sz);
    wall.add(kit.rbox(2.6, 0.55, 1.6, 0.05, 1), { m: kit.T(sx, y + 0.27, sz), c: [0.9, 0.86, 0.78] });
    wet.add(new THREE.BoxGeometry(2.2, 0.02, 1.2), { m: kit.T(sx, y + 0.5, sz), c: [0.35, 0.48, 0.5] });
    kit.col(sx - 1.3, y, sz - 0.8, sx + 1.3, y + 0.6, sz + 0.8);
  }
  kit.smoke(springs[0][0], gh(springs[0][0], springs[0][1]) + 0.6, springs[0][1], { height: 3.5, width: 1.6, n: 10, grey: 0.92, alpha: 0.35 });

  // --- Grass, scrub, the litter of the rout outside the gate ---
  for (let i = 0; i < 80; i++) {
    const x = -5 + R.next() * 14;
    const z = 32 - R.next() * 96;
    if (Math.abs(x + 2.6) < 1.6) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.35 + R.next() * 0.3, [0.95, 0.92, 0.78]);
  }
  for (let i = 0; i < 10; i++) {
    const x = -3 + R.next() * 9;
    const z = GATE_Z + 10 - R.next() * 22;
    const y = gh(x, z);
    if (i % 2) bronze.add(new THREE.CylinderGeometry(0.42, 0.42, 0.05, 14), { m: kit.T(x, y + 0.05, z, 0, 1, (R.next() - 0.5) * 0.3, 0.2), c: [0.75, 0.55, 0.32] });
    else wood.add(new THREE.CylinderGeometry(0.022, 0.026, 2.2, 5), { m: kit.T(x, y + 0.04, z, R.next() * 6.28, 1, 0, Math.PI / 2 - 0.04), c: [0.42, 0.32, 0.22] });
  }
  for (const [x, z, s] of [[7.4, 18, 0.8], [7.0, -12, 0.9], [7.6, -46, 0.8]]) kit.tree(wood, leaf, 'olive', x, z, s);

  function tower(z, w, h) {
    const y = base(z);
    wall.add(kit.rbox(w + 0.6, SOCLE_H + 0.4, w, 0.05, 1), { m: kit.T(WALL_X + 0.4, y + SOCLE_H / 2 - 0.2, z, 0, 1, 0, -0.08), c: [0.92, 0.87, 0.77] });
    brick.add(kit.rbox(w, h - SOCLE_H, w - 0.2, 0.03, 1), { m: kit.T(WALL_X + 0.2, y + SOCLE_H + (h - SOCLE_H) / 2 - 0.2, z), c: [0.76, 0.62, 0.45] });
    for (const [dx, dz] of [[-1, -1], [-1, 1], [1, -1], [1, 1]]) brick.add(kit.rbox(0.8, 0.8, 0.8, 0.02, 1), { m: kit.T(WALL_X + 0.2 + dx * (w / 2 - 0.4), y + h + 0.2, z + dz * (w / 2 - 0.5)), c: [0.74, 0.6, 0.43] });
    kit.col(WALL_X - w / 2, y - 2, z - w / 2, WALL_X + 0.4 + w / 2, y + h, z + w / 2);
  }

  const group = kit.finish(new THREE.Group());
  const roadX = WALL_X + 3.8;
  return {
    group,
    bounds: { minX: WALL_X + 1.2, maxX: 8.4, minZ: -52, maxZ: 30 },
    actorBounds: { minX: WALL_X + 1.0, maxX: 8.45, minZ: -62, maxZ: 34 },
    colliders: kit.colliders,
    ambient: { kind: 'motes', count: 150, box: [12, 3, 12], colour: [0.9, 0.82, 0.62], lit: 1, alpha: 0.5, swirl: 0.7, size: 0.05, rise: 0.02 },
    birds: { kind: 'gull', centre: [0, 0, -10], radius: 20, height: 22, n: 10 },
    markers: {
      start: kit.mark(2.4, 22),
      gate: kit.mark(WALL_X + 2.6, GATE_Z),
      hector: kit.mark(WALL_X + 3.4, GATE_Z + 1),
      fig: kit.mark(roadX, FIG_Z),
      springs: kit.mark(roadX, SPRINGS_Z),
      // the chase path along the road, from the gate down to the springs and back up (one lap)
      lap: [kit.mark(roadX, GATE_Z - 2), kit.mark(roadX + 0.4, FIG_Z), kit.mark(roadX + 1.2, SPRINGS_Z - 6), kit.mark(roadX + 4.2, SPRINGS_Z - 4), kit.mark(roadX + 4.4, FIG_Z + 2), kit.mark(roadX + 3.4, GATE_Z + 8), kit.mark(roadX + 0.8, GATE_Z + 4)],
      walls: [WALL_X, 0, 0],
      deiphobus: kit.mark(WALL_X + 3.2, GATE_Z - 3),
    },
  };
}
