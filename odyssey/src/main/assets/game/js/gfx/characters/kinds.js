/**
 * Per-kind data (KINDS) and kit assembly. A kind variant is everything that changes the
 * merged geometry (headgear, colours, blazon, weapon); it is chosen deterministically from
 * the instance seed and opts, and each variant's geometry is built once and shared.
 */
import * as THREE from 'three';
import { sweep, slab, box, tube, mat } from './geo.js';
import { B } from './rig.js';
import { BLAZONS } from './atlas.js';
import {
  buildHead, skirt, band, spearParts, sagarisParts, bowParts, gerronParts, aspisParts, sparaParts,
  gorytosParts, bundleParts,
} from './models.js';

const PI = Math.PI;
const smooth = (a, b, v) => {
  const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
  return t * t * (3 - 2 * t);
};

/**
 * Public per-kind facts. height: metres (before the ±4% per-instance variation);
 * weapon/shield: what the model carries; style: which pose family animates it;
 * chest/head: fractions of height for aiming and hit points.
 */
export const KINDS = {
  spartan: { height: 1.80, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', blazons: BLAZONS, chest: 0.74, head: 0.93 },
  levy: { height: 1.74, weapon: 'persianSpear', shield: 'gerron', attackClip: 'thrust', style: 'levy', team: 'persian', variants: ['mede', 'kissian'], chest: 0.74, head: 0.93 },
  sparabara: { height: 1.75, weapon: 'persianSpear', shield: 'spara', attackClip: 'thrust', style: 'sparabara', team: 'persian', chest: 0.74, head: 0.93 },
  immortal: { height: 1.80, weapon: 'persianSpear', shield: 'gerron', attackClip: 'overhead', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  archer: { height: 1.72, weapon: 'bow', shield: null, attackClip: 'shoot', style: 'archer', team: 'persian', chest: 0.74, head: 0.93 },
  captain: { height: 1.95, weapon: 'sagaris', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  dummy: { height: 1.75, weapon: null, shield: 'wicker', attackClip: null, style: 'dummy', team: 'persian', chest: 0.72, head: 0.97 },
  helot: { height: 1.70, weapon: 'bundle', shield: null, attackClip: null, style: 'helot', team: 'greek', chest: 0.74, head: 0.93 },
  // The Odyssey's foes. `team: 'persian'` is the engine's name for the side the player fights.
  // Cicones of Ismarus (Od. 9.39-61): Thracian spearmen in fox-skin caps behind light wicker shields.
  cicone: { height: 1.76, weapon: 'persianSpear', shield: 'gerron', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  // their war-chief, with a Thracian axe
  chieftain: { height: 1.95, weapon: 'sagaris', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  // Polyphemus (Od. 9.187-192): "a monstrous wonder, not like a bread-eating man"; an olive-wood club
  cyclops: { height: 3.6, weapon: 'club', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.72, head: 0.93 },
  // the Laestrygonians (Od. 10.119-120): "not like men but like Giants"
  giant: { height: 2.9, weapon: 'club', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.72, head: 0.93 },
  // shades of the dead at the House of Hades (Od. 11.36-43), grey as ash
  shade: { height: 1.80, weapon: 'persianSpear', shield: 'gerron', attackClip: 'overhead', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  // the Suitors in the hall (Od. 22), armed from the storeroom by Melanthius (22.142-146)
  suitor: { height: 1.78, weapon: 'persianSpear', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', blazons: BLAZONS, chest: 0.74, head: 0.93 },
  // their ringleaders: Antinous, Eurymachus, Amphinomus, Agelaus; and Eupeithes in Book 24
  lord: { height: 1.88, weapon: 'xiphos', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
};

/** The Odyssey's foe kinds and the stock kind each one fights and sounds like. */
export const BASE_KIND = Object.freeze({
  cicone: 'levy', chieftain: 'captain', cyclops: 'captain', giant: 'captain', shade: 'immortal', suitor: 'levy', lord: 'captain',
});
/** The stock kind behind `kind` (itself if it is one). */
export const baseKind = (kind) => BASE_KIND[kind] || kind;

// ---------------------------------------------------------------------------------------
// Headgear (head-local, placed with mat(U.head))

function corinthian(c, crestTile) {
  const { add, U, S } = c;
  const M = mat(U.head);
  // columns: dense across the face so the eye holes, nasal and cheek slit are real openings
  const th = c.lo
    ? [-PI, -2.0, -1.1, -0.55, -0.15, 0, 0.15, 0.55, 1.1, 2.0, PI]
    : [-PI, -2.3, -1.65, -1.1, -0.62, -0.38, -0.17, 0, 0.17, 0.38, 0.62, 1.1, 1.65, 2.3, PI];
  const eyeOut = c.lo ? 0.55 : 0.62, eyeIn = c.lo ? 0.15 : 0.17;
  const near = (t, a) => Math.abs(Math.abs(t) - a) < 0.02;
  const ringsH = [
    { y: 0.198, rx: 0, rz: 0, z: -0.014 },
    { y: 0.178, rx: 0.06, rz: 0.077, z: -0.014, lo: false },
    { y: 0.14, rx: 0.089, rz: 0.113, z: -0.011 },
    { y: 0.095, rx: 0.096, rz: 0.121, z: -0.007, lo: false },
    // brow: a raised ridge over the eyes
    { y: 0.066, rx: 0.094, rz: 0.121, z: -0.003, shape: (t) => 1 + 0.03 * Math.max(0, Math.cos(t)) ** 3 },
    // top of the eye openings; the outer corners drop (almond eyes)
    { y: 0.056, rx: 0.092, rz: 0.121, z: 0.0, fn: (t, p) => { if (near(t, eyeOut)) p[1] -= 0.014; if (near(t, 0.38)) p[1] += 0.003; } },
    // bottom of the eye openings / middle of the nasal
    { y: 0.02, rx: 0.09, rz: 0.123, z: 0.004, fn: (t, p) => { if (near(t, eyeOut)) p[1] += 0.012; if (near(t, 0.38)) p[1] += 0.002; if (near(t, eyeIn)) p[1] -= 0.008; } },
    // end of the nasal; the cheek pieces start
    { y: -0.014, rx: 0.088, rz: 0.122, z: 0.008, lo: false },
    { y: -0.062, rx: 0.083, rz: 0.115, z: 0.012, shape: (t) => 1 - 0.06 * Math.max(0, Math.cos(t)) ** 2 },
    {
      // lower edge: cheek pieces to the jaw, a notch below the ear, a flared neck guard
      y: -0.104, rx: 0.074, rz: 0.106, z: 0.016,
      fn: (t, p) => {
        const a = Math.abs(t);
        p[1] += 0.022 * Math.exp(-(((a - 1.45) / 0.3) ** 2)) - 0.03 * smooth(1.8, 2.7, a);
        const f = 1 + 0.13 * smooth(1.7, 2.9, a);
        p[0] *= f;
        p[2] = (p[2] - 0.016) * f + 0.016 - 0.012 * smooth(1.7, 2.9, a);
      },
    },
  ];
  const R = ringsH.filter((r) => !(c.lo && r.lo === false));
  const iEye = R.findIndex((r) => r.y === 0.056);
  const iNasal = R.findIndex((r) => r.y === 0.02);
  const skip = (i, j) => {
    const mid = Math.abs((th[j] + th[j + 1]) / 2);
    if (i === iEye) return mid > eyeIn && mid < eyeOut;
    if (i > iNasal) return mid < eyeIn;
    return false;
  };
  add(sweep(R, { thetas: th, skip, uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), (p[1] + 0.13) / 0.34] }), 'helmet', B.head, M);
  // horsehair crest set straight on the bowl, front to nape, its tail hanging down the back
  const pts = [], rad = [];
  const crest = c.lo
    ? [[0.8, 0.04], [0.25, 0.11], [-0.35, 0.12], [-1.0, 0.1]]
    : [[0.88, 0.035], [0.6, 0.085], [0.25, 0.112], [-0.15, 0.124], [-0.55, 0.12], [-0.95, 0.105], [-1.3, 0.09]];
  for (const [a, h] of crest) {
    const by = 0.04 + 0.163 * Math.cos(a), bz = -0.013 + 0.128 * Math.sin(a);
    const ny = Math.cos(a), nz = Math.sin(a);
    pts.push([0, by + ny * h * 0.42, bz + nz * h * 0.42]);
    rad.push([0.017 + 0.008 * Math.min(1, h / 0.1), h * 0.55]);
  }
  pts.push([0, -0.045, -0.2]);
  rad.push([0.024, 0.04]);
  pts.push([0, -0.2, -0.2]);
  rad.push([0.016, 0.022]);
  add(tube(pts, rad, { segs: S(5, 4), up: [1, 0, 0], capStart: true, capEnd: true }), crestTile, B.head, M);
}

/** Soft felt tiara (Mede/Persian hood): covers skull, neck and cheeks, the face open, peak folded forward. */
function tiara(c, tile, o = {}) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const th = c.lo
    ? [-PI, -1.9, -1.2, -0.8, 0, 0.8, 1.2, 1.9, PI]
    : [-PI, -2.4, -1.75, -1.2, -0.8, -0.4, 0, 0.4, 0.8, 1.2, 1.75, 2.4, PI];
  const tall = o.tall || 0;
  const R = [
    { y: 0.235 + tall, rx: 0, rz: 0, z: 0.03 + tall * 0.25 },
    { y: 0.22 + tall * 0.8, rx: 0.035, rz: 0.04, z: 0.02 + tall * 0.2 },
    { y: 0.19 + tall * 0.4, rx: 0.07, rz: 0.085, z: 0.0 },
    { y: 0.14, rx: 0.088, rz: 0.11, z: -0.012 },
    { y: 0.085, rx: 0.088, rz: 0.112, z: -0.01 },
    { y: 0.03, rx: 0.087, rz: 0.11, z: -0.012 },
    { y: -0.03, rx: 0.084, rz: 0.106, z: -0.014 },
    {
      y: -0.085, rx: 0.08, rz: 0.104, z: -0.016,
      fn: (t, p) => {
        const a = Math.abs(t);
        p[1] -= 0.06 * smooth(1.4, 2.6, a);
        const f = 1 + 0.12 * smooth(1.6, 3.0, a);
        p[0] *= f;
        p[2] = (p[2] + 0.016) * f - 0.016;
      },
    },
  ];
  if (c.lo) R.splice(5, 1);
  const faceRing = c.lo ? 4 : 4;
  const skip = (i, j) => {
    const mid = Math.abs((th[j] + th[j + 1]) / 2);
    return i >= faceRing && mid < 0.8;
  };
  add(sweep(R, { thetas: th, skip, uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), (p[1] + 0.15) / 0.42] }), tile, B.head, M);
  // chin strap / lappet tie under the beard line
  if (!c.lo) {
    add(tube([[0.083, -0.03, 0.03], [0.06, -0.075, 0.07], [0, -0.09, 0.085], [-0.06, -0.075, 0.07], [-0.083, -0.03, 0.03]], [0.008], { segs: 4 }), tile, B.head, M);
  }
}

/** Kissian mitra: wrapped turban. */
function mitra(c) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const R = [
    { y: 0.022, rx: 0.08, rz: 0.104, z: -0.006 },
    { y: 0.045, rx: 0.095, rz: 0.12, z: -0.006 },
    { y: 0.08, rx: 0.098, rz: 0.122, z: -0.008 },
    { y: 0.11, rx: 0.1, rz: 0.124, z: -0.01 },
    { y: 0.14, rx: 0.094, rz: 0.116, z: -0.012 },
    { y: 0.168, rx: 0.08, rz: 0.098, z: -0.014 },
    { y: 0.19, rx: 0.05, rz: 0.06, z: -0.016 },
    { y: 0.198, rx: 0, rz: 0, z: -0.016 },
  ].map((r, i) => {
    // wraps cross diagonally: lift the front of some rings
    if (i > 0 && i < 6) r.fn = (t, p) => { p[1] += 0.012 * Math.cos(t + i * 1.3) * (i % 2 ? 1 : -1); };
    return r;
  });
  add(sweep(R, { segs: S(14, 9), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), (p[1] - 0.02) / 0.18] }), 'turban', B.head, M);
}

