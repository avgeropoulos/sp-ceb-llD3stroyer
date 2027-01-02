/**
 * Shared kit for the outdoor ("coast") sets: Ismarus, the Lotus-Eaters, the Laestrygonian
 * harbour, Aiaia, Hades, Scheria, the palace forecourt on Ithaca and Laertes' farm.
 *
 * Everything static is merged per material (a Batch collects parts with vertex colour, `ao` and
 * world-scaled uvs, then becomes one mesh), so a whole set costs a handful of draw calls.
 * Materials and their canvas-painted textures are made once per world and shared by every set
 * (same program keys, so no extra shader programs).
 *
 * Builders: black ships, trees (olive, oak, lotus, poplar, willow, fruit, fig), rubble and
 * mudbrick houses, walls, rocks, grass, storage jars, beasts (sheep, pigs, wolves, lions, a dog),
 * ground decals and GPU-animated smoke columns.
 */
import * as THREE from 'three';
import { mergeGeometries, mergeVertices } from 'three/addons/BufferGeometryUtils.js';
import { createRng, clamp, lerp, smoothstep } from '../../../core/math.js';

const _e = new THREE.Euler(0, 0, 0, 'YXZ');
const _q = new THREE.Quaternion();
const _s = new THREE.Vector3();
const _p = new THREE.Vector3();

/** A transform: translate (x, y, z), heading ry (about +Y), then pitch rx and roll rz; s uniform or [sx, sy, sz]. */
export function T(x = 0, y = 0, z = 0, ry = 0, s = 1, rx = 0, rz = 0) {
  _e.set(rx, ry, rz, 'YXZ');
  _q.setFromEuler(_e);
  if (typeof s === 'number') _s.set(s, s, s);
  else _s.set(s[0], s[1], s[2]);
  return new THREE.Matrix4().compose(_p.set(x, y, z), _q, _s);
}

/** m1 · m2 (new matrix). */
export const mul = (a, b) => new THREE.Matrix4().multiplyMatrices(a, b);

// ---------------------------------------------------------------------------------------
// Canvas textures and materials (one set per world)
// ---------------------------------------------------------------------------------------

const MATS = new WeakMap();

function canvasTex(w, h, paint, srgb = true) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  const g = c.getContext('2d');
  paint(g, w, h, createRng(w * 7 + h));
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.anisotropy = 4;
  t.needsUpdate = true;
  return t;
}

/** Light neutral wood: long grain streaks along u, plank seams every quarter. */
function paintWood(g, w, h, R) {
  g.fillStyle = 'rgb(206,190,166)';
  g.fillRect(0, 0, w, h);
  for (let i = 0; i < 420; i++) {
    const y = R.next() * h;
    const l = 20 + R.next() * 160;
    const x = R.next() * w;
    const d = R.next() < 0.6 ? 0 : 255;
    g.strokeStyle = `rgba(${d ? 236 : 120},${d ? 224 : 100},${d ? 200 : 76},${0.08 + R.next() * 0.18})`;
    g.lineWidth = 0.6 + R.next() * 1.6;
    g.beginPath();
    g.moveTo(x, y);
    g.bezierCurveTo(x + l * 0.3, y + (R.next() - 0.5) * 3, x + l * 0.6, y + (R.next() - 0.5) * 3, x + l, y + (R.next() - 0.5) * 2);
    g.stroke();
    if (x + l > w) {
      g.beginPath();
      g.moveTo(x - w, y);
      g.lineTo(x + l - w, y);
      g.stroke();
    }
  }
  // knots
  for (let i = 0; i < 6; i++) {
    const x = R.next() * w;
    const y = R.next() * h;
    g.fillStyle = 'rgba(90,70,50,0.35)';
    g.beginPath();
    g.ellipse(x, y, 4 + R.next() * 4, 2 + R.next() * 1.5, 0, 0, Math.PI * 2);
    g.fill();
  }
  g.fillStyle = 'rgba(60,45,30,0.55)';
  for (let k = 0; k < 4; k++) g.fillRect(0, (k * h) / 4, w, 1.5);
}

/** Mottled clay plaster over faint mudbrick courses (greyish-warm, tinted by vertex colour). */
function paintEarth(g, w, h, R) {
  g.fillStyle = 'rgb(214,204,186)';
  g.fillRect(0, 0, w, h);
  for (let i = 0; i < 900; i++) {
    const x = R.next() * w;
    const y = R.next() * h;
    const r = 2 + R.next() * 14;
    const v = R.next();
    g.fillStyle = v < 0.5 ? `rgba(150,130,100,${0.04 + R.next() * 0.08})` : `rgba(245,238,225,${0.04 + R.next() * 0.08})`;
    for (const [ox, oy] of [[0, 0], [-w, 0], [0, -h], [-w, -h]]) {
      g.beginPath();
      g.arc(x + ox, y + oy, r, 0, Math.PI * 2);
      g.fill();
    }
  }
  // mudbrick courses: 8 rows, staggered joints
  g.strokeStyle = 'rgba(110,90,66,0.14)';
  g.lineWidth = 1.5;
  const rows = 8;
  for (let r = 0; r < rows; r++) {
    const y = (r * h) / rows;
    g.beginPath();
    g.moveTo(0, y);
    g.lineTo(w, y);
    g.stroke();
    const off = r % 2 ? w / 8 : 0;
    for (let k = 0; k < 4; k++) {
      const x = off + (k * w) / 4 + (R.next() - 0.5) * 4;
      g.beginPath();
      g.moveTo(x, y);
      g.lineTo(x, y + h / rows);
      g.stroke();
    }
  }
  // fine grit
  for (let i = 0; i < 2500; i++) {
    g.fillStyle = R.next() < 0.5 ? 'rgba(90,75,55,0.25)' : 'rgba(255,250,240,0.25)';
    g.fillRect(R.next() * w, R.next() * h, 1, 1);
  }
}

/**
 * Leaf-cluster atlas, 2×2 quadrants (each a rounded clump on transparent ground):
 * 0 olive (narrow grey-green, silver undersides), 1 broadleaf (oak, poplar, fig),
 * 2 lotus (bright small leaves, pale flowers, amber fruit), 3 fruit tree (pears and apples).
 */
function paintLeaves(g, w, h, R) {
  g.clearRect(0, 0, w, h);
  const q = w / 2;
  const kinds = [
    { n: 520, len: [9, 15], wid: [2, 3.2], cols: ['#6f7f4e', '#7d8a5a', '#8e9a72', '#a9b09a', '#5e6c40'] },
    { n: 330, len: [10, 17], wid: [5, 8], cols: ['#3d5a26', '#4a6a2c', '#56782f', '#33501f', '#62803a'] },
    { n: 420, len: [7, 11], wid: [3.5, 5], cols: ['#5b8a2f', '#6a9a38', '#7aa845', '#4c7a28'], flowers: '#f3ecbe', fruit: ['#c06a2a', '#a8521e', '#d88a3a'] },
    { n: 360, len: [9, 14], wid: [4.5, 7], cols: ['#46702a', '#527c30', '#5f8a3a', '#3c6224'], fruit: ['#c7c25a', '#b9483a', '#d0b84a', '#a83828'] },
  ];
  kinds.forEach((k, qi) => {
    const ox = (qi % 2) * q;
    const oy = Math.floor(qi / 2) * q;
    g.save();
    g.beginPath();
    g.rect(ox, oy, q, q);
    g.clip();
    const cx = ox + q / 2;
    const cy = oy + q / 2;
    // a few twigs
    g.strokeStyle = 'rgba(70,55,40,1)';
    g.lineWidth = 2;
    for (let i = 0; i < 6; i++) {
      const a = R.next() * Math.PI * 2;
      g.beginPath();
      g.moveTo(cx, cy + q * 0.15);
      g.lineTo(cx + Math.cos(a) * q * 0.35, cy + Math.sin(a) * q * 0.35);
      g.stroke();
    }
    for (let i = 0; i < k.n; i++) {
      // denser in the middle, ragged at the rim
      const a = R.next() * Math.PI * 2;
      const r = Math.pow(R.next(), 0.7) * q * 0.43;
      const x = cx + Math.cos(a) * r;
      const y = cy + Math.sin(a) * r * 0.92;
      const len = lerp(k.len[0], k.len[1], R.next());
      const wid = lerp(k.wid[0], k.wid[1], R.next());
      g.fillStyle = k.cols[Math.floor(R.next() * k.cols.length)];
      g.save();
      g.translate(x, y);
      g.rotate(R.next() * Math.PI * 2);
      g.beginPath();
      g.ellipse(0, 0, len / 2, wid / 2, 0, 0, Math.PI * 2);
      g.fill();
      g.fillStyle = 'rgba(255,255,255,0.12)';
      g.fillRect(-len / 2, -0.4, len, 0.8);
      g.restore();
    }
    if (k.flowers) {
      for (let i = 0; i < 70; i++) {
        const a = R.next() * Math.PI * 2;
        const r = Math.pow(R.next(), 0.6) * q * 0.4;
        const x = cx + Math.cos(a) * r;
        const y = cy + Math.sin(a) * r;
        g.fillStyle = k.flowers;
        for (let p = 0; p < 5; p++) {
          const pa = (p / 5) * Math.PI * 2;
          g.beginPath();
          g.arc(x + Math.cos(pa) * 2.2, y + Math.sin(pa) * 2.2, 1.8, 0, Math.PI * 2);
          g.fill();
        }
        g.fillStyle = '#d8b040';
        g.beginPath();
        g.arc(x, y, 1.2, 0, Math.PI * 2);
        g.fill();
      }
    }
    if (k.fruit) {
      const nf = qi === 2 ? 55 : 40;
      for (let i = 0; i < nf; i++) {
        const a = R.next() * Math.PI * 2;
        const r = Math.pow(R.next(), 0.5) * q * 0.38;
        const x = cx + Math.cos(a) * r;
        const y = cy + Math.sin(a) * r;
        const rr = qi === 2 ? 2.6 + R.next() * 1.2 : 4 + R.next() * 2;
        g.fillStyle = k.fruit[Math.floor(R.next() * k.fruit.length)];
        g.beginPath();
        g.ellipse(x, y, rr * 0.9, rr * (qi === 3 && R.next() < 0.5 ? 1.3 : 1), 0, 0, Math.PI * 2);
        g.fill();
        g.fillStyle = 'rgba(255,255,255,0.35)';
        g.beginPath();
        g.arc(x - rr * 0.3, y - rr * 0.3, rr * 0.3, 0, Math.PI * 2);
        g.fill();
      }
    }
    g.restore();
  });
}

