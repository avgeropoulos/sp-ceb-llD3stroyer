/**
 * Set 'cave' (STORY.md ch. 3; Od. 9.181–470): the cave of Polyphemus. A rough rock cavern about
 * 21 m wide, 32 m long and 9 m high under a lumpy roof; a floor of trodden earth and dung; the
 * mouth at the −Z end shut by a boulder "that two-and-twenty wagons could not lift" (9.241),
 * which openDoor(f) rolls aside. A hearth near the middle, the giant's olive-wood club "as big
 * as the mast of a ship" (9.319) lying by the pens, the stake cut from it with its point in the
 * fire, wattle pens of lambs and kids on the right, the fold of ewes and rams on the left, and
 * at the back left wicker racks of cheeses, with pails and bowls of whey (9.219–223).
 *
 * Draw calls: rock (shell + hearth stones), boulder, floor, wood, stake, ewes, rams, cheeses,
 * flames, daylight = 10.
 */
import { createNoise } from '../../../core/noise.js';
import { createRng } from '../../../core/math.js';
import { makeKit, sstep } from './kit-indoor.js';

// Shell: a dome whose plan is a superellipse (exponent PLAN_N) of half-axes RX × RZ, RY high.
const RX = 10.5;
const RZ = 16;
const RY = 9;
const PLAN_N = 4;
// The mouth (−Z end): an arch MOUTH_W wide and MOUTH_H high, pushed out into a short passage.
const MOUTH_HW = 2.7;
const MOUTH_H = 4.6;
const HEARTH = [0, 1.5];
const STONE_SHUT = [0, 2.45, -15.7];
const STONE_OPEN = [5.2, 2.45, -14.4];
const STONE_R = [3.3, 2.75, 1.6];

function planRadius(c, s) {
  return 1 / Math.pow(Math.pow(Math.abs(c) / RX, PLAN_N) + Math.pow(Math.abs(s) / RZ, PLAN_N), 1 / PLAN_N);
}