/** Saka kyrbasia: tall, stiff, pointed felt cap with neck and ear flaps. */
function sakaCap(c) {
  tiara(c, 'feltDark', { tall: 0.0 });
  const { add, U, S } = c;
  const M = mat(U.head);
  const cone = sweep(
    [
      { y: 0.13, rx: 0.08, rz: 0.1, z: -0.01 },
      { y: 0.21, rx: 0.058, rz: 0.07, z: -0.018 },
      { y: 0.28, rx: 0.033, rz: 0.04, z: -0.03 },
      { y: 0.335, rx: 0.01, rz: 0.012, z: -0.042 },
      { y: 0.35, rx: 0, rz: 0, z: -0.046 },
    ],
    { segs: S(10, 6), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), (p[1] - 0.1) / 0.35] },
  );
  add(cone, 'feltDark', B.head, M);
}

/** Helot's dogskin cap (kyne). */
function kyne(c) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const R = [
    { y: 0.03, rx: 0.084, rz: 0.108, z: -0.012 },
    { y: 0.05, rx: 0.088, rz: 0.112, z: -0.012 },
    { y: 0.11, rx: 0.084, rz: 0.108, z: -0.012 },
    { y: 0.16, rx: 0.06, rz: 0.077, z: -0.013 },
    { y: 0.188, rx: 0.025, rz: 0.03, z: -0.014 },
    { y: 0.192, rx: 0, rz: 0, z: -0.014 },
  ];
  add(sweep(R, { segs: S(12, 8), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), p[1] * 4] }), 'dogskin', B.head, M);
}