/**
 * Short grass and herbage seen from above: clumps, bare earth showing through, blades, a few
 * stones. Light, so vertex tints (kit.turf) set the hue. Blots wrap, so the tile repeats cleanly.
 */
function paintMeadow(g, w, h, R) {
  g.fillStyle = 'rgb(172,180,134)';
  g.fillRect(0, 0, w, h);
  const wrap = (x, y, r, draw) => {
    for (const ox of x < r ? [0, w] : x > w - r ? [0, -w] : [0]) for (const oy of y < r ? [0, h] : y > h - r ? [0, -h] : [0]) draw(x + ox, y + oy);
  };
  const blot = (x, y, r, col) => {
    g.fillStyle = col;
    wrap(x, y, r, (px, py) => {
      g.beginPath();
      g.arc(px, py, r, 0, Math.PI * 2);
      g.fill();
    });
  };
  // soft clumps of darker and paler growth
  for (let i = 0; i < 260; i++) blot(R.next() * w, R.next() * h, 6 + R.next() * 22, R.next() < 0.5 ? `rgba(104,128,66,${0.12 + R.next() * 0.16})` : `rgba(220,214,160,${0.08 + R.next() * 0.13})`);
  // bare earth between the tufts: small irregular scuffs
  for (let i = 0; i < 46; i++) {
    const x = R.next() * w, y = R.next() * h, r = 3 + R.next() * 8;
    for (let k = 0; k < 5; k++) blot(x + (R.next() - 0.5) * r * 2.4, y + (R.next() - 0.5) * r * 2.4, r * (0.5 + R.next() * 0.6), `rgba(168,140,104,${0.16 + R.next() * 0.16})`);
  }
  // blades: mostly green, some straw, lying every way
  for (let i = 0; i < 5600; i++) {
    const x = R.next() * w;
    const y = R.next() * h;
    const a = R.next() * Math.PI * 2;
    const l = 2 + R.next() * 5;
    const v = R.next();
    g.strokeStyle = v < 0.45 ? 'rgba(62,90,36,0.6)' : v < 0.82 ? 'rgba(212,220,158,0.5)' : 'rgba(150,124,78,0.55)';
    g.lineWidth = 0.8 + R.next();
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
    g.stroke();
  }
  // tussocks: a dark heart with blades thrown out of it
  for (let i = 0; i < 26; i++) {
    const x = 8 + R.next() * (w - 16), y = 8 + R.next() * (h - 16);
    blot(x, y, 3.5 + R.next() * 2, 'rgba(50,72,30,0.4)');
    for (let k = 0; k < 9; k++) {
      const a = R.next() * Math.PI * 2, l = 4 + R.next() * 5;
      g.strokeStyle = R.next() < 0.6 ? 'rgba(74,104,42,0.7)' : 'rgba(196,200,130,0.6)';
      g.lineWidth = 1;
      g.beginPath();
      g.moveTo(x, y);
      g.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l);
      g.stroke();
    }
  }
  // stones: a pale top over its own shadow
  for (let i = 0; i < 14; i++) {
    const x = 6 + R.next() * (w - 12), y = 6 + R.next() * (h - 12), r = 1.4 + R.next() * 2.4;
    blot(x + r * 0.35, y + r * 0.45, r * 1.15, 'rgba(40,44,28,0.45)');
    blot(x, y, r, `rgba(${196 + Math.round(R.next() * 30)},${190 + Math.round(R.next() * 26)},${172 + Math.round(R.next() * 24)},0.9)`);
  }
}

/** Mean linear luminance of the meadow tile (what the anti-tiling sample is weighed against). */
const MEADOW_MEAN = 0.37;

/** The meadow ground material (made on first use: only the green sets need it). */
export function meadowMaterial(api) {
  const m = coastMaterials(api);
  if (!m.meadow) {
    const t = canvasTex(256, 256, paintMeadow);
    m.meadow = new THREE.MeshStandardMaterial({ name: 'coastMeadow', map: t, roughness: 1, metalness: 0, vertexColors: true, polygonOffset: true, polygonOffsetFactor: -1, polygonOffsetUnits: -2 });
    // the anti-tiling second sample (gfx/world/shaders.js `ground`: the cliff's program) lays the
    // tile's own clumps over it again at five times the size, so no two paces of turf match
    api.patch(m.meadow, { key: 'coastMeadow', fog: {}, ao: true, ground: { mean: MEADOW_MEAN, antiTile: 0.45 } });
  }
  return m.meadow;
}

/** The shared materials (cached on the world's own material table). */
export function coastMaterials(api) {
  let m = MATS.get(api.mats);
  if (m) return m;
  const a2c = api.quality !== 'low';
  const wood = canvasTex(256, 256, paintWood);
  const earth = canvasTex(256, 256, paintEarth);
  const leaves = canvasTex(512, 512, paintLeaves);
  leaves.wrapS = leaves.wrapT = THREE.ClampToEdgeWrapping;
  const timber = new THREE.MeshStandardMaterial({ name: 'coastTimber', map: wood, roughness: 0.78, metalness: 0, vertexColors: true });
  api.patch(timber, { key: 'coastTimber', fog: {}, ao: true });
  const clay = new THREE.MeshStandardMaterial({ name: 'coastEarth', map: earth, roughness: 0.96, metalness: 0, vertexColors: true });
  api.patch(clay, { key: 'coastEarth', fog: {}, ao: true });
  const leaf = new THREE.MeshStandardMaterial({
    name: 'coastLeaves', map: leaves, alphaTest: 0.45, alphaToCoverage: a2c, side: THREE.DoubleSide, roughness: 0.9, metalness: 0, vertexColors: true,
  });
  // At low the leaves cast no shadows (see Batch), so nothing darkens the inside of a crown: the cards'
  // per-card occlusion (darker toward the centre and underside) takes more of the sun instead.
  const lowLeaf = api.quality === 'low';
  api.patch(leaf, {
    key: lowLeaf ? 'coastLeavesLow' : 'coastLeaves', fog: {}, ao: true, aoDirect: lowLeaf ? 0.75 : undefined,
    foliage: true, wind: { time: api.time, amp: 0.55 },
  });
  const bronze = new THREE.MeshStandardMaterial({ name: 'coastBronze', color: 0xffffff, roughness: 0.36, metalness: 0.85, vertexColors: true });
  api.patch(bronze, { key: 'coastBronze', fog: {}, ao: true });
  const wet = new THREE.MeshStandardMaterial({ name: 'coastWet', color: 0xffffff, roughness: 0.14, metalness: 0, vertexColors: true });
  api.patch(wet, { key: 'coastWet', fog: {}, ao: true });
  const smoke = makeSmokeMaterial(api);
  m = { timber, clay, leaf, bronze, wet, smoke };
  MATS.set(api.mats, m);
  return m;
}

function makeSmokeMaterial(api) {
  return new THREE.ShaderMaterial({
    name: 'coastSmoke',
    uniforms: {
      map: { value: api.tex.get('smoke') },
      uTime: api.time,
      uLight: api.lit.light,
      uShade: api.lit.shade,
      uWind: { value: new THREE.Vector2(0.18, -0.06) },
      // Puffs emitted before uStart stay hidden, so a column lit at uStart rises from its base.
      uStart: { value: -1e9 },
    },
    vertexShader: /* glsl */ `
      attribute vec4 iBase;   // x, y, z, rise height
      attribute vec4 iSeed;
      attribute vec4 iParam;  // width, grey, spread, alpha
      uniform float uTime;
      uniform float uStart;
      uniform vec2 uWind;
      varying vec2 vUv;
      varying float vAlpha;
      varying float vGrey;
      void main() {
        float life = 9.0 + iSeed.y * 7.0;
        float age = fract( uTime / life + iSeed.x );
        vec3 p = iBase.xyz;
        p.y += age * iBase.w;
        p.xz += uWind * age * age * iBase.w;
        p.x += sin( uTime * 0.3 + iSeed.w * 6.283 ) * iParam.z * age;
        p.z += cos( uTime * 0.23 + iSeed.y * 6.283 ) * iParam.z * age;
        float size = iParam.x * mix( 0.35, 1.0, sqrt( age ) ) * ( 0.75 + 0.5 * iSeed.z );
        vec4 mv = viewMatrix * vec4( p, 1.0 );
        float dist = length( mv.xyz );
        vAlpha = smoothstep( 0.0, 0.12, age ) * ( 1.0 - smoothstep( 0.35, 1.0, age ) ) * iParam.w * smoothstep( 1.5, 5.0, dist );
        vAlpha *= step( uStart, uTime - age * life );
        float rot = iSeed.w * 6.283 + uTime * 0.08 * ( iSeed.x - 0.5 );
        vec2 c = ( uv - 0.5 ) * size * step( 0.01, vAlpha );
        mv.xy += mat2( cos( rot ), sin( rot ), -sin( rot ), cos( rot ) ) * c;
        gl_Position = projectionMatrix * mv;
        vUv = uv;
        vGrey = iParam.y * ( 1.0 - 0.35 * age );
      }
    `,
    fragmentShader: /* glsl */ `
      uniform sampler2D map;
      uniform vec3 uLight;
      uniform vec3 uShade;
      varying vec2 vUv;
      varying float vAlpha;
      varying float vGrey;
      void main() {
        vec4 t = texture2D( map, vUv );
        float a = t.a * vAlpha;
        if ( a < 0.004 ) discard;
        vec3 col = mix( uShade, uLight, 0.55 ) * vGrey;
        gl_FragColor = vec4( col, a );
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }
    `,
    transparent: true,
    depthWrite: false,
    fog: false,
  });
}

// ---------------------------------------------------------------------------------------
// Per-quality budget for the leaf canopies
// ---------------------------------------------------------------------------------------

