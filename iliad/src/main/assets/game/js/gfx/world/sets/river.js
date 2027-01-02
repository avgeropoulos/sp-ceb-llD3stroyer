/**
 * Set 'river' (Il. 21): the ford of Scamander, "fair-flowing Xanthus, whom immortal Zeus begot"
 * (21.1-2). The river crosses the plain from the hills (−X) to the sea (+X), a wide shallow ford
 * of swift water between steep banks of sand and earth, with elms, willows and tamarisks, lotus
 * and rushes and galingale along its edges (21.350-352). The player comes down from the near bank
 * (+Z) into the stream, where the Trojans are penned (21.7-11), and must win the far bank.
 *
 * The story drives it (game/story.js, river): setFlood(f) raises and darkens the water as the god
 * rises against Achilles (21.234-271); setBurning(f) lights the banks with Hephaestus' fire and
 * sets the water steaming (21.342-365).
 */
import { createKit, meadowMaterial } from './kit-coast.js';
import { makeKit } from './kit-indoor.js';

/** The river's centre line z(x) and its half width: it runs a little aslant toward the sea. */
export const riverZ = (x) => -14 - x * 0.45 + Math.sin(x * 0.35) * 0.8;
export const RIVER_HALF = 3.6;
/** How deep the water stands over the ford (m above the ground), before the flood. */
const DEPTH = 0.42;