/** Twisted cloth headband of the Immortals (Persepolis). */
function headband(c) {
  const { U } = c;
  band(c, 'turban', 0.07, 0.1, 0.081, 0.104, -0.006, B.head, { m: mat(U.head) });
}

// ---------------------------------------------------------------------------------------
// Kit pieces

function cloak(c, tile = 'crimson') {
  const { add, S, s, bulk } = c;
  const yTop = 1.455, yBot = 0.44;
  const pt = slab(
    (u, v, out) => {
      const phi = (u - 0.5) * 2 * 1.2;
      const a = PI + phi;
      const w = 1 - v; // 0 at the top
      const y = yTop - (yTop - yBot) * w + 0.03 * Math.cos(phi * 1.3) * (1 - w) ** 3;
      // vertical folds that deepen toward the hem
      const fold = Math.sin(phi * 5.2 + 0.4) * smooth(0, 0.8, w);
      const r = 0.168 + 0.05 * w + 0.012 * fold;
      const rz = 0.118 + 0.045 * w + 0.03 * fold;
      out[0] = Math.sin(a) * r * bulk;
      out[1] = y;
      out[2] = Math.cos(a) * rz * bulk - 0.022 - 0.012 * w;
    },
    S(8, 4), S(4, 2), 0.01, { flip: true, backUv: (u, v) => [u, v], noEdges: true },
  );
  add(pt, tile, B.cloak, null, { boneFn: (p) => (p.y > 1.43 * s ? B.chest : B.cloak) });
}

