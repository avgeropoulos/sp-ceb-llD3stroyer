/**
 * Set 'plain' (Il. 10, 11): the plain of Troy between the ships and the city. Trampled open
 * ground with the litter of battle (broken spears, shields, a wrecked chariot), tamarisk scrub,
 * the grave mound of Ilus with its stele (10.415, 11.166, 11.371), and far off toward −Z the
 * walls of Troy on their hill. At night the Trojans' watch-fires burn across the plain, "a
 * thousand fires" (8.553-563).
 *
 * The camp of the Thracians, just come to Troy, lies apart at the end of the line (10.434):
 * tents, chariots, the men asleep by their armour, each man's horses tethered by him, and the
 * white horses of Rhesus by his chariot (10.436-441). setThracians(on) shows or clears it (it is
 * gone by Book XI's dawn).
 */
import { createKit, meadowMaterial } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';
import { buildWagon } from './wagon.js';

const CAMP_Z = -46;

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 1011);
  const ik = makeKit(api);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'plainWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'plainEarth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'plainLeaves' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'plainRocks' });
  const stone = kit.batch(api.mats.wall, { cast: true, uv: 1.3, name: 'plainStone' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'plainGrass' });
  const bronze = kit.batch(M.bronze, { name: 'plainBronze' });
  const field = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'plainField' });

  kit.drape(field, -8.6, -70, 9.2, 24, {
    step: 1.5,
    y: 0.03,
    c: (x, y, z) => {
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.13, z * 0.13);
      const m = 0.5 + 0.5 * kit.N.noise2(x * 0.5 + 9, z * 0.5);
      return kit.turf(x, z, [0.46 + 0.1 * n + 0.04 * m, 0.44 + 0.08 * n, 0.27 + 0.05 * n]);
    },
  });

  // --- The litter of the fighting: spears, shields, helmets, a wrecked chariot ---
  for (let i = 0; i < 26; i++) {
    const x = -7 + R.next() * 15;
    const z = 18 - R.next() * 58;
    const y = gh(x, z);
    if (R.next() < 0.5) {
      wood.add(new THREE.CylinderGeometry(0.022, 0.026, 2.2 * (0.5 + R.next() * 0.5), 5), { m: kit.T(x, y + 0.04, z, R.next() * 6.28, 1, 0, Math.PI / 2 - 0.04), c: [0.42, 0.32, 0.22] });
    } else if (R.next() < 0.6) {
      bronze.add(new THREE.CylinderGeometry(0.44, 0.44, 0.05, 16), { m: kit.T(x, y + 0.04, z, 0, 1, (R.next() - 0.5) * 0.3, (R.next() - 0.5) * 0.3), c: [0.75, 0.55, 0.32] });
    } else {
      bronze.add(new THREE.SphereGeometry(0.15, 10, 6, 0, Math.PI * 2, 0, Math.PI / 2), { m: kit.T(x, y + 0.02, z, R.next() * 6.28, 1, 0.4, 0), c: [0.8, 0.6, 0.36] });
    }
  }
  wreck(4.6, -12, 0.7);
  wreck(-4.2, -30, -1.9);

  // --- The mound of Ilus, an ancient king (11.166, 11.371-372): a grassy tumulus with a stele ---
  const MOUND = [-4.6, 2.5];
  {
    const y = gh(MOUND[0], MOUND[1]);
    earth.add(new THREE.SphereGeometry(2.6, 18, 8, 0, Math.PI * 2, 0, Math.PI / 2).scale(1, 0.55, 1), { m: kit.T(MOUND[0], y - 0.05, MOUND[1]), c: [0.46, 0.44, 0.28], uv: 2 });
    stone.add(kit.rbox(0.42, 1.7, 0.16, 0.03, 1), { m: kit.T(MOUND[0], y + 2.0, MOUND[1], 0.3), c: [0.95, 0.92, 0.85] });
    kit.col(MOUND[0] - 2.2, y, MOUND[1] - 2.2, MOUND[0] + 2.2, y + 1.3, MOUND[1] + 2.2);
    for (let i = 0; i < 18; i++) {
      const a = R.next() * 6.28;
      const r = R.next() * 2.4;
      kit.tuft(grass, MOUND[0] + Math.cos(a) * r, MOUND[1] + Math.sin(a) * r, 0.5, 0.35, [0.9, 0.88, 0.7]);
    }
  }

  // --- Tamarisks and scrub; an oak by the road; stones ---
  for (const [x, z, s] of [[-6.6, -6, 0.8], [6.2, 9, 0.7], [-6.8, -22, 0.9], [6.9, -26, 0.75], [-1.2, 20, 0.7]]) kit.tree(wood, leaf, 'lotus', x, z, s, { tint: [0.6, 0.66, 0.5] });
  kit.tree(wood, leaf, 'oak', 6.4, -38, 0.85);
  for (let i = 0; i < 70; i++) {
    const x = -8 + R.next() * 16.5;
    const z = 22 - R.next() * 90;
    kit.tuft(grass, x, z, 0.5 + R.next() * 0.6, 0.3 + R.next() * 0.35, [0.95, 0.9, 0.72]);
  }
  for (let i = 0; i < 22; i++) kit.rock(rock, -8.8 + R.next() * 1.8, 22 - R.next() * 80, 0.25 + R.next() * 0.5);

  // --- Troy on its hill, far off ---
  {
    const y = gh(0, -160);
    stone.add(kit.rbox(60, 8, 40, 1, 8), { m: kit.T(-4, y + 2, -205), c: [0.7, 0.66, 0.52] });
    for (let k = -4; k <= 4; k++) stone.add(kit.rbox(9, 9 + (k % 2) * 3, 7, 0.4, 4), { m: kit.T(k * 8 - 4, y + 10, -190 - Math.abs(k) * 2), c: [0.86, 0.8, 0.7] });
    stone.add(kit.rbox(22, 12, 14, 0.6, 6), { m: kit.T(-4, y + 17, -200), c: [0.82, 0.76, 0.66] });
  }

  // --- The Trojans' watch-fires across the plain (shown at night) ---
  const watch = [];
  for (let i = 0; i < 26; i++) {
    const x = -40 + R.next() * 85;
    const z = -80 - R.next() * 90;
    const y = gh(Math.max(-8, Math.min(9, x)), z);
    watch.push({ pos: [x, y + 0.4, z], w: 2.2, h: 2.4, seed: i * 1.7 });
    watch.push({ pos: [x, y + 0.6, z], w: 6, h: 6, glow: true, seed: i * 1.7 + 0.5 });
  }

  // --- The Thracian camp (10.469-475), its own group ---
  const thr = createKit(api, 10469);
  const tWood = thr.batch(M.timber, { cast: true, name: 'thracWood' });
  const tCloth = thr.batch(M.clay, { cast: true, uv: 1.2, name: 'thracCloth' });
  const tBronze = thr.batch(M.bronze, { name: 'thracBronze' });
  const tBeast = thr.batch(M.clay, { cast: true, uv: 1.8, name: 'thracHorses' });
  const tents = [[-5.2, CAMP_Z + 2], [-4.6, CAMP_Z - 6], [5.6, CAMP_Z - 3], [5.2, CAMP_Z - 10]];
  for (const [x, z] of tents) {
    const y = gh(x, z);
    tCloth.add(new THREE.ConeGeometry(1.9, 2.6, 7, 1, true), { m: kit.T(x, y + 1.3, z, R.next()), c: [0.62, 0.46, 0.3], j: 0.1 });
    tWood.add(new THREE.CylinderGeometry(0.04, 0.04, 2.9, 5), { m: kit.T(x, y + 1.45, z), c: [0.35, 0.26, 0.18] });
    thr.col(x - 1.4, y, z - 1.4, x + 1.4, y + 2, z + 1.4);
  }
  // sleepers' places in three rows (the story lays the men there), armour stacked by each
  const sleepers = [];
  for (let i = 0; i < 6; i++) {
    const x = -2.4 + (i % 3) * 2.4;
    const z = CAMP_Z + 3 - Math.floor(i / 3) * 4.2;
    sleepers.push(kit.mark(x, z));
    const y = gh(x + 0.8, z);
    tBronze.add(new THREE.CylinderGeometry(0.4, 0.4, 0.05, 14), { m: kit.T(x + 0.85, y + 0.06, z + 0.2, 0, 1, 0.1, 0), c: [0.75, 0.55, 0.32] });
    tWood.add(new THREE.CylinderGeometry(0.02, 0.025, 2.1, 5), { m: kit.T(x + 0.9, y + 0.05, z - 0.3, 0.3, 1, 0, Math.PI / 2), c: [0.42, 0.32, 0.22] });
  }
  // the king's chariot, plated with gold and silver (10.438-439), and his white horses
  const RHESUS = [0.6, CAMP_Z - 10];
  const HORSES = [3.2, CAMP_Z - 11.5];
  {
    const y = gh(RHESUS[0] + 2, RHESUS[1]);
    tBronze.add(new THREE.BoxGeometry(1.0, 0.7, 0.9), { m: kit.T(RHESUS[0] + 2, y + 0.85, RHESUS[1] + 1.4, 0.3), c: [1.0, 0.85, 0.45] });
    for (const s of [-1, 1]) tWood.add(new THREE.TorusGeometry(0.45, 0.05, 6, 16).rotateY(Math.PI / 2 + 0.3), { m: kit.T(RHESUS[0] + 2 + 0.6 * s, y + 0.47, RHESUS[1] + 1.4 - 0.18 * s), c: [0.82, 0.82, 0.86] });
    // the tethered teams: the white pair, and the bays of the others
    horse(tBeast, HORSES[0], HORSES[1], 0.4, [0.94, 0.94, 0.9]);
    horse(tBeast, HORSES[0] + 1.1, HORSES[1] + 0.6, 0.2, [0.95, 0.95, 0.92]);
    horse(tBeast, -6.0, CAMP_Z - 2, 1.5, [0.38, 0.26, 0.16]);
    horse(tBeast, -6.6, CAMP_Z - 4, 1.4, [0.26, 0.18, 0.12]);
    horse(tBeast, 6.8, CAMP_Z + 1.5, -1.6, [0.44, 0.3, 0.18]);
  }
  const campFire = [0.6, CAMP_Z - 2.5];
  const campFl = [];
  {
    const y = gh(campFire[0], campFire[1]);
    for (let i = 0; i < 4; i++) campFl.push({ pos: [campFire[0] + Math.cos(i * 1.6) * 0.2, y + 0.1, campFire[1] + Math.sin(i * 1.6) * 0.2], w: 0.36, h: 0.55, seed: i * 3.1 });
    campFl.push({ pos: [campFire[0], y + 0.2, campFire[1]], w: 1.4, h: 1.4, glow: true, seed: 2 });
    for (let i = 0; i < 4; i++) tWood.add(new THREE.CylinderGeometry(0.05, 0.06, 0.8, 5), { m: kit.T(campFire[0], y + 0.07, campFire[1], i * 1.4, 1, 0, Math.PI / 2), c: [0.1, 0.08, 0.06] });
  }
  const thrGroup = thr.finish(new THREE.Group());
  thrGroup.name = 'thracianCamp';
  thrGroup.add(ik.flames(campFl));

  function wreck(x, z, ry) {
    const y = gh(x, z);
    wood.add(new THREE.BoxGeometry(1.0, 0.6, 0.9), { m: kit.T(x, y + 0.35, z, ry, 1, 0.5, 0.2), c: [0.4, 0.3, 0.2] });
    wood.add(new THREE.TorusGeometry(0.45, 0.05, 6, 16).rotateX(Math.PI / 2), { m: kit.T(x + 0.9, y + 0.06, z + 0.3, ry), c: [0.3, 0.22, 0.14] });
    wood.add(new THREE.TorusGeometry(0.45, 0.05, 6, 16).rotateY(Math.PI / 2 + ry), { m: kit.T(x - 0.7, y + 0.46, z - 0.2), c: [0.3, 0.22, 0.14] });
    wood.add(new THREE.CylinderGeometry(0.04, 0.05, 2.6, 5), { m: kit.T(x + 0.5, y + 0.1, z + 1.4, ry + 0.6, 1, 0, Math.PI / 2), c: [0.4, 0.3, 0.2] });
    kit.col(x - 0.7, y, z - 0.7, x + 0.7, y + 0.9, z + 0.7);
  }

  /** A horse standing tethered (simple blocks, like the kit's beasts). */
  function horse(b, x, z, ry, c) {
    const y = gh(x, z);
    const dark = [c[0] * 0.55, c[1] * 0.5, c[2] * 0.45];
    const T = (dx, dy, dz, rx = 0, rz = 0) => {
      const cx = Math.cos(ry);
      const sx = Math.sin(ry);
      return kit.T(x + dx * cx + dz * sx, y + dy, z - dx * sx + dz * cx, ry, 1, rx, rz);
    };
    b.add(new THREE.SphereGeometry(1, 12, 8).scale(0.95, 0.42, 0.36), { m: T(0, 1.32, 0), c });
    b.add(new THREE.CylinderGeometry(0.13, 0.22, 0.85, 8), { m: T(0.95, 1.7, 0, 0, -0.75), c });
    b.add(new THREE.BoxGeometry(0.55, 0.22, 0.2), { m: T(1.32, 1.98, 0, 0, -0.35), c });
    b.add(new THREE.BoxGeometry(0.5, 0.08, 0.06), { m: T(1.05, 2.08, 0, 0, -0.75), c: dark }); // mane
    for (const [lx, lz] of [[0.6, 0.2], [0.6, -0.2], [-0.6, 0.2], [-0.6, -0.2]]) b.add(new THREE.CylinderGeometry(0.06, 0.05, 1.05, 6), { m: T(lx, 0.55, lz), c });
    b.add(new THREE.CylinderGeometry(0.04, 0.08, 0.75, 6), { m: T(-1.0, 1.05, 0, 0, -0.35), c: dark });
    kit.col(x - 1.1, y, z - 1.1, x + 1.1, y + 1.8, z + 1.1);
  }

  // Priam's wagon with the ransom, stopped on the way to the ships (24.349-351)
  const wagon = buildWagon(api, { x: -3.6, z: -47.5, ry: 0.12 });

  const group = kit.finish(new THREE.Group());
  group.add(thrGroup, wagon.group);
  const watchMesh = ik.flames(watch);
  group.add(watchMesh);
  const allCols = kit.colliders;
  const campCols = thr.colliders;
  // The camp stands only in the night of Book X: by Book XI's dawn it is gone (and in Book XX too). world.setScene reads
  // `colliders` once per scene (the getter below), after the story has set the chapter.
  const wantCamp = () => {
    const c = api.ctx && api.ctx.story && api.ctx.story.chapter;
    return !c || c.id === 'dolon';
  };
  const withCamp = [...allCols, ...campCols];
  const wantWagon = () => {
    const c = api.ctx && api.ctx.story && api.ctx.story.chapter;
    return !!c && c.id === 'priam';
  };
  const withWagon = [...allCols, ...wagon.colliders];
  const fxl = api.fireLights;
  const fireCol = new THREE.Color(1.0, 0.55, 0.25);
  const steady = api.quality === 'low';
  let thracians = true;
  const night = () => {
    const tod = api.ctx && api.ctx.world && api.ctx.world.timeOfDay;
    return tod === 'nightfall' || tod === 'moonlit' || tod === 'night' || tod === 'dusk';
  };
  return {
    group,
    bounds: { minX: -7.6, maxX: 8.4, minZ: -60, maxZ: 22 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -110, maxZ: 26 },
    get colliders() {
      return wantCamp() ? withCamp : wantWagon() ? withWagon : allCols;
    },
    ambient: { kind: 'motes', count: 140, box: [12, 3, 12], colour: [0.86, 0.78, 0.6], lit: 1, alpha: 0.45, swirl: 0.7, size: 0.05, rise: 0.02 },
    markers: {
      start: kit.mark(0.5, 14),
      mound: kit.mark(MOUND[0] + 2.8, MOUND[1]),
      // where Odysseus and Diomedes lie among the dead, off the path (10.349-350)
      ambush: kit.mark(-2.2, -6),
      dolonFrom: kit.mark(1.2, -64),
      dolonTo: kit.mark(1.4, 20),
      dolonCaught: kit.mark(1.0, -2),
      thracians: kit.mark(0.6, CAMP_Z + 8),
      sleepers,
      rhesus: kit.mark(RHESUS[0], RHESUS[1]),
      horses: kit.mark(HORSES[0] - 0.4, HORSES[1] + 1.6),
      ships: kit.mark(0.8, 20),
      // Odysseus cut off: the ring the Trojans close from (11.411-420)
      ring: kit.mark(0.6, -16),
      trojans: kit.mark(0.6, -52),
      allies: kit.mark(0.6, 18),
      wagon: kit.mark(-3.6, -47.5),
      // where Hermes meets Priam, and the way he leads him to the ships (24.352-442)
      priam: kit.mark(0.6, -49),
      guide: [[2.2, -38], [-1.4, -29], [1.6, -18], [1.4, -9], [1.4, 1], [0.8, 16]].map(([x, z]) => kit.mark(x, z)),
    },
    onShow() {
      fxl[0].position.set(campFire[0], gh(campFire[0], campFire[1]) + 0.9, campFire[1]);
      fxl[0].color.copy(fireCol);
      fxl[0].distance = 14;
      fxl[0].decay = 2;
      thracians = wantCamp();
      thrGroup.visible = thracians;
      wagon.show(wantWagon());
    },
    update(dt, t) {
      const n = night();
      watchMesh.visible = n;
      fxl[0].intensity = thracians && n ? (steady ? 12 : 12 * ik.flicker(t, 1.3)) : 0;
    },
  };
}
