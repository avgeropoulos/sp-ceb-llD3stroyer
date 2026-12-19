/**
 * Set 'sirens' (STORY.md ch. 8; Od. 12.39–54, 12.158–200): the island of the Sirens, off the
 * ship's starboard (+X) side 45–90 m away. A flowery meadow (12.159: "in a meadow of flowers")
 * on a low island ringed with rocks; on the shore rock facing the ship sit the two Sirens in the
 * vase-painting form, birds with women's heads, and about them "a great heap of bones of men,
 * rotting, and shrivelled skin upon the bones" (12.45–46). Use with the 'ship' set.
 *
 * Draw calls: island, rocks, bones and skins, flowers, sirens = 5.
 */
import { createNoise } from '../../../core/noise.js';
import { createRng } from '../../../core/math.js';
import { makeKit, sstep } from './kit-indoor.js';

const CX = 70;
const CZ = -12;
const RX = 27;
const RZ = 20;
const PEAK = 7.5;
const ROCK = [45.5, -7.5]; // the Sirens' rock
const ROCK_TOP = 3.1;

export function build(api) {
  const { THREE, tex } = api;
  const kit = makeKit(api);
  const N = createNoise(1239);
  const R = createRng(12158);
  const sea = api.oceanY ?? -1.2;
  const group = new THREE.Group();

  const islandMat = kit.mat('sirenIsland', { map: tex.get('sand'), normalMap: tex.get('sandNormal'), roughness: 1 });
  const propMat = kit.mat('sirenProps', { roughness: 0.9 });
  const flowerMat = kit.mat('sirenFlowers', { roughness: 0.8 });
  const sirenMat = kit.mat('sirenBirds', { roughness: 0.75 });

  // Height of the island above the sea at (x, z) (negative: under water).
  const height = (x, z) => {
    const dx = (x - CX) / RX;
    const dz = (z - CZ) / RZ;
    const r = Math.hypot(dx, dz) * (1 + 0.12 * N.noise3(Math.atan2(dz, dx) * 2, 0, 0.5));
    const dome = PEAK * Math.pow(Math.max(0, 1 - r * r), 0.7) + 1.2 * N.noise3(x * 0.07, 0, z * 0.07);
    return dome - 2.2 * sstep(0.85, 1.15, r);
  };

  // --- The island: a radial mesh, meadow above, rocky and sandy at the shore ---
  {
    const NR = 34;
    const NA = 72;
    const pos = [];
    const uv = [];
    for (let j = 0; j <= NR; j++) {
      const rr = Math.pow(j / NR, 0.8) * 1.25;
      for (let i = 0; i <= NA; i++) {
        const a = (i / NA) * Math.PI * 2;
        const x = CX + Math.cos(a) * rr * RX;
        const z = CZ + Math.sin(a) * rr * RZ;
        pos.push(x, sea + height(x, z), z);
        uv.push(x / 3, z / 3);
      }
    }
    const idx = [];
    for (let j = 0; j < NR; j++) for (let i = 0; i < NA; i++) {
      const a = j * (NA + 1) + i;
      idx.push(a, a + 1, a + NA + 1, a + 1, a + NA + 2, a + NA + 1);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    const nrm = g.attributes.normal;
    const b = kit.bucket();
    b.add(g, {
      color: (x, y, z, i) => {
        const h = y - sea;
        const slope = 1 - nrm.getY(i);
        const meadow = sstep(0.6, 1.6, h) * (1 - sstep(0.25, 0.45, slope));
        const n = N.noise3(x * 0.3, 0, z * 0.3);
        // Speckles of flowers in the grass: white asphodel, yellow, crimson, violet.
        const f = R.next();
        let grass = [0.42 + 0.07 * n, 0.66 + 0.08 * n, 0.2];
        if (meadow > 0.5 && f < 0.18) grass = [[0.95, 0.92, 0.82], [0.95, 0.8, 0.25], [0.8, 0.2, 0.18], [0.6, 0.42, 0.75]][Math.floor(f * 22.2) % 4];
        const rock = [0.55, 0.52, 0.47];
        const sand = [0.78, 0.7, 0.55];
        const shore = sstep(1.0, 0.2, h);
        const base = rock.map((c, k) => c + (sand[k] - c) * shore * (1 - slope));
        return base.map((c, k) => c + (grass[k] - c) * meadow);
      },
      ao: (x, y) => 0.65 + 0.35 * sstep(sea, sea + 2, y),
    });
    group.add(b.mesh(islandMat, { name: 'sirenIsland', receive: true }));
  }

  // --- Rocks along the shore, and the Sirens' rock ---
  {
    const b = kit.bucket();
    const rock = (x, z, s, sy = 0.7, seed = 0) => {
      const y = Math.max(sea, sea + height(x, z));
      b.add(kit.stoneGeo(N, seed, 2), {
        pos: [x, y - s * 0.15, z], rot: [R.next() * 0.3, R.next() * 6, R.next() * 0.3], scl: [s, s * sy, s * (0.8 + R.next() * 0.4)],
        color: (px, py, pz) => { const t = 0.75 + 0.15 * N.noise3(px * 0.5, py * 0.5, pz * 0.5); return [t, t * 0.96, t * 0.9]; },
        ao: (px, py) => 0.55 + 0.45 * sstep(sea - 0.2, sea + s, py), uvScale: [s, s],
      });
    };
    for (let k = 0; k < 34; k++) {
      const a = R.next() * Math.PI * 2;
      const rr = 0.9 + R.next() * 0.2;
      const x = CX + Math.cos(a) * rr * RX;
      const z = CZ + Math.sin(a) * rr * RZ;
      rock(x, z, 1.2 + R.next() * 2.6, 0.5 + R.next() * 0.5, k);
    }
    // The Sirens' rock: a tall, flat-topped crag at the water's edge facing the ship.
    b.add(kit.stoneGeo(N, 99, 2), {
      pos: [ROCK[0], sea + 0.3, ROCK[1]], rot: [0, 0.5, 0], scl: [3.2, ROCK_TOP - sea - 0.25, 2.8],
      color: (px, py, pz) => { const t = 0.72 + 0.12 * N.noise3(px * 0.6, py * 0.6, pz * 0.6); return [t, t * 0.95, t * 0.88]; },
      ao: (px, py) => 0.5 + 0.5 * sstep(sea, ROCK_TOP, py), uvScale: [3, 3],
    });
    rock(ROCK[0] - 2.6, ROCK[1] + 2.4, 1.6, 0.6, 201);
    rock(ROCK[0] + 1.8, ROCK[1] - 3.2, 2.0, 0.8, 202);
    group.add(b.mesh(api.mats.rock, { name: 'sirenRocks', receive: true }));
  }

  // --- Bones and shrivelled skins heaped about the rock ---
  {
    const b = kit.bucket();
    const bone = [0.88, 0.84, 0.74];
    const heap = (x, z, n, rad) => {
      for (let k = 0; k < n; k++) {
        const a = R.next() * Math.PI * 2;
        const r = Math.sqrt(R.next()) * rad;
        const px = x + Math.cos(a) * r;
        const pz = z + Math.sin(a) * r;
        const y = sea + Math.max(0.15, height(px, pz)) + (rad - r) * 0.25;
        const kind = R.next();
        if (kind < 0.16) {
          b.add(new THREE.SphereGeometry(0.12, 7, 5), { pos: [px, y + 0.08, pz], scl: [1, 0.85, 1.15], color: bone, ao: 0.9 });
        } else if (kind < 0.3) {
          b.add(kit.lumpy(new THREE.SphereGeometry(1, 7, 5), N, 0.3, 3, k), { pos: [px, y + 0.05, pz], rot: [0, R.next() * 6, 0], scl: [0.5, 0.08, 0.35], color: [0.42, 0.3, 0.2], ao: 0.85 });
        } else {
          b.add(new THREE.CylinderGeometry(0.035, 0.03, 0.45 + R.next() * 0.35, 5), { pos: [px, y + 0.05, pz], rot: [Math.PI / 2 + (R.next() - 0.5) * 0.6, R.next() * 6, 0], color: bone.map((c) => c * (0.85 + R.next() * 0.15)), ao: 0.9 });
        }
      }
    };
    heap(ROCK[0] + 2.8, ROCK[1] + 1.5, 70, 2.4);
    heap(ROCK[0] + 1.5, ROCK[1] - 2.0, 50, 1.8);
    heap(ROCK[0] + 4.5, ROCK[1] + 5.0, 40, 1.6);
    heap(ROCK[0] + 5.5, ROCK[1] - 5.5, 35, 1.5);
    group.add(b.mesh(propMat, { name: 'sirenBones' }));
  }

  // --- Flowers: clumps of colour over the meadow ---
  {
    const g = kit.prep(new THREE.IcosahedronGeometry(1, 0), { color: [1, 1, 1], ao: 1 });
    const ms = [];
    const cs = [];
    const cols = [[0.97, 0.95, 0.88], [0.98, 0.82, 0.22], [0.85, 0.18, 0.15], [0.62, 0.4, 0.8], [0.98, 0.6, 0.7]];
    for (let k = 0; k < 700; k++) {
      const a = R.next() * Math.PI * 2;
      const r = Math.sqrt(R.next()) * 0.82;
      const x = CX + Math.cos(a) * r * RX;
      const z = CZ + Math.sin(a) * r * RZ;
      const h = height(x, z);
      if (h < 0.9) continue;
      ms.push(kit.mtx([x, sea + h + 0.08, z], [0, R.next() * 6, 0], [0.22 + R.next() * 0.2, 0.1, 0.22 + R.next() * 0.2]));
      cs.push(cols[Math.floor(R.next() * cols.length)]);
    }
    group.add(kit.instanced(g, flowerMat, ms, cs, { name: 'sirenFlowers' }));
  }

  // --- The Sirens: birds with women's heads, on the rock, turned toward the ship ---
  let sirens;
  const seats = [[ROCK[0] - 0.3, ROCK_TOP - 0.55, ROCK[1] - 0.8], [ROCK[0] + 0.2, ROCK_TOP - 0.5, ROCK[1] + 0.8]];
  {
    const b = kit.bucket();
    const feather = [0.28, 0.2, 0.15];
    const light = [0.75, 0.6, 0.42];
    const skin = [0.95, 0.78, 0.64];
    const hair = [0.12, 0.08, 0.06];
    // Body (facing −X: the head forward is −X).
    b.add(new THREE.SphereGeometry(1, 12, 9), { pos: [0, 0.75, 0], scl: [0.55, 0.42, 0.36], color: feather, ao: (x, y) => 0.6 + 0.4 * sstep(0.4, 1.1, y) });
    // Folded wings with pale coverts and dark pinions.
    for (const sz of [-1, 1]) {
      b.add(new THREE.SphereGeometry(1, 10, 7), { pos: [0.18, 0.86, sz * 0.27], rot: [sz * 0.15, 0, -0.3], scl: [0.68, 0.3, 0.1], color: (x, y) => (y > 0.9 ? light : feather), ao: 0.9 });
      // Legs and talons gripping the rock.
      b.add(new THREE.CylinderGeometry(0.03, 0.035, 0.42, 5), { pos: [-0.05, 0.25, sz * 0.14], color: [0.65, 0.5, 0.3], ao: 0.9 });
      for (let t = 0; t < 3; t++) b.add(new THREE.ConeGeometry(0.025, 0.16, 4).rotateZ(Math.PI / 2), { pos: [-0.12, 0.03, sz * 0.14 + (t - 1) * 0.05], color: [0.3, 0.25, 0.2], ao: 0.9 });
    }
    // Tail fan.
    b.add(new THREE.ConeGeometry(0.3, 0.7, 8).rotateZ(-Math.PI / 2 - 0.5), { pos: [0.75, 0.9, 0], scl: [1, 1, 0.35], color: (x) => (x > 0.95 ? light : feather), ao: 0.9 });
    // Neck and the woman's head: face, hair bound with a red fillet, long locks behind.
    b.add(new THREE.CylinderGeometry(0.08, 0.11, 0.42, 8), { pos: [-0.44, 1.12, 0], rot: [0, 0, -0.3], color: skin, ao: 0.9 });
    b.add(new THREE.SphereGeometry(0.16, 12, 10), { pos: [-0.52, 1.32, 0], scl: [1, 1.15, 0.9], color: skin, ao: 1 });
    b.add(new THREE.SphereGeometry(0.17, 10, 8, 0, Math.PI * 2, 0, Math.PI * 0.55), { pos: [-0.5, 1.35, 0], rot: [0, 0, 0.35], color: hair, ao: 0.95 });
    b.add(new THREE.TorusGeometry(0.155, 0.018, 5, 16), { pos: [-0.5, 1.4, 0], rot: [Math.PI / 2, 0.25, 0], color: [0.72, 0.15, 0.1], ao: 1 });
    b.add(new THREE.BoxGeometry(0.1, 0.42, 0.26), { pos: [-0.38, 1.18, 0], rot: [0, 0, 0.3], color: hair, ao: 0.9 });
    // Eyes and lips, so the face reads at a distance.
    for (const sz of [-1, 1]) b.add(new THREE.SphereGeometry(0.022, 5, 4), { pos: [-0.66, 1.35, sz * 0.055], color: [0.05, 0.04, 0.04], ao: 1 });
    b.add(new THREE.SphereGeometry(0.03, 5, 4), { pos: [-0.67, 1.24, 0], scl: [0.6, 0.5, 1.4], color: [0.7, 0.25, 0.22], ao: 1 });
    const g = b.geometry();
    sirens = new THREE.InstancedMesh(g, sirenMat, 2);
    sirens.name = 'sirens';
    sirens.castShadow = true;
    sirens.frustumCulled = false;
    group.add(sirens);
  }
  const _m = new THREE.Matrix4();
  const _q = new THREE.Quaternion();
  const _e = new THREE.Euler();
  const _p = new THREE.Vector3();
  const SCALE = 2.2;
  const _s = new THREE.Vector3(SCALE, SCALE, SCALE);
  // The ship is at the origin: they face it (their head is local −X).
  let watch = [0, 0, 0];
  function pose(t) {
    for (let i = 0; i < 2; i++) {
      const [x, y, z] = seats[i];
      const yaw = Math.atan2(watch[2] - z, x - watch[0]);
      const sway = 0.05 * Math.sin(t * 1.3 + i * 2.1);
      _e.set(sway * 0.5, yaw + 0.08 * Math.sin(t * 0.7 + i), sway, 'YXZ');
      _q.setFromEuler(_e);
      _p.set(x, y + 0.02 * Math.sin(t * 2.6 + i), z);
      _m.compose(_p, _q, _s);
      sirens.setMatrixAt(i, _m);
    }
    sirens.instanceMatrix.needsUpdate = true;
  }
  pose(0);
  sirens.computeBoundingSphere();

  return {
    group,
    ground: () => null,
    // 12.168–169: "the wind ceased, and there was a windless calm, and a god lulled the waves".
    // Glassy, inky violet water without a whitecap, and no bird in the sky: an ominous absence
    // (false overrides the ship's gulls).
    sea: { shallow: [0.05, 0.035, 0.09], deep: [0.01, 0.004, 0.03], chop: 0.11, whitecap: 0, env: 0.6 },
    birds: false,
    markers: {
      sirens: [ROCK[0] - 0.2, ROCK_TOP + 1.3 * SCALE, ROCK[1]],
      sirenA: [seats[0][0], seats[0][1] + 1.3 * SCALE, seats[0][2]],
      sirenB: [seats[1][0], seats[1][1] + 1.3 * SCALE, seats[1][2]],
      island: [CX, sea + PEAK, CZ],
    },
    /** Turns the Sirens' heads toward a point (default: the ship at the origin). */
    watch(p) {
      watch = p || [0, 0, 0];
    },
    update(dt, t) {
      pose(t);
    },
  };
}