/** Linothorax shoulder pieces (epomides): strapped from the back over each shoulder to the chest. */
function epomides(c) {
  const { add, S, bulk, torsoBone } = c;
  const path = [[1.33, -0.096], [1.415, -0.082], [1.462, -0.04], [1.479, -0.004], [1.466, 0.036], [1.425, 0.074], [1.35, 0.1]];
  const at = (u, out) => {
    const f = u * (path.length - 1), i = Math.min(path.length - 2, Math.floor(f)), t = f - i;
    out[1] = path[i][0] + (path[i + 1][0] - path[i][0]) * t;
    out[2] = path[i][1] + (path[i + 1][1] - path[i][1]) * t;
  };
  for (const k of [1, -1]) {
    const pt = slab(
      (u, v, out) => {
        at(u, out);
        const top = Math.sin(u * PI);
        const w = 0.045 + 0.022 * top;
        out[0] = k * (0.118 + 0.022 * top + (v - 0.5) * 2 * w) * bulk;
        out[2] *= bulk;
        // the outer edge drops over the shoulder joint
        out[1] += 0.008 * top - 0.03 * v * v * top;
      },
      S(6, 3), 1, 0.01, { flip: k < 0, noEdges: c.lo },
    );
    add(pt, 'linen', B.chest, null, { boneFn: torsoBone, sub: [0.1, 0.25, 0.9, 0.75] });
  }
}

function pteruges(c) {
  skirt(c, 'linen', 1.035, 0.76, 0.158, 0.19, { thick: 0.012, flare: 0.08, depth: 0.74 });
}

function scabbard(c, side = 1) {
  const { add } = c;
  const M = mat([0.17 * side, 0.9, 0.03], [0.55, 0, side * 0.2]);
  add(box(0.045, 0.46, 0.022), 'leatherDark', B.pelvis, M.clone().multiply(mat([0, -0.2, 0])));
  add(box(0.024, 0.1, 0.024), 'wood', B.pelvis, M.clone().multiply(mat([0, 0.075, 0])));
  add(box(0.09, 0.018, 0.03), 'bronzeDark', B.pelvis, M.clone().multiply(mat([0, 0.025, 0])));
  add(box(0.04, 0.025, 0.03), 'bronzeDark', B.pelvis, M.clone().multiply(mat([0, 0.13, 0])));
}

function xiphos(c) {
  const { add, U } = c;
  const M = mat(U.weaponR);
  const blade = slab(
    (u, v, out) => {
      const z = 0.06 + v * 0.5;
      const w = 0.022 + 0.012 * Math.sin(Math.min(1, v * 1.4) * PI * 0.8) - 0.022 * smooth(0.82, 1, v);
      out[0] = (u - 0.5) * 2 * Math.max(0.001, w);
      out[1] = 0.004;
      out[2] = z;
    },
    2, c.S(4, 3), 0.008, { flip: false },
  );
  add(blade, 'iron', B.weaponR, M.clone().multiply(mat([0, 0, 0])));
  add(box(0.10, 0.022, 0.028), 'bronzeDark', B.weaponR, M.clone().multiply(mat([0, 0, 0.05])));
  add(box(0.028, 0.028, 0.11), 'wood', B.weaponR, M.clone().multiply(mat([0, 0, -0.005])));
  add(box(0.05, 0.03, 0.03), 'bronzeDark', B.weaponR, M.clone().multiply(mat([0, 0, -0.07])));
}

