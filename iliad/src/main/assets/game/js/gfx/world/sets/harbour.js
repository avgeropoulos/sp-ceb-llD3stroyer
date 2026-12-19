/**
 * Set 'harbour' (Od. 10.80–132): the harbour of the Laestrygonians, "round which a sheer cliff
 * runs on both sides". The fleet lies moored close together inside it (on the water, x 13 … 26),
 * a headland closes it at the far end, and Odysseus' own ship rides OUTSIDE, past the mouth,
 * tied by a hawser to a rock on land. Smoke rises from the giants' town on the clifftop.
 */
import { createKit, tube } from './kit-coast.js';

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 10080);
  const { M, R, N, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'harbourWood' });
  const earth = kit.batch(M.clay, { uv: 2.2, name: 'harbourEarth' });
  const rock = kit.batch(api.mats.rock, { cast: true, uv: 1.6, name: 'harbourRocks' });
  const cliff = kit.batch(api.mats.cliff, { name: 'harbourCliff' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'harbourGrass' });

  // --- The far cliff: one ribbon along the harbour's far side, round the headland and out ---
  const path = [[40, 60], [37, 20], [35.5, -5], [33, -22], [28.5, -31], [22, -36.2], [18.2, -38.8], [16.6, -40.6], [18.5, -42.6], [24, -44.5], [36, -47], [60, -46], [90, -40]];
  const pts = [];
  {
    const curve = new THREE.CatmullRomCurve3(path.map(([x, z]) => new THREE.Vector3(x, 0, z)), false, 'catmullrom', 0.3);
    const len = curve.getLength();
    const n = Math.round(len / 2.2);
    for (let i = 0; i <= n; i++) pts.push(curve.getPointAt(i / n));
  }
  {
    const rows = [];
    for (let y = -7; y < 34; y += y < 12 ? 2.2 : 3.2) rows.push(y);
    const pos = [];
    const uv = [];
    const idx = [];
    const ao = [];
    let s = 0;
    for (let i = 0; i < pts.length; i++) {
      const a = pts[Math.max(0, i - 1)];
      const b = pts[Math.min(pts.length - 1, i + 1)];
      const dx = b.x - a.x;
      const dz = b.z - a.z;
      const dl = Math.hypot(dx, dz) || 1;
      const lx = dz / dl; // the face looks to the left of the path (into the harbour, then out to sea)
      const lz = -dx / dl;
      if (i) s += pts[i].distanceTo(pts[i - 1]);
      // damp the relief where the path turns sharply (the headland tip), or the face folds over
      let turn = 0;
      if (i > 0 && i < pts.length - 1) {
        const ax = pts[i].x - pts[i - 1].x;
        const az = pts[i].z - pts[i - 1].z;
        const bx = pts[i + 1].x - pts[i].x;
        const bz = pts[i + 1].z - pts[i].z;
        turn = Math.acos(Math.max(-1, Math.min(1, (ax * bx + az * bz) / (Math.hypot(ax, az) * Math.hypot(bx, bz) || 1))));
      }
      const damp = Math.max(0.1, Math.min(1, 1 - turn * 2.5));
      const top = 30 + 6 * N.noise2(s * 0.03, 3.3) + 3 * N.noise2(s * 0.11, 8.1);
      rows.forEach((y0, j) => {
        const y = Math.min(y0, top);
        // strata ledges and buttresses push the face in and out; it leans back as it rises
        const ledge = Math.abs(((y + 0.7 * N.noise2(s * 0.05, 1.7)) / 4.3) % 1 - 0.5) * 1.6;
        const d = (1.6 * N.noise2(s * 0.09, y * 0.07 + 5) + 0.8 * N.noise2(s * 0.3, y * 0.25) + ledge - Math.max(0, y) * 0.1) * damp;
        let x = pts[i].x + lx * d;
        let z = pts[i].z + lz * d;
        let yy = y;
        if (j === rows.length - 1 || y0 >= top) {
          // the crest rolls back from the brink
          x -= lx * 1.6 * damp;
          z -= lz * 1.6 * damp;
          yy = top + 1.2;
        }
        pos.push(x, yy, z);
        uv.push(s / 10, yy / 10);
        ao.push(0.55 + 0.45 * Math.min(1, Math.max(0, (d + 1.5) / 3)) * (y < 0.5 ? 0.75 : 1));
      });
    }
    const nr = rows.length;
    for (let i = 0; i < pts.length - 1; i++) {
      for (let j = 0; j < nr - 1; j++) {
        const a = i * nr + j;
        idx.push(a, a + nr, a + 1, a + 1, a + nr, a + nr + 1);
      }
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setIndex(idx);
    g.computeVertexNormals();
    // make sure the face looks into the harbour (toward the player's side, −x)
    const nrm = g.attributes.normal;
    const probe = Math.floor(pts.length * 0.25) * nr + 3;
    if (nrm.getX(probe) > 0) {
      for (let k = 0; k < idx.length; k += 3) [idx[k + 1], idx[k + 2]] = [idx[k + 2], idx[k + 1]];
      g.setIndex(idx);
      g.computeVertexNormals();
    }
    cliff.add(g, { c: [0.84, 0.8, 0.75], ao: (x, y, z, ny, i) => ao[i] });
  }
  // scrub on the far ledges, boulders fallen at its foot in the water
  for (let i = 0; i < pts.length; i += 2) {
    const p = pts[i];
    if (p.x > 60) continue;
    kit.rock(rock, p.x - 1.5 + R.next() * 1.5, p.z + (R.next() - 0.5) * 2, 1.2 + R.next() * 1.5, { y: -3.6 });
  }

  // --- The fleet, moored close together inside the harbour ---
  const zs = [-6.5, -9.9, -13.3, -16.7, -20.1, -23.5, -26.9, -30.3];
  zs.forEach((z, k) => {
    const x = 19.2 + (k % 2) * 0.6 + (R.next() - 0.5) * 0.4;
    kit.ship(wood, earth, { x, z, y: -3.45 + (R.next() - 0.5) * 0.05, yaw: (R.next() - 0.5) * 0.06, L: 12.5, onWater: true, mast: k % 3 === 0 ? 'up' : 'down' });
    // stern lines ashore
    const sy = -3.45 + 1.9;
    wood.add(tube([[x - 6.2, sy, z], [x - 8.2, -2.8, z + 0.3], [10.6, -1.6, z + 0.5], [9.8, gh(9.8, z) + 0.15, z + 0.6]], 0.03, 0.03, 4, 10), { c: [0.5, 0.42, 0.3] });
  });

  // --- Odysseus' ship outside the mouth, and the hawser to a rock ---
  const own = kit.ship(wood, earth, { x: 12.9, z: -46.8, y: -3.45, yaw: Math.PI / 2 + 0.04, L: 13, onWater: true, mast: 'down' });
  const rx = 7.5;
  const rz = -41.0;
  const ry = gh(rx, rz);
  const bg = kit.rockGeo(0.68, 1.45);
  bg.computeBoundingBox();
  const bb = bg.boundingBox;
  const lift = ry + 1.42 - bb.max.y;
  kit.col(rx - 0.6, ry - 0.2, rz - 0.6, rx + 0.6, ry + 1.4, rz + 0.6);
  const tieY = ry + 1.0;
  // the rock's girth at the tie: scan the geometry around that height
  let girth = 0.3;
  {
    const p = bg.attributes.position;
    for (let i = 0; i < p.count; i++) if (Math.abs(p.getY(i) + lift - tieY) < 0.2) girth = Math.max(girth, Math.hypot(p.getX(i), p.getZ(i)));
  }
  const rr = girth * 0.92;
  rock.add(bg, { m: kit.T(rx, lift, rz, 0.4), c: [0.9, 0.86, 0.8], uv: 1.6 });
  // turns of rope round the rock
  for (let k = 0; k < 3; k++) {
    const ring = [];
    for (let a = 0; a <= 12; a++) {
      const t = (a / 12) * Math.PI * 2;
      ring.push([rx + Math.cos(t) * rr, tieY + k * 0.07 + Math.sin(t * 2) * 0.02, rz + Math.sin(t) * rr]);
    }
    wood.add(tube(ring, 0.05, 0.05, 5), { c: [0.52, 0.42, 0.28] });
  }
  const st = own.sternTop;
  const p0 = new THREE.Vector3(rx + rr, tieY + 0.05, rz + 0.1);
  const p2 = new THREE.Vector3(st[0], st[1], st[2]);
  const pm = p0.clone().lerp(p2, 0.5);
  pm.y -= 0.25;
  const rope = new THREE.CatmullRomCurve3([p0, p0.clone().lerp(pm, 0.5).setY(p0.y - 0.06), pm, p2]);
  wood.add(tube(rope.getPoints(24).map((v) => v.toArray()), 0.055, 0.05, 6), { c: [0.52, 0.42, 0.28] });
  let hawser = rope.getPointAt(0.1);
  for (let i = 0; i <= 200; i++) {
    const p = rope.getPointAt(i / 200);
    if (Math.abs(p.x - 8.2) < Math.abs(hawser.x - 8.2)) hawser = p;
  }

  // --- The land: boulders hurled down, scree, dry grass ---
  for (let i = 0; i < 14; i++) {
    const x = -6.5 + R.next() * 14;
    const z = 6 - R.next() * 46;
    if (Math.abs(x - 8) < 1.6 && Math.abs(z + 41) < 3) continue;
    if (Math.abs(x - 1) < 1.8 && z > 0) continue;
    const s = 0.35 + R.next() * 0.55;
    kit.rock(rock, x, z, s);
    if (s > 0.6) kit.col(x - s * 0.8, gh(x, z), z - s * 0.8, x + s * 0.8, gh(x, z) + s, z + s * 0.8);
  }
  for (let i = 0; i < 26; i++) kit.rock(rock, -8.8 + R.next() * 1.8, 10 - R.next() * 60, 0.3 + R.next() * 0.7);
  for (let i = 0; i < 50; i++) {
    const x = -7.5 + R.next() * 16.5;
    const z = 10 - R.next() * 56;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.35 + R.next() * 0.3, [0.95, 0.92, 0.8]);
  }

  // --- Smoke from the Laestrygonians' town on the clifftop ---
  kit.smoke(44, 33, -78, { height: 55, width: 20, n: 44, grey: 0.32, spread: 8, alpha: 0.85 });
  kit.smoke(58, 34, -20, { height: 40, width: 14, n: 26, grey: 0.36, spread: 6, alpha: 0.7 });

  const group = kit.finish(new THREE.Group());
  return {
    group,
    bounds: { minX: -7.5, maxX: 8.4, minZ: -46, maxZ: 10 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -60, maxZ: 14 },
    colliders: kit.colliders,
    // Gulls over the moored fleet inside the cliffs.
    birds: { kind: 'gull', centre: [16, 0, -18], radius: 15, height: 14, n: 16 },
    markers: {
      start: kit.mark(1, 4),
      hawser: [+hawser.x.toFixed(2), +hawser.y.toFixed(2), +hawser.z.toFixed(2)],
      ship: own.mid.map((v) => +v.toFixed(2)),
      giants: kit.mark(0, -53),
      cliffTop: [[-11.4, 20, -6], [-11.2, 20, -16], [-10.9, 20, -28], [-10.6, 20, -38]],
    },
  };
}