export function build(api) {
  const { THREE, tex } = api;
  const kit = makeKit(api);
  const N = createNoise(9241);
  const R = createRng(9319);
  const group = new THREE.Group();

  // --- Materials ---
  const rockMat = kit.mat('caveRock', { map: tex.get('cliffStrata'), normalMap: tex.get('cliffNormal'), roughness: 0.95 }, { aoDirect: 0.55 });
  rockMat.normalScale.set(1.4, 1.4);
  const floorMat = kit.mat('caveFloor', { map: tex.get('dirt'), normalMap: tex.get('dirtNormal'), roughness: 1 });
  const woodMat = kit.mat('caveWood', { map: kit.woodTex('#7d6446', '#3f2c1a', '#a08560', { repeat: [1, 1] }), roughness: 0.85 });
  const woolMat = kit.mat('caveWool', { roughness: 1 });
  const cheeseMat = kit.mat('caveCheese', { roughness: 0.75 });
  const dayMat = kit.glowMat(new THREE.Color(1.0, 0.93, 0.8).multiplyScalar(1.6));

  // --- Rock shell ---
  {
    const NA = 128;
    const NT = 36;
    const T_MAX = Math.PI / 2 + 0.1;
    const pos = new Float32Array((NA + 1) * (NT + 1) * 3);
    for (let j = 0; j <= NT; j++) {
      const th = (j / NT) * T_MAX;
      for (let i = 0; i <= NA; i++) {
        const az = ((i % NA) / NA) * Math.PI * 2;
        const c = Math.cos(az);
        const s = Math.sin(az);
        const rh = planRadius(c, s);
        let x = c * rh * Math.sin(th);
        let z = s * rh * Math.sin(th);
        let y = RY * Math.cos(th);
        // Lumps: big bulges, ridged folds, flowstone draperies (stretched upright), fine knobs.
        const big = N.noise3(x * 0.11, y * 0.13, z * 0.11);
        const fold = 1 - Math.abs(N.noise3(x * 0.26 + 5, y * 0.2, z * 0.26));
        const drape = N.noise3(x * 0.7, y * 0.07 + 9, z * 0.7);
        const fine = N.noise3(x * 1.2, y * 1.2 + 3, z * 1.2);
        let d = big * 1.4 + (fold * fold - 0.45) * 1.1 + drape * 0.35 * sstep(1, 5, y) + fine * 0.14;
        if (y < 0.6) d = d * 0.5 - 0.2; // the foot of the walls: rubble skirt under the floor edge
        const len = Math.hypot(x, y * 0.6, z) || 1;
        x -= (x / len) * d;
        z -= (z / len) * d;
        y -= (y / Math.max(len, 1)) * d * 0.7;
        // The mouth: an arch at the −Z end, pushed out into a passage.
        if (z < -9) {
          const e = (x / MOUTH_HW) ** 2 + (Math.max(y, 0) / MOUTH_H) ** 2;
          if (e < 1.25) {
            const k = sstep(1.25, 0.75, e);
            z -= 6.5 * k;
            if (y < 0) y = -0.3;
          }
        }
        const o = j * (NA + 1) + i;
        pos[o * 3] = x;
        pos[o * 3 + 1] = y;
        pos[o * 3 + 2] = z;
      }
    }
    const idx = [];
    for (let j = 0; j < NT; j++) {
      for (let i = 0; i < NA; i++) {
        const a = j * (NA + 1) + i;
        const b = a + 1;
        const c2 = a + NA + 1;
        const d2 = c2 + 1;
        // Wound so the front faces look inward.
        idx.push(a, c2, b, b, c2, d2);
      }
    }
    const full = new THREE.BufferGeometry();
    full.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    full.setIndex(idx);
    full.computeVertexNormals();
    // The seam column (i = NA) repeats i = 0: give both the same normal.
    const nrm = full.attributes.normal;
    for (let j = 0; j <= NT; j++) {
      const a = j * (NA + 1);
      const b = a + NA;
      const nx = nrm.getX(a) + nrm.getX(b), ny = nrm.getY(a) + nrm.getY(b), nz = nrm.getZ(a) + nrm.getZ(b);
      const l = Math.hypot(nx, ny, nz) || 1;
      nrm.setXYZ(a, nx / l, ny / l, nz / l);
      nrm.setXYZ(b, nx / l, ny / l, nz / l);
    }
    // Two pieces for texturing: the roof mapped from above, the walls wrapped round.
    const JS = 12;
    const piece = (j0, j1, roof) => {
      const nv = (j1 - j0 + 1) * (NA + 1);
      const p2 = new Float32Array(nv * 3);
      const n2 = new Float32Array(nv * 3);
      const uv = new Float32Array(nv * 2);
      for (let j = j0; j <= j1; j++) {
        for (let i = 0; i <= NA; i++) {
          const src = j * (NA + 1) + i;
          const dst = (j - j0) * (NA + 1) + i;
          for (let k = 0; k < 3; k++) {
            p2[dst * 3 + k] = pos[src * 3 + k];
            n2[dst * 3 + k] = nrm.array[src * 3 + k];
          }
          if (roof) {
            uv[dst * 2] = pos[src * 3] / 3.4;
            uv[dst * 2 + 1] = pos[src * 3 + 2] / 3.4;
          } else {
            uv[dst * 2] = ((i / NA) * 86) / 3.4;
            uv[dst * 2 + 1] = pos[src * 3 + 1] / 3.4;
          }
        }
      }
      const ix = [];
      for (let j = 0; j < j1 - j0; j++) {
        for (let i = 0; i < NA; i++) {
          const a = j * (NA + 1) + i;
          ix.push(a, a + NA + 1, a + 1, a + 1, a + NA + 1, a + NA + 2);
        }
      }
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.BufferAttribute(p2, 3));
      g.setAttribute('normal', new THREE.BufferAttribute(n2, 3));
      g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
      g.setIndex(ix);
      return g;
    };
    const shellCol = (x, y, z) => {
      const n = N.noise3(x * 0.2, y * 0.25, z * 0.2);
      const streak = N.noise3(x * 0.9, y * 0.05, z * 0.9);
      // Soot over the hearth, damp dark streaks, warm grey limestone.
      const soot = 1 - 0.6 * sstep(9, 2, Math.hypot(x - HEARTH[0], z - HEARTH[1])) * sstep(4, 8, y);
      const t = (0.5 + 0.1 * n - 0.08 * Math.max(0, streak)) * soot;
      return [t * 1.0, t * 0.95, t * 0.9];
    };
    const shellAo = (x, y, z) => {
      const fold = 1 - Math.abs(N.noise3(x * 0.26 + 5, y * 0.2, z * 0.26));
      return Math.min(1, 0.4 + 0.3 * sstep(0, 3, y) + 0.4 * fold * fold);
    };
    const shell = kit.bucket();
    shell.add(piece(0, JS, true), { color: shellCol, ao: shellAo });
    shell.add(piece(JS, NT, false), { color: shellCol, ao: shellAo });
    // Hearth ring stones and the giant's seat (a great flat stone), on the same material.
    const ringN = 14;
    for (let i = 0; i < ringN; i++) {
      const a = (i / ringN) * Math.PI * 2;
      const r = 1.05;
      shell.add(kit.stoneGeo(N, i * 3.1), {
        pos: [HEARTH[0] + Math.cos(a) * r, 0.12, HEARTH[1] + Math.sin(a) * r],
        rot: [R.next(), a, R.next()],
        scl: [0.24, 0.2, 0.3],
        color: [0.36, 0.33, 0.3],
        ao: (x, y) => 0.6 + 0.4 * sstep(0, 0.3, y),
      });
    }
    shell.add(kit.stoneGeo(N, 77), { pos: [-3.1, 0.18, 0.6], rot: [0, 0.4, 0], scl: [1.1, 0.42, 0.8], color: [0.45, 0.41, 0.37], ao: (x, y) => 0.55 + 0.45 * sstep(0, 0.5, y) });
    // Fallen rocks at the foot of the walls.
    for (let i = 0; i < 26; i++) {
      const az = R.next() * Math.PI * 2;
      const c = Math.cos(az);
      const s = Math.sin(az);
      if (s < -0.85) continue; // keep the mouth clear
      const rh = planRadius(c, s) - 1.2 - R.next() * 0.6;
      const sz = 0.35 + R.next() * 0.7;
      shell.add(kit.stoneGeo(N, i * 7.7), {
        pos: [c * rh, sz * 0.2, s * rh],
        rot: [R.next(), R.next() * 6, R.next()],
        scl: [sz * 1.2, sz * 0.7, sz],
        color: [0.6, 0.54, 0.47],
        ao: (x, y) => 0.5 + 0.5 * sstep(0, sz, y),
      });
    }
    group.add(shell.mesh(rockMat, { name: 'caveShell' }));
  }

  // --- Floor: trodden earth and dung, a paler path from the mouth to the hearth ---
  {
    const g = new THREE.PlaneGeometry(26, 44, 52, 88).rotateX(-Math.PI / 2);
    g.translate(0, 0, -3);
    const pa = g.attributes.position;
    const uvA = g.attributes.uv;
    for (let i = 0; i < pa.count; i++) {
      const x = pa.getX(i);
      const z = pa.getZ(i);
      pa.setY(i, 0.04 * N.noise3(x * 0.6, 0, z * 0.6) - 0.02);
      uvA.setXY(i, x / 2.6, z / 2.6);
    }
    g.computeVertexNormals();
    const b = kit.bucket();
    b.add(g, {
      color: (x, y, z) => {
        const dung = sstep(0.05, 0.5, N.noise3(x * 0.35 + 11, 1, z * 0.35));
        const pens = sstep(3.8, 5.5, Math.abs(x)) * 0.5;
        const path = sstep(2.8, 0.6, Math.abs(x - 0.0)) * sstep(-16, -6, -z - 0) * 0.15;
        const ash = sstep(2.2, 1.0, Math.hypot(x - HEARTH[0], z - HEARTH[1]));
        let r = 0.62 + path, gg = 0.53 + path, bb = 0.42 + path * 0.8;
        const k = 1 - 0.45 * Math.max(dung, pens);
        r *= k; gg *= k * 0.97; bb *= k * 0.9;
        return [r * (1 - ash * 0.5), gg * (1 - ash * 0.5), bb * (1 - ash * 0.45)];
      },
      ao: (x, y, z) => {
        // Darker toward the walls.
        const c = Math.hypot(x / RX, z / RZ);
        return 0.55 + 0.45 * sstep(1.0, 0.6, c);
      },
    });
    group.add(b.mesh(floorMat, { name: 'caveFloor' }));
  }

  // --- Wood: pens, fold, racks, pails, the club, the hearth logs ---
  const club = { a: [3.75, 0.24, -7.2], b: [3.55, 0.17, 2.2] };
  const stakeA = [0.35, 0.22, 1.5]; // the point, in the embers
  const stakeB = [1.95, 0.08, 2.25];
  {
    const b = kit.bucket();
    const woodCol = (t) => [0.75 * t, 0.62 * t, 0.48 * t];
    const post = (x, z, h = 1.25) => b.add(new THREE.CylinderGeometry(0.06, 0.075, h, 6), {
      pos: [x, h / 2 - 0.05, z], rot: [R.next() * 0.06, R.next() * 3, R.next() * 0.06], color: woodCol(0.75), ao: (px, y) => 0.6 + 0.4 * sstep(0, 0.6, y),
    });
    // A wattle hurdle between two points: woven rods as a thin slab with horizontal grain.
    const hurdle = (x0, z0, x1, z1, h = 1.05) => {
      const len = Math.hypot(x1 - x0, z1 - z0);
      const rods = Math.round(h / 0.12);
      const ang = -Math.atan2(z1 - z0, x1 - x0);
      for (let k = 0; k < rods; k++) {
        const g = new THREE.CylinderGeometry(0.028, 0.028, len, 5, Math.ceil(len / 0.2)).rotateZ(Math.PI / 2);
        const pa = g.attributes.position;
        for (let i = 0; i < pa.count; i++) pa.setZ(i, pa.getZ(i) + 0.04 * Math.sin((pa.getX(i) / 0.4) * Math.PI + k * Math.PI));
        g.computeVertexNormals();
        const t = 0.7 + 0.25 * R.next();
        b.add(g, {
          pos: [(x0 + x1) / 2, 0.1 + k * 0.12, (z0 + z1) / 2], rot: [0, ang, 0],
          color: [0.62 * t, 0.52 * t, 0.38 * t], ao: 0.55 + 0.45 * sstep(0, 0.9, k * 0.12), uvScale: [len, 0.2],
        });
      }
      const n = Math.max(2, Math.round(len / 1.6));
      for (let i = 0; i <= n; i++) post(x0 + ((x1 - x0) * i) / n, z0 + ((z1 - z0) * i) / n);
    };
    // Right: three pens of lambs and kids (the firstlings, the middlings, the newborn; 9.221).
    hurdle(4.4, -9.2, 4.4, 7.2);
    for (const z of [-9.2, -3.4, 2.2, 7.2]) hurdle(4.4, z, 9.6, z);
    // Left front: the fold of the ewes and rams.
    hurdle(-4.4, -12.2, -4.4, -2.8);
    hurdle(-4.4, -2.8, -9.6, -2.8);
    hurdle(-4.4, -12.2, -8.6, -12.2);
    // Racks of cheeses at the back left: posts and three wicker shelves each.
    for (const rz of [4.2, 7.4]) {
      for (const [dx, dz] of [[0, 0], [1.1, 0], [0, 2.6], [1.1, 2.6]]) post(-9.4 + dx, rz + dz, 2.1);
      for (const sh of [0.55, 1.15, 1.75]) {
        const g = new THREE.BoxGeometry(1.2, 0.05, 2.7);
        b.add(g, { pos: [-8.85, sh, rz + 1.3], color: woodCol(0.95), ao: 0.8, uvScale: [6, 1] });
      }
    }
    // Pails and bowls of whey (the whey drawn as pale discs).
    const vesselAt = (x, z, kind) => {
      const prof = kind === 'pail'
        ? [[0.0, 0], [0.2, 0], [0.22, 0.05], [0.25, 0.42], [0.22, 0.42], [0.2, 0.06], [0, 0.06]]
        : [[0.0, 0], [0.12, 0], [0.26, 0.1], [0.33, 0.2], [0.3, 0.2], [0.22, 0.12], [0, 0.06]];
      b.add(kit.vessel(prof), { pos: [x, 0, z], color: woodCol(0.8), ao: (px, y) => 0.6 + 0.4 * sstep(0, 0.3, y) });
      const top = kind === 'pail' ? 0.36 : 0.16;
      const rr = kind === 'pail' ? 0.22 : 0.27;
      b.add(new THREE.CircleGeometry(rr, 12).rotateX(-Math.PI / 2), { pos: [x, top, z], color: [1.15, 1.12, 1.0], ao: 1 });
    };
    vesselAt(-7.6, 3.6, 'pail');
    vesselAt(-7.1, 4.3, 'bowl');
    vesselAt(-7.7, 6.8, 'pail');
    vesselAt(-7.0, 10.6, 'bowl');
    vesselAt(-7.8, 11.1, 'pail');
    vesselAt(-2.2, -0.6, 'pail');
    vesselAt(-2.0, 1.6, 'bowl');
    // The club: a whole green olive trunk, thick at the butt, with stubs of lopped branches.
    {
      const A = new THREE.Vector3(...club.a);
      const B = new THREE.Vector3(...club.b);
      const len = A.distanceTo(B);
      const g = new THREE.CylinderGeometry(0.17, 0.3, len, 10, 8);
      const pa = g.attributes.position;
      for (let i = 0; i < pa.count; i++) {
        const y = pa.getY(i);
        const k = 1 + 0.12 * N.noise3(pa.getX(i) * 3, y * 0.9, pa.getZ(i) * 3);
        pa.setXYZ(i, pa.getX(i) * k, y, pa.getZ(i) * k);
      }
      g.computeVertexNormals();
      const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), B.clone().sub(A).normalize());
      const m = new THREE.Matrix4().compose(A.clone().add(B).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1));
      b.add(g, { matrix: m, color: [0.62, 0.58, 0.46], ao: (x, y) => 0.6 + 0.4 * sstep(0, 0.45, y), uvScale: [2, len / 1.5] });
      for (let i = 0; i < 5; i++) {
        const t = 0.15 + i * 0.17;
        const p = A.clone().lerp(B, t);
        b.add(new THREE.CylinderGeometry(0.05, 0.07, 0.4, 5), {
          pos: [p.x + (i % 2 ? -0.18 : 0.18), p.y + 0.12, p.z], rot: [0.3, 0, i % 2 ? 1.1 : -1.1], color: [0.6, 0.55, 0.42], ao: 0.8,
        });
      }
    }
    // Logs in the hearth.
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * Math.PI * 2 + 0.3;
      b.add(new THREE.CylinderGeometry(0.07, 0.09, 1.2, 6), {
        pos: [HEARTH[0] + Math.cos(a) * 0.4, 0.14, HEARTH[1] + Math.sin(a) * 0.4], rot: [0, -a, Math.PI / 2 - 0.2],
        color: (x, y) => (y < 0.18 ? [0.15, 0.1, 0.08] : [0.35, 0.25, 0.18]), ao: 0.7,
      });
    }
    group.add(b.mesh(woodMat, { name: 'caveWood' }));
  }

  // --- The stake: a fathom of the club, sharpened, its point in the fire (9.319–328) ---
  let stake;
  {
    const A = new THREE.Vector3(...stakeA);
    const B = new THREE.Vector3(...stakeB);
    const len = A.distanceTo(B);
    const g = new THREE.CylinderGeometry(0.075, 0.075, len, 8, 6);
    const pa = g.attributes.position;
    for (let i = 0; i < pa.count; i++) {
      const y = pa.getY(i) / len + 0.5; // 0 at B (butt), 1 at A (point)
      const k = y > 0.82 ? Math.max(0.02, (1 - y) / 0.18) : 1;
      pa.setXYZ(i, pa.getX(i) * k, pa.getY(i), pa.getZ(i) * k);
    }
    g.computeVertexNormals();
    const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), A.clone().sub(B).normalize());
    const m = new THREE.Matrix4().compose(A.clone().add(B).multiplyScalar(0.5), q, new THREE.Vector3(1, 1, 1));
    const b = kit.bucket();
    b.add(g, {
      matrix: m,
      // Charred and glowing toward the point.
      color: (x, y, z) => {
        const d = Math.hypot(x - A.x, y - A.y, z - A.z);
        const c = sstep(0.6, 0.05, d);
        return [0.72 - c * 0.55 + sstep(0.15, 0, d) * 1.6, 0.6 - c * 0.5 + sstep(0.15, 0, d) * 0.4, 0.45 - c * 0.38];
      },
      ao: 0.85,
      uvScale: [1, len / 1.2],
    });
    stake = b.mesh(woodMat, { name: 'caveStake' });
    group.add(stake);
  }

  // --- Flock: ewes (and lambs and kids in the pens), rams in the fold ---
  function sheepGeometry(ram) {
    const b = kit.bucket();
    const wool = [0.8, 0.76, 0.68];
    const body = kit.lumpy(new THREE.SphereGeometry(1, 12, 9), N, 0.08, 3, ram ? 4 : 1);
    b.add(body, { pos: [0, 0.72, 0], scl: [0.36, 0.34, 0.6], color: wool, ao: (x, y) => 0.6 + 0.4 * sstep(0.45, 1.0, y) });
    b.add(new THREE.SphereGeometry(1, 8, 6), { pos: [0, 0.92, -0.62], rot: [0.5, 0, 0], scl: [0.13, 0.14, 0.24], color: [0.32, 0.27, 0.23], ao: 1 });
    b.add(new THREE.SphereGeometry(1, 8, 6), { pos: [0, 0.9, -0.45], scl: [0.17, 0.2, 0.18], color: wool, ao: 0.9 });
    for (const sx of [-1, 1]) {
      b.add(new THREE.BoxGeometry(0.16, 0.04, 0.07), { pos: [sx * 0.16, 0.98, -0.57], rot: [0, 0, sx * -0.4], color: [0.32, 0.27, 0.23], ao: 1 });
      for (const sz of [-1, 1]) {
        b.add(new THREE.CylinderGeometry(0.035, 0.03, 0.5, 5), { pos: [sx * 0.17, 0.25, sz * 0.34], color: [0.3, 0.26, 0.22], ao: (x, y) => 0.6 + 0.4 * sstep(0, 0.4, y) });
      }
      if (ram) {
        const horn = new THREE.TorusGeometry(0.1, 0.04, 6, 12, Math.PI * 1.6);
        b.add(horn, { pos: [sx * 0.15, 0.95, -0.52], rot: [0, Math.PI / 2, 0.4], color: [0.62, 0.55, 0.42], ao: 0.9 });
      }
    }
    b.add(new THREE.SphereGeometry(1, 6, 5), { pos: [0, 0.7, 0.62], scl: [0.08, 0.16, 0.08], color: wool, ao: 0.8 });
    return b.geometry();
  }
  const flock = [];
  const ewes = [];
  const eweCols = [];
  const place = (x, z, s, yaw, list, cols) => {
    list.push(kit.mtx([x, 0, z], [0, yaw, 0], s));
    const t = 0.75 + R.next() * 0.3;
    const dark = R.chance(0.15) ? 0.45 : 1;
    cols.push([t * dark, t * dark * 0.97, t * dark * 0.92]);
  };
  // Pens (right): lambs and kids, small.
  for (const [z0, z1] of [[-9.2, -3.4], [-3.4, 2.2], [2.2, 7.2]]) {
    for (let i = 0; i < 6; i++) place(5.0 + R.next() * 3.8, z0 + 0.6 + R.next() * (z1 - z0 - 1.2), 0.55 + R.next() * 0.15, R.next() * 6.28, ewes, eweCols);
  }
  // Fold (left): grown ewes.
  for (let i = 0; i < 16; i++) {
    const x = -5.2 - R.next() * 3.6;
    const z = -11.4 + R.next() * 7.8;
    place(x, z, 0.92 + R.next() * 0.18, R.next() * 6.28, ewes, eweCols);
    flock.push([x, z]);
  }
  const eweMesh = kit.instanced(sheepGeometry(false), woolMat, ewes, eweCols, { name: 'caveEwes' });
  group.add(eweMesh);
  const rams = [];
  const ramCols = [];
  for (const [x, z, yaw] of [[-6.0, -5.0, 0.6], [-7.8, -8.6, 2.4], [-5.4, -10.4, -1.9]]) place(x, z, 1.25, yaw, rams, ramCols);
  const ramMesh = kit.instanced(sheepGeometry(true), woolMat, rams, ramCols, { name: 'caveRams' });
  group.add(ramMesh);

  // --- Cheeses on the racks ---
  {
    const g = kit.prep(new THREE.CylinderGeometry(0.17, 0.18, 0.12, 12), { color: [1, 1, 1], ao: (x, y) => 0.75 + 0.25 * sstep(-0.06, 0.06, y) });
    const ms = [];
    const cs = [];
    for (const rz of [4.2, 7.4]) {
      for (const sh of [0.55, 1.15, 1.75]) {
        for (let i = 0; i < 6; i++) {
          if (R.chance(0.2)) continue;
          for (let k = 0; k < 2; k++) {
            ms.push(kit.mtx([-9.15 + k * 0.55 + (R.next() - 0.5) * 0.08, sh + 0.085, rz + 0.25 + i * 0.42], [0, R.next() * 3, 0], 0.9 + R.next() * 0.2));
            const t = 0.85 + R.next() * 0.2;
            cs.push([t * 0.95, t * 0.85, t * 0.58]);
          }
        }
      }
    }
    group.add(kit.instanced(g, cheeseMat, ms, cs, { name: 'caveCheeses' }));
  }

  // --- The fire ---
  const fl = [];
  for (let i = 0; i < 7; i++) {
    const a = (i / 7) * Math.PI * 2;
    const r = i === 0 ? 0 : 0.28;
    fl.push({ pos: [HEARTH[0] + Math.cos(a) * r, 0.12, HEARTH[1] + Math.sin(a) * r], w: 0.55 - r * 0.6, h: 1.15 - r * 1.1, seed: i * 2.3 });
  }
  fl.push({ pos: [HEARTH[0], 0.3, HEARTH[1]], w: 2.6, h: 2.6, glow: true, seed: 1 });
  fl.push({ pos: [stakeA[0] + 0.05, 0.25, stakeA[2]], w: 0.4, h: 0.4, glow: true, seed: 4 });
  group.add(kit.flames(fl));

  // --- Daylight beyond the stone (seen through chinks, and fully once it is rolled aside) ---
  {
    const g = new THREE.PlaneGeometry(9, 7);
    const day = new THREE.Mesh(g, dayMat);
    day.position.set(0, 3.2, -21.8);
    day.name = 'caveDaylight';
    kit.freeze(day);
    group.add(day);
  }

  // --- The door stone ---
  const stone = (() => {
    const b = kit.bucket();
    const g = kit.lumpy(new THREE.IcosahedronGeometry(1, 3), N, 0.12, 1.1, 31);
    b.add(g, {
      scl: STONE_R,
      color: (x, y, z) => {
        const t = 0.42 + 0.1 * N.noise3(x * 0.8, y * 0.8, z * 0.8);
        return [t, t * 0.95, t * 0.9];
      },
      ao: (x, y) => 0.55 + 0.45 * sstep(-2.2, 1.0, y),
      uvScale: [3, 2],
    });
    const m = b.mesh(rockMat, { name: 'caveDoorStone' });
    m.matrixAutoUpdate = true;
    return m;
  })();
  group.add(stone);
  const stoneCollider = { type: 'box', min: [-3.4, 0, -17.6], max: [3.4, 5, -14.2] };
  let doorF = -1;
  function openDoor(f) {
    f = Math.min(1, Math.max(0, Number(f) || 0));
    if (f === doorF) return;
    doorF = f;
    const e = f * f * (3 - 2 * f);
    const x = STONE_SHUT[0] + (STONE_OPEN[0] - STONE_SHUT[0]) * e;
    const z = STONE_SHUT[2] + (STONE_OPEN[2] - STONE_SHUT[2]) * e;
    stone.position.set(x, STONE_SHUT[1], z);
    // Rolled, not slid: it turns about its short axis as it goes.
    stone.rotation.set(0, -0.2 * e, -(x - STONE_SHUT[0]) / STONE_R[1]);
    stone.updateMatrix();
    // Shut, the box fills the mouth; open, it follows the stone (which sits clear of the passage).
    const hw = 3.4 - 0.4 * e;
    stoneCollider.min[0] = x - hw;
    stoneCollider.max[0] = x + hw;
    stoneCollider.min[2] = z - 1.9;
    stoneCollider.max[2] = z + 1.5;
  }
  openDoor(0);

  // --- Colliders ---
  const colliders = [
    { type: 'box', min: [HEARTH[0] - 1.3, 0, HEARTH[1] - 1.3], max: [HEARTH[0] + 1.3, 0.45, HEARTH[1] + 1.3] },
    // Pens (right) and the fold (left).
    { type: 'box', min: [4.25, 0, -9.35], max: [10.5, 1.15, 7.35] },
    { type: 'box', min: [-10.5, 0, -12.35], max: [-4.25, 1.15, -2.65] },
    // Cheese racks.
    { type: 'box', min: [-10.5, 0, 4.0], max: [-8.15, 2.2, 10.2] },
    // The giant's seat stone.
    { type: 'box', min: [-4.1, 0, -0.1], max: [-2.1, 0.5, 1.3] },
    // The club, lying by the pens.
    { type: 'box', min: [3.25, 0, -7.4], max: [4.1, 0.5, 2.4] },
    stoneCollider,
  ];

  const fx = api.fireLights;
  const fire = new THREE.Color(1.0, 0.6, 0.32);
  const ember = new THREE.Color(1.0, 0.45, 0.2);
  const day = new THREE.Color(0.75, 0.82, 1.0);
  const lightCol = new THREE.Color();

  return {
    group,
    preset: 'cave',
    // Dust hanging in the light from the mouth (chinks while the stone shuts it), sparks from the hearth.
    ambient: [
      { kind: 'motes', count: 230, anchor: [0, 2.3, -10.5], box: [6, 4.6, 11], beam: { a: [0, 3.2, -16.5], b: [0, 0.4, -5], r: 2.8 } },
      { kind: 'embers', count: 170, anchor: [HEARTH[0], 0.2, HEARTH[1]], box: [0.9, 3.4, 0.9] },
    ],
    bounds: { minX: -8.2, maxX: 8.2, minZ: -13.6, maxZ: 13.0 },
    actorBounds: { minX: -8.2, maxX: 8.2, minZ: -13.6, maxZ: 13.0 },
    colliders,
    ground: () => 0,
    markers: {
      playerStart: [0, 0, 11],
      door: [0, 0, -13.4],
      hearth: [HEARTH[0], 0, HEARTH[1]],
      stake: [(stakeA[0] + stakeB[0]) / 2 + 0.4, 0, (stakeA[2] + stakeB[2]) / 2 + 0.2],
      seat: [-3.1, 0, 0.6],
      flock: [-6.6, 0, -7.4],
      club: [3.6, 0, -2.5],
      pens: [6.9, 0, -1],
      cheeses: [-8.6, 0, 7.2],
    },
    /** 0 = the stone shuts the mouth … 1 = rolled aside (STORY.md ch. 3). */
    openDoor,
    get doorOpen() {
      return Math.max(0, doorF);
    },
    /** Shows or hides the stake (when the player picks it up, the viewmodel carries it). */
    showStake(v) {
      stake.visible = !!v;
    },
    stake,
    onShow() {
      fx[0].position.set(HEARTH[0], 1.1, HEARTH[1]);
      fx[0].color.copy(fire);
      fx[0].distance = 30;
      fx[0].decay = 1.6;
      fx[1].position.set(HEARTH[0] + 0.4, 5.0, HEARTH[1] - 1.5);
      fx[1].color.copy(ember);
      fx[1].distance = 26;
      fx[1].decay = 1.6;
    },
    update(dt, t) {
      const f = kit.flicker(t, 0);
      fx[0].intensity = 62 * f;
      fx[0].position.x = HEARTH[0] + 0.06 * Math.sin(t * 5.1);
      // The upper fill: firelight on the roof, turning to daylight as the stone rolls aside.
      const d = Math.max(0, doorF);
      lightCol.copy(ember).lerp(day, d);
      fx[1].color.copy(lightCol);
      fx[1].position.set(HEARTH[0] * (1 - d), 5.0 - 2.2 * d, HEARTH[1] - 1.5 - 13.5 * d);
      fx[1].intensity = (1 - d) * 14 * kit.flicker(t, 2.1) + d * 32;
      if (api.ambient) {
        api.ambient.flicker = f;
        api.ambient.beamGain = 0.3 + 0.7 * d;
      }
    },
  };
}
