/**
 * Priam's mule wagon (Il. 24.265-280, 24.322-325): four wheels, a wicker body, and two mules under
 * the yoke. It goes out loaded with the ransom (robes, gold, tripods and cauldrons, 24.228-235) and
 * comes home with Hector (24.587-590). Sets 'plain' and 'camp' place one; they show it only in the
 * chapter of the ransom.
 */
import { createKit, colliderSwitch } from './kit-coast.js';

/** m above the ground: the wagon's floor, where the ransom and then the body lie. */
export const WAGON_BED = 0.86;

/**
 * Builds the wagon at (x, z), the mules ahead of it along heading ry (0 = +Z).
 * Returns { group, colliders, show(on), load(on) }: load shows or takes off the ransom.
 */
export function buildWagon(api, { x, z, ry = 0 }) {
  const { THREE } = api;
  const kit = createKit(api, 24265);
  const goods = createKit(api, 24228);
  const { M, T } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'wagonWood' });
  const beast = kit.batch(M.clay, { cast: true, uv: 1.8, name: 'wagonMules' });
  const cloth = goods.batch(M.clay, { cast: true, uv: 1.4, name: 'ransomCloth' });
  const gold = goods.batch(M.bronze, { cast: true, name: 'ransomGold' });
  const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);

  // the floor, low wicker sides, the axles and four wheels
  wood.add(box(1.1, 0.08, 2.3), { m: T(0, WAGON_BED - 0.05, 0), c: [0.5, 0.38, 0.25] });
  for (const s of [-1, 1]) {
    wood.add(box(0.05, 0.14, 2.3), { m: T(s * 0.55, WAGON_BED + 0.05, 0), c: [0.56, 0.44, 0.28] });
    wood.add(box(1.1, 0.14, 0.05), { m: T(0, WAGON_BED + 0.05, s * 1.15), c: [0.56, 0.44, 0.28] });
    wood.add(new THREE.CylinderGeometry(0.05, 0.05, 1.5, 6).rotateZ(Math.PI / 2), { m: T(0, 0.45, s * 0.78), c: [0.34, 0.25, 0.16] });
    for (const w of [-1, 1]) {
      wood.add(new THREE.TorusGeometry(0.4, 0.05, 6, 16).rotateY(Math.PI / 2), { m: T(w * 0.7, 0.45, s * 0.78), c: [0.32, 0.23, 0.15] });
      for (let k = 0; k < 2; k++) wood.add(box(0.05, 0.78, 0.07), { m: T(w * 0.7, 0.45, s * 0.78, 0, 1, (k * Math.PI) / 2 + 0.3), c: [0.4, 0.3, 0.2] });
    }
  }
  // the pole and the yoke
  wood.add(new THREE.CylinderGeometry(0.04, 0.05, 2.2, 6).rotateX(Math.PI / 2 - 0.08), { m: T(0, 0.86, 2.2), c: [0.42, 0.31, 0.2] });
  wood.add(box(1.25, 0.08, 0.09), { m: T(0, 1.34, 3.0), c: [0.45, 0.33, 0.2] });

  // two mules, side by side
  for (const s of [-1, 1]) {
    const c = s < 0 ? [0.36, 0.29, 0.23] : [0.44, 0.35, 0.27];
    const dark = [0.2, 0.15, 0.12];
    const mx = s * 0.42;
    beast.add(new THREE.SphereGeometry(1, 12, 8).scale(0.3, 0.34, 0.8), { m: T(mx, 1.06, 2.55), c });
    beast.add(new THREE.CylinderGeometry(0.11, 0.18, 0.72, 8), { m: T(mx, 1.38, 3.34, 0, 1, 0.75), c });
    beast.add(box(0.17, 0.19, 0.48), { m: T(mx, 1.58, 3.7, 0, 1, 0.4), c });
    for (const e of [-1, 1]) {
      beast.add(new THREE.ConeGeometry(0.045, 0.3, 5), { m: T(mx + e * 0.07, 1.8, 3.5, 0, 1, -0.2, -e * 0.2), c: dark });
      for (const lz of [2.0, 3.05]) beast.add(new THREE.CylinderGeometry(0.055, 0.045, 0.9, 6), { m: T(mx + e * 0.15, 0.45, lz), c });
    }
    beast.add(new THREE.CylinderGeometry(0.03, 0.06, 0.6, 5), { m: T(mx, 0.9, 1.74, 0, 1, 0.2), c: dark });
  }

  // the ransom: folded robes and cloaks, a cauldron on its tripod, cups and talents of gold
  const fold = (fx, fy, fz, c) => cloth.add(kit.rbox(0.42, 0.12, 0.5, 0.05, 1), { m: T(fx, WAGON_BED + fy, fz, 0.1 * fx), c });
  fold(-0.25, 0.09, -0.75, [0.62, 0.2, 0.2]);
  fold(-0.25, 0.21, -0.75, [0.82, 0.76, 0.62]);
  fold(-0.25, 0.33, -0.74, [0.36, 0.2, 0.42]);
  fold(0.25, 0.09, -0.72, [0.84, 0.72, 0.4]);
  fold(0.25, 0.21, -0.74, [0.3, 0.36, 0.5]);
  gold.add(new THREE.SphereGeometry(0.28, 14, 8, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), { m: T(0.05, WAGON_BED + 0.5, 0.15), c: [0.95, 0.72, 0.4] });
  for (let k = 0; k < 3; k++) gold.add(new THREE.CylinderGeometry(0.018, 0.018, 0.44, 5), { m: T(0.05 + Math.cos(k * 2.1) * 0.2, WAGON_BED + 0.22, 0.15 + Math.sin(k * 2.1) * 0.2), c: [0.9, 0.7, 0.4] });
  for (let k = 0; k < 7; k++) gold.add(box(0.16, 0.05, 0.09), { m: T(-0.28 + (k % 3) * 0.2, WAGON_BED + 0.03 + Math.floor(k / 3) * 0.05, 0.78, 0.2 * k), c: [1.0, 0.82, 0.36] });

  const group = kit.finish(new THREE.Group());
  const load = goods.finish(new THREE.Group());
  group.add(load);
  group.name = 'muleWagon';
  group.position.set(x, kit.gh(x, z), z);
  group.rotation.y = ry;
  group.updateMatrix();
  group.updateMatrixWorld(true);

  // colliders are axis-aligned: one over the wagon, one over the team
  const box2 = (lz, half) => {
    const cx = x + Math.sin(ry) * lz;
    const cz = z + Math.cos(ry) * lz;
    const hx = Math.abs(Math.sin(ry)) * half + Math.abs(Math.cos(ry)) * 0.72;
    const hz = Math.abs(Math.cos(ry)) * half + Math.abs(Math.sin(ry)) * 0.72;
    const y = kit.gh(cx, cz);
    kit.col(cx - hx, y, cz - hz, cx + hx, y + 1.5, cz + hz);
  };
  box2(0, 1.2);
  box2(2.7, 1.2);
  const solid = colliderSwitch(kit.colliders);
  return {
    group,
    colliders: kit.colliders,
    show(on) {
      group.visible = !!on;
      solid(on);
    },
    load(on) {
      load.visible = !!on;
    },
  };
}