/**
 * Leaf cards are the costliest draw in the green sets: overlapping alpha-tested, double-sided
 * cards several layers deep, where discard turns off the tile GPUs' early depth rejection. Lower
 * qualities keep a share of each canopy's cards (`keep`) and make the survivors a little larger
 * (`size`) so the crowns still read full; the fill cost goes as keep · size².
 */
export const LEAF_BUDGET = Object.freeze({
  low: Object.freeze({ keep: 0.6, size: 1.18 }),
  medium: Object.freeze({ keep: 0.8, size: 1.06 }),
  high: Object.freeze({ keep: 1, size: 1 }),
});
export const leafBudget = (quality) => LEAF_BUDGET[quality] || LEAF_BUDGET.medium;

/**
 * Whether card k of a canopy survives at share `keep`, evenly spread over the cards (Bresenham,
 * phased so card 0 always stays and no canopy goes bare). The cards sit at random depths in the
 * crown, so this thins every layer alike: the inner, darker cards that give a crown its depth stay
 * in proportion (keeping only the outer shell reads hollow).
 */
export const keepCard = (k, keep) => keep >= 1 || Math.floor((k + 1) * keep + 1 - keep) > Math.floor(k * keep + 1 - keep);

/**
 * Leaves draw after the rest of the opaque scene (alpha-tested materials sort with the opaques), so
 * trunks, walls and ground in front have already written depth and hidden leaf fragments are
 * rejected before their texture fetch and lighting.
 */
const LEAF_ORDER = 5;

// ---------------------------------------------------------------------------------------
// Batches
// ---------------------------------------------------------------------------------------

const KEEP = new Set(['position', 'normal', 'uv', 'sway']);

class Batch {
  constructor(kit, mat, o) {
    this.kit = kit;
    this.mat = mat;
    // At low the leaf cards cast no sun shadows: alpha-tested cards re-drawn into the shadow map
    // every frame were most of its cost (trunks, walls and houses are opaque and cheap, and their
    // long shadows carry the dusk and noon looks, so they keep casting).
    this.cast = !!o.cast && !(kit.api.quality === 'low' && mat === kit.M.leaf);
    this.receive = o.receive !== false;
    this.uv = o.uv || 0;
    this.sway = !!o.sway;
    this.name = o.name || mat.name;
    this.ao = o.ao;
    this.parts = [];
    this.order = o.order ?? (mat === kit.M.leaf ? LEAF_ORDER : undefined);
  }

  /**
   * Adds a geometry. o: { m: Matrix4, c: [r,g,b] | (x,y,z,ny) => [r,g,b], ao: number | fn,
   * uv: tile size in m for world-space uvs (0: keep the geometry's), sway: number | (y) => number }
   */
  add(g, o = {}) {
    if (!g.index) {
      const n = g.attributes.position.count;
      const idx = new (n > 65535 ? Uint32Array : Uint16Array)(n);
      for (let i = 0; i < n; i++) idx[i] = i;
      g.setIndex(new THREE.BufferAttribute(idx, 1));
    }
    for (const k of Object.keys(g.attributes)) if (!KEEP.has(k)) g.deleteAttribute(k);
    if (!g.attributes.normal) g.computeVertexNormals();
    if (o.m) g.applyMatrix4(o.m);
    const pos = g.attributes.position;
    const nrm = g.attributes.normal;
    const n = pos.count;
    if (!g.attributes.uv) g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(n * 2), 2));
    const uv = g.attributes.uv;
    const tile = o.uv ?? this.uv;
    const col = new Float32Array(n * 3);
    const ao = new Float32Array(n);
    const c = o.c || [1, 1, 1];
    const cf = typeof c === 'function';
    const aoO = o.ao ?? this.ao ?? 'ground';
    const gh = this.kit.gh;
    const j = o.j ? 1 + (this.kit.R.next() - 0.5) * o.j : 1;
    for (let i = 0; i < n; i++) {
      const x = pos.getX(i);
      const y = pos.getY(i);
      const z = pos.getZ(i);
      const nx = nrm.getX(i);
      const ny = nrm.getY(i);
      const nz = nrm.getZ(i);
      if (tile) {
        const ax = Math.abs(nx);
        const ay = Math.abs(ny);
        const az = Math.abs(nz);
        if (ay >= ax && ay >= az) uv.setXY(i, x / tile, z / tile);
        else if (ax >= az) uv.setXY(i, z / tile, y / tile);
        else uv.setXY(i, x / tile, y / tile);
      }
      const cc = cf ? c(x, y, z, ny, i) : c;
      col[i * 3] = cc[0] * j;
      col[i * 3 + 1] = cc[1] * j;
      col[i * 3 + 2] = cc[2] * j;
      let a;
      if (typeof aoO === 'number') a = aoO;
      else if (typeof aoO === 'function') a = aoO(x, y, z, ny, i);
      else {
        const d = y - gh(x, z);
        a = 0.45 + 0.55 * smoothstep(-0.15, 1.3, d);
        if (ny < -0.4) a *= 0.75;
      }
      ao[i] = a;
    }
    g.setAttribute('color', new THREE.BufferAttribute(col, 3));
    g.setAttribute('ao', new THREE.BufferAttribute(ao, 1));
    if (this.sway) {
      if (!g.attributes.sway) {
        const sw = new Float32Array(n);
        const s = o.sway ?? 0;
        for (let i = 0; i < n; i++) sw[i] = typeof s === 'function' ? s(pos.getY(i), i) : s;
        g.setAttribute('sway', new THREE.BufferAttribute(sw, 1));
      }
    } else if (g.attributes.sway) g.deleteAttribute('sway');
    this.parts.push(g);
    return g;
  }

  build(group) {
    if (!this.parts.length) return null;
    const g = mergeGeometries(this.parts, false);
    for (const p of this.parts) p.dispose();
    this.parts.length = 0;
    if (!g) {
      console.warn(`kit-coast: merge failed for ${this.name}`);
      return null;
    }
    g.computeBoundingSphere();
    g.computeBoundingBox();
    const mesh = new THREE.Mesh(g, this.mat);
    mesh.name = this.name;
    mesh.castShadow = this.cast;
    mesh.receiveShadow = this.receive;
    mesh.matrixAutoUpdate = false;
    if (this.order !== undefined) mesh.renderOrder = this.order;
    mesh.updateMatrix();
    group.add(mesh);
    return mesh;
  }
}

// ---------------------------------------------------------------------------------------
// Primitive geometry
// ---------------------------------------------------------------------------------------

export const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
/** Box standing on y = 0. */
export const boxUp = (w, h, d) => new THREE.BoxGeometry(w, h, d).translate(0, h / 2, 0);
/** Cylinder standing on y = 0. */
export const cyl = (rt, rb, h, seg = 8, open = false) => new THREE.CylinderGeometry(rt, rb, h, seg, 1, open).translate(0, h / 2, 0);
export const ellip = (rx, ry, rz, ws = 10, hs = 7) => new THREE.SphereGeometry(1, ws, hs).scale(rx, ry, rz);
export const cone = (r, h, seg = 8) => new THREE.ConeGeometry(r, h, seg).translate(0, h / 2, 0);

