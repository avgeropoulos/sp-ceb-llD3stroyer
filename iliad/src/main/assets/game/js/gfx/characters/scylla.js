/**
 * Scylla's heads (Od. 12.85-100, 12.245-259): "six necks exceedingly long, and on each a
 * fearsome head, and in it three rows of teeth, thick and close, full of black death".
 *
 * Each head is its own Visual (kind 'scyllaHead'), not a skinned rig: a dragon/hound head with
 * a hinged lower jaw, three rows of teeth in each jaw and small burning eyes, and a long scaled
 * neck rebuilt every frame as a tube that curves from its anchor in the cliff cave
 * (visual.setAnchor(x, y, z), world metres) to the back of the head at the visual's root. The
 * actor system moves root (the head flies: kind height 1.2, the head centred ~0.7 m above the
 * root) and anim.play('attack' | 'snatch' | 'recoil' | 'hit' | 'die' | any engine clip name)
 * snaps the jaws and lunges, recoils or droops. Geometry and textures are shared by every head;
 * each head clones one skin material (so setBloodied can darken it) and owns its neck buffer.
 */
import * as THREE from 'three';

const PI = Math.PI;
const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
const smooth = (t) => t * t * (3 - 2 * t);
const ease = (a, b, t) => smooth(clamp((t - a) / (b - a), 0, 1));

/** Head profile along +Z (the snout): [z, half width, upper height, lower depth]. */
const PROFILE = [
  [-0.5, 0.05, 0.05, 0.04],
  [-0.46, 0.17, 0.17, 0.13],
  [-0.38, 0.23, 0.22, 0.17],
  [-0.25, 0.27, 0.25, 0.19],
  [-0.1, 0.27, 0.235, 0.18],
  [0.05, 0.24, 0.19, 0.155],
  [0.2, 0.2, 0.155, 0.13],
  [0.35, 0.165, 0.13, 0.11],
  [0.5, 0.13, 0.11, 0.09],
  [0.6, 0.1, 0.085, 0.07],
  [0.66, 0.05, 0.05, 0.04],
  [0.69, 0, 0, 0],
];
const HINGE_Z = -0.3;
const HEAD_Y = 0.7; // head centre above the root
const NECK_END = new THREE.Vector3(0, 0.04, -0.4); // in the head pivot frame

function profileAt(z) {
  for (let i = 0; i < PROFILE.length - 1; i++) {
    const a = PROFILE[i], b = PROFILE[i + 1];
    if (z <= b[0]) {
      const t = (z - a[0]) / (b[0] - a[0]);
      return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t];
    }
  }
  return [0, 0, 0];
}