/** A knotted olive-wood club in the right fist, along +Z of the weapon frame (Od. 9.319). */
function clubParts(c, o = {}) {
  const { add, U, lo } = c;
  const L = o.length || 1.0, g = o.grip || 0.16;
  const M = mat(U.weaponR).multiply(new THREE.Matrix4().makeRotationX(PI / 2));
  const R = [];
  const n = lo ? 5 : 9;
  for (let i = 0; i <= n; i++) {
    const f = i / n;
    const knot = lo ? 0 : 0.008 * Math.sin(f * 23.0) * Math.sin(f * 7.0);
    const r = f === 0 || f === 1 ? 0.0 : 0.026 + 0.05 * f * f + knot;
    R.push({ y: -g + f * L + (f === 0 ? 0.004 : 0) - (f === 1 ? 0.01 : 0), rx: r, rz: r * 0.92 });
  }
  add(sweep(R, { segs: lo ? 5 : 7, uvFn: (u, v) => [u * 0.5, v] }), 'woodDark', B.weaponR, M);
}

function arrowParts(add, bone, M, lo) {
  const toZ = new THREE.Matrix4().makeRotationX(PI / 2);
  add(sweep([{ y: -0.02, rx: 0.004, rz: 0.004 }, { y: 0.70, rx: 0.004, rz: 0.004 }], { segs: 3, uvFn: (u, v) => [u * 0.2, v] }), 'wood', bone, M.clone().multiply(toZ));
  add(sweep([{ y: 0.69, rx: 0.006, rz: 0.006 }, { y: 0.72, rx: 0.008, rz: 0.008 }, { y: 0.76, rx: 0, rz: 0 }], { segs: 3, uvFn: (u, v) => [u * 0.2, v * 0.2] }), 'bronzeDark', bone, M.clone().multiply(toZ));
  if (!lo) {
    for (const a of [0, (2 * PI) / 3, (4 * PI) / 3]) {
      const f = slab((u, v, out) => { out[0] = 0; out[1] = 0.004 + v * 0.012; out[2] = 0.0 + u * 0.1 + v * 0.01; }, 1, 1, 0.001, { noEdges: true });
      add(f, 'wool', bone, M.clone().multiply(mat([0, 0, 0], [0, 0, a])));
    }
  }
}

function quiverAtHip(c, arrows) {
  gorytosParts(c, B.pelvis, [0.20, 0.86, -0.06], [0.28, 0.0, -0.18], { arrows });
}