/** A tapered tube along points [[x,y,z]...], radius r0 → r1. */
export function tube(points, r0, r1, radial = 6, smooth = 0) {
  let P = points.map((p) => new THREE.Vector3(p[0], p[1], p[2]));
  if (smooth > 0) P = new THREE.CatmullRomCurve3(P).getPoints(smooth);
  const n = P.length;
  const Tn = [];
  for (let i = 0; i < n; i++) {
    const a = P[Math.max(0, i - 1)];
    const b = P[Math.min(n - 1, i + 1)];
    Tn.push(new THREE.Vector3().subVectors(b, a).normalize());
  }
  const t0 = Tn[0];
  const ref = Math.abs(t0.y) < 0.9 ? new THREE.Vector3(0, 1, 0) : new THREE.Vector3(1, 0, 0);
  let Nv = new THREE.Vector3().crossVectors(t0, ref).normalize();
  const len = [0];
  for (let i = 1; i < n; i++) len.push(len[i - 1] + P[i].distanceTo(P[i - 1]));
  const L = len[n - 1] || 1;
  const pos = [];
  const nor = [];
  const uv = [];
  const idx = [];
  const B = new THREE.Vector3();
  for (let i = 0; i < n; i++) {
    const t = Tn[i];
    Nv = Nv.sub(t.clone().multiplyScalar(Nv.dot(t))).normalize();
    B.crossVectors(t, Nv);
    const r = lerp(r0, r1, len[i] / L);
    for (let j = 0; j <= radial; j++) {
      const a = (j / radial) * Math.PI * 2;
      const cx = Math.cos(a);
      const sx = Math.sin(a);
      const dx = Nv.x * cx + B.x * sx;
      const dy = Nv.y * cx + B.y * sx;
      const dz = Nv.z * cx + B.z * sx;
      pos.push(P[i].x + dx * r, P[i].y + dy * r, P[i].z + dz * r);
      nor.push(dx, dy, dz);
      uv.push(len[i] / 1.2, j / radial);
    }
  }
  const rw = radial + 1;
  for (let i = 0; i < n - 1; i++) {
    for (let j = 0; j < radial; j++) {
      const a = i * rw + j;
      idx.push(a, a + 1, a + rw, a + 1, a + rw + 1, a + rw);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
  g.setIndex(idx);
  return g;
}

/** A quad in the local XY plane, centre at origin, normal +Z. */
export function quad(w, h, u0 = 0, v0 = 0, u1 = 1, v1 = 1) {
  const g = new THREE.PlaneGeometry(w, h);
  const uv = g.attributes.uv;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, lerp(u0, u1, uv.getX(i)), lerp(v0, v1, uv.getY(i)));
  return g;
}

// ---------------------------------------------------------------------------------------
// The kit
// ---------------------------------------------------------------------------------------

/**
 * A switch for box colliders already handed to the world: off parks them far away (the world keeps
 * the same objects, so it works in the middle of a scene), on puts them back.
 */
export function colliderSwitch(cols) {
  const at = cols.map((c) => [c.min[0], c.max[0]]);
  return (on) => {
    for (let i = 0; i < cols.length; i++) {
      cols[i].min[0] = at[i][0] + (on ? 0 : 1e4);
      cols[i].max[0] = at[i][1] + (on ? 0 : 1e4);
    }
  };
}

export function createKit(api, seed = 1) {
  const { layout } = api;
  const R = createRng(seed);
  const N = layout.noise;
  const gh = (x, z) => layout.groundHeight(x, z);
  const M = coastMaterials(api);
  const batches = [];
  const colliders = [];
  const smokes = [];
  const kit = { api, R, N, gh, M, T, mul, colliders };

  kit.batch = (mat, o = {}) => {
    const b = new Batch(kit, mat, o);
    batches.push(b);
    return b;
  };
  /** Axis-aligned box collider. */
  kit.col = (x0, y0, z0, x1, y1, z1) => {
    colliders.push({ type: 'box', min: [Math.min(x0, x1), Math.min(y0, y1), Math.min(z0, z1)], max: [Math.max(x0, x1), Math.max(y0, y1), Math.max(z0, z1)] });
  };
  /** Lowest and highest ground over a rectangle (sampled). */
  kit.groundRange = (x0, z0, x1, z1) => {
    let lo = Infinity;
    let hi = -Infinity;
    for (let i = 0; i <= 3; i++) {
      for (let j = 0; j <= 3; j++) {
        const y = gh(lerp(x0, x1, i / 3), lerp(z0, z1, j / 3));
        lo = Math.min(lo, y);
        hi = Math.max(hi, y);
      }
    }
    return [lo, hi];
  };
  kit.mark = (x, z, dy = 0) => [+x.toFixed(2), +(gh(x, z) + dy).toFixed(2), +z.toFixed(2)];

  /** Turns all batches into meshes in `group`; returns the group. */
  kit.finish = (group) => {
    group.matrixAutoUpdate = false;
    for (const b of batches) b.build(group);
    const plain = smokes.filter((s) => !s.layer);
    if (plain.length) group.add(buildSmoke(plain, M.smoke, 'smoke'));
    for (const layer of new Set(smokes.filter((s) => s.layer).map((s) => s.layer))) {
      // Same shader as M.smoke (one program), own uniforms.
      const mesh = buildSmoke(smokes.filter((s) => s.layer === layer), makeSmokeMaterial(api), 'smoke:' + layer);
      kit.smokeLayers[layer] = mesh;
      group.add(mesh);
    }
    group.updateMatrixWorld(true);
    return group;
  };

  // --- Noise-roughened box (rubble, mudbrick) ---
  kit.rbox = (w, h, d, amp = 0.04, step = 0.45) => {
    const g = new THREE.BoxGeometry(w, h, d, Math.max(1, Math.round(w / step)), Math.max(1, Math.round(h / step)), Math.max(1, Math.round(d / step)));
    const p = g.attributes.position;
    const s = R.next() * 100;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i);
      const y = p.getY(i);
      const z = p.getZ(i);
      const f = 1.7;
      p.setXYZ(i, x + amp * N.noise3(x * f + s, y * f, z * f), y + amp * 0.5 * N.noise3(x * f, y * f + s, z * f), z + amp * N.noise3(x * f, y * f, z * f + s));
    }
    g.computeVertexNormals();
    return g;
  };

  /** A rough boulder of about `size` radius, flattened by `flat`. */
  kit.rockGeo = (size, flat = 0.6, detail = 1) => {
    let g = new THREE.IcosahedronGeometry(1, detail);
    g.deleteAttribute('normal');
    g.deleteAttribute('uv');
    g = mergeVertices(g);
    const p = g.attributes.position;
    const s = R.next() * 50;
    const sx = size * (0.8 + R.next() * 0.45);
    const sz = size * (0.8 + R.next() * 0.45);
    const sy = size * flat;
    for (let i = 0; i < p.count; i++) {
      let x = p.getX(i);
      let y = p.getY(i);
      let z = p.getZ(i);
      const d = 1 + 0.24 * N.noise3(x * 1.2 + s, y * 1.2, z * 1.2) + 0.08 * N.noise3(x * 3 + s, y * 3, z * 3);
      x *= d;
      y *= d;
      z *= d;
      if (y < -0.3) y = -0.3 + (y + 0.3) * 0.3;
      p.setXYZ(i, x * sx, y * sy, z * sz);
    }
    g.computeVertexNormals();
    return g;
  };
  /** Places a rock on the ground. */
  kit.rock = (b, x, z, size, o = {}) => {
    const g = kit.rockGeo(size, o.flat ?? 0.55 + R.next() * 0.3);
    const y = (o.y ?? gh(x, z)) + size * (o.lift ?? 0.05);
    const t = o.tint || [0.95, 0.92, 0.88];
    b.add(g, { m: T(x, y, z, R.next() * 6.28, 1, (R.next() - 0.5) * 0.3, (R.next() - 0.5) * 0.3), c: t, j: 0.2, uv: 1.6 });
  };

  // --- Grass and scrub cards (api.mats.grass / scrub, which sway) ---
  kit.tuft = (b, x, z, w = 0.8, h = 0.55, tint = [1, 1, 1], quads = 3) => {
    const y0 = gh(x, z) - 0.03;
    const pos = [];
    const nor = [];
    const uv = [];
    const sw = [];
    const idx = [];
    const rot = R.next() * Math.PI;
    for (let k = 0; k < quads; k++) {
      const a = rot + (k / quads) * Math.PI;
      const dx = Math.cos(a) * w * 0.5;
      const dz = Math.sin(a) * w * 0.5;
      const lx = (R.next() - 0.5) * 0.15;
      const lz = (R.next() - 0.5) * 0.15;
      const base = pos.length / 3;
      pos.push(x - dx, y0, z - dz, x + dx, y0, z + dz, x + dx + lx, y0 + h, z + dz + lz, x - dx + lx, y0 + h, z - dz + lz);
      uv.push(0, 0, 1, 0, 1, 1, 0, 1);
      sw.push(0, 0, 1, 1);
      for (let i = 0; i < 4; i++) nor.push(0, 1, 0);
      idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setAttribute('sway', new THREE.Float32BufferAttribute(sw, 1));
    g.setIndex(idx);
    b.add(g, { c: tint, j: 0.25, ao: (px, py) => 0.65 + 0.35 * clamp((py - y0) / h, 0, 1) });
  };

  // --- Leaf canopies (M.leaf) ---
  const LEAF = leafBudget(api.quality);
  /**
   * Cards scattered in an ellipsoid (cx, cy, cz, radii rx, ry, rz) from atlas quadrant q.
   * o: { n, size, tint, hang (vertical hanging cards), up (normal bias) }
   */
  kit.canopy = (b, cx, cy, cz, rx, ry, rz, q, o = {}) => {
    const n = o.n ?? 12;
    const size = (o.size ?? 1.6) * LEAF.size;
    const tint = o.tint || [1, 1, 1];
    const u0 = (q % 2) * 0.5;
    const v0 = q < 2 ? 0.5 : 0; // canvas row 0 is the top of the texture (flipY)
    const pos = [];
    const nor = [];
    const uv = [];
    const sw = [];
    const idx = [];
    const col = [];
    const aoA = [];
    for (let k = 0; k < n; k++) {
      let px;
      let py;
      let pz;
      do {
        px = R.next() * 2 - 1;
        py = R.next() * 2 - 1;
        pz = R.next() * 2 - 1;
      } while (px * px + py * py + pz * pz > 1);
      const rr = Math.hypot(px, py, pz);
      const push = 0.35 + 0.65 * rr;
      const ux = rr > 0 ? px / rr : 0;
      const uy = rr > 0 ? py / rr : 1;
      const uz = rr > 0 ? pz / rr : 0;
      px = cx + ux * push * rx;
      py = cy + uy * push * ry;
      pz = cz + uz * push * rz;
      const s = size * (0.75 + R.next() * 0.5);
      // card axes
      let ax;
      let ay;
      if (o.hang) {
        const a = R.next() * Math.PI;
        ax = [Math.cos(a), 0, Math.sin(a)];
        ay = [0, 1, 0];
      } else {
        const a = R.next() * Math.PI * 2;
        const tilt = (R.next() - 0.5) * 1.6;
        ax = [Math.cos(a), 0, Math.sin(a)];
        ay = [-Math.sin(a) * Math.sin(tilt), Math.cos(tilt), Math.cos(a) * Math.sin(tilt)];
      }
      const hx = s * 0.5;
      const hy = s * 0.5 * (o.hang ? 1.5 : 1);
      const yoff = o.hang ? -hy * 0.6 : 0;
      const corners = [[-1, -1], [1, -1], [1, 1], [-1, 1]];
      const flip = R.next() < 0.5;
      const nb = o.up ?? 0.5;
      let nx = ux;
      let ny = uy + nb;
      let nz = uz;
      const nl = Math.hypot(nx, ny, nz) || 1;
      nx /= nl;
      ny /= nl;
      nz /= nl;
      const a0 = clamp(0.55 + 0.45 * rr + 0.1 * uy, 0.4, 1);
      for (const [sx, sy] of corners) {
        pos.push(px + ax[0] * hx * sx + ay[0] * hy * sy, py + yoff + ax[1] * hx * sx + ay[1] * hy * sy, pz + ax[2] * hx * sx + ay[2] * hy * sy);
        nor.push(nx, ny, nz);
        const uu = flip ? 1 - (sx + 1) / 2 : (sx + 1) / 2;
        uv.push(u0 + uu * 0.5, v0 + ((sy + 1) / 2) * 0.5);
        sw.push(o.hang ? (sy > 0 ? 0.5 : 1.2) : 0.6 + 0.3 * sy);
        const tj = 0.88 + R.next() * 0.12;
        col.push(tint[0] * tj, tint[1] * tj, tint[2] * tj);
        aoA.push(a0);
      }
    }
    // Every card is generated (so the kit's seeded random stream, and with it the rest of the set,
    // colliders included, is the same at every quality); the ones this quality drops are cut here.
    let w = 0;
    for (let k = 0; k < n; k++) {
      if (!keepCard(k, LEAF.keep)) continue;
      if (w !== k) {
        for (let i = 0; i < 12; i++) pos[w * 12 + i] = pos[k * 12 + i];
        for (let i = 0; i < 12; i++) nor[w * 12 + i] = nor[k * 12 + i];
        for (let i = 0; i < 12; i++) col[w * 12 + i] = col[k * 12 + i];
        for (let i = 0; i < 8; i++) uv[w * 8 + i] = uv[k * 8 + i];
        for (let i = 0; i < 4; i++) sw[w * 4 + i] = sw[k * 4 + i];
        for (let i = 0; i < 4; i++) aoA[w * 4 + i] = aoA[k * 4 + i];
      }
      const base = w * 4;
      idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
      w++;
    }
    pos.length = nor.length = col.length = w * 12;
    uv.length = w * 8;
    sw.length = aoA.length = w * 4;
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    g.setAttribute('sway', new THREE.Float32BufferAttribute(sw, 1));
    g.setIndex(idx);
    b.add(g, { c: (x, y, z, ny, i) => [col[i * 3], col[i * 3 + 1], col[i * 3 + 2]], ao: (x, y, z, ny, i) => aoA[i] });
  };

  const TREES = {
    olive: { h: 1.3, r: 0.26, br: 4, top: [2.3, 3.2], can: [2.1, 1.25, 2.1], cy: 3.0, n: 24, size: 1.8, q: 0, bark: [0.2, 0.18, 0.15], twist: 0.9 },
    oak: { h: 3.2, r: 0.34, br: 5, top: [4.5, 6.2], can: [3.6, 2.6, 3.6], cy: 6.0, n: 26, size: 2.3, q: 1, bark: [0.2, 0.17, 0.14], twist: 0.25, tint: [0.78, 0.86, 0.72] },
    lotus: { h: 0.9, r: 0.1, br: 4, top: [1.5, 2.1], can: [1.7, 1.15, 1.7], cy: 2.1, n: 22, size: 1.3, q: 2, bark: [0.3, 0.22, 0.16], twist: 0.6, stems: 3 },
    poplar: { h: 5, r: 0.3, br: 4, top: [6, 10], can: [2.0, 5.5, 2.0], cy: 8.5, n: 42, size: 2.2, q: 1, bark: [0.3, 0.29, 0.28], twist: 0.1, tint: [0.42, 0.48, 0.4] },
    willow: { h: 2.0, r: 0.3, br: 5, top: [3.2, 4.2], can: [2.8, 1.8, 2.8], cy: 4.2, n: 22, size: 1.6, q: 0, bark: [0.22, 0.19, 0.16], twist: 0.4, hang: true, tint: [0.62, 0.72, 0.55] },
    fruit: { h: 1.3, r: 0.14, br: 4, top: [2.2, 2.9], can: [1.7, 1.4, 1.7], cy: 2.9, n: 14, size: 1.5, q: 3, bark: [0.26, 0.21, 0.17], twist: 0.3 },
    fig: { h: 0.8, r: 0.16, br: 5, top: [1.8, 2.6], can: [2.4, 1.4, 2.4], cy: 2.5, n: 16, size: 1.8, q: 1, bark: [0.42, 0.4, 0.37], twist: 0.3, stems: 2, tint: [1.05, 1.1, 0.95] },
  };

  /** A tree of `kind` at (x, z): trunk and branches into `bark` (timber), leaves into `leaf`. */
  kit.tree = (bark, leaf, kind, x, z, s = 1, o = {}) => {
    const K = TREES[kind];
    const y0 = gh(x, z) - 0.15;
    const tint = o.tint || K.tint || [1, 1, 1];
    const lean = [(R.next() - 0.5) * K.twist, (R.next() - 0.5) * K.twist];
    const stems = K.stems || 1;
    const tops = [];
    for (let st = 0; st < stems; st++) {
      const sa = R.next() * 6.28;
      const so = stems > 1 ? 0.18 * s : 0;
      const bx = x + Math.cos(sa) * so;
      const bz = z + Math.sin(sa) * so;
      const h = K.h * s * (0.85 + R.next() * 0.3);
      const tx = bx + lean[0] * h + (stems > 1 ? Math.cos(sa) * 0.4 * s : 0);
      const tz = bz + lean[1] * h + (stems > 1 ? Math.sin(sa) * 0.4 * s : 0);
      const jit = () => (R.next() - 0.5) * K.twist * 0.7 * s;
      const p1 = [lerp(bx, tx, 0.3) + jit(), y0 + h * 0.33, lerp(bz, tz, 0.3) + jit()];
      const p2 = [lerp(bx, tx, 0.66) + jit(), y0 + h * 0.66, lerp(bz, tz, 0.66) + jit()];
      const rad = (K.r * s) / Math.sqrt(stems);
      bark.add(tube([[bx, y0, bz], p1, p2, [tx, y0 + h, tz]], rad * 1.35, rad * 0.8, kind === 'olive' || kind === 'oak' ? 7 : 5, 8), { c: o.bark || K.bark, j: 0.15 });
      tops.push([tx, y0 + h, tz, rad * 0.8]);
    }
    const ccx = x + lean[0] * K.h * s;
    const ccz = z + lean[1] * K.h * s;
    for (let k = 0; k < K.br; k++) {
      const t = tops[k % tops.length];
      const a = (k / K.br) * 6.28 + R.next() * 0.8;
      const tr = lerp(K.top[0], K.top[1], R.next()) * s;
      const rr = K.can[0] * s * (0.45 + R.next() * 0.35);
      const ex = ccx + Math.cos(a) * rr;
      const ez = ccz + Math.sin(a) * rr;
      const mid = [lerp(t[0], ex, 0.45), lerp(t[1], y0 + tr, 0.6), lerp(t[2], ez, 0.45)];
      bark.add(tube([[t[0], t[1] - 0.25, t[2]], mid, [ex, y0 + tr, ez]], t[3] * 0.85, t[3] * 0.3, 5, 5), { c: o.bark || K.bark, j: 0.15 });
    }
    kit.canopy(leaf, ccx, y0 + K.cy * s, ccz, K.can[0] * s, K.can[1] * s, K.can[2] * s, o.q ?? K.q, {
      n: Math.round(K.n * (o.dense ?? 1)), size: K.size * s, tint, hang: K.hang,
    });
    if (o.col) {
      const r = Math.max(0.22, K.r * s);
      kit.col(x - r, y0, z - r, x + r, y0 + 2.2, z + r);
    }
    return { x, z, r: K.r * s };
  };

  // --- Black ships ---
  /**
   * A beached or moored black ship. o: { x, z, y (keel), yaw (bow heading: 0 → +x, π/2 → −z),
   * L, beam, H, onWater, mast: 'down' | 'up', oars: 'stowed' | 'out', props (shores) }.
   * Returns world points { stern, bow, sternTop }.
   */
  kit.ship = (bWood, bCloth, o) => {
    const L = o.L ?? 13;
    const Bm = o.beam ?? 2.5;
    const H = o.H ?? 1.3;
    const S = 26;
    const G = 6;
    const W = T(o.x, o.y, o.z, o.yaw ?? 0);
    const halfB = (t) => (Bm / 2) * Math.pow(Math.max(0, Math.sin(Math.PI * clamp(t, 0, 1))), t > 0.5 ? 0.62 : 0.5);
    const keelY = (t) => 0.32 * Math.pow(Math.abs(2 * t - 1), 3) + (t < 0.5 ? 0.12 * Math.pow(1 - 2 * t, 4) : 0);
    const gunY = (t) => H + 0.38 * Math.pow(Math.abs(2 * t - 1), 2.4) + (t < 0.5 ? 0.25 * Math.pow(1 - 2 * t, 5) : 0);
    const sect = (t, j, inset) => {
      // j in [-G, G]; returns [side(z), y]
      const th = (Math.abs(j) / G) * (Math.PI / 2);
      const hb = Math.max(0, halfB(t) - inset);
      const side = hb * Math.pow(Math.sin(th), 0.72) * Math.sign(j);
      const ky = keelY(t) + inset * 1.2;
      const y = ky + (gunY(t) - ky) * (1 - Math.cos(th));
      return [side, y];
    };
    const pos = [];
    const idx = [];
    const col = [];
    const uv = [];
    const ring = 2 * G + 1;
    const BLACK = [0.045, 0.04, 0.036];
    const RED = [0.5, 0.11, 0.06];
    const OCHRE = [0.62, 0.42, 0.16];
    const INNER = [0.24, 0.16, 0.1];
    const layer = (inset, colour) => {
      const base = pos.length / 3;
      for (let i = 0; i <= S; i++) {
        const t = i / S;
        const xl = -L / 2 + t * L;
        for (let j = -G; j <= G; j++) {
          const [zz, y] = sect(t, j, inset);
          pos.push(xl, y, zz);
          uv.push(xl / 1.6, y / 0.45 + (j < 0 ? 0 : 0.5));
          col.push(...colour(t, y));
        }
      }
      return base;
    };
    const outer = layer(0, (t, y) => {
      const top = gunY(t);
      if (y > top - 0.09) return OCHRE;
      if (t > 0.78 && y > top - 0.5) return RED; // the red cheeks at the bow
      return BLACK;
    });
    const inner = layer(0.07, () => INNER);
    for (let i = 0; i < S; i++) {
      for (let j = 0; j < ring - 1; j++) {
        const a = outer + i * ring + j;
        idx.push(a, a + ring, a + 1, a + 1, a + ring, a + ring + 1);
        const b = inner + i * ring + j;
        idx.push(b, b + 1, b + ring, b + 1, b + ring + 1, b + ring);
      }
      // gunwale caps (both sides)
      for (const j of [0, ring - 1]) {
        const a = outer + i * ring + j;
        const b = inner + i * ring + j;
        if (j === 0) idx.push(a, b, a + ring, b, b + ring, a + ring);
        else idx.push(a, a + ring, b, b, a + ring, b + ring);
      }
    }
    const hull = new THREE.BufferGeometry();
    hull.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    hull.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2));
    hull.setIndex(idx);
    hull.computeVertexNormals();
    const hullCol = col;
    bWood.add(hull, { m: W, c: (x, y, z, ny, i) => [hullCol[i * 3], hullCol[i * 3 + 1], hullCol[i * 3 + 2]] });

    const add = (g, m, c, j = 0) => bWood.add(g, { m: mul(W, m), c, j });
    const addL = (g, c) => bWood.add(g, { m: W, c });
    // Stern post: rises and curls forward over the ship.
    const sx = -L / 2;
    const sy = keelY(0);
    addL(tube([[sx + 0.6, sy + 0.05, 0], [sx + 0.05, sy + 0.5, 0], [sx - 0.35, gunY(0) + 0.3, 0], [sx - 0.45, gunY(0) + 1.3, 0], [sx - 0.15, gunY(0) + 2.1, 0], [sx + 0.35, gunY(0) + 2.35, 0], [sx + 0.62, gunY(0) + 2.1, 0]], 0.17, 0.06, 6, 16), BLACK);
    // Bow: a stem post with a bird-head finial and a projecting forefoot.
    const bx = L / 2;
    const by = keelY(1);
    addL(tube([[bx - 0.6, by + 0.05, 0], [bx - 0.05, by + 0.35, 0], [bx + 0.18, gunY(1) - 0.1, 0], [bx + 0.3, gunY(1) + 0.55, 0], [bx + 0.22, gunY(1) + 0.95, 0]], 0.15, 0.07, 6, 10), BLACK);
    add(ellip(0.16, 0.1, 0.08, 7, 5), T(bx + 0.33, gunY(1) + 0.98, 0, 0, 1, 0, -0.35), BLACK);
    addL(tube([[bx - 1.2, by - 0.05, 0], [bx + 0.1, by + 0.02, 0], [bx + 0.75, by + 0.12, 0]], 0.16, 0.05, 6), BLACK);
    // Painted eyes on both bows.
    const te = 0.9;
    const ye = lerp(keelY(te), gunY(te), 0.62);
    const hbE = halfB(te) * Math.pow(Math.sin(Math.acos(1 - (ye - keelY(te)) / (gunY(te) - keelY(te)))), 0.72);
    const slope = Math.atan2(halfB(te - 0.02) - halfB(te + 0.02), (0.04 * L));
    for (const sgn of [-1, 1]) {
      const mE = T(L * (te - 0.5), ye, sgn * (hbE + 0.012), sgn > 0 ? slope : Math.PI - slope);
      add(new THREE.CircleGeometry(0.2, 14), mul(mE, T(0, 0, 0)), [0.62, 0.12, 0.07]);
      add(new THREE.CircleGeometry(0.15, 14), mul(mE, T(0, 0, 0.004)), [0.86, 0.82, 0.7]);
      add(new THREE.CircleGeometry(0.075, 10), mul(mE, T(0.02, 0, 0.008)), [0.02, 0.02, 0.02]);
    }
    // Thwarts (benches) and short decks at bow and stern.
    const nTh = Math.round(L / 1.25) - 3;
    for (let k = 0; k < nTh; k++) {
      const t = lerp(0.2, 0.8, k / (nTh - 1));
      const y = gunY(t) - 0.32;
      const w = 2 * halfB(t) * 0.92;
      add(box(0.22, 0.06, w), T(L * (t - 0.5), y, 0), [0.55, 0.4, 0.27], 0.2);
    }
    for (const [t0, t1] of [[0.05, 0.17], [0.86, 0.95]]) {
      const t = (t0 + t1) / 2;
      add(box(L * (t1 - t0), 0.06, 2 * halfB(t) * 0.86), T(L * (t - 0.5), gunY(t) - 0.2, 0), [0.45, 0.33, 0.22]);
    }
    // Mast: lowered onto a crutch at the stern, or stepped.
    if (o.mast === 'up') {
      add(cyl(0.07, 0.11, 7.5, 7), T(-L * 0.02, keelY(0.5) + 0.1, 0), [0.6, 0.45, 0.3]);
      add(cyl(0.05, 0.05, 4.2, 6), T(-L * 0.02, keelY(0.5) + 6.6, -2.1, 0, 1, Math.PI / 2), [0.55, 0.42, 0.28]);
      // furled sail on the yard
      if (bCloth) bCloth.add(cyl(0.13, 0.13, 3.8, 7), { m: mul(W, T(-L * 0.02, keelY(0.5) + 6.45, -1.9, 0, 1, Math.PI / 2)), c: [0.92, 0.86, 0.74] });
    } else {
      const cx = -L * 0.36;
      const cy = gunY(0.14) + 0.45;
      add(cyl(0.05, 0.06, cy - keelY(0.14), 5), T(cx, keelY(0.14), 0), [0.5, 0.38, 0.26]);
      add(box(0.08, 0.3, 0.4), T(cx, cy, 0), [0.5, 0.38, 0.26]);
      const mx0 = cx - 0.6;
      const mx1 = L * 0.33;
      const my1 = gunY(0.83) - 0.15;
      addL(tube([[mx0, cy + 0.12, 0.02], [mx1, my1, 0.02]], 0.1, 0.07, 6), [0.62, 0.48, 0.32]);
      addL(tube([[mx0 + 0.4, cy + 0.27, -0.1], [mx1 - 0.6, my1 + 0.14, -0.1]], 0.06, 0.05, 5), [0.55, 0.42, 0.28]);
      if (bCloth) bCloth.add(tube([[mx0 + 0.8, cy + 0.36, -0.12], [mx1 - 1.2, my1 + 0.24, -0.12]], 0.15, 0.13, 7), { m: W, c: [0.9, 0.84, 0.72], j: 0.1 });
    }
    // Oars.
    const nO = Math.max(4, nTh);
    for (let k = 0; k < nO; k++) {
      const t = lerp(0.22, 0.78, k / (nO - 1));
      if (o.oars === 'out') {
        for (const sgn of [-1, 1]) {
          const p0 = [L * (t - 0.5) - 0.2, gunY(t) - 0.1, -sgn * halfB(t) * 0.4];
          const p1 = [L * (t - 0.5) + 0.3, gunY(t) - 1.6, sgn * (halfB(t) + 3.2)];
          addL(tube([p0, p1], 0.035, 0.035, 4), [0.62, 0.5, 0.34]);
          const lm = new THREE.Matrix4().lookAt(new THREE.Vector3(...p0), new THREE.Vector3(...p1), new THREE.Vector3(0, 1, 0));
          lm.setPosition(p1[0], p1[1], p1[2]);
          add(box(0.18, 0.04, 0.6), lm, [0.6, 0.48, 0.32]);
        }
      } else if (k % 2 === 0) {
        const zz = ((k / 2) % 3 - 1) * 0.28;
        const y = gunY(0.5) - 0.2 + 0.05 * (k % 3);
        addL(tube([[-L * 0.3, y, zz], [L * 0.22, y + 0.05, zz + 0.05]], 0.035, 0.035, 4), [0.64, 0.52, 0.36]);
        add(box(0.7, 0.03, 0.16), T(L * 0.22 + 0.3, y + 0.06, zz + 0.05), [0.6, 0.48, 0.32]);
      }
    }
    // Steering oars at the stern quarters.
    for (const sgn of [-1, 1]) {
      const p0 = [-L * 0.36, gunY(0.14) + 0.6, sgn * (halfB(0.14) + 0.05)];
      const p1 = [-L * 0.5 - 0.9, o.onWater ? keelY(0) - 0.6 : keelY(0) + 0.15, sgn * (halfB(0.14) + 0.35)];
      addL(tube([p0, p1], 0.06, 0.05, 5), [0.5, 0.38, 0.25]);
      add(box(1.1, 0.42, 0.05), T(p1[0] + 0.35, p1[1] + 0.1, p1[2], 0, 1, 0, -0.38), [0.48, 0.36, 0.24]);
    }
    // Shores holding a beached hull upright.
    if (!o.onWater && o.props !== false) {
      for (const t of [0.3, 0.55, 0.75]) {
        for (const sgn of [-1, 1]) {
          const hb = halfB(t);
          const top = new THREE.Vector3(L * (t - 0.5), H * 0.55, sgn * hb * 0.95).applyMatrix4(W);
          const foot = new THREE.Vector3(L * (t - 0.5) + 0.2, 0, sgn * (hb + 0.9)).applyMatrix4(W);
          foot.y = gh(foot.x, foot.z) - 0.1;
          bWood.add(tube([[foot.x, foot.y, foot.z], [top.x, top.y, top.z]], 0.06, 0.05, 5), { c: [0.5, 0.4, 0.3] });
        }
      }
    }
    const wp = (x, y, z) => new THREE.Vector3(x, y, z).applyMatrix4(W).toArray();
    return { stern: wp(-L / 2, gunY(0), 0), bow: wp(L / 2, gunY(1), 0), sternTop: wp(sx + 0.3, gunY(0) + 0.8, 0), mid: wp(0, H, 0) };
  };

  /** Beached ships (list of { x, z, yaw, L? }), each with a hull collider. */
  kit.beached = (bWood, bCloth, list) => {
    for (const s of list) {
      const y = gh(s.x, s.z);
      kit.ship(bWood, bCloth, { L: 13, ...s, y: y - 0.12 });
      const c = Math.abs(Math.cos(s.yaw));
      const hx = c * 6.3 + (1 - c) * 1.35;
      const hz = (1 - c) * 6.3 + c * 1.35;
      kit.col(s.x - hx, y - 0.2, s.z - hz, s.x + hx, y + 1.7, s.z + hz);
    }
  };

  // --- Storage jar (pithos) ---
  kit.jarGeo = (s = 1, kind = 'pithos') => {
    const pts =
      kind === 'amphora'
        ? [[0.0, 0], [0.05, 0.02], [0.1, 0.12], [0.2, 0.35], [0.23, 0.55], [0.2, 0.72], [0.09, 0.82], [0.07, 0.95], [0.09, 1.0], [0.06, 1.0]]
        : [[0.0, 0], [0.16, 0.0], [0.28, 0.2], [0.4, 0.55], [0.42, 0.8], [0.36, 1.08], [0.24, 1.25], [0.25, 1.33], [0.29, 1.36], [0.22, 1.36]];
    const g = new THREE.LatheGeometry(pts.map(([r, y]) => new THREE.Vector2(r * s, y * s)), 12);
    return g;
  };
  kit.jar = (b, x, z, s = 1, o = {}) => {
    const g = kit.jarGeo(s, o.kind);
    const y0 = gh(x, z) - (o.sink ?? 0.08) * s;
    const base = o.tint || [0.74, 0.44, 0.3];
    const hs = o.kind === 'amphora' ? 1 : 1.36;
    b.add(g, {
      m: T(x, y0, z, R.next() * 6.28, 1, o.tilt ? (R.next() - 0.5) * o.tilt : 0, o.tilt ? (R.next() - 0.5) * o.tilt : 0),
      c: (px, py) => {
        const f = (py - y0) / (s * hs);
        // rope-pattern relief bands, painted dark
        const band = Math.abs(f - 0.62) < 0.025 || Math.abs(f - 0.42) < 0.02 || Math.abs(f - 0.8) < 0.02;
        return band ? [base[0] * 0.55, base[1] * 0.5, base[2] * 0.48] : base;
      },
      j: 0.12,
    });
  };

  // --- Beasts: ellipsoid bodies and cylinder legs ---
  /**
   * o: { x, z, ry (facing: the head points along +x before ry), size, kind: 'sheep'|'ram'|'ewe'|'pig'|'wolf'|'lion'|'dog',
   * pose: 'stand'|'lie'|'dead', c (body colour), hc (head colour) }
   */
  kit.beast = (b, o) => {
    const k = o.kind;
    const s = o.size ?? 1;
    const P = {
      sheep: { body: [0.42, 0.26, 0.24], leg: 0.32, head: [0.14, 0.1, 0.08], neck: 0.12, c: [0.86, 0.82, 0.72], hc: [0.22, 0.18, 0.15], tail: 0.08 },
      pig: { body: [0.5, 0.26, 0.24], leg: 0.2, head: [0.17, 0.14, 0.13], neck: 0.0, c: [0.42, 0.3, 0.25], hc: [0.38, 0.27, 0.22], tail: 0.05, snout: true, ears: 'pig' },
      wolf: { body: [0.48, 0.2, 0.17], leg: 0.42, head: [0.15, 0.11, 0.1], neck: 0.2, c: [0.42, 0.38, 0.33], hc: [0.4, 0.36, 0.31], tail: 0.35, snout: true, ears: 'up' },
      dog: { body: [0.42, 0.17, 0.14], leg: 0.38, head: [0.13, 0.1, 0.09], neck: 0.18, c: [0.36, 0.27, 0.18], hc: [0.34, 0.25, 0.17], tail: 0.3, snout: true, ears: 'drop' },
      lion: { body: [0.72, 0.28, 0.26], leg: 0.48, head: [0.2, 0.17, 0.16], neck: 0.25, c: [0.72, 0.56, 0.34], hc: [0.7, 0.54, 0.32], tail: 0.6, snout: true, mane: [0.45, 0.3, 0.17] },
    }[k === 'ram' || k === 'ewe' ? 'sheep' : k];
    const c = o.c || P.c;
    const hc = o.hc || P.hc;
    const lie = o.pose === 'lie';
    const dead = o.pose === 'dead';
    const y0 = o.y ?? gh(o.x, o.z);
    const [bx, by, bz] = P.body;
    const leg = P.leg;
    const bodyY = lie ? by * 0.75 : leg + by * 0.7;
    const W = dead ? mul(T(o.x, y0 + bz * 0.8 * s, o.z, o.ry ?? 0, s), mul(T(0, 0, 0, 0, 1, Math.PI / 2 - 0.12), T(0, -bodyY, 0))) : T(o.x, y0, o.z, o.ry ?? 0, s);
    const add = (g, m, col) => b.add(g, { m: mul(W, m), c: col, j: 0.06 });
    const woolly = k === 'sheep' || k === 'ram' || k === 'ewe';
    add(ellip(bx, by, bz, 10, 7), T(0, bodyY, 0), c);
    // legs
    const lx = bx * 0.6;
    const lz = bz * 0.55;
    const lr = k === 'lion' ? 1.8 : 1.1;
    for (const [px, pz] of [[lx, lz], [lx, -lz], [-lx, lz], [-lx, -lz]]) {
      if (!lie) add(cyl(0.035 * lr, 0.04 * lr, leg + 0.05, 5), T(px, dead ? bodyY - by * 0.4 - leg : 0, pz), woolly ? hc : c);
      else if (px > 0 && (k === 'lion' || k === 'wolf' || k === 'dog')) add(cyl(0.04 * lr * 0.9, 0.045 * lr * 0.9, leg * 0.9, 5), T(px + 0.05, 0.05, pz * 0.8, 0, 1, 0, -Math.PI / 2), c);
    }
    // head
    const hx = bx * 0.95 + P.neck * 0.6;
    const hy = lie ? bodyY + by * (k === 'pig' ? 0.1 : 0.6) : bodyY + by * (k === 'pig' ? 0.1 : 0.85);
    if (P.neck > 0) add(tube([[bx * 0.6, bodyY + by * 0.2, 0], [hx - 0.05, hy, 0]], 0.09 * (k === 'lion' ? 1.6 : 1), 0.07, 6), T(), woolly ? c : hc);
    add(ellip(...P.head, 8, 6), T(hx, hy, 0, 0, 1, 0, -0.25), hc);
    if (P.snout) add(ellip(P.head[0] * 0.7, P.head[1] * 0.55, P.head[2] * 0.6, 7, 5), T(hx + P.head[0] * 0.85, hy - P.head[1] * 0.25, 0), k === 'pig' ? [0.55, 0.38, 0.33] : hc);
    if (P.mane) add(ellip(0.24, 0.27, 0.27, 9, 7), T(hx - 0.12, hy + 0.02, 0), P.mane);
    // ears
    if (P.ears || woolly) {
      for (const sgn of [-1, 1]) add(ellip(0.035, 0.07, 0.02, 5, 4), T(hx - 0.03, hy + P.head[1] * 0.8, sgn * P.head[2] * 0.6, 0, 1, sgn * (P.ears === 'drop' ? 1.2 : 0.4), 0), hc);
    }
    if (k === 'ram') {
      for (const sgn of [-1, 1]) add(new THREE.TorusGeometry(0.07, 0.025, 5, 10, Math.PI * 1.6), T(hx - 0.04, hy + 0.04, sgn * 0.1, 0, 1, 0, 0), [0.62, 0.56, 0.44]);
    }
    if (P.tail) {
      const tl = P.tail;
      add(tube([[-bx * 0.95, bodyY + by * 0.3, 0], [-bx - tl * 0.6, lie ? 0.05 : bodyY - tl * 0.4, (R.next() - 0.5) * tl], [-bx - tl, lie ? 0.03 : bodyY - tl * 0.7, (R.next() - 0.5) * tl * 1.4]], 0.03, 0.015, 4), T(), c);
      if (k === 'lion') add(ellip(0.05, 0.05, 0.05, 5, 4), T(-bx - tl, lie ? 0.05 : bodyY - tl * 0.7, 0), P.mane);
    }
  };

  // --- Buildings ---
  /**
   * A flat-roofed house of rubble socle and mudbrick, axis-aligned, footprint w (x) × d (z),
   * door on side 'n' (−z), 's' (+z), 'e' (+x) or 'w' (−x). Adds a collider.
   */
  kit.house = (bStone, bEarth, bWood, o) => {
    const { x, z, w, d } = o;
    const h = o.h ?? 2.6;
    const [lo, hi] = kit.groundRange(x - w / 2, z - d / 2, x + w / 2, z + d / 2);
    const base = lo - 0.25;
    const socle = hi + (o.socle ?? 0.75);
    const top = hi + h;
    const plaster = o.plaster || [0.86, 0.72, 0.55];
    bStone.add(kit.rbox(w + 0.08, socle - base, d + 0.08, 0.035, 0.5), { m: T(x, (socle + base) / 2, z), c: o.stone || [0.92, 0.88, 0.8], j: 0.12, uv: 1.4 });
    bEarth.add(kit.rbox(w, top - socle, d, 0.03, 0.6), { m: T(x, (top + socle) / 2, z), c: plaster, j: 0.08, uv: 2.2 });
    // roof slab (clay over reeds and beams), beam ends sticking out under it
    bEarth.add(kit.rbox(w + 0.3, 0.22, d + 0.3, 0.025, 0.7), { m: T(x, top + 0.11, z), c: [plaster[0] * 0.85, plaster[1] * 0.82, plaster[2] * 0.8], j: 0.08, uv: 2.2 });
    if (o.parapet !== false) {
      for (const [px, pz, pw, pd] of [[0, -(d + 0.3) / 2 + 0.08, w + 0.3, 0.16], [0, (d + 0.3) / 2 - 0.08, w + 0.3, 0.16], [-(w + 0.3) / 2 + 0.08, 0, 0.16, d], [(w + 0.3) / 2 - 0.08, 0, 0.16, d]]) {
        bEarth.add(boxUp(pw, 0.28, pd), { m: T(x + px, top + 0.22, z + pz), c: plaster, j: 0.05, uv: 2.2 });
      }
    }
    const along = w >= d ? 'x' : 'z';
    const nB = Math.max(3, Math.round((along === 'x' ? w : d) / 0.7));
    for (let i = 0; i < nB; i++) {
      const f = (i + 0.5) / nB - 0.5;
      for (const sgn of [-1, 1]) {
        if (along === 'x') bWood.add(cyl(0.07, 0.07, 0.35, 5), { m: T(x + f * w, top - 0.02, z + sgn * (d / 2 + 0.02), 0, 1, (sgn * Math.PI) / 2), c: [0.42, 0.32, 0.22] });
        else bWood.add(cyl(0.07, 0.07, 0.35, 5), { m: T(x + sgn * (w / 2 + 0.02), top - 0.02, z + f * d, 0, 1, 0, (-sgn * Math.PI) / 2), c: [0.42, 0.32, 0.22] });
      }
    }
    // door: dark opening with a timber frame
    const side = o.door || 's';
    const dw = o.doorW ?? 1.0;
    const dh = o.doorH ?? 1.9;
    const dOff = o.doorOff ?? 0;
    const face = { n: [0, -1], s: [0, 1], e: [1, 0], w: [-1, 0] }[side];
    const ry = Math.atan2(face[0], face[1]);
    const fx = x + face[0] * ((w / 2) + 0.03) + (face[0] === 0 ? dOff : 0);
    const fz = z + face[1] * ((d / 2) + 0.03) + (face[1] === 0 ? dOff : 0);
    const fy = gh(fx, fz) - 0.05;
    bWood.add(quad(dw, dh), { m: T(fx, fy + dh / 2, fz, ry), c: [0.03, 0.025, 0.02], ao: 0.3 });
    bWood.add(boxUp(0.12, dh + 0.1, 0.14), { m: T(fx + Math.cos(ry) * (dw / 2 + 0.06), fy, fz - Math.sin(ry) * (dw / 2 + 0.06), ry), c: [0.4, 0.3, 0.2] });
    bWood.add(boxUp(0.12, dh + 0.1, 0.14), { m: T(fx - Math.cos(ry) * (dw / 2 + 0.06), fy, fz + Math.sin(ry) * (dw / 2 + 0.06), ry), c: [0.4, 0.3, 0.2] });
    bWood.add(boxUp(dw + 0.5, 0.16, 0.18), { m: T(fx, fy + dh, fz, ry), c: [0.38, 0.28, 0.19] });
    bStone.add(boxUp(dw + 0.3, 0.12, 0.45), { m: T(fx + face[0] * 0.1, fy - 0.04, fz + face[1] * 0.1, ry), c: [0.95, 0.92, 0.86], uv: 1.2 });
    // small high windows on the other long sides
    if (o.windows !== false) {
      for (const sd of ['n', 's', 'e', 'w']) {
        if (sd === side) continue;
        const f2 = { n: [0, -1], s: [0, 1], e: [1, 0], w: [-1, 0] }[sd];
        const len = f2[0] === 0 ? w : d;
        if (len < 3 || R.next() < 0.4) continue;
        const r2 = Math.atan2(f2[0], f2[1]);
        bWood.add(quad(0.35, 0.3), { m: T(x + f2[0] * (w / 2 + 0.03), top - 0.55, z + f2[1] * (d / 2 + 0.03), r2), c: [0.04, 0.03, 0.02], ao: 0.3 });
      }
    }
    if (o.collide !== false) kit.col(x - w / 2 - 0.05, base, z - d / 2 - 0.05, x + w / 2 + 0.05, top + 0.4, z + d / 2 + 0.05);
    return { top, door: [fx + face[0] * 0.6, fy + 0.05, fz + face[1] * 0.6] };
  };

  /** A straight wall from (x0, z0) to (x1, z1): rubble socle, optional mudbrick upper course. */
  kit.wall = (bStone, bEarth, x0, z0, x1, z1, o = {}) => {
    const th = o.thick ?? 0.6;
    const h = o.h ?? 1.2;
    const len = Math.hypot(x1 - x0, z1 - z0);
    const ry = Math.atan2(-(z1 - z0), x1 - x0);
    const n = Math.max(1, Math.round(len / 3));
    for (let i = 0; i < n; i++) {
      const t0 = i / n;
      const t1 = (i + 1) / n;
      const cx = lerp(x0, x1, (t0 + t1) / 2);
      const cz = lerp(z0, z1, (t0 + t1) / 2);
      const [lo, hi] = kit.groundRange(lerp(x0, x1, t0), lerp(z0, z1, t0), lerp(x0, x1, t1), lerp(z0, z1, t1));
      const seg = len / n + 0.02;
      const sTop = o.mud ? hi + Math.min(h, o.socle ?? 1.0) : hi + h;
      bStone.add(kit.rbox(seg, sTop - lo + 0.3, th, o.amp ?? 0.05, o.step ?? 0.4), { m: T(cx, (sTop + lo - 0.3) / 2, cz, ry), c: o.c || [0.92, 0.88, 0.8], j: 0.12, uv: 1.4 });
      if (o.mud && h > (o.socle ?? 1.0)) bEarth.add(kit.rbox(seg, hi + h - sTop, th - 0.08, 0.03, Math.max(0.6, o.step ?? 0)), { m: T(cx, (hi + h + sTop) / 2, cz, ry), c: o.plaster || [0.82, 0.68, 0.52], j: 0.06, uv: 2.2 });
    }
    if (o.collide !== false) {
      const [lo] = kit.groundRange(x0, z0, x1, z1);
      const ex = Math.abs(Math.sin(ry)) * th * 0.5 + 0.02;
      const ez = Math.abs(Math.cos(ry)) * th * 0.5 + 0.02;
      kit.col(Math.min(x0, x1) - ex, lo - 0.3, Math.min(z0, z1) - ez, Math.max(x0, x1) + ex, lo + h + 0.3, Math.max(z0, z1) + ez);
    }
  };

  /**
   * The colour of open ground at (x, z), from a set's own base tint `c`: what a walked-on coastal
   * plain shows from a man's height. Lush reaches and reaches burnt to straw (some 18 m across),
   * bare worn earth in patches, a footpath wandering down the pass, dark damp turf in the cliff's
   * shade, sandier ground toward the shore, and a mottle over all of it. Vertex tints only: the
   * meadow is the one mesh it was. o: { path: 0..1, dry: 0..1, worn: 0..1 } weights (default 1).
   */
  // tints of the meadow tile, which is itself a pale green: above 1 where the ground is paler than it
  const STRAW = [1.25, 0.87, 0.54], DEEP = [0.33, 0.45, 0.2], EARTH = [1.05, 0.66, 0.67], SANDY = [1.34, 0.94, 1.04];
  kit.turf = (x, z, c, o = {}) => {
    const out = [c[0], c[1], c[2]];
    const mix = (to, k) => {
      for (let i = 0; i < 3; i++) out[i] += (to[i] - out[i]) * k;
    };
    const big = N.fbm2(x * 0.055 + 31, z * 0.055 - 7, 3);
    mix(STRAW, smoothstep(0.02, 0.4, big) * 0.6 * (o.dry ?? 1));
    mix(DEEP, smoothstep(-0.02, -0.4, big) * 0.45);
    mix(EARTH, smoothstep(0.3, 0.62, N.noise2(x * 0.17 - 11, z * 0.17 + 5)) * 0.75 * (o.worn ?? 1));
    const px = 0.8 + 2.4 * N.noise2(z * 0.04, 3.1);
    mix(EARTH, (1 - smoothstep(0.6, 2.4, Math.abs(x - px))) * 0.85 * (o.path ?? 1));
    mix(SANDY, smoothstep(-4, -0.8, x - layout.shoreX(z)) * 0.55);
    const shade = 1 - smoothstep(0.4, 4.5, x - layout.cliffX(z));
    mix([out[0] * 0.68, out[1] * 0.78, out[2] * 0.66], shade);
    const m = 1 + 0.09 * N.noise2(x * 0.45 + 3, z * 0.45) + 0.04 * N.noise2(x * 1.1, z * 1.1 - 8);
    out[0] *= m;
    out[1] *= m;
    out[2] *= m;
    return out;
  };

  /** A ground-hugging grid decal over a rectangle (paving, trampled earth, pools). */
  kit.drape = (b, x0, z0, x1, z1, o = {}) => {
    const step = o.step ?? 1;
    const nx = Math.max(1, Math.ceil((x1 - x0) / step));
    const nz = Math.max(1, Math.ceil((z1 - z0) / step));
    const g = new THREE.PlaneGeometry(x1 - x0, z1 - z0, nx, nz).rotateX(-Math.PI / 2).translate((x0 + x1) / 2, 0, (z0 + z1) / 2);
    const p = g.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const x = p.getX(i);
      const z = p.getZ(i);
      const yo = typeof o.y === 'function' ? o.y(x, z) : (o.y ?? 0.03);
      p.setY(i, gh(x, z) + yo);
    }
    g.computeVertexNormals();
    b.add(g, { c: o.c || [1, 1, 1], uv: o.uv ?? 1.5, ao: o.ao ?? 1 });
  };

  // --- Smoke columns ---
  /**
   * A smoke column. o.layer puts it in a mesh of its own (kit.smokeLayers[layer] after finish), with
   * its own material, so a set can light it later (uniforms.uStart: see makeSmokeMaterial).
   */
  kit.smoke = (x, y, z, o = {}) => smokes.push({ x, y, z, height: o.height ?? 12, width: o.width ?? 4, n: o.n ?? 30, grey: o.grey ?? 0.55, spread: o.spread ?? 1, alpha: o.alpha ?? 0.7, layer: o.layer || null });
  kit.smokeLayers = {};
  function buildSmoke(list, mat, name) {
    const count = list.reduce((a, s) => a + s.n, 0);
    const quadG = new THREE.PlaneGeometry(1, 1);
    const ig = new THREE.InstancedBufferGeometry();
    ig.index = quadG.index;
    ig.setAttribute('position', quadG.attributes.position);
    ig.setAttribute('uv', quadG.attributes.uv);
    const base = new Float32Array(count * 4);
    const sd = new Float32Array(count * 4);
    const par = new Float32Array(count * 4);
    let k = 0;
    const box3 = new THREE.Box3();
    for (const s of list) {
      for (let i = 0; i < s.n; i++) {
        base.set([s.x + (R.next() - 0.5) * s.width * 0.2, s.y, s.z + (R.next() - 0.5) * s.width * 0.2, s.height], k * 4);
        sd.set([i / s.n + R.next() * 0.03, R.next(), R.next(), R.next()], k * 4);
        par.set([s.width, s.grey, s.spread, s.alpha], k * 4);
        k++;
      }
      box3.expandByPoint(new THREE.Vector3(s.x - s.width * 2, s.y, s.z - s.width * 2));
      box3.expandByPoint(new THREE.Vector3(s.x + s.width * 2 + s.height * 0.3, s.y + s.height + s.width, s.z + s.width * 2));
    }
    ig.setAttribute('iBase', new THREE.InstancedBufferAttribute(base, 4));
    ig.setAttribute('iSeed', new THREE.InstancedBufferAttribute(sd, 4));
    ig.setAttribute('iParam', new THREE.InstancedBufferAttribute(par, 4));
    ig.instanceCount = count;
    ig.boundingSphere = box3.getBoundingSphere(new THREE.Sphere());
    const mesh = new THREE.Mesh(ig, mat);
    mesh.name = name;
    mesh.matrixAutoUpdate = false;
    mesh.renderOrder = 6;
    return mesh;
  }

  return kit;
}