/** Half shell over the profile: upper (y ≥ 0) or lower (y ≤ 0), open along the mouth line. */
function shellGeometry(upper, segs, scale = 1, dz = 0, dy = 0) {
  const pos = [], uv = [], idx = [];
  const nr = PROFILE.length;
  for (let i = 0; i < nr; i++) {
    const [z, rx, ru, rl] = PROFILE[i];
    for (let j = 0; j <= segs; j++) {
      const th = (j / segs) * PI;
      const x = Math.cos(th) * rx * scale;
      // a heavy brow over the eyes, a ridge along the skull, the cheek bulge
      const brow = upper ? 1 + 0.18 * Math.exp(-(((z + 0.02) / 0.1) ** 2)) * Math.exp(-(((Math.abs(Math.cos(th)) - 0.6) / 0.25) ** 2)) : 1;
      const ridge = upper ? 1 + 0.08 * Math.exp(-((Math.cos(th) / 0.25) ** 2)) * (z < 0.2 ? 1 : 0.4) : 1 + 0.06 * Math.exp(-((Math.cos(th) / 0.3) ** 2));
      const y = (upper ? 1 : -1) * Math.sin(th) * (upper ? ru : rl) * scale * brow * ridge;
      pos.push(x, y + dy, z * scale + dz);
      uv.push(j / segs, (z + 0.5) * 1.6);
    }
  }
  const w = segs + 1;
  for (let i = 0; i < nr - 1; i++) {
    for (let j = 0; j < segs; j++) {
      const a = i * w + j, b = a + 1, c = a + w + 1, d = a + w;
      if (upper) idx.push(a, d, c, a, c, b);
      else idx.push(a, c, d, a, b, c);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

/** The roof of the mouth (or the floor with the tongue): a flat strip along the mouth line. */
function mouthGeometry(upper, dz = 0) {
  const pos = [], idx = [];
  const nr = PROFILE.length;
  for (let i = 1; i < nr; i++) {
    const [z, rx] = PROFILE[i];
    pos.push(-rx * 0.96, upper ? -0.004 : 0.004, z + dz, rx * 0.96, upper ? -0.004 : 0.004, z + dz);
  }
  for (let i = 0; i < nr - 2; i++) {
    const a = i * 2, b = a + 1, c = a + 3, d = a + 2;
    if (upper) idx.push(a, b, c, a, c, d);
    else idx.push(a, c, b, a, d, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

/** Three rows of teeth along one jaw's rim, merged (pointing down from the upper jaw, up from the lower). */
function teethGeometry(upper, lo, dz = 0) {
  const rows = lo ? 2 : 3;
  const cone = new THREE.ConeGeometry(1, 1, lo ? 4 : 5, 1);
  cone.translate(0, 0.5, 0);
  const parts = [];
  const m = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), sc = new THREE.Vector3(), p = new THREE.Vector3();
  for (let row = 0; row < rows; row++) {
    const step = lo ? 0.085 : 0.058;
    const len = (0.12 - row * 0.022) * (upper ? 1 : 0.85), rad = 0.021 - row * 0.003;
    for (const side of [1, -1]) {
      for (let z = -0.17 + row * 0.03; z < 0.64 - row * 0.05; z += step) {
        const [rx] = profileAt(z);
        const inset = 0.02 + row * 0.042;
        const x = side * Math.max(0.012, rx - inset);
        // the front teeth are the longest fangs
        const fang = 1 + 0.35 * Math.exp(-(((z - 0.5) / 0.08) ** 2)) * (row === 0 ? 1 : 0.3);
        const l = len * fang * (0.85 + 0.3 * (((z * 97.3 + row * 13.1 + side * 5.7) % 1 + 1) % 1));
        p.set(x, 0, z + dz);
        // hooked back toward the throat and a little inward
        e.set(upper ? PI - 0.3 : 0.3, 0, side * (upper ? -0.18 : 0.18));
        q.setFromEuler(e);
        sc.set(rad, l, rad);
        m.compose(p, q, sc);
        const g = cone.clone().applyMatrix4(m);
        parts.push(g);
      }
    }
  }
  const out = mergeSimple(parts);
  cone.dispose();
  for (const g of parts) g.dispose();
  return out;
}

/** Merges non-indexed-or-indexed geometries with position + normal only. */
function mergeSimple(list) {
  let nv = 0, ni = 0;
  for (const g of list) {
    nv += g.attributes.position.count;
    ni += g.index ? g.index.count : g.attributes.position.count;
  }
  const pos = new Float32Array(nv * 3), nrm = new Float32Array(nv * 3), idx = new Uint32Array(ni);
  let ov = 0, oi = 0;
  for (const g of list) {
    pos.set(g.attributes.position.array, ov * 3);
    if (g.attributes.normal) nrm.set(g.attributes.normal.array, ov * 3);
    if (g.index) {
      const a = g.index.array;
      for (let k = 0; k < a.length; k++) idx[oi + k] = a[k] + ov;
      oi += a.length;
    } else {
      for (let k = 0; k < g.attributes.position.count; k++) idx[oi + k] = ov + k;
      oi += g.attributes.position.count;
    }
    ov += g.attributes.position.count;
  }
  const out = new THREE.BufferGeometry();
  out.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  out.setAttribute('normal', new THREE.BufferAttribute(nrm, 3));
  out.setIndex(new THREE.BufferAttribute(nv > 65535 ? idx : new Uint16Array(idx), 1));
  return out;
}

/** Grey-green scales, darker between them, a paler belly band (v along the neck). */
function scaleTexture(P) {
  const cv = document.createElement('canvas');
  cv.width = cv.height = P;
  const g = cv.getContext('2d');
  g.fillStyle = '#2b3328';
  g.fillRect(0, 0, P, P);
  let s = 12345;
  const rnd = () => ((s = (s * 1103515245 + 12345) >>> 0) / 4294967296);
  const rows = 10, cols = 8, w = P / cols, h = P / rows;
  for (let r = rows; r >= -1; r--) {
    for (let c = -1; c <= cols; c++) {
      const x = c * w + ((r % 2) * w) / 2, y = r * h;
      const k = (rnd() - 0.5) * 26;
      // the belly (u near 0.75 on the neck: its underside) is paler
      const belly = Math.exp(-((((x / P) - 0.75) / 0.12) ** 2));
      const R = 92 + k + belly * 60, G = 108 + k + belly * 52, B = 84 + k + belly * 30;
      const grad = g.createLinearGradient(0, y - h * 0.4, 0, y + h * 1.1);
      grad.addColorStop(0, `rgb(${R + 26 | 0},${G + 26 | 0},${B + 18 | 0})`);
      grad.addColorStop(1, `rgb(${R - 40 | 0},${G - 40 | 0},${B - 34 | 0})`);
      g.fillStyle = grad;
      for (const dx of [0, -P, P]) {
        g.beginPath();
        g.moveTo(x + dx + w * 0.02, y - h * 0.3);
        g.lineTo(x + dx + w * 0.98, y - h * 0.3);
        g.quadraticCurveTo(x + dx + w * 0.98, y + h * 0.85, x + dx + w * 0.5, y + h * 1.15);
        g.quadraticCurveTo(x + dx + w * 0.02, y + h * 0.85, x + dx + w * 0.02, y - h * 0.3);
        g.fill();
      }
    }
  }
  const t = new THREE.CanvasTexture(cv);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.anisotropy = 4;
  return t;
}

/** Clip timing of the head (names the actor system may send are mapped onto these). */
export const SCYLLA_CLIPS = {
  attack: { duration: 1.2, strikeAt: 0.5 },
  snatch: { duration: 1.4, strikeAt: 0.5 },
  recoil: { duration: 0.8, strikeAt: 0 },
  hit: { duration: 0.5, strikeAt: 0 },
  roar: { duration: 1.6, strikeAt: 0.3 },
  die: { duration: 2.2, strikeAt: 0.6, hold: true },
};
const ALIAS = {
  thrust: 'attack', overhead: 'attack', slash: 'attack', axe: 'attack', bash: 'attack', punch: 'attack', cast: 'attack', shoot: 'attack', throw: 'attack',
  stagger: 'recoil', knockdown: 'recoil', block_hit: 'hit', cheer: 'roar', getup: 'roar',
  die_back: 'die', die_forward: 'die', die_crumple: 'die', die_spear: 'die', fall_sea: 'die',
};

/**
 * createScyllaFactory({ quality }) → { create(opts) }. opts: { seed, anchor: [x, y, z] }.
 * Shared geometry, texture and base materials are built on the first create.
 */
export function createScyllaFactory({ quality = 'medium' } = {}) {
  const lo = quality === 'low';
  let shared = null;
  function build() {
    const segs = lo ? 8 : 14;
    const skinTex = scaleTexture(lo ? 128 : 256);
    shared = {
      skinTex,
      upper: shellGeometry(true, segs),
      lower: shellGeometry(false, segs, 0.97),
      roof: mouthGeometry(true),
      floor: mouthGeometry(false),
      teethU: teethGeometry(true, lo),
      teethL: teethGeometry(false, lo),
      eye: new THREE.SphereGeometry(0.042, lo ? 8 : 12, lo ? 6 : 8),
      spike: new THREE.ConeGeometry(0.045, 0.22, lo ? 4 : 6, 1),
      skin: new THREE.MeshStandardMaterial({ map: skinTex, roughness: 0.5, metalness: 0.05, side: THREE.DoubleSide }),
      mouth: new THREE.MeshStandardMaterial({ color: 0x4a0c0c, roughness: 0.65, side: THREE.DoubleSide }),
      teeth: new THREE.MeshStandardMaterial({ color: 0xd8ceb0, roughness: 0.35 }),
      eyeMat: new THREE.MeshStandardMaterial({ color: 0xffc23a, emissive: 0xff8a10, emissiveIntensity: 1.6, roughness: 0.2 }),
      pupil: new THREE.MeshBasicMaterial({ color: 0x080404 }),
    };
    shared.spike.translate(0, 0.11, 0);
    shared.pupilGeo = new THREE.BoxGeometry(0.012, 0.06, 0.01);
    shared.nostril = new THREE.SphereGeometry(0.022, 6, 4);
  }

  function create(opts = {}) {
    if (!shared) build();
    const S = shared;
    const seed = Number.isFinite(opts.seed) ? opts.seed | 0 : 1;
    const rnd = (k) => {
      let h = Math.imul(seed ^ (k * 0x9e3779b9), 0x85ebca6b);
      h ^= h >>> 13;
      h = Math.imul(h, 0xc2b2ae35);
      return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
    };
    const skin = S.skin.clone();
    skin.name = 'scylla-skin';
    const root = new THREE.Group();
    root.name = 'visual-scyllaHead';
    const pivot = new THREE.Group();
    pivot.position.y = HEAD_Y;
    root.add(pivot);
    const skull = new THREE.Mesh(S.upper, skin);
    skull.name = 'scylla-head';
    skull.castShadow = true;
    pivot.add(skull);
    const roof = new THREE.Mesh(S.roof, S.mouth);
    skull.add(roof);
    const teethU = new THREE.Mesh(S.teethU, S.teeth);
    skull.add(teethU);
    const jaw = new THREE.Group();
    jaw.position.set(0, 0, HINGE_Z);
    skull.add(jaw);
    for (const [g, m] of [[S.lower, skin], [S.floor, S.mouth], [S.teethL, S.teeth]]) {
      const mm = new THREE.Mesh(g, m);
      mm.position.z = -HINGE_Z;
      mm.castShadow = g === S.lower;
      jaw.add(mm);
    }
    // small fierce eyes under the brow, slit pupils
    for (const sd of [1, -1]) {
      const eye = new THREE.Mesh(S.eye, S.eyeMat);
      eye.position.set(sd * 0.19, 0.155, 0.0);
      eye.scale.set(0.9, 0.7, 1.15);
      skull.add(eye);
      const pu = new THREE.Mesh(S.pupilGeo, S.pupil);
      pu.position.set(sd * 0.228, 0.155, 0.012);
      pu.rotation.y = sd * 0.9;
      skull.add(pu);
      const n = new THREE.Mesh(S.nostril, S.pupil);
      n.position.set(sd * 0.045, 0.075, 0.63);
      skull.add(n);
    }
    // a crest of spines down the skull and two swept-back horns
    const spikes = [[0, 0.24, -0.12, -0.5, 0.8], [0, 0.23, -0.27, -0.7, 1.0], [0, 0.19, -0.4, -0.9, 0.9], [0.17, 0.2, -0.34, -1.1, 1.3], [-0.17, 0.2, -0.34, -1.1, 1.3]];
    for (const [x, y, z, rx, sc] of spikes) {
      const sp = new THREE.Mesh(S.spike, skin);
      sp.position.set(x, y, z);
      sp.rotation.set(rx, 0, -x * 2.2);
      sp.scale.setScalar(sc);
      skull.add(sp);
    }

    // the neck: a tube from the anchor to the back of the head, rebuilt every frame
    const NS = lo ? 14 : 26, RS = lo ? 7 : 10;
    const npos = new Float32Array((NS + 1) * (RS + 1) * 3), nnrm = new Float32Array(npos.length), nuv = new Float32Array((NS + 1) * (RS + 1) * 2);
    const nidx = [];
    for (let i = 0; i < NS; i++) {
      for (let j = 0; j < RS; j++) {
        const a = i * (RS + 1) + j, b = a + 1, c = a + RS + 2, d = a + RS + 1;
        nidx.push(a, b, c, a, c, d);
      }
    }
    const neckGeo = new THREE.BufferGeometry();
    neckGeo.setAttribute('position', new THREE.BufferAttribute(npos, 3).setUsage(THREE.DynamicDrawUsage));
    neckGeo.setAttribute('normal', new THREE.BufferAttribute(nnrm, 3).setUsage(THREE.DynamicDrawUsage));
    neckGeo.setAttribute('uv', new THREE.BufferAttribute(nuv, 2).setUsage(THREE.DynamicDrawUsage));
    neckGeo.setIndex(nidx);
    const neck = new THREE.Mesh(neckGeo, skin);
    neck.name = 'scylla-neck';
    neck.frustumCulled = false;
    neck.castShadow = true;
    root.add(neck);

    const anchor = new THREE.Vector3();
    let anchorSet = false;
    if (Array.isArray(opts.anchor)) {
      anchor.set(opts.anchor[0], opts.anchor[1], opts.anchor[2]);
      anchorSet = true;
    }
    // scratch
    const A = new THREE.Vector3(), E = new THREE.Vector3(), dE = new THREE.Vector3(), P1 = new THREE.Vector3(), P2 = new THREE.Vector3();
    const pt = new THREE.Vector3(), tan = new THREE.Vector3(), nrm = new THREE.Vector3(), bin = new THREE.Vector3(), tmp = new THREE.Vector3();
    const C = [];
    for (let i = 0; i <= NS; i++) C.push(new THREE.Vector3());

    // animation state
    const st = {
      t: 0, clip: null, def: null, ct: 0, dur: 1, playing: false, struck: false, onStrike: null, onEnd: null, loop: false,
      speed: 0, guard: false, dead: false,
      fl: new Float32Array(4), // pitch, yaw, vpitch, vyaw
      phase: rnd(1) * 10, rate: 0.3 + rnd(2) * 0.15, wave: 0,
    };
    let disposed = false, blood = -1, visible = true;

    const bezier = (t, out) => {
      const u = 1 - t;
      out.copy(A).multiplyScalar(u * u * u)
        .addScaledVector(P1, 3 * u * u * t)
        .addScaledVector(P2, 3 * u * t * t)
        .addScaledVector(E, t * t * t);
      return out;
    };

    function rebuildNeck() {
      root.updateWorldMatrix(true, false);
      if (!anchorSet) {
        // no anchor yet: hang the neck from high above and behind, wherever the head first is
        root.getWorldPosition(anchor);
        anchor.y += 10;
        tmp.set(0, 0, -3).applyQuaternion(root.quaternion);
        anchor.add(tmp);
        anchorSet = true;
      }
      A.copy(anchor);
      root.worldToLocal(A);
      E.copy(NECK_END).applyQuaternion(pivot.quaternion).add(pivot.position);
      dE.set(0, 0.25, -1).normalize().applyQuaternion(pivot.quaternion);
      const L = Math.max(0.5, A.distanceTo(E));
      // leave the cave outward (toward the head, level), come into the head from behind it
      P1.set(E.x - A.x, 0, E.z - A.z);
      if (P1.lengthSq() < 1e-4) P1.set(0, 0, 1);
      P1.normalize().multiplyScalar(L * 0.45).add(A);
      P1.y -= L * 0.08;
      P2.copy(E).addScaledVector(dE, L * 0.38);
      for (let i = 0; i <= NS; i++) bezier(i / NS, C[i]);
      // a slow serpentine wave travelling down the neck, sideways to the curve
      const wv = st.wave;
      // one sideways direction for the whole neck (a per-point one flips where the neck hangs plumb)
      bin.set(E.z - A.z, 0, A.x - E.x);
      if (bin.lengthSq() < 1e-6) bin.set(1, 0, 0);
      bin.normalize();
      for (let i = 1; i < NS; i++) {
        const f = i / NS;
        const amp = Math.min(0.45, L * 0.035) * Math.sin(f * PI) * (st.dead ? 0.2 : 1);
        C[i].addScaledVector(bin, amp * Math.sin(wv - f * 5.0));
      }
      // parallel-transport frames, rings tapering from the cave to the head
      tan.subVectors(C[1], C[0]).normalize();
      nrm.set(0, 1, 0);
      if (Math.abs(nrm.dot(tan)) > 0.95) nrm.set(1, 0, 0);
      nrm.addScaledVector(tan, -nrm.dot(tan)).normalize();
      let acc = 0;
      for (let i = 0; i <= NS; i++) {
        if (i > 0) {
          acc += C[i].distanceTo(C[i - 1]);
          if (i < NS) tan.subVectors(C[i + 1], C[i - 1]).normalize();
          else tan.subVectors(C[i], C[i - 1]).normalize();
          nrm.addScaledVector(tan, -nrm.dot(tan)).normalize();
        }
        bin.crossVectors(tan, nrm);
        const f = i / NS;
        const r = 0.3 - 0.11 * f - 0.02 * ease(0.9, 1, f);
        for (let j = 0; j <= RS; j++) {
          const a = (j / RS) * PI * 2;
          const ca = Math.cos(a), sa = Math.sin(a);
          const k = (i * (RS + 1) + j) * 3;
          tmp.copy(nrm).multiplyScalar(ca).addScaledVector(bin, sa);
          npos[k] = C[i].x + tmp.x * r;
          npos[k + 1] = C[i].y + tmp.y * r;
          npos[k + 2] = C[i].z + tmp.z * r;
          nnrm[k] = tmp.x;
          nnrm[k + 1] = tmp.y;
          nnrm[k + 2] = tmp.z;
          const ku = (i * (RS + 1) + j) * 2;
          nuv[ku] = (j / RS) * 3;
          nuv[ku + 1] = acc / 0.9;
        }
      }
      neckGeo.attributes.position.needsUpdate = true;
      neckGeo.attributes.normal.needsUpdate = true;
      neckGeo.attributes.uv.needsUpdate = true;
    }

    function fire() {
      if (!st.playing) return;
      if (!st.struck && st.ct >= st.def.strikeAt * st.dur) {
        st.struck = true;
        const cb = st.onStrike;
        st.onStrike = null;
        if (cb) cb();
      }
      if (st.ct >= st.dur) {
        if (st.loop) {
          st.ct -= st.dur * Math.floor(st.ct / st.dur);
          st.struck = false;
          return;
        }
        st.playing = false;
        const cb = st.onEnd;
        st.onEnd = null;
        if (!st.def.hold) {
          st.clip = null;
          st.def = null;
        }
        if (cb) cb();
      }
    }

    /** Pose of the head for this frame: pivot offset/rotation and the jaw's opening. */
    function pose() {
      const T = st.t + st.phase;
      // idle: a slow weaving hover, the jaws working
      let x = Math.sin(T * st.rate * 2.1) * 0.18, y = Math.sin(T * st.rate * 3.0) * 0.12, z = 0;
      let pitch = Math.sin(T * st.rate * 2.4 + 1) * 0.08 + (st.guard ? 0.12 : 0), yaw = Math.sin(T * st.rate * 1.7) * 0.18, roll = Math.sin(T * st.rate * 1.3) * 0.08;
      let jawA = 0.12 + 0.1 * Math.max(0, Math.sin(T * 1.3)) + (st.guard ? 0.15 : 0);
      const c = st.clip;
      if (c) {
        const u = clamp(st.ct / st.dur, 0, 1);
        if (c === 'attack' || c === 'snatch') {
          // rear back and gape, lunge and snap shut, (snatch: carry up) and return
          const back = ease(0, 0.42, u) * (1 - ease(0.44, 0.52, u));
          const lunge = ease(0.42, 0.52, u) * (1 - ease(c === 'snatch' ? 0.72 : 0.62, 1, u));
          const lift = c === 'snatch' ? ease(0.55, 0.8, u) * (1 - ease(0.85, 1, u)) : 0;
          z += -0.7 * back + 1.5 * lunge;
          y += 0.45 * back - 0.35 * lunge + 1.1 * lift;
          pitch += -0.45 * back + 0.35 * lunge - 0.5 * lift;
          jawA = jawA * (1 - ease(0, 0.2, u)) + 1.05 * back + 0.9 * ease(0.3, 0.45, u) * (1 - ease(0.47, 0.52, u)) * (1 - back);
          if (u > 0.52) jawA = 0.04 + 0.2 * ease(0.8, 1, u);
          yaw *= 1 - lunge;
          roll += 0.25 * Math.sin(u * 30) * lift;
        } else if (c === 'recoil' || c === 'hit') {
          const k = c === 'hit' ? 0.6 : 1;
          const j = ease(0, 0.18, u) * (1 - ease(0.35, 1, u));
          z -= 0.8 * j * k;
          y += 0.35 * j * k;
          pitch -= 0.6 * j * k;
          roll += 0.3 * Math.sin(u * 40) * j * k;
          jawA = Math.max(jawA, 0.95 * j);
        } else if (c === 'roar') {
          const j = ease(0, 0.25, u) * (1 - ease(0.75, 1, u));
          y += 0.3 * j;
          pitch -= 0.7 * j;
          roll += 0.1 * Math.sin(u * 50) * j;
          jawA = Math.max(jawA, 1.15 * j);
        } else if (c === 'die') {
          const j = ease(0, 1, u);
          const shake = Math.sin(u * 36) * (1 - j) * 0.3;
          y -= 2.2 * j;
          z -= 0.6 * j;
          pitch += 1.0 * j + shake * 0.3;
          roll += 0.6 * j + shake;
          yaw += 0.4 * j;
          x *= 1 - j;
          jawA = 0.7 * j + jawA * (1 - j);
        }
      }
      const fl = st.fl;
      pivot.position.set(x, HEAD_Y + y, z);
      pivot.rotation.set(pitch + fl[0], yaw + fl[1], roll, 'YXZ');
      jaw.rotation.x = clamp(jawA, 0, 1.2);
    }

    const anim = {
      setLocomotion(speed) {
        st.speed = Number.isFinite(speed) ? speed : 0;
      },
      setGuard(on) {
        st.guard = !!on;
      },
      play(clip, o = {}) {
        const name = SCYLLA_CLIPS[clip] ? clip : ALIAS[clip];
        if (!name) return;
        const def = SCYLLA_CLIPS[name];
        st.clip = name;
        st.def = def;
        st.ct = 0;
        st.dur = Math.max(0.05, o.duration > 0 ? o.duration : def.duration);
        st.playing = true;
        st.struck = false;
        st.loop = !!o.loop;
        st.onStrike = o.onStrike || null;
        st.onEnd = o.onEnd || null;
        st.dead = name === 'die';
      },
      stop() {
        st.clip = null;
        st.def = null;
        st.playing = false;
        st.loop = false;
        st.onStrike = st.onEnd = null;
        st.dead = false;
      },
      flinch(dx, dz, strength = 1) {
        const f = root.rotation.y;
        const lz = dx * Math.sin(f) + dz * Math.cos(f), lx = dx * Math.cos(f) - dz * Math.sin(f);
        const k = clamp(strength, 0, 2) * 3;
        st.fl[2] -= lz * k;
        st.fl[3] += lx * k;
      },
      get clip() {
        return st.clip;
      },
      get playing() {
        return st.playing;
      },
      get guard() {
        return st.guard;
      },
      update(gdt) {
        if (disposed) return;
        const step = gdt > 0 ? gdt : 0;
        const dt = Math.min(step, 0.1);
        st.t += dt;
        st.wave += dt * (1.4 + Math.min(2, Math.abs(st.speed)) * 0.8);
        // flinch springs
        const fl = st.fl;
        for (let i = 0; i < 2; i++) {
          fl[i + 2] += (-140 * fl[i] - 12 * fl[i + 2]) * dt;
          fl[i] += fl[i + 2] * dt;
        }
        if (st.clip) {
          st.ct += step;
          if (st.loop && st.ct >= st.dur) st.ct -= st.dur * Math.floor(st.ct / st.dur);
        }
        pose();
        if (visible) rebuildNeck();
        if (st.clip) fire();
      },
    };

    const visual = {
      root,
      mesh: skull,
      kind: 'scyllaHead',
      variant: 'scyllaHead',
      height: 1.2,
      sockets: { head: skull, chest: skull, rightHand: jaw, leftHand: jaw, back: pivot, jaw },
      anim,
      /** The neck's root in world metres (the mouth of Scylla's cave). */
      setAnchor(x, y, z) {
        anchor.set(x, y, z);
        anchorSet = true;
      },
      get anchor() {
        return anchor;
      },
      attach(object3d, socketName) {
        const s = visual.sockets[socketName] || skull;
        s.attach(object3d);
        return object3d;
      },
      setBloodied(amount) {
        const a = Number.isFinite(amount) ? clamp(amount, 0, 1) : 0;
        const lvl = Math.round(a * 4) / 4;
        if (lvl === blood) return;
        blood = lvl;
        skin.color.setRGB(1 - 0.2 * lvl, 1 - 0.55 * lvl, 1 - 0.55 * lvl);
      },
      setVisible(on) {
        visible = !!on;
        root.visible = visible;
      },
      setFrozen() {},
      get frozen() {
        return false;
      },
      dispose() {
        if (disposed) return;
        disposed = true;
        root.removeFromParent();
        neckGeo.dispose();
        skin.dispose();
      },
      get triangles() {
        const t = (g) => (g.index ? g.index.count : g.attributes.position.count) / 3;
        return t(S.upper) + t(S.lower) + t(S.teethU) + t(S.teethL) + t(neckGeo);
      },
    };
    pose();
    return visual;
  }

  return { create };
}