function persianBody(c, o) {
  band(c, o.belt || 'leatherDark', 0.995, 1.035, 0.157, 0.106, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
}

// ---------------------------------------------------------------------------------------
// Specs

const pick = (arr, r) => arr[Math.floor(r * arr.length) % arr.length];

function hash01(seed, salt) {
  let h = (seed * 2654435761 + salt * 40503) >>> 0;
  h = Math.imul(h ^ (h >>> 15), 2246822507);
  h = Math.imul(h ^ (h >>> 13), 3266489909);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

function normBlazon(b) {
  if (!b) return null;
  if (BLAZONS.includes(b)) return b;
  const k = 'blazon' + String(b).charAt(0).toUpperCase() + String(b).slice(1);
  return BLAZONS.includes(k) ? k : null;
}

/**
 * Resolves the variant for (kind, opts, seed). Returns { key, spec } where spec holds build
 * proportions, tiles, flags and head/kit builders.
 */
export function variantFor(kind, opts, seed) {
  const r = (salt) => hash01(seed, salt);
  const H = KINDS[kind].height;
  if (kind === 'spartan') {
    const blazon = normBlazon(opts.blazon) || pick(BLAZONS.slice(1), r(1));
    const crest = 'horsehair';
    const weapon = opts.weapon === 'xiphos' || opts.weapon === 'sword' ? 'xiphos' : 'dory';
    // skin tone follows the blazon so the variant count stays small
    const skin = BLAZONS.indexOf(blazon) % 2 ? 'skinG2' : 'skinG';
    return {
      key: `spartan:${blazon}:${weapon}`,
      spec: {
        kind, H, shoulders: 1.06, bulk: 1.05, weapon,
        tiles: { hips: 'crimson', trunk: 'linen', skin, sleeve: 'crimson', thigh: skin, shin: skin, foot: skin, neck: skin },
        sleeve: 'short', greaves: true,
        head: (c) => {
          buildHead(c, { face: 'faceH', beard: 'greek', hair: 'long', ears: false });
          corinthian(c, crest);
        },
        kit: (c) => {
          pteruges(c);
          epomides(c);
          cloak(c);
          scabbard(c, 1);
          aspisParts(c.add, B.itemL, { face: blazon, M: mat(c.U.itemL) }, c.lo);
          if (weapon === 'xiphos') xiphos(c);
          else spearParts(c.add, B.weaponR, { length: 2.5, grip: 1.05, butt: 'spike', headTile: 'iron', buttTile: 'bronze', headLen: 0.27 }, mat(c.U.weaponR), c.lo);
        },
      },
    };
  }
  if (kind === 'levy' || kind === 'sparabara' || kind === 'archer') {
    const kissian = kind === 'levy' && (opts.variant ? opts.variant === 'kissian' : r(1) < 0.5);
    const scheme = Math.floor(r(2) * 3);
    const tunic = ['tunicRed', 'tunicBlue', 'tunicOchre'][scheme];
    const trousers = scheme === 1 ? 'trouserDiamond' : 'trouserStripe';
    const coat = kind === 'levy' && r(3) < 0.45 ? 'scaleIron' : 'quilted';
    const skin = kind === 'archer' ? (scheme % 2 ? 'skinG2' : 'skinG') : (scheme + (kissian ? 1 : 0)) % 2 ? 'skinP2' : 'skinP';
    const variant = kissian ? 'kissian' : 'mede';
    return {
      key: `${kind}:${variant}:${tunic}:${coat}`,
      spec: {
        kind, H, shoulders: 1.0, bulk: 1.0, variant,
        tiles: { hips: tunic, trunk: kind === 'archer' ? tunic : coat, skin, sleeve: tunic, thigh: trousers, shin: trousers, foot: 'leather', neck: skin },
        sleeve: 'long', trousers: true, boots: true,
        head: (c) => {
          if (kind === 'archer') {
            // The Odyssey's only bowmen are the Cicones' (Od. 9.47-61): Thracians in fox-skin caps.
            buildHead(c, { face: 'faceG', beard: 'greek', hair: 'long', ears: false });
            tiara(c, 'dogskin', { tall: 0.04 });
            return;
          }
          buildHead(c, { face: 'faceP', beard: 'persian', hair: 'bun', ears: kissian });
          if (kissian) mitra(c);
          else tiara(c, scheme === 1 ? 'feltDark' : 'felt');
        },
        kit: (c) => {
          skirt(c, tunic, 1.035, kind === 'archer' ? 0.66 : 0.6, 0.162, 0.215, { thick: 0.008, flare: 0.08 });
          persianBody(c, {});
          if (kind === 'archer') {
            bowParts(c.add, B.itemL, B.nock, { M: mat(c.U.itemL) }, c.lo);
            arrowParts(c.add, B.weaponR, mat(c.U.weaponR), c.lo);
            quiverAtHip(c, true);
          } else {
            spearParts(c.add, B.weaponR, { length: 2.0, grip: 0.8, butt: 'knob', headTile: 'iron', buttTile: 'bronzeDark', headLen: 0.22, shaftR: 0.0135 }, mat(c.U.weaponR), c.lo);
            if (kind === 'sparabara') sparaParts(c.add, B.itemL, { M: mat(c.U.itemL) }, c.lo);
            else gerronParts(c.add, B.itemL, { M: mat(c.U.itemL) }, c.lo);
            quiverAtHip(c, false);
          }
        },
      },
    };
  }
  if (kind === 'immortal') {
    const robe = pick(['robeA', 'robeB', 'robeC'], r(1));
    const gold = opts.variant === 'gold' || (opts.variant !== 'silver' && r(2) < 0.2);
    const tiaraOn = r(3) < 0.4;
    const skin = robe === 'robeB' ? 'skinP2' : 'skinP';
    return {
      key: `immortal:${robe}:${gold ? 'gold' : 'silver'}:${tiaraOn ? 't' : 'b'}`,
      spec: {
        kind, H, shoulders: 1.02, bulk: 1.02,
        tiles: { hips: robe, trunk: robe, skin, sleeve: robe, thigh: 'trouserStripe', shin: 'trouserStripe', foot: 'leatherDark', neck: skin },
        sleeve: 'long', trousers: true, boots: true,
        head: (c) => {
          buildHead(c, { face: 'faceP', beard: 'persian', hair: 'bun', ears: !tiaraOn });
          if (tiaraOn) tiara(c, 'felt');
          else headband(c);
        },
        kit: (c) => {
          skirt(c, robe, 1.035, 0.2, 0.162, 0.27, { thick: 0.008, flare: 0.12, depth: 0.76 });
          persianBody(c, { belt: 'leather' });
          spearParts(c.add, B.weaponR, { length: 2.05, grip: 0.82, butt: 'pomegranate', headTile: 'iron', buttTile: gold ? 'gold' : 'silver', headLen: 0.23, shaftR: 0.0135 }, mat(c.U.weaponR), c.lo);
          gerronParts(c.add, B.itemL, { M: mat(c.U.itemL), shape: 'violin', width: 0.48, height: 0.82 }, c.lo);
          // bow case on the back
          gorytosParts(c, B.chest, [0.06, 1.22, -0.16], [0, PI / 2, 0.5], { arrows: true });
        },
      },
    };
  }
  if (kind === 'captain') {
    return {
      key: 'captain',
      spec: {
        kind, H, shoulders: 1.1, hips: 1.04, bulk: 1.12,
        tiles: { hips: 'tunicRed', trunk: 'scaleBronze', skin: 'skinP2', sleeve: 'tunicRed', thigh: 'trouserDiamond', shin: 'trouserDiamond', foot: 'leatherDark', neck: 'skinP2' },
        sleeve: 'long', trousers: true, boots: true,
        head: (c) => {
          buildHead(c, { face: 'faceS', beard: 'saka', hair: null, ears: false });
          sakaCap(c);
        },
        kit: (c) => {
          skirt(c, 'scaleBronze', 1.035, 0.64, 0.17, 0.22, { thick: 0.012, flare: 0.06 });
          persianBody(c, { belt: 'leather' });
          sagarisParts(c.add, B.weaponR, { length: 0.8, grip: 0.16 }, mat(c.U.weaponR), c.lo);
          quiverAtHip(c, true);
        },
      },
    };
  }
  if (kind === 'helot') {
    return {
      key: 'helot',
      spec: {
        kind, H, shoulders: 0.98, bulk: 0.96,
        tiles: { hips: 'wool', trunk: 'wool', skin: 'skinG2', sleeve: 'wool', thigh: 'skinG2', shin: 'skinG2', foot: 'skinG2', neck: 'skinG2' },
        sleeve: 'none',
        head: (c) => {
          buildHead(c, { face: 'faceG', beard: 'short', hair: null, ears: true });
          kyne(c);
        },
        kit: (c) => {
          skirt(c, 'wool', 1.035, 0.7, 0.158, 0.2, { thick: 0.008 });
          band(c, 'leather', 0.995, 1.025, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          bundleParts(c.add, B.weaponR, mat(c.U.weaponR), c.lo);
        },
      },
    };
  }
  if (kind === 'cicone') {
    const scheme = Math.floor(r(2) * 3);
    const tunic = ['tunicRed', 'tunicOchre', 'tunicBlue'][scheme];
    const capTall = r(3) < 0.5;
    const skin = scheme % 2 ? 'skinG2' : 'skinG';
    return {
      key: `cicone:${tunic}:${capTall ? 'tall' : 'low'}`,
      spec: {
        kind, H, shoulders: 1.02, bulk: 1.0,
        tiles: { hips: tunic, trunk: tunic, skin, sleeve: tunic, thigh: 'trouserDiamond', shin: 'trouserDiamond', foot: 'leather', neck: skin },
        sleeve: 'long', trousers: true, boots: true,
        head: (c) => {
          buildHead(c, { face: 'faceG', beard: 'greek', hair: 'long', ears: false });
          // the alopekis, the Thracian fox-skin cap
          tiara(c, 'dogskin', { tall: capTall ? 0.05 : 0.02 });
        },
        kit: (c) => {
          skirt(c, tunic, 1.035, 0.55, 0.162, 0.22, { thick: 0.008, flare: 0.1 });
          // the zeira, the patterned Thracian riding cloak
          cloak(c, 'trouserStripe');
          spearParts(c.add, B.weaponR, { length: 2.1, grip: 0.82, butt: 'knob', headTile: 'iron', buttTile: 'bronzeDark', headLen: 0.24, shaftR: 0.0135 }, mat(c.U.weaponR), c.lo);
          gerronParts(c.add, B.itemL, { M: mat(c.U.itemL), shape: 'violin', width: 0.5, height: 0.72 }, c.lo);
        },
      },
    };
  }
  if (kind === 'chieftain') {
    return {
      key: 'chieftain',
      spec: {
        kind, H, shoulders: 1.1, hips: 1.04, bulk: 1.12,
        tiles: { hips: 'tunicRed', trunk: 'scaleBronze', skin: 'skinG2', sleeve: 'tunicRed', thigh: 'trouserDiamond', shin: 'trouserDiamond', foot: 'leatherDark', neck: 'skinG2' },
        sleeve: 'long', trousers: true, boots: true,
        head: (c) => {
          buildHead(c, { face: 'faceG', beard: 'saka', hair: 'long', ears: false });
          tiara(c, 'dogskin', { tall: 0.07 });
        },
        kit: (c) => {
          skirt(c, 'scaleBronze', 1.035, 0.64, 0.17, 0.22, { thick: 0.012, flare: 0.06 });
          cloak(c, 'dogskin');
          persianBody(c, { belt: 'leather' });
          sagarisParts(c.add, B.weaponR, { length: 0.85, grip: 0.16 }, mat(c.U.weaponR), c.lo);
        },
      },
    };
  }
  if (kind === 'cyclops' || kind === 'giant') {
    const cyc = kind === 'cyclops';
    return {
      key: kind,
      spec: {
        kind, H, shoulders: cyc ? 1.22 : 1.14, hips: 1.1, bulk: cyc ? 1.3 : 1.18,
        tiles: { hips: cyc ? 'fleece' : 'dogskin', trunk: 'skinC', skin: 'skinC', sleeve: 'skinC', thigh: 'skinC', shin: 'skinC', foot: 'skinC', neck: 'skinC' },
        sleeve: 'none',
        head: (c) => buildHead(c, { face: cyc ? 'faceC' : 'faceS', beard: 'saka', hair: 'long', ears: true }),
        kit: (c) => {
          // a shepherd's fleece (Polyphemus) or a hide, belted with a thong
          skirt(c, cyc ? 'fleece' : 'dogskin', 1.06, 0.62, 0.175, 0.235, { thick: 0.02, flare: 0.12 });
          band(c, 'leatherDark', 0.995, 1.035, 0.17, 0.115, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          clubParts(c, { length: cyc ? 1.05 : 0.95 });
        },
      },
    };
  }
  if (kind === 'shade') {
    const capOn = r(3) < 0.5;
    return {
      key: `shade:${capOn ? 'c' : 'b'}`,
      spec: {
        kind, H, shoulders: 1.0, bulk: 0.96,
        tiles: { hips: 'ash', trunk: 'ash', skin: 'ash', sleeve: 'ash', thigh: 'ash', shin: 'ash', foot: 'ash', neck: 'ash' },
        sleeve: 'long',
        head: (c) => {
          buildHead(c, { face: 'faceH', beard: 'greek', beardTile: 'ash', hair: 'long', ears: false });
          if (capOn) kyne(c);
        },
        kit: (c) => {
          // a shroud to the shins
          skirt(c, 'ash', 1.035, 0.22, 0.162, 0.27, { thick: 0.008, flare: 0.14, depth: 0.76 });
          cloak(c, 'ash');
          spearParts(c.add, B.weaponR, { length: 2.1, grip: 0.84, butt: 'spike', headTile: 'ironDark', buttTile: 'ironDark', headLen: 0.25, shaftR: 0.0135 }, mat(c.U.weaponR), c.lo);
          gerronParts(c.add, B.itemL, { M: mat(c.U.itemL), shape: 'violin', width: 0.48, height: 0.82 }, c.lo);
        },
      },
    };
  }
  if (kind === 'suitor') {
    const blazon = normBlazon(opts.blazon) || pick(BLAZONS, r(1));
    const scheme = Math.floor(r(2) * 3);
    const chiton = ['linen', 'tunicBlue', 'tunicOchre'][scheme];
    const skin = scheme % 2 ? 'skinG2' : 'skinG';
    return {
      key: `suitor:${blazon}:${chiton}`,
      spec: {
        kind, H, shoulders: 1.0, bulk: 1.0,
        tiles: { hips: chiton, trunk: chiton, skin, sleeve: chiton, thigh: skin, shin: skin, foot: 'leather', neck: skin },
        sleeve: 'short',
        head: (c) => buildHead(c, { face: 'faceG', beard: 'short', hair: 'long', ears: true }),
        kit: (c) => {
          skirt(c, chiton, 1.035, 0.62, 0.16, 0.2, { thick: 0.008, flare: 0.06 });
          cloak(c, scheme === 0 ? 'crimson' : 'tunicRed');
          spearParts(c.add, B.weaponR, { length: 2.2, grip: 0.9, butt: 'spike', headTile: 'bronze', buttTile: 'bronze', headLen: 0.25, shaftR: 0.0135 }, mat(c.U.weaponR), c.lo);
          aspisParts(c.add, B.itemL, { face: blazon, M: mat(c.U.itemL) }, c.lo);
        },
      },
    };
  }
  if (kind === 'lord') {
    const which = Math.floor(r(1) * 2);
    const robe = which ? 'crimson' : 'tunicBlue';
    return {
      key: `lord:${robe}`,
      spec: {
        kind, H, shoulders: 1.08, hips: 1.02, bulk: 1.08,
        tiles: { hips: robe, trunk: 'scaleBronze', skin: 'skinG', sleeve: robe, thigh: 'skinG', shin: 'skinG', foot: 'leatherDark', neck: 'skinG' },
        sleeve: 'short', greaves: true,
        head: (c) => buildHead(c, { face: 'faceG', beard: 'greek', hair: 'long', ears: true }),
        kit: (c) => {
          skirt(c, robe, 1.035, 0.66, 0.165, 0.21, { thick: 0.01, flare: 0.06 });
          cloak(c, robe === 'crimson' ? 'tunicOchre' : 'crimson');
          scabbard(c, -1);
          xiphos(c);
        },
      },
    };
  }
  // dummy
  return { key: 'dummy', spec: { kind: 'dummy', H } };
}