export function build(api) {
  const { THREE } = api;
  const kit = createKit(api, 2101);
  const ik = makeKit(api);
  const { M, R, gh } = kit;
  const wood = kit.batch(M.timber, { cast: true, name: 'riverWood' });
  const earth = kit.batch(M.clay, { cast: true, uv: 2.2, name: 'riverEarth' });
  const leaf = kit.batch(M.leaf, { cast: true, sway: true, name: 'riverLeaves' });
  const rock = kit.batch(api.mats.rock, { uv: 1.6, name: 'riverRocks' });
  const grass = kit.batch(api.mats.grass, { sway: true, name: 'riverGrass' });
  const field = kit.batch(meadowMaterial(api), { uv: 2.5, name: 'riverField' });
  const bronze = kit.batch(M.bronze, { name: 'riverBronze' });

  const inRiver = (x, z) => Math.abs(z - riverZ(x)) < RIVER_HALF;

  // --- The meadow and the bed: pale gravel and wet sand in the ford, grass up the banks ---
  kit.drape(field, -8.6, -50, 9.2, 22, {
    step: 1.0,
    y: 0.03,
    c: (x, y, z) => {
      const d = Math.abs(z - riverZ(x));
      const n = 0.5 + 0.5 * kit.N.noise2(x * 0.3, z * 0.3);
      if (d < RIVER_HALF + 0.3) return [0.52 + 0.08 * n, 0.48 + 0.06 * n, 0.38 + 0.04 * n];
      if (d < RIVER_HALF + 1.6) return [0.6 + 0.05 * n, 0.52 + 0.04 * n, 0.36];
      // watered ground: greener than the plain, little burnt
      return kit.turf(x, z, [0.44 + 0.08 * n, 0.5 + 0.06 * n, 0.28], { dry: 0.4, path: 0.6 });
    },
  });

  // --- The banks: earth shelves on both sides, cut by the current ---
  for (let x = -8.6; x <= 9.4; x += 0.9) {
    for (const side of [-1, 1]) {
      const z = riverZ(x) + side * (RIVER_HALF + 0.55);
      const y = gh(x, z);
      earth.add(kit.rbox(1.3, 0.5 + R.next() * 0.2, 1.1, 0.16, 0.5), { m: kit.T(x, y - 0.05, z, (R.next() - 0.5) * 0.3, 1, side * 0.35, 0), c: [0.55, 0.44, 0.3], j: 0.08 });
    }
  }
  // stones in the ford, the roots of fallen trees
  for (let i = 0; i < 26; i++) {
    const x = -8 + R.next() * 17;
    const z = riverZ(x) + (R.next() - 0.5) * RIVER_HALF * 1.8;
    kit.rock(rock, x, z, 0.15 + R.next() * 0.3, { flat: 0.5 });
  }
  // the great elm that Achilles grabs, uprooted, lying across the stream (21.242-246)
  {
    const x = 3.4;
    const z = riverZ(x);
    wood.add(new THREE.CylinderGeometry(0.22, 0.38, 9, 8), { m: kit.T(x, gh(x, z) + 0.35, z, 0.95, 1, 0, Math.PI / 2), c: [0.32, 0.27, 0.22] });
    for (let i = 0; i < 6; i++) wood.add(new THREE.CylinderGeometry(0.04, 0.12, 1.6, 5), { m: kit.T(x - 3.4 + R.next() * 0.5, gh(x, z) + 0.6, z - 2.6 + R.next() * 0.6, R.next() * 6, 1, R.next() * 1.4, R.next() * 1.4), c: [0.3, 0.24, 0.18] });
  }

  // --- Trees along the banks: elms (the oak card), willows, tamarisks; rushes in the shallows ---
  const trees = [];
  for (let i = 0; i < 16; i++) {
    const x = -8 + (i / 15) * 17 + (R.next() - 0.5) * 0.8;
    const side = i % 2 ? 1 : -1;
    const z = riverZ(x) + side * (RIVER_HALF + 2.0 + R.next() * 1.5);
    const kind = i % 3 === 0 ? 'oak' : i % 3 === 1 ? 'willow' : 'lotus';
    const s = kind === 'oak' ? 0.6 + R.next() * 0.2 : 0.8 + R.next() * 0.3;
    if (Math.abs(x - 0.6) < 2 && side > 0) continue; // the way down to the ford stays clear
    kit.tree(wood, leaf, kind, x, z, s, kind === 'lotus' ? { tint: [0.62, 0.68, 0.52] } : {});
    trees.push([x, gh(x, z), z]);
  }
  for (let i = 0; i < 90; i++) {
    const x = -8.4 + R.next() * 17.6;
    const side = R.next() < 0.5 ? -1 : 1;
    const z = riverZ(x) + side * (RIVER_HALF - 0.2 + R.next() * 1.4);
    kit.tuft(grass, x, z, 0.9 + R.next() * 0.5, 0.6 + R.next() * 0.4, [0.7, 0.85, 0.55]);
  }
  for (let i = 0; i < 60; i++) {
    const x = -8 + R.next() * 16.5;
    const z = 20 - R.next() * 68;
    if (Math.abs(z - riverZ(x)) < RIVER_HALF + 2) continue;
    kit.tuft(grass, x, z, 0.6 + R.next() * 0.5, 0.35 + R.next() * 0.3, [0.95, 0.92, 0.76]);
  }
  // the litter of the rout: shields and spears dropped on the near bank (21.17-18)
  for (let i = 0; i < 12; i++) {
    const x = -6 + R.next() * 13;
    const z = riverZ(x) + RIVER_HALF + 1 + R.next() * 4;
    const y = gh(x, z);
    if (i % 2) bronze.add(new THREE.CylinderGeometry(0.42, 0.42, 0.05, 14), { m: kit.T(x, y + 0.05, z, 0, 1, (R.next() - 0.5) * 0.4, 0.2), c: [0.75, 0.55, 0.32] });
    else wood.add(new THREE.CylinderGeometry(0.022, 0.026, 2.2, 5), { m: kit.T(x, y + 0.04, z, R.next() * 6.28, 1, 0, Math.PI / 2 - 0.04), c: [0.42, 0.32, 0.22] });
  }
  for (let i = 0; i < 20; i++) kit.rock(rock, -8.8 + R.next() * 1.8, 20 - R.next() * 70, 0.25 + R.next() * 0.5);

  // --- Troy far off ---
  {
    const y = gh(0, -150);
    for (let k = -3; k <= 3; k++) kit.rock(rock, k * 14, -190, 6, { flat: 0.3 });
    const st = kit.batch(api.mats.wall, { uv: 1.3, name: 'riverTroy' });
    for (let k = -3; k <= 3; k++) st.add(kit.rbox(10, 9 + (k % 2) * 3, 7, 0.4, 4), { m: kit.T(k * 9, y + 8, -182 - Math.abs(k) * 3), c: [0.86, 0.8, 0.7] });
    st.add(kit.rbox(24, 13, 15, 0.6, 6), { m: kit.T(0, y + 15, -192), c: [0.82, 0.76, 0.66] });
  }

  const group = kit.finish(new THREE.Group());

  // --- The water: one strip down the channel, its surface over the ground, scrolling ripples ---
  const waterTex = ik.canvasTex(256, 256, (g, w, h) => {
    g.fillStyle = 'rgb(128,128,255)';
    g.fillRect(0, 0, w, h);
    for (let i = 0; i < 260; i++) {
      const x = Math.random() * w;
      const y = Math.random() * h;
      const r = 6 + Math.random() * 22;
      const grad = g.createRadialGradient(x, y, 0, x, y, r);
      grad.addColorStop(0, 'rgba(160,160,255,0.35)');
      grad.addColorStop(0.6, 'rgba(100,110,255,0.25)');
      grad.addColorStop(1, 'rgba(128,128,255,0)');
      g.fillStyle = grad;
      g.beginPath();
      g.ellipse(x, y, r * 1.8, r * 0.6, 0, 0, Math.PI * 2);
      g.fill();
    }
  });
  waterTex.wrapS = waterTex.wrapT = THREE.RepeatWrapping;
  const waterMat = new THREE.MeshStandardMaterial({
    name: 'scamander', color: new THREE.Color(0.16, 0.27, 0.25), roughness: 0.22, metalness: 0.0, envMapIntensity: 0.35,
    transparent: true, opacity: 0.82, normalMap: waterTex, normalScale: new THREE.Vector2(0.55, 0.55), depthWrite: false, side: THREE.DoubleSide,
  });
  api.patch(waterMat, { key: 'scamander', fog: {} });
  const NX = 60;
  const NZ = 6;
  const wGeo = new THREE.PlaneGeometry(1, 1, NX, NZ);
  const wPos = wGeo.attributes.position;
  const baseY = new Float32Array(wPos.count);
  const across = new Float32Array(wPos.count);
  for (let i = 0; i < wPos.count; i++) {
    const u = wPos.getX(i) + 0.5; // 0..1 along
    const v = wPos.getY(i) + 0.5; // 0..1 across
    const x = -9.5 + u * 20;
    const zc = riverZ(x);
    const z = zc + (v - 0.5) * 2 * (RIVER_HALF + 0.2);
    const y = Math.max(gh(x, zc - RIVER_HALF), gh(x, zc), gh(x, zc + RIVER_HALF)) + DEPTH;
    wPos.setXYZ(i, x, y, z);
    baseY[i] = y;
    across[i] = v;
  }
  wGeo.computeVertexNormals();
  const uv = wGeo.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * 6, uv.getY(i) * 1.4);
  const water = new THREE.Mesh(wGeo, waterMat);
  water.name = 'riverWater';
  water.receiveShadow = true;
  water.renderOrder = 2;
  water.frustumCulled = false;
  group.add(water);

  // --- Hephaestus' fire along the banks (hidden until the story lights it) ---
  const fireList = [];
  for (const [x, y, z] of trees) {
    fireList.push({ pos: [x, y + 1.6, z], w: 2.2, h: 3.4, seed: x * 3.1 });
    fireList.push({ pos: [x, y + 2.4, z], w: 5, h: 5, glow: true, seed: x * 3.1 + 1 });
  }
  for (let i = 0; i < 14; i++) {
    const x = -8 + R.next() * 17;
    const side = i % 2 ? 1 : -1;
    const z = riverZ(x) + side * (RIVER_HALF + 0.8);
    fireList.push({ pos: [x, gh(x, z) + 0.5, z], w: 1.3, h: 1.8, seed: i * 5.3 });
  }
  const flames = ik.flames(fireList, { intensity: 1.2 });
  flames.visible = false;
  group.add(flames);
  const fxl = api.fireLights;
  const fireCol = new THREE.Color(1.0, 0.5, 0.2);

  let flood = 0;
  let burning = 0;
  const calm = new THREE.Color(0.16, 0.27, 0.25);
  const angry = new THREE.Color(0.24, 0.2, 0.14);
  const hot = new THREE.Color(0.55, 0.45, 0.35);
  function applyWater() {
    waterMat.color.copy(calm).lerp(angry, flood).lerp(hot, burning * 0.6);
    waterMat.opacity = 0.82 + 0.15 * flood;
    for (let i = 0; i < wPos.count; i++) {
      // the flood heaps the water up in the middle of the stream
      const mid = 1 - Math.abs(across[i] - 0.5) * 2;
      wPos.setY(i, baseY[i] + flood * (0.5 + 0.9 * mid) - burning * 0.25);
    }
    wPos.needsUpdate = true;
  }
  applyWater();

  return {
    group,
    bounds: { minX: -7.6, maxX: 8.4, minZ: -40, maxZ: 18 },
    actorBounds: { minX: -8.3, maxX: 8.45, minZ: -80, maxZ: 22 },
    colliders: kit.colliders,
    ambient: { kind: 'motes', count: 160, box: [12, 3, 12], colour: [0.9, 0.86, 0.7], lit: 1, alpha: 0.45, swirl: 0.8, size: 0.04, rise: 0.02 },
    birds: { kind: 'gull', centre: [4, 0, -14], radius: 14, height: 13, n: 8 },
    markers: {
      start: kit.mark(0.6, 12),
      nearBank: kit.mark(0.6, riverZ(0.6) + RIVER_HALF + 2),
      ford: kit.mark(0.6, riverZ(0.6)),
      farBank: kit.mark(-1.0, riverZ(-1.0) - RIVER_HALF - 3.5),
      trojansFar: kit.mark(0.6, riverZ(0.6) - RIVER_HALF - 8),
      inRiver: [-5, -2.5, 0.5, 3.5, 6.5].map((x) => kit.mark(x, riverZ(x) + (x % 2 ? 1 : -1))),
      lycaon: kit.mark(-3.0, riverZ(-3.0) - 1.2),
      highGround: kit.mark(-2.0, riverZ(-2.0) - RIVER_HALF - 12),
      elm: kit.mark(3.4, riverZ(3.4)),
    },
    /** Is (x, z) in the stream? (the story slows the hero and aims the surges there) */
    inRiver,
    riverZ,
    halfWidth: RIVER_HALF,
    onShow() {
      flood = 0;
      burning = 0;
      flames.visible = false;
      applyWater();
      fxl[0].intensity = 0;
      fxl[1].intensity = 0;
    },
    update(dt, t) {
      // the current: ripples run downstream (+x), faster in the flood
      waterTex.offset.x -= dt * (0.08 + 0.25 * flood);
      waterTex.offset.y = Math.sin(t * 0.3) * 0.02;
      if (burning > 0) {
        const k = 26 * burning;
        fxl[0].intensity = k * ik.flicker(t, 0.7);
        fxl[1].intensity = k * ik.flicker(t, 2.3);
      }
    },
    /** 0…1: the river god rises (21.234-271). */
    setFlood(f) {
      flood = Math.min(1, Math.max(0, Number(f) || 0));
      applyWater();
    },
    /** 0…1: Hephaestus' fire (21.342-355). */
    setBurning(f) {
      burning = Math.min(1, Math.max(0, Number(f) || 0));
      flames.visible = burning > 0.02;
      if (burning > 0.02) {
        fxl[0].position.set(-3, gh(-3, riverZ(-3)) + 3, riverZ(-3) - RIVER_HALF - 2);
        fxl[1].position.set(4, gh(4, riverZ(4)) + 3, riverZ(4) + RIVER_HALF + 2);
        for (const l of fxl) {
          l.color.copy(fireCol);
          l.distance = 26;
          l.decay = 1.6;
        }
      } else {
        fxl[0].intensity = 0;
        fxl[1].intensity = 0;
      }
      applyWater();
    },
  };
}
