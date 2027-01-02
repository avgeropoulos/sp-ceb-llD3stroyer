/**
 * Per-kind data (KINDS) and kit assembly. A kind variant is everything that changes the
 * merged geometry (headgear, colours, blazon, weapon); it is chosen deterministically from
 * the instance seed and opts, and each variant's geometry is built once and shared.
 */
import * as THREE from 'three';
import { sweep, slab, box, tube, mat } from './geo.js';
import { B } from './rig.js';
import { BLAZONS, HOMERIC_BLAZONS } from './atlas.js';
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
  levy: { height: 1.74, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', variants: ['mede', 'kissian'], chest: 0.74, head: 0.93 },
  sparabara: { height: 1.75, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'sparabara', team: 'persian', chest: 0.74, head: 0.93 },
  immortal: { height: 1.80, weapon: 'dory', shield: 'aspis', attackClip: 'overhead', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  archer: { height: 1.72, weapon: 'bow', shield: null, attackClip: 'shoot', style: 'archer', team: 'persian', chest: 0.74, head: 0.93 },
  captain: { height: 1.95, weapon: 'xiphos', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  dummy: { height: 1.75, weapon: null, shield: 'wicker', attackClip: null, style: 'dummy', team: 'persian', chest: 0.72, head: 0.97 },
  helot: { height: 1.70, weapon: 'bundle', shield: null, attackClip: null, style: 'helot', team: 'greek', chest: 0.74, head: 0.93 },
  // The Odyssey's foes. `team: 'persian'` is the engine's name for the side the player fights.
  // Cicones of Ismarus (Od. 9.39-61), Troy's Thracian allies: bronze spears and round shields.
  cicone: { height: 1.76, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  // their war-chief, bronze-clad, with a sword
  chieftain: { height: 1.95, weapon: 'xiphos', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  // Polyphemus (Od. 9.187-192): "a monstrous wonder, not like a bread-eating man"; an olive-wood club
  cyclops: { height: 3.6, weapon: 'club', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.72, head: 0.93 },
  // the Laestrygonians (Od. 10.119-120): "not like men but like Giants"
  giant: { height: 2.9, weapon: 'club', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.72, head: 0.93 },
  // shades of the dead at the House of Hades (Od. 11.36-43), grey as ash
  shade: { height: 1.80, weapon: 'dory', shield: 'aspis', attackClip: 'overhead', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  // the Suitors in the hall (Od. 22), armed from the storeroom by Melanthius (22.142-146)
  suitor: { height: 1.78, weapon: 'persianSpear', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', blazons: BLAZONS, chest: 0.74, head: 0.93 },
  // their ringleaders: Antinous, Eurymachus, Amphinomus, Agelaus; and Eupeithes in Book 24
  lord: { height: 1.88, weapon: 'xiphos', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  // Odysseus' people and the gods (variants: kinds.js variantFor)
  telemachus: { height: 1.76, weapon: 'dory', shield: null, attackClip: 'thrust', style: 'staff', team: 'greek', variants: ['plain', 'armed'], chest: 0.74, head: 0.93 },
  herdsman: { height: 1.74, weapon: 'dory', shield: null, attackClip: 'thrust', style: 'staff', team: 'greek', variants: ['eumaeus', 'philoetius'], chest: 0.74, head: 0.93 },
  laertes: { height: 1.70, weapon: 'dory', shield: null, attackClip: 'thrust', style: 'elder', team: 'greek', variants: ['plain', 'armed'], chest: 0.73, head: 0.92 },
  circe: { height: 1.70, weapon: 'wand', shield: null, attackClip: 'cast', style: 'goddess', team: 'neutral', female: true, chest: 0.75, head: 0.93 },
  hermes: { height: 1.80, weapon: 'kerykeion', shield: null, attackClip: null, style: 'staff', team: 'neutral', chest: 0.74, head: 0.93 },
  athena: { height: 1.90, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'greek', female: true, chest: 0.75, head: 0.93 },
  tiresias: { height: 1.78, weapon: 'staff', shield: null, attackClip: null, style: 'elder', team: 'neutral', chest: 0.73, head: 0.92 },
  lotophage: { height: 1.74, weapon: null, shield: null, attackClip: null, style: 'civil', team: 'neutral', chest: 0.74, head: 0.93 },
  irus: { height: 1.92, weapon: null, shield: null, attackClip: 'punch', style: 'brawler', team: 'persian', chest: 0.74, head: 0.93 },
  phaeacian: { height: 1.78, weapon: null, shield: null, attackClip: null, style: 'civil', team: 'neutral', variants: ['chiton', 'loincloth'], chest: 0.74, head: 0.93 },
  kinsman: { height: 1.80, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', blazons: HOMERIC_BLAZONS, chest: 0.74, head: 0.93 },
  eupeithes: { height: 1.84, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  // one of Scylla's six heads (Od. 12.85-100): its own visual (characters/scylla.js), flies
  // ---- The Iliad (kinds.js heroVariant; the rest borrow an Odyssey look through KIND_ALIAS) ----
  // the player's heroes, seen in third person (gfx/thirdperson.js) and as NPCs
  achilles: { height: 1.86, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  odysseus: { height: 1.76, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  // the Achaean kings beside them
  ajax: { height: 1.98, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  menelaus: { height: 1.82, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  diomedes: { height: 1.84, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  antilochus: { height: 1.8, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  // Hector, son of Priam, of the shining helmet (Il. 6.263): bronze spear and the great shield
  hector: { height: 1.9, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  // Paris, a leopard skin on his shoulders and his bow at his hip (Il. 3.16-19)
  paris: { height: 1.82, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'persian', chest: 0.74, head: 0.93 },
  // The gods on the plain in Book V: Ares "of the bronze", huge (Il. 5.592-595, 5.859-861), and
  // golden Aphrodite in her shining robe, unarmed (5.311-317)
  ares: { height: 2.12, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  aphrodite: { height: 1.74, weapon: null, shield: null, attackClip: null, style: 'goddess', team: 'neutral', female: true, chest: 0.75, head: 0.93 },
  // Trojans and their allies, in Odyssey dress
  thracian: { height: 1.76, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  rhesus: { height: 1.95, weapon: 'xiphos', shield: null, attackClip: 'axe', style: 'captain', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  dolon: { height: 1.72, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', variants: ['mede', 'kissian'], chest: 0.74, head: 0.93 },
  lycaon: { height: 1.74, weapon: null, shield: null, attackClip: null, style: 'civil', team: 'neutral', chest: 0.74, head: 0.93 },
  thersites: { height: 1.66, weapon: null, shield: null, attackClip: 'punch', style: 'brawler', team: 'neutral', chest: 0.74, head: 0.93 },
  agamemnon: { height: 1.84, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  thetis: { height: 1.74, weapon: null, shield: null, attackClip: null, style: 'goddess', team: 'neutral', female: true, chest: 0.75, head: 0.93 },
  // Patroclus in the arms of Achilles (Il. 16.130-139); Priam, old and unarmed (24.477-506)
  patroclus: { height: 1.84, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  priam: { height: 1.72, weapon: null, shield: null, attackClip: null, style: 'elder', team: 'neutral', chest: 0.73, head: 0.92 },
  // Andromache of the white arms and the nurse who carries Astyanax (Il. 6.371-400); the heralds with their staffs (7.273-282)
  andromache: { height: 1.68, weapon: null, shield: null, attackClip: null, style: 'civil', team: 'neutral', female: true, chest: 0.75, head: 0.93 },
  nurse: { height: 1.64, weapon: null, shield: null, attackClip: null, style: 'civil', team: 'neutral', female: true, chest: 0.75, head: 0.93 },
  herald: { height: 1.76, weapon: 'staff', shield: null, attackClip: null, style: 'staff', team: 'neutral', chest: 0.74, head: 0.93 },
  // the two armies of the Iliad, in Late Bronze Age gear (achaeanVariant, trojanVariant)
  achaean: { height: 1.78, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  myrmidon: { height: 1.8, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'greek', chest: 0.74, head: 0.93 },
  trojan: { height: 1.76, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  trojanLord: { height: 1.86, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'hoplite', team: 'persian', heavy: true, chest: 0.74, head: 0.93 },
  trojanArcher: { height: 1.74, weapon: 'bow', shield: null, attackClip: 'shoot', style: 'archer', team: 'persian', chest: 0.74, head: 0.93 },
  // the shield wall (the heavy rank, always the tower shield) and the javelin men (the archer's look, a bundle of spears)
  trojanShield: { height: 1.8, weapon: 'dory', shield: 'aspis', attackClip: 'thrust', style: 'levy', team: 'persian', chest: 0.74, head: 0.93 },
  trojanSkirmisher: { height: 1.74, weapon: 'bundle', shield: null, attackClip: 'throw', style: 'helot', team: 'persian', chest: 0.74, head: 0.93 },
  scyllaHead: { height: 1.2, weapon: null, shield: null, attackClip: 'snatch', style: 'scylla', team: 'persian', fly: true, chest: 0.5, head: 0.7 },
};

/** The Odyssey's foe kinds and the stock kind each one fights and sounds like. */
export const BASE_KIND = Object.freeze({
  cicone: 'levy', chieftain: 'captain', cyclops: 'captain', giant: 'captain', shade: 'immortal', suitor: 'levy', lord: 'captain',
  telemachus: 'spartan', herdsman: 'spartan', laertes: 'spartan', athena: 'spartan', kinsman: 'levy', eupeithes: 'captain',
  irus: 'levy', circe: 'immortal',
  achilles: 'spartan', odysseus: 'spartan', ajax: 'spartan', menelaus: 'spartan', diomedes: 'spartan', antilochus: 'spartan',
  hector: 'captain', paris: 'levy', thracian: 'levy', ares: 'captain', aphrodite: 'helot',
  agamemnon: 'spartan', thetis: 'circe', achaean: 'spartan', myrmidon: 'spartan', trojan: 'levy', trojanLord: 'captain', trojanArcher: 'archer', trojanShield: 'levy', trojanSkirmisher: 'levy', rhesus: 'captain', dolon: 'levy', lycaon: 'helot', thersites: 'levy', scyllaHead: 'captain', hermes: 'helot', tiresias: 'helot', lotophage: 'helot', phaeacian: 'helot',
  patroclus: 'spartan', priam: 'spartan', andromache: 'helot', nurse: 'helot', herald: 'helot',
});
/** The stock kind behind `kind` (itself if it is one). */
export const baseKind = (kind) => BASE_KIND[kind] || kind;

// ---------------------------------------------------------------------------------------
// Headgear (head-local, placed with mat(U.head))

function corinthian(c, crestTile, M0) {
  const { add, U, S } = c;
  const M = M0 || mat(U.head);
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
function kyne(c, tile = 'dogskin', tall = 0) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const R = [
    { y: 0.03, rx: 0.084, rz: 0.108, z: -0.012 },
    { y: 0.05, rx: 0.088, rz: 0.112, z: -0.012 },
    { y: 0.11, rx: 0.084, rz: 0.108, z: -0.012 },
    { y: 0.16 + tall * 0.6, rx: 0.06, rz: 0.077, z: -0.013 },
    { y: 0.188 + tall, rx: 0.025, rz: 0.03, z: -0.014 - tall * 0.3 },
    { y: 0.192 + tall, rx: 0, rz: 0, z: -0.014 - tall * 0.3 },
  ];
  add(sweep(R, { segs: S(12, 8), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), p[1] * 4] }), tile, B.head, M);
}

/** Twisted cloth headband of the Immortals (Persepolis). */
function headband(c) {
  const { U } = c;
  band(c, 'turban', 0.07, 0.1, 0.081, 0.104, -0.006, B.head, { m: mat(U.head) });
}

// ---------------------------------------------------------------------------------------
// Kit pieces

function cloak(c, tile = 'crimson', o = {}) {
  const { add, S, s, bulk } = c;
  const yTop = 1.455, yBot = o.yBot ?? 0.44;
  // a cloak to the hips (most kinds; yBot above 0.8) takes 2 rows at every quality, a long one 3 on high
  const rows = yBot > 0.8 ? 2 : S(3, 2);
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
    S(8, 4), rows, 0.01, { flip: true, backUv: (u, v) => [u, v], noEdges: true },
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
      S(5, 3), 1, 0.01, { flip: k < 0, noEdges: c.lo },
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
// The Odyssey's Bronze Age kit

/**
 * The boar's-tusk helmet (Il. 10.261-265, the one Meriones gives Odysseus): a leather cap,
 * close-fitting and rising to a low point, sewn with rows of white tusk plates; leather cheek
 * guards and a small bronze knob on the crown.
 */
function boarTuskHelmet(c) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const back = (t, p) => {
    // the rim drops at the back over the nape
    p[1] -= 0.04 * smooth(1.3, 2.6, Math.abs(t));
  };
  const R = [
    { y: 0.258, rx: 0, rz: 0, z: -0.022 },
    { y: 0.245, rx: 0.026, rz: 0.03, z: -0.022 },
    { y: 0.215, rx: 0.052, rz: 0.062, z: -0.019, lo: false },
    { y: 0.18, rx: 0.074, rz: 0.09, z: -0.015 },
    { y: 0.135, rx: 0.088, rz: 0.11, z: -0.011 },
    { y: 0.095, rx: 0.093, rz: 0.117, z: -0.008, lo: false },
    { y: 0.062, rx: 0.094, rz: 0.118, z: -0.007, fn: back },
    { y: 0.05, rx: 0.087, rz: 0.11, z: -0.007, fn: back },
  ].filter((r) => !(c.lo && r.lo === false));
  add(sweep(R, { segs: S(12, 9), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), Math.min(1, Math.max(0, (p[1] - 0.05) / 0.2))] }), 'boarTusk', B.head, M);
  // crown knob
  add(sweep([{ y: 0.25, rx: 0.014, rz: 0.014 }, { y: 0.272, rx: 0.016, rz: 0.016 }, { y: 0.282, rx: 0, rz: 0 }], { segs: 5 }), 'bronzeDark', B.head, M.clone().multiply(mat([0, 0, -0.022])));
  if (!c.lo) {
    for (const sd of [1, -1]) {
      const g = slab((u, v, out) => {
        const a = sd * (1.28 + u * 0.5);
        const y = 0.06 - v * 0.1;
        const r = 1 - 0.06 * v;
        out[0] = Math.sin(a) * 0.094 * r;
        out[1] = y;
        out[2] = Math.cos(a) * 0.117 * r - 0.007;
      }, 2, 1, 0.006, { flip: sd < 0 });
      add(g, 'leatherDark', B.head, M);
    }
  }
}

/**
 * A plain domed bronze (or leather) cap, optionally with cheek pieces, a horsehair crest set on
 * a low stilt (Il. 3.336-337) or a tall nodding plume.
 */
function homericHelm(c, o = {}) {
  const { add, U, S } = c;
  const M = o.M || mat(U.head);
  const tile = o.tile || 'bronze';
  const tall = o.tall || 1; // >1: the tall conical bronze helmets of the Late Bronze Age
  const R0 = [
    { y: 0.226, rx: 0, rz: 0, z: -0.016 },
    { y: 0.215, rx: 0.038, rz: 0.044, z: -0.016 },
    { y: 0.185, rx: 0.07, rz: 0.085, z: -0.014 },
    { y: 0.14, rx: 0.088, rz: 0.108, z: -0.011, lo: false },
    { y: 0.095, rx: 0.093, rz: 0.116, z: -0.008 },
    { y: 0.068, rx: 0.095, rz: 0.118, z: -0.007, crease: true },
    { y: 0.06, rx: 0.1, rz: 0.123, z: -0.007, fn: (t, p) => { p[1] -= 0.03 * smooth(1.4, 2.7, Math.abs(t)); } },
  ].filter((r) => !(c.lo && r.lo === false));
  const R = tall === 1 ? R0 : R0.map((r) => (r.y > 0.068 ? { ...r, y: 0.068 + (r.y - 0.068) * tall, rx: r.rx * (r.y > 0.17 ? 0.86 : 1), rz: r.rz * (r.y > 0.17 ? 0.86 : 1) } : r));
  const top = 0.068 + (0.226 - 0.068) * tall;
  if (o.knob) add(sweep([{ y: top - 0.006, rx: 0.016, rz: 0.016 }, { y: top + 0.02, rx: 0.02, rz: 0.02 }, { y: top + 0.034, rx: 0, rz: 0 }], { segs: 6 }), o.knobTile || 'bronzeDark', B.head, M.clone().multiply(mat([0, 0, -0.016])));
  add(sweep(R, { segs: S(12, 9), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), Math.min(1, Math.max(0, (p[1] - 0.04) / 0.2))] }), tile, B.head, M);
  if (o.cheeks && !c.lo) {
    for (const sd of [1, -1]) {
      const g = slab((u, v, out) => {
        const a = sd * (0.95 + u * 0.55);
        const y = 0.066 - v * 0.13;
        const r = 1 - 0.1 * v;
        out[0] = Math.sin(a) * 0.098 * r;
        out[1] = y;
        out[2] = Math.cos(a) * 0.12 * r - 0.004 + 0.01 * v;
      }, 2, 1, 0.005, { flip: sd < 0 });
      add(g, tile, B.head, M);
    }
  }
  if (o.crest) {
    // a low stilt, then the crest from brow to nape
    add(sweep([{ y: top - 0.016, rx: 0.012, rz: 0.03 }, { y: top + 0.029, rx: 0.01, rz: 0.026 }], { segs: 4 }), 'bronzeDark', B.head, M.clone().multiply(mat([0, 0, -0.016])));
    const pts = [], rad = [];
    const crest = c.lo ? [[0.75, 0.05], [0, 0.07], [-0.9, 0.06]] : [[0.85, 0.035], [0.5, 0.06], [0.1, 0.075], [-0.35, 0.075], [-0.8, 0.065], [-1.2, 0.05]];
    for (const [a, h] of crest) {
      pts.push([0, top + 0.029 + 0.06 * Math.cos(a) + h * 0.4, -0.016 + 0.13 * Math.sin(a)]);
      rad.push([0.014, h * 0.55]);
    }
    pts.push([0, 0.17, -0.19]);
    rad.push([0.012, 0.03]);
    add(tube(pts, rad, { segs: 4, up: [1, 0, 0], capStart: true, capEnd: true }), o.crestTile || 'horsehair', B.head, M);
  }
  if (o.plume) {
    // a tall nodding plume on the crown, falling back
    const lift = top - 0.226;
    const pts = [[0, 0.22, -0.016], [0, 0.3, -0.02], [0, 0.37, -0.05], [0, 0.4, -0.11], [0, 0.37, -0.18], [0, 0.3, -0.22]].map(([x, y, z]) => [x, y + lift, z]);
    add(tube(pts, [[0.014, 0.014], [0.032, 0.04], [0.045, 0.055], [0.048, 0.055], [0.04, 0.045], [0.016, 0.018]], { segs: 4, up: [1, 0, 0], capStart: true, capEnd: true }), o.plumeTile || 'horsehair', B.head, M);
  }
}

/** The petasos: a broad-brimmed traveller's hat (Hermes), with two small wings. */
function petasos(c, o = {}) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const tile = o.tile || 'felt';
  const R = [
    { y: 0.205, rx: 0, rz: 0, z: -0.012 },
    { y: 0.198, rx: 0.05, rz: 0.06, z: -0.012 },
    { y: 0.17, rx: 0.083, rz: 0.101, z: -0.012 },
    { y: 0.12, rx: 0.09, rz: 0.11, z: -0.01 },
    { y: 0.105, rx: 0.19, rz: 0.2, z: -0.01 },
    { y: 0.092, rx: 0.2, rz: 0.21, z: -0.01 },
    { y: 0.088, rx: 0.185, rz: 0.195, z: -0.01 },
    { y: 0.106, rx: 0.09, rz: 0.11, z: -0.01 },
  ];
  add(sweep(R, { segs: S(16, 10), uvFn: (u, v, t, i, p) => [0.5 + t / (2 * PI), v] }), tile, B.head, M);
  if (o.wings) {
    for (const sd of [1, -1]) {
      const w = slab((u, v, out) => {
        out[0] = sd * (0.092 + 0.012 * u);
        out[1] = 0.13 + v * (0.05 + 0.04 * u) + 0.02 * u;
        out[2] = -0.01 - u * 0.11;
      }, 2, 1, 0.006, { flip: sd < 0 });
      add(w, o.wingTile || 'linenPlain', B.head, M);
    }
  }
}

/** A band round the head: fillet, diadem, garland (tube when o.round). */
function circlet(c, tile, o = {}) {
  const { add, U, S } = c;
  const M = mat(U.head);
  const y = o.y ?? 0.1, k = o.k ?? 1;
  if (o.round) {
    const pts = [];
    const n = S(14, 8);
    for (let i = 0; i <= n; i++) {
      const a = (i / n) * PI * 2;
      pts.push([Math.sin(a) * 0.086 * k, y - 0.012 * Math.cos(a), Math.cos(a) * 0.108 * k - 0.01]);
    }
    add(tube(pts, [o.r || 0.014], { segs: S(5, 4) }), tile, B.head, M);
  } else {
    band(c, tile, y, y + (o.h || 0.016), 0.081 * k, 0.106 * k, -0.008, B.head, { m: M, segs: S(12, 8) });
  }
}

/** A garland of flowers hung round the neck, dipping on the chest. */
function neckGarland(c) {
  const { add, S, bulk } = c;
  const pts = [];
  const n = S(14, 8);
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * PI * 2;
    const f = Math.max(0, Math.cos(a));
    pts.push([Math.sin(a) * 0.12 * bulk, 1.45 - 0.11 * f * f, Math.cos(a) * (0.09 + 0.03 * f) * bulk - 0.02]);
  }
  add(tube(pts, [0.018], { segs: S(5, 4) }), 'flowers', B.chest, null);
}

/**
 * The aegis (Il. 5.738-742): a scaly goatskin worn as a short cape over the shoulders,
 * deep in front and behind, fringed with golden snakes, the gorgon's head on the breast.
 */
function aegisCape(c) {
  const { add, S, bulk, spec, lo } = c;
  const fem = spec.female ? 1 : 0;
  const yTop = 1.478;
  const hem = (a) => 1.47 - (0.25 + 0.05 * Math.cos(a * 2) ** 2) * (0.25 + 0.75 * Math.cos(a) ** 2);
  const pt = slab((u, v, out) => {
    const a = (u - 0.5) * 2 * PI;
    const w = 1 - v;
    const yb = hem(a);
    const y = yTop - (yTop - yb) * w;
    const front = Math.max(0, Math.cos(a));
    // drapes from the neck out over the shoulders, then down the chest and the back
    const spread = Math.min(1, w * 3.2);
    const rx = (0.07 + (0.165 - 0.07) * spread) * bulk + 0.012 * w;
    const rz = (0.064 + (0.115 - 0.064) * spread + fem * 0.02 * front * w) * bulk + 0.014 * w;
    out[0] = Math.sin(a) * rx;
    out[1] = y + 0.012 * Math.sin(a * 6) * w * w;
    out[2] = Math.cos(a) * rz - 0.012;
  }, S(12, 8), S(3, 2), 0.008, { flip: true, noEdges: true });
  add(pt, 'aegis', B.chest, null, { boneFn: c.torsoBone });
  // gorgoneion on the breast
  add(sweep([{ y: 0, rx: 0.052, rz: 0.052 }, { y: 0.012, rx: 0.044, rz: 0.044 }, { y: 0.016, rx: 0, rz: 0 }], { segs: S(10, 7), uvFn: (u, v, t, i, p) => [0.5 + p[0] / 0.1, 0.5 - p[2] / 0.1] }), 'blazonGorgon', B.chest, mat([0, 1.335, 0.118 * bulk + fem * 0.022], [PI / 2 - 0.25, 0, 0]));
  if (!lo) {
    // golden snakes along the hem
    for (let i = 0; i < 8; i++) {
      const a = ((i + 0.5) / 8 - 0.5) * 2 * PI;
      if (Math.abs(Math.sin(a)) > 0.8) continue;
      const yb = hem(a) + 0.004;
      const r0x = 0.177 * bulk, r0z = (0.129 + fem * 0.02 * Math.max(0, Math.cos(a))) * bulk;
      const p0 = [Math.sin(a) * r0x, yb, Math.cos(a) * r0z - 0.012];
      const o = [Math.sin(a) * 0.02, 0, Math.cos(a) * 0.02];
      const sd = i % 2 ? 1 : -1;
      const pts = [p0, [p0[0] + o[0] + sd * 0.015 * Math.cos(a), p0[1] - 0.03, p0[2] + o[2] - sd * 0.015 * Math.sin(a)], [p0[0] + o[0] * 0.5, p0[1] - 0.055, p0[2] + o[2] * 0.5], [p0[0] + o[0] * 1.6, p0[1] - 0.06, p0[2] + o[2] * 1.6]];
      add(tube(pts, [0.006, 0.006, 0.0055, 0.009], { segs: 4, capEnd: true }), 'gold', B.chest, null, { boneFn: c.torsoBone });
    }
  }
}

/** A long overfold of the peplos, from under the arms to the hips (the apoptygma). */
function overfold(c, tile, yTop = 1.36, yBot = 1.0) {
  const { add, S, bulk, spec } = c;
  const fem = spec.female ? 1 : 0;
  const pt = slab((u, v, out) => {
    const a = (u - 0.5) * 2 * PI;
    const w = 1 - v;
    const y = yTop - (yTop - yBot) * w;
    const front = Math.max(0, Math.cos(a));
    const bustK = fem * 0.03 * Math.exp(-(((y - 1.28) / 0.06) ** 2)) * front;
    const rx = (0.158 - 0.01 * Math.sin(w * PI) + 0.018 * w * w) * bulk;
    const rz = (0.112 + bustK / bulk + 0.012 * w * w) * bulk;
    out[0] = Math.sin(a) * rx * (1 + 0.012 * Math.sin(a * 9) * w);
    out[1] = y;
    out[2] = Math.cos(a) * rz + 0.002;
  }, S(14, 8), S(3, 2), 0.006, { flip: true, noEdges: true });
  add(pt, tile, B.chest, null, { boneFn: c.torsoBone });
}

/** A slim shaft in the right fist along +Z: wand, staff, kerykeion, hoe (o: len, grip, r, tile). */
function shaft(c, o) {
  const { add, U, lo } = c;
  const M = mat(U.weaponR).multiply(new THREE.Matrix4().makeRotationX(PI / 2));
  const L = o.len, g = o.grip, r = o.r || 0.012;
  add(sweep([{ y: -g, rx: 0, rz: 0 }, { y: -g + 0.004, rx: r * 0.9, rz: r * 0.9 }, { y: L - g - 0.004, rx: r * (o.taper ?? 0.8), rz: r * (o.taper ?? 0.8) }, { y: L - g, rx: 0, rz: 0 }], { segs: lo ? 4 : 6, uvFn: (u, v) => [u * 0.3, v] }), o.tile || 'woodDark', B.weaponR, M);
  if (o.knob) {
    const k = o.knob;
    add(sweep([{ y: L - g - k * 0.4, rx: 0, rz: 0 }, { y: L - g - k * 0.2, rx: k * 0.8, rz: k * 0.8 }, { y: L - g + k * 0.6, rx: k, rz: k }, { y: L - g + k * 1.4, rx: 0, rz: 0 }], { segs: lo ? 5 : 7 }), o.knobTile || 'gold', B.weaponR, M);
  }
  return { M, top: L - g };
}

/** Hermes' herald's staff: a gold rod, two snakes twined in a figure of eight, the heads facing. */
function kerykeion(c) {
  const { add, lo, S } = c;
  const { M, top } = shaft(c, { len: 0.95, grip: 0.4, r: 0.011, tile: 'gold', knob: 0.012 });
  const loop = (zc, R, gap) => {
    const pts = [];
    const n = S(12, 7);
    for (let i = 0; i <= n; i++) {
      const a = gap + (i / n) * (PI * 2 - 2 * gap);
      pts.push([Math.sin(a) * R, 0, zc - Math.cos(a) * R]);
    }
    return pts;
  };
  // the rod runs along +y in the sweep frame M; lay the loops in its plane (x, y)
  const toY = (pts) => pts.map(([x, , z]) => [x, z, 0]);
  add(tube(toY(loop(top - 0.17, 0.05, 0)), [0.0075], { segs: lo ? 4 : 5 }), 'gold', B.weaponR, M);
  add(tube(toY(loop(top - 0.06, 0.045, 0.5).reverse()).map(([x, y]) => [x, y + 0.0, 0]), [0.0075], { segs: lo ? 4 : 5, capStart: true, capEnd: true }), 'gold', B.weaponR, M);
}

/** Circe's wand: a slender rod of dark wood with a gold tip. */
function wand(c) {
  shaft(c, { len: 0.5, grip: 0.08, r: 0.0075, tile: 'woodDark', knob: 0.009, taper: 0.6 });
}

/** Laertes' hoe (Od. 24.227 "digging round a plant"): a wooden haft and a bronze blade. */
function hoe(c) {
  const { add, U } = c;
  const { top } = shaft(c, { len: 1.15, grip: 0.52, r: 0.014, tile: 'wood' });
  const M = mat(U.weaponR);
  add(box(0.09, 0.012, 0.12), 'bronzeDark', B.weaponR, M.clone().multiply(mat([0, -0.05, top - 0.01], [0.5, 0, 0])));
}

/** Small wings at the ankles (Hermes' sandals, Od. 5.44-46 "immortal, golden"). */
function ankleWings(c) {
  const { add, U } = c;
  for (const L of ['L', 'R']) {
    const side = L === 'L' ? 1 : -1;
    const x0 = U['foot' + L][0];
    const w = slab((u, v, out) => {
      out[0] = x0 + side * (0.036 + 0.01 * u);
      out[1] = 0.075 + v * (0.04 + 0.03 * u) + 0.03 * u;
      out[2] = -0.02 - u * 0.1;
    }, 2, 1, 0.004, { flip: side < 0 });
    add(w, 'linenPlain', B['foot' + L], null);
  }
}

/** A Homeric round shield and a bronze-headed spear, the companions' arms. */
function homericArms(c, blazon, o = {}) {
  aspisParts(c.add, B.itemL, { face: blazon, M: mat(c.U.itemL) }, c.lo);
  if (o.spear !== false) spearParts(c.add, B.weaponR, { length: o.length || 2.3, grip: o.grip || 0.95, butt: 'spike', headTile: 'bronze', buttTile: 'bronzeDark', headLen: 0.27, headW: 0.03 }, mat(c.U.weaponR), c.lo);
}

/** A bronze-headed spear alone (in the right fist). */
function bronzeSpear(c, o = {}) {
  spearParts(c.add, B.weaponR, { length: o.length || 2.2, grip: o.grip || 0.9, butt: o.butt || 'spike', headTile: 'bronze', buttTile: 'bronzeDark', headLen: 0.26, headW: 0.028, shaftR: o.r || 0.014 }, mat(c.U.weaponR), c.lo);
}

/**
 * Odysseus' companions (kind 'spartan'): twelve looks, each a full outfit, chosen per seed.
 * head: tusk | bronze | leather | bare; chiton tile; cloak tile or null; bronze corslet; greaves; sword at the hip.
 */
const COMPANION_LOOKS = [
  // The heroes of the Trojan War as vase painters drew them: a crested bronze helmet (the
  // Corinthian, or the cheek-pieced helm with its horsehair crest, Il. 3.336-337), a linen or
  // bronze corslet over a crimson chiton with its strips (pteruges), greaves, a crimson cloak.
  { head: 'corinthian', thorax: 'linen', chiton: 'crimson', cloak: 'crimson', greaves: true },
  { head: 'corinthian', thorax: 'bronze', chiton: 'crimson', cloak: 'crimson', greaves: true },
  { head: 'crested', thorax: 'linen', chiton: 'crimson', cloak: 'woolRed', greaves: true },
  { head: 'corinthian', thorax: 'linen', chiton: 'linenPlain', cloak: null, greaves: true },
  { head: 'corinthian', thorax: 'bronze', chiton: 'crimson', cloak: 'crimson', greaves: true, sword: true },
  { head: 'plumed', thorax: 'linen', chiton: 'crimson', cloak: 'crimson', greaves: true },
  { head: 'corinthian', thorax: 'linen', chiton: 'crimson', cloak: 'crimson', greaves: true },
  { head: 'corinthian', thorax: 'bronze', chiton: 'linenPlain', cloak: null, greaves: true },
  { head: 'crested', thorax: 'bronze', chiton: 'crimson', cloak: 'crimson', greaves: true },
  { head: 'corinthian', thorax: 'linen', chiton: 'crimson', cloak: 'woolRed', greaves: true },
  { head: 'corinthian', thorax: 'bronze', chiton: 'crimson', cloak: 'crimson', greaves: true, sword: true },
  { head: 'crested', thorax: 'linen', chiton: 'linenPlain', cloak: 'crimson', greaves: true },
];

// ---------------------------------------------------------------------------------------
// The Iliad's Late Bronze Age gear (c. 1250-1180 BC), after the finds and the frescoes rather than
// the later vase painters: body shields of ox-hide in the figure-eight and tower shapes (the Lion
// Hunt dagger, the Shaft Grave rings; Ajax's "like a tower", Il. 7.219; Hector's, whose rim knocked
// his ankles and neck, 6.117-118), the round shield of the Warrior Vase, the boar's-tusk helmet
// (10.261-265), tall conical bronze helmets with cheek pieces, knob and horsehair crest, the horned
// helmets of the Warrior Vase, the Dendra plate armour with its neck guard and shoulder plates,
// linen corslets (2.529), kilts with woven borders, long hair. No Corinthian helmets and no
// hoplite blazons: those came five hundred years after Troy.

/**
 * A big ox-hide shield hung on the left arm (it hung from a strap, the telamon, in battle).
 * shape: 'eight' (figure-eight) | 'tower' (straight sides, arched top) | 'vase' (the smaller
 * round-bottomed shield of the Warrior Vase). Frame as gerronParts: x across, y up, z out.
 */
const SHIELD_TWIST = -0.75;
function bodyShield(c, shape, tile = 'oxhide', o = {}) {
  const { add, U, lo } = c;
  const k = o.scale || 1;
  const dims = { eight: [0.8, 1.44, -0.3, 0.17], tower: [0.68, 1.5, -0.32, 0.19], vase: [0.7, 0.78, -0.08, 0.1] }[shape] || [0.8, 1.44, -0.3, 0.17];
  const W = dims[0] * k, H = dims[1] * k, dy = dims[2] * k, bow = dims[3] * k;
  const halfW = (yy) => {
    if (shape === 'tower') {
      // straight sides, the top arched
      const top = yy > 0.72 ? Math.sqrt(Math.max(0, 1 - ((yy - 0.72) / 0.28) ** 2)) : 1;
      return (W / 2) * (0.35 + 0.65 * top) * (yy < -0.97 ? 0.9 : 1);
    }
    const round = Math.sqrt(Math.max(0, 1 - yy * yy)) ** 0.75;
    if (shape === 'vase') return (W / 2) * Math.max(0.05, round);
    // two lobes with a waist between them
    return (W / 2) * Math.max(0.05, round) * (1 - 0.34 * Math.exp(-((yy / 0.2) ** 2)));
  };
  // turned upright in the guard (the forearm slants across the body), hanging low as on a strap
  const M0 = (o.M || mat(U.itemL)).clone().multiply(mat([0.14, 0, 0.0], [0, 0, SHIELD_TWIST]));
  const surf = (x, y) => {
    const yy = (y - dy) / (H / 2);
    const w = halfW(yy) || 0.001;
    // bowed out along its width, and the lobes swell out too
    return 0.04 + bow * (1 - (x / (W / 2)) ** 2) * (shape === 'eight' ? 0.75 + 0.25 * Math.cos(yy * PI * 0.9) ** 2 : 1) + 0.02 * (1 - (x / w) ** 2);
  };
  // on high a column falls on the spine and a row on the waist of the figure-eight
  const nu = lo ? 3 : 4, nv = lo ? 4 : 10;
  // The rows stand where the outline turns: close together round the arch of the tower and the
  // ends of the lobes, far apart down the straight sides. Evenly spaced, the same rows cut the
  // arch into two flats and the lobes into points. The hide keeps its even spread (rowUv).
  const ROWS = lo
    ? { tower: [-1, -0.3, 0.5, 0.86, 1], eight: [-1, -0.62, 0, 0.62, 1], vase: [-1, -0.62, 0, 0.62, 1] }[shape]
    : {
      tower: [-1, -0.97, -0.6, -0.2, 0.2, 0.55, 0.72, 0.84, 0.93, 0.98, 1],
      eight: [-1, -0.93, -0.75, -0.45, -0.2, 0, 0.2, 0.45, 0.75, 0.93, 1],
      vase: [-1, -0.95, -0.82, -0.6, -0.3, 0, 0.3, 0.6, 0.82, 0.95, 1],
    }[shape];
  const rowY = (v) => (ROWS ? ROWS[Math.round(v * nv)] : (v - 0.5) * 2);
  const rowUv = (u, v) => [u, (rowY(v) + 1) / 2];
  const sh = slab(
    (u, v, out) => {
      const yy = rowY(v);
      const w = halfW(yy);
      const x = (u - 0.5) * 2 * w;
      out[0] = x;
      out[1] = yy * (H / 2) + dy;
      out[2] = surf(x, out[1]);
    },
    nu, nv, 0.02,
    // on high the leather rim covers the edge
    { uv: rowUv, backUv: rowUv, edgeUv: [0, 0, 0.1, 1], noEdges: !lo },
  );
  add(sh, tile, B.itemL, M0);
  if (!lo) {
    // the rim, bound with leather, round the whole outline: on the slab's own outline points,
    // so the tube runs along the open edge
    const pts = [];
    const n = nv;
    for (let i = 0; i <= n; i++) {
      const yy = rowY(1 - i / n);
      const y = yy * (H / 2) + dy;
      const x = halfW(yy);
      pts.push([x, y, surf(x, y) - 0.012]);
    }
    // the left side mirrors every point, the ends too, so the rim crosses the top and the bottom
    // flat and covers the corners (the slab has no edge walls on high)
    for (let i = n; i >= 0; i--) pts.push([-pts[i][0], pts[i][1], pts[i][2]]);
    pts.push(pts[0].slice());
    add(tube(pts, [[0.012, 0.014]], { segs: 3 }), 'leatherDark', B.itemL, M0);
    if (shape === 'eight') {
      // the spine: the wooden stave down the middle the hides are bent over
      const sp = [];
      for (let i = 0; i <= 6; i++) {
        const yy = 0.96 - (i / 6) * 1.92;
        const y = yy * (H / 2) + dy;
        sp.push([0, y, surf(0, y) + 0.004]);
      }
      add(tube(sp, [[0.014, 0.014]], { segs: 3 }), 'leatherDark', B.itemL, M0);
    }
    if (shape === 'tower' || o.boss) {
      // a bronze boss in the middle (Hector's shield was "bossed", 13.803)
      const y = dy + H * 0.08;
      add(sweep([{ y: 0, rx: 0.08, rz: 0.08 }, { y: 0.03, rx: 0.06, rz: 0.06 }, { y: 0.05, rx: 0, rz: 0 }], { segs: 8 }), 'bronze', B.itemL, M0.clone().multiply(mat([0, y, surf(0, y) - 0.005], [PI / 2, 0, 0])));
    }
  }
  // the grip behind the middle
  add(box(0.12, 0.022, 0.022), 'leatherDark', B.itemL, M0);
}

/** The horned helmet of the Warrior Vase (Mycenae, c. 1200 BC): a pale leather cap set with bronze discs, two horns and a plume in front. */
function hornedHelm(c) {
  const { add, U, lo } = c;
  homericHelm(c, { tile: 'linenPlain', tall: 1.12 });
  if (lo) return;
  const M = mat(U.head);
  // bronze discs sewn on the cap
  for (let i = 0; i < 6; i++) {
    const a = -PI * 0.7 + (i / 5) * PI * 1.4;
    add(sweep([{ y: 0, rx: 0.012, rz: 0.012 }, { y: 0.004, rx: 0, rz: 0 }], { segs: 6 }), 'bronze', B.head, M.clone().multiply(mat([Math.sin(a) * 0.094, 0.12, Math.cos(a) * 0.116 - 0.01], [PI / 2 - 0.2, a, 0, 'YXZ'])));
  }
  for (const sd of [1, -1]) {
    const pts = [[sd * 0.07, 0.17, -0.02], [sd * 0.115, 0.225, 0.0], [sd * 0.14, 0.29, 0.03], [sd * 0.13, 0.335, 0.07]];
    add(tube(pts, [[0.02, 0.02], [0.015, 0.015], [0.01, 0.01], [0.003, 0.003]], { segs: 5, capEnd: true }), 'linen', B.head, M);
  }
  const plume = [[0, 0.22, 0.07], [0, 0.29, 0.1], [0, 0.33, 0.06], [0, 0.32, 0.0]];
  add(tube(plume, [[0.012, 0.012], [0.03, 0.026], [0.03, 0.022], [0.012, 0.01]], { segs: 4, up: [1, 0, 0], capStart: true, capEnd: true }), 'horsehair', B.head, M);
}

/** The Dendra panoply's neck guard and shoulder plates, over a 'dendra' trunk. */
function dendraPlates(c, tile = 'dendra') {
  const { add, U, lo, bulk } = c;
  // the high collar round the neck
  band(c, tile, 1.42, 1.5, 0.085 * bulk, 0.075 * bulk, -0.03, B.chest, { segs: 8 });
  if (lo) return;
  for (const sd of [1, -1]) {
    const x = U['upperArm' + (sd > 0 ? 'L' : 'R')][0];
    // a dome over the shoulder, curving down the upper arm
    add(sweep([{ y: 0, rx: 0.085, rz: 0.075 }, { y: 0.03, rx: 0.08, rz: 0.07 }, { y: 0.06, rx: 0.055, rz: 0.05 }, { y: 0.075, rx: 0, rz: 0 }], { segs: 8 }),
      tile, B['upperArm' + (sd > 0 ? 'L' : 'R')], mat([x * bulk, 1.42, -0.03], [0, 0, sd * 0.45]));
  }
}

/**
 * An Achaean of the Iliad: long-haired (2.11), in a kilt or tunic, a linen corslet or none, a
 * boar's-tusk, horned, leather or tall bronze helmet, an ox-hide body shield or the round shield of
 * the Warrior Vase, the long spear. Myrmidons (Achilles' men, 16.155-167) all in bronze helmets
 * and plate, with the figure-eight shield.
 */
function achaeanVariant(kind, H, r, opts) {
  const myr = kind === 'myrmidon';
  const heads = ['tusk', 'horned', 'leather', 'conical', 'tusk', 'horned'];
  const head = myr ? 'conical' : heads[Math.floor(r(3) * heads.length) % heads.length];
  const chiton = myr ? 'mycKilt' : ['mycKilt', 'linen', 'crimson', 'tunicOchre'][Math.floor(r(2) * 4) % 4];
  const thorax = myr ? 'dendra' : r(5) < 0.45 ? 'linen' : null;
  const shields = ['eight', 'tower', 'vase', 'eight', 'vase'];
  const shield = myr ? 'eight' : shields[Math.floor(r(6) * shields.length) % shields.length];
  const tile = r(7) < 0.5 ? 'oxhide' : 'oxhideRed';
  const cloakTile = !myr && r(8) < 0.3 ? 'woolRed' : null;
  const runner = opts.variant === 'runner' || opts.variant === 'rower';
  const skin = r(9) < 0.5 ? 'skinG' : 'skinG2';
  return {
    key: `ach:${kind}:${head}:${chiton}:${thorax || '-'}:${shield}:${tile}:${cloakTile || '-'}:${runner ? 'r' : 'a'}`,
    spec: {
      kind, H, shoulders: myr ? 1.06 : 1.03, bulk: myr ? 1.05 : 1.0,
      tiles: { hips: chiton, trunk: runner ? chiton : thorax || chiton, skin, sleeve: chiton, thigh: skin, shin: skin, foot: 'leather', neck: skin },
      sleeve: 'short', greaves: !runner && (myr || r(10) < 0.5),
      ...(runner ? { right: null, left: null, weaponLen: null, style: 'civil' } : {}),
      head: (c) => homericHead(c, { head: runner ? 'bare' : head, face: 'faceG', beard: r(11) < 0.3 ? 'short' : 'greek', hair: 'long', crest: head === 'conical' && (myr || r(12) < 0.5) ? 'horsehair' : null }),
      kit: (c) => {
        skirt(c, chiton, 1.035, 0.68, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
        band(c, 'leatherDark', 0.995, 1.025, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        if (runner) return;
        if (thorax === 'dendra') dendraPlates(c);
        else if (thorax === 'linen') epomides(c);
        if (cloakTile) cloak(c, cloakTile, { yBot: 0.95 });
        bodyShield(c, shield, tile);
        bronzeSpear(c, { length: 2.5, grip: 1.0 });
      },
    },
  };
}

/**
 * A Trojan or one of Troy's allies: tunics of dyed wool, the tall bronze helmet with its crest or a
 * leather cap, scale armour for the better-armed (as in the Hittite and Levantine finds), the tower
 * shield or the round one, the spear. rank: 'levy' | 'heavy' | 'lord' (bronze and gold, a cloak).
 */
function trojanVariant(kind, H, r, opts, rank) {
  // rank 'wall' (trojanShield): the heavy rank behind the tower shield
  const heavy = rank !== 'levy';
  const lord = rank === 'lord';
  const chiton = lord ? 'linenPurple' : ['tunicBlue', 'tunicOchre', 'linenPurple', 'tunicRed'][Math.floor(r(2) * 4) % 4];
  const head = heavy ? 'conical' : r(3) < 0.55 ? 'leather' : 'conical';
  const trunk = lord ? 'scaleGold' : heavy ? 'scaleBronze' : chiton;
  const shield = rank === 'wall' ? 'tower' : heavy ? (r(6) < 0.6 ? 'tower' : 'eight') : r(6) < 0.5 ? 'vase' : 'tower';
  const tile = r(7) < 0.6 ? 'oxhide' : 'oxhideRed';
  const cloakTile = lord ? 'crimson' : heavy && r(8) < 0.4 ? 'woolRed' : null;
  const skin = r(9) < 0.5 ? 'skinG2' : 'skinG';
  return {
    key: `tro:${kind}:${rank}:${chiton}:${head}:${shield}:${tile}`,
    spec: {
      kind, H, shoulders: heavy ? 1.06 : 1.02, bulk: lord ? 1.1 : heavy ? 1.05 : 1.0,
      tiles: { hips: chiton, trunk, skin, sleeve: chiton, thigh: skin, shin: skin, foot: 'leatherDark', neck: skin },
      sleeve: 'short', greaves: heavy,
      head: (c) => homericHead(c, { head, face: 'faceG', beard: r(11) < 0.4 ? 'short' : 'greek', hair: 'long', crest: head === 'conical' && (lord || r(12) < 0.6) ? 'horsehair' : null, plume: head === 'conical' && !lord && r(12) >= 0.6 }),
      kit: (c) => {
        skirt(c, chiton, 1.035, heavy ? 0.62 : 0.66, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
        band(c, heavy ? 'bronzeDark' : 'leatherDark', 0.99, 1.03, 0.156, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        if (cloakTile) cloak(c, cloakTile, { yBot: 0.9 });
        bodyShield(c, shield, tile);
        bronzeSpear(c, { length: 2.4, grip: 0.95 });
      },
    },
  };
}

/** Iliad kinds that wear another kind's look (variantFor). */
const KIND_ALIAS = Object.freeze({ thetis: 'circe', thersites: 'irus', thracian: 'cicone', dolon: 'levy', rhesus: 'chieftain', lycaon: 'lotophage' });

/**
 * The named heroes of the Iliad, each with his own fixed look. head: headgear; trunk: corslet
 * tile; chiton, cloak: tiles; blazon: shield device; face, beard. Achilles is young and beardless
 * in his crested helmet and the bronze of Hephaestus (Il. 18.610-613, 19.369-383); Odysseus wears
 * the boar's-tusk helmet Meriones gave him (10.261-265); Ajax is the tallest, with his tower of a
 * shield (here the round aspis, larger); Hector's helmet shines with its horsehair crest (6.469-470).
 */
export const HERO_LOOKS = Object.freeze({
  // the arms of Hephaestus (18.478-613, 19.364-391): the round shield of many rings, a corslet
  // "brighter than fire", a heavy helmet with its golden crest, greaves of tin
  achilles: { head: 'conical', crest: 'gold', trunk: 'dendra', plates: 'bronzeBright', chiton: 'mycKilt', cloak: 'crimson', shield: 'achilles', face: 'faceG', beard: 'short', shoulders: 1.06, bulk: 1.04, greaves: true },
  // the boar's-tusk helmet (10.261-265), a linen corslet, the figure-eight shield
  odysseus: { head: 'tusk', trunk: 'linen', chiton: 'mycKilt', cloak: 'woolRed', shield: 'eight', shieldTile: 'oxhideRed', face: 'faceW', beard: 'greek', shoulders: 1.08, bulk: 1.06, greaves: true },
  // the tower shield of seven ox-hides and bronze (7.219-223), the Dendra plates
  ajax: { head: 'conical', plume: true, trunk: 'dendra', plates: 'dendra', chiton: 'linenPlain', cloak: null, shield: 'tower', shieldTile: 'oxhide', shieldScale: 1.1, face: 'faceG', beard: 'short', shoulders: 1.14, bulk: 1.14, greaves: true },
  menelaus: { head: 'conical', crest: 'horsehair', trunk: 'linen', chiton: 'linenPurple', cloak: 'crimson', shield: 'eight', shieldTile: 'oxhide', face: 'faceG', beard: 'greek', shoulders: 1.04, bulk: 1.02, greaves: true },
  // in the night raid Diomedes wore a bull's-hide cap with no crest (10.257-259)
  diomedes: { head: 'leather', trunk: 'linen', chiton: 'crimson', cloak: 'dogskin', shield: 'eight', shieldTile: 'oxhideRed', face: 'faceG', beard: 'short', shoulders: 1.06, bulk: 1.04, greaves: true },
  antilochus: { head: 'horned', trunk: 'linen', chiton: 'mycKilt', cloak: null, shield: 'vase', shieldTile: 'oxhideRed', face: 'faceY', beard: null, shoulders: 1.0, bulk: 0.98, greaves: true },
  // Agamemnon, lord of men, king of golden Mycenae: the Dendra plates, a purple kilt, a crested
  // helmet, the great figure-eight shield (his arming, 11.15-46)
  agamemnon: { head: 'conical', crest: 'horsehair', trunk: 'dendra', plates: 'dendra', chiton: 'linenPurple', cloak: 'crimson', shield: 'eight', shieldTile: 'oxhide', face: 'faceG', beard: 'greek', shoulders: 1.1, bulk: 1.1, greaves: true },
  // Hector of the glancing helmet and its nodding crest (6.469-470), his body shield with its
  // black hide rim (6.117-118), Trojan scale armour of gilded bronze
  hector: { head: 'conical', crest: 'horsehair', trunk: 'scaleGold', chiton: 'linenPurple', cloak: 'crimson', shield: 'tower', shieldTile: 'oxhide', face: 'faceG', beard: 'greek', shoulders: 1.08, bulk: 1.06, greaves: true },
  // Paris: beardless and fair, the leopard skin (3.17), his brother Lycaon's corslet (3.332-333),
  // the horsehair crest Menelaus drags him by (3.337, 3.369), the bow in its case at his hip
  paris: { head: 'conical', crest: 'horsehair', trunk: 'scaleGold', chiton: 'mycKilt', cloak: 'leopard', shield: 'vase', shieldTile: 'oxhideRed', bowCase: true, face: 'faceY', beard: null, shoulders: 1.0, bulk: 0.98, greaves: true },
  // Ares: bronze from head to foot, a dark cloak, the round shield, a spear longer than a man's (5.594)
  ares: { head: 'conical', crest: 'horsehair', trunk: 'dendra', plates: 'bronzeBright', chiton: 'crimson', cloak: 'feltDark', shield: 'vase', shieldTile: 'oxhideRed', spear: 3.0, face: 'faceG', beard: 'greek', shoulders: 1.16, bulk: 1.16, greaves: true },
  // Patroclus arms in Achilles' greaves, corslet and shield (16.130-139), but not the Pelian ash
  // spear, which no other Achaean could wield (16.140-144): his own spear, a plain bronze crest
  patroclus: { head: 'conical', crest: 'bronze', trunk: 'dendra', plates: 'bronzeBright', chiton: 'mycKilt', cloak: 'crimson', shield: 'achilles', face: 'faceY', beard: 'greek', shoulders: 1.04, bulk: 1.02, greaves: true },
});



/**
 * One of HERO_LOOKS. opts.weapon: 'xiphos' | 'sword' (a sword in hand, as the player's when his
 * sword is out) or a spear; opts.variant: 'runner' (no arms, no helmet: the footrace, 23.740-797),
 * 'unarmed' (helmet and corslet but nothing in the hands: Achilles at the trench, 18.203-206),
 * 'bareHead' (unarmed, the helmet laid on the ground: Hector with his son, 6.472-474).
 */
function heroVariant(kind, H, opts) {
  const L = HERO_LOOKS[kind];
  const runner = opts.variant === 'runner';
  const bareHead = opts.variant === 'bareHead';
  const unarmed = runner || bareHead || opts.variant === 'unarmed';
  const weapon = unarmed ? 'none' : opts.weapon === 'xiphos' || opts.weapon === 'sword' ? 'xiphos' : 'dory';
  const head = runner || bareHead ? 'bare' : L.head;
  const corslet = !runner && (L.trunk === 'bronze' || L.trunk === 'gold' || L.trunk === 'dendra' || L.trunk === 'scaleGold');
  const linen = !runner && L.trunk === 'linen';
  const skin = 'skinG';
  return {
    key: `hero:${kind}:${runner ? 'runner' : bareHead ? 'bareHead' : unarmed ? 'unarmed' : weapon}`,
    spec: {
      kind, H, shoulders: L.shoulders, bulk: L.bulk, weapon,
      tiles: { hips: L.chiton, trunk: corslet || linen ? L.trunk : L.chiton, skin, sleeve: L.chiton, thigh: skin, shin: skin, foot: 'leather', neck: skin },
      sleeve: 'short', greaves: L.greaves && !runner,
      ...(unarmed ? { right: null, left: null, weaponLen: null, style: 'civil' } : {}),
      head: (c) => homericHead(c, { head, face: L.face, beard: L.beard, beardTile: L.beard ? L.hairTile : undefined, hair: 'long', hairTile: L.hairTile, crest: L.crest, plume: L.plume }),
      kit: (c) => {
        skirt(c, L.chiton, 1.035, runner ? 0.6 : 0.66, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
        if (corslet) band(c, 'bronzeDark', 0.985, 1.035, 0.158, 0.106, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        else band(c, 'leatherDark', 0.995, 1.02, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        if (L.plates && !runner) dendraPlates(c, L.plates);
        if (linen) epomides(c);
        if (L.cloak && !runner) cloak(c, L.cloak, { yBot: 0.9 });
        if (!unarmed) scabbard(c, 1);
        if (unarmed) return;
        if (L.bowCase) quiverAtHip(c, true);
        heroShield(c, L);
        if (weapon === 'xiphos') xiphos(c);
        else bronzeSpear(c, { length: L.spear || (kind === 'achilles' ? 2.9 : 2.6), grip: 1.05 });
      },
    },
  };
}

/** A veil over the hair and down the back (Andromache's, Il. 22.470-472). */
function veil(c, tile) {
  const { add, S, U } = c;
  const M = mat(U.head);
  const pt = slab((u, v, out) => {
    const phi = (u - 0.5) * 2;
    const w = 1 - v; // 0 on the crown, 1 at the hem
    const over = Math.min(1, w * 4); // the top quarter curves over the skull
    const a = PI + phi * 1.75;
    const r = Math.sin(over * PI * 0.5);
    const fall = Math.max(0, w - 0.25) / 0.75;
    out[0] = Math.sin(a) * (0.098 * r + 0.05 * fall);
    out[1] = 0.196 - 0.13 * (1 - Math.cos(over * PI * 0.5)) - 0.5 * fall;
    out[2] = Math.cos(a) * (0.12 * r + 0.012 * fall) - 0.016 - 0.03 * Math.min(1, fall * 3) - 0.035 * fall; // clear of her long hair
  }, S(8, 5), S(6, 4), 0.006, { flip: true, noEdges: true });
  add(pt, tile, B.head, M, { boneFn: (p) => (p.y > (U.head[1] - 0.06) * c.s ? B.head : B.chest) });
}

/** A woman of Troy in a long robe and a veil: Andromache, or the nurse in plain wool. */
function trojanWoman(kind, H) {
  const lady = kind === 'andromache';
  const robe = lady ? 'crimson' : 'wool';
  return {
    key: kind,
    spec: {
      kind, H, shoulders: 0.88, hips: 1.02, bulk: lady ? 0.9 : 0.96, female: true,
      tiles: { hips: robe, trunk: robe, skin: 'skinF', sleeve: robe, thigh: 'skinF', shin: 'skinF', foot: 'leather', neck: 'skinF' },
      sleeve: 'short', right: null, left: null, weaponLen: null,
      head: (c) => {
        buildHead(c, { face: 'faceF', beard: null, hair: 'female', braid: false, ears: false, fine: true });
        veil(c, lady ? 'linenPlain' : 'tunicOchre');
        if (lady) circlet(c, 'gold', { y: 0.118, h: 0.014, k: 1.1 });
      },
      kit: (c) => {
        skirt(c, robe, 1.06, 0.03, 0.165, 0.3, { thick: 0.008, flare: 0.22, depth: 0.82 });
        overfold(c, robe, 1.37, 1.02);
        band(c, lady ? 'gold' : 'leatherDark', 1.04, 1.07, 0.142, 0.1, 0.0, B.spine, { extra: { boneFn: c.torsoBone } });
      },
    },
  };
}

/** Aphrodite (Il. 5.311-317, 5.338): a shining robe the Graces made, a golden girdle and circlet, nothing in her hands. */
function aphroditeVariant(kind, H) {
  return {
    key: kind,
    spec: {
      kind, H, shoulders: 0.88, hips: 1.02, bulk: 0.9, female: true,
      tiles: { hips: 'peplosW', trunk: 'peplosW', skin: 'skinF', sleeve: 'peplosW', thigh: 'skinF', shin: 'skinF', foot: 'skinF', neck: 'skinF' },
      sleeve: 'short', style: 'goddess', right: null, left: null, weaponLen: null,
      head: (c) => {
        buildHead(c, { face: 'faceF', beard: null, hair: 'female', ears: false, fine: true });
        circlet(c, 'gold', { y: 0.118, h: 0.02, k: 1.08 });
      },
      kit: (c) => {
        skirt(c, 'peplosW', 1.06, 0.03, 0.165, 0.3, { thick: 0.008, flare: 0.22, depth: 0.82 });
        overfold(c, 'peplosW', 1.37, 1.02);
        band(c, 'gold', 1.03, 1.075, 0.144, 0.102, 0.0, B.spine, { extra: { boneFn: c.torsoBone } });
      },
    },
  };
}

/** A herald in a long tunic and cloak with his staff (Il. 7.274-277): old Idaeus of Troy, or Talthybius (variant 'achaean'). */
function heraldVariant(kind, H, opts) {
  const ach = opts.variant === 'achaean';
  const robe = ach ? 'linenPlain' : 'linenPurple';
  return {
    key: `herald:${ach ? 'achaean' : 'trojan'}`,
    spec: {
      kind, H, shoulders: 0.98, bulk: 0.95,
      tiles: { hips: robe, trunk: robe, skin: 'skinG', sleeve: robe, thigh: 'skinG', shin: 'skinG', foot: 'leather', neck: 'skinG' },
      sleeve: 'short', right: 'spear', left: null, weaponLen: [0.75, 0.95],
      head: (c) => {
        buildHead(c, { face: ach ? 'faceG' : 'faceO', beard: 'greek', beardTile: ach ? undefined : 'hairWhite', hair: 'long', hairTile: ach ? undefined : 'hairWhite', ears: true });
        headband(c);
      },
      kit: (c) => {
        skirt(c, robe, 1.035, 0.3, 0.16, 0.24, { thick: 0.008, flare: 0.1 });
        band(c, 'leatherDark', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        cloak(c, ach ? 'tunicBlue' : 'crimson', { yBot: 0.5 });
        shaft(c, { len: 1.7, grip: 0.95, r: 0.013, tile: 'woodDark', knob: 0.022, taper: 1 });
      },
    },
  };
}

/**
 * Priam: white hair and beard, a king's band and long robe under the dark cloak of his mourning
 * (Il. 24.160-165), and nothing in his hands. He has no other variant.
 */
function priamVariant(kind, H) {
  const robe = 'linenPurple';
  return {
    key: 'priam',
    spec: {
      kind, H, shoulders: 0.97, bulk: 0.94,
      tiles: { hips: robe, trunk: robe, skin: 'skinG', sleeve: robe, thigh: 'skinG', shin: 'skinG', foot: 'leather', neck: 'skinG' },
      sleeve: 'long', right: null, left: null, weaponLen: null, style: 'civil',
      head: (c) => {
        buildHead(c, { face: 'faceO', beard: 'greek', beardTile: 'hairWhite', hair: 'long', hairTile: 'hairWhite', ears: true });
        headband(c);
      },
      kit: (c) => {
        skirt(c, robe, 1.035, 0.26, 0.16, 0.24, { thick: 0.008, flare: 0.1 });
        band(c, 'leatherDark', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        cloak(c, 'feltDark', { yBot: 0.42 });
      },
    },
  };
}

/**
 * Props of the Farewell (characters.js createProp), plain meshes with no bones. Astyanax, a boy
 * of a year or so, his origin at his chest, facing +Z; Hector's helmet, standing on the ground.
 * add(part, tile, bone, matrix, extra) as the kits'.
 */
export function childParts(add, lo) {
  const S = (hi, low) => (lo ? low : hi);
  const H = mat([0, 0.165, 0.008], [0, 0, 0], [0.8, 0.62, 0.72]); // a small child's round head
  buildHead({ add: (pt, tile, bone, m) => add(pt, tile, 0, m ? H.clone().multiply(m) : H), U: { head: [0, 0, 0] }, S, lo, s: 1 },
    { face: 'faceF', beard: null, hair: 'cap', ears: false, fine: true });
  const ring = (y, rx, rz) => ({ y, rx, rz });
  add(sweep([ring(-0.2, 0, 0), ring(-0.2, 0.088, 0.078), ring(-0.1, 0.082, 0.072), ring(0.02, 0.078, 0.062), ring(0.085, 0.066, 0.05), ring(0.125, 0.03, 0.03)], { segs: S(10, 6) }), 'linenPlain', 0, mat());
  for (const s of [-1, 1]) {
    add(tube([[s * 0.062, 0.075, 0], [s * 0.095, 0.02, 0.045], [s * 0.085, 0.0, 0.115], [s * 0.08, 0.004, 0.14]], [0.026, 0.024, 0.02, 0.016], { segs: S(6, 4), capStart: true, capEnd: true }), 'skinF', 0, mat());
    add(tube([[s * 0.04, -0.17, 0.0], [s * 0.052, -0.19, 0.07], [s * 0.052, -0.28, 0.085], [s * 0.052, -0.3, 0.12]], [0.034, 0.031, 0.022, 0.018], { segs: S(6, 4), capStart: true, capEnd: true }), 'skinF', 0, mat());
  }
}
export function helmetParts(add, lo) {
  const c = { add: (pt, tile, bone, m, extra) => add(pt, tile, 0, m, extra), U: { head: [0, 0.066, 0] }, S: (hi, low) => (lo ? low : hi), lo, s: 1 };
  homericHead(c, { head: 'conical', crest: HERO_LOOKS.hector.crest, only: true });
}

/** Head, hair and beard of a Homeric man; headgear by name (o.only: the headgear alone). */
/** A hero's shield by his look: Achilles' round shield of many rings, or an ox-hide body shield. */
function heroShield(c, L) {
  if (L.shield === 'achilles') {
    // a little larger than a man's round shield: scale the aspis about the forearm
    aspisParts(c.add, B.itemL, { face: 'achillesShield', M: mat(c.U.itemL).multiply(mat([0, 0, 0], [0, 0, 0], 1.18)) }, c.lo);
    return;
  }
  bodyShield(c, L.shield || 'eight', L.shieldTile || 'oxhide', { scale: L.shieldScale || 1 });
}

function homericHead(c, o) {
  const bare = o.head === 'bare' || !o.head;
  if (!o.only) buildHead(c, { face: o.face || 'faceG', beard: o.beard === undefined ? 'greek' : o.beard, beardTile: o.beardTile, hair: bare ? 'curly' : o.hair || 'long', hairTile: o.hairTile, ears: bare ? false : o.ears ?? false });
  if (o.head === 'corinthian') corinthian(c, 'horsehair');
  else if (o.head === 'crested') homericHelm(c, { cheeks: true, crest: true });
  else if (o.head === 'plumed') homericHelm(c, { cheeks: true, plume: true });
  else if (o.head === 'tusk') boarTuskHelmet(c);
  else if (o.head === 'bronze') homericHelm(c, { cheeks: !!o.cheeks, crest: !!o.crest, plume: !!o.plume });
  else if (o.head === 'leather') kyne(c, 'leather');
  else if (o.head === 'horned') hornedHelm(c);
  else if (o.head === 'conical') homericHelm(c, { tile: 'bronzeBright', tall: 1.32, cheeks: true, knob: !o.crest && !o.plume, crest: !!o.crest, crestTile: o.crest === 'gold' || o.crest === 'bronze' ? o.crest : 'horsehair', plume: !!o.plume });
}

/**
 * A Bronze Age foe of Odysseus: the Cicones were Troy's Thracian allies (Il. 2.846-847,
 * Od. 9.39-61) and fought as every hero of the Iliad did, with bronze spear and round shield.
 * Set apart from Odysseus' crimson-cloaked crew by earth-coloured chitons, hide cloaks and
 * leather, boar's-tusk or plain bronze caps. rank: 'levy' (spearman) | 'heavy' (bronze-clad).
 */
function homericFoe(kind, H, r, opts, rank) {
  const heavy = rank === 'heavy' || r(4) < 0.18;
  const scheme = Math.floor(r(2) * 4);
  const chiton = ['tunicOchre', 'tunicBlue', 'linen', 'wool'][scheme];
  const headI = Math.floor(r(3) * 4);
  const head = heavy ? (r(5) < 0.5 ? 'crested' : 'bronzeCheek') : ['leather', 'tusk', 'bronzeCap', 'leather'][headI];
  const cloakTile = heavy ? 'woolRed' : r(6) < 0.55 ? 'dogskin' : r(6) < 0.8 ? 'feltDark' : null;
  const blazon = normBlazon(opts.blazon) || HOMERIC_BLAZONS[Math.floor(r(1) * HOMERIC_BLAZONS.length) % HOMERIC_BLAZONS.length];
  const skin = scheme % 2 ? 'skinG2' : 'skinG';
  return {
    key: `foe:${kind}:${chiton}:${head}:${cloakTile || '-'}:${blazon}`,
    spec: {
      kind, H, shoulders: heavy ? 1.06 : 1.02, bulk: heavy ? 1.06 : 1.0,
      tiles: { hips: chiton, trunk: heavy ? 'bronze' : chiton, skin, sleeve: chiton, thigh: skin, shin: skin, foot: r(7) < 0.5 ? 'leather' : skin, neck: skin },
      sleeve: 'short', greaves: heavy,
      head: (c) => {
        if (head === 'bronzeCheek') homericHead(c, { head: 'bronze', face: 'faceG', beard: 'greek', cheeks: true, plume: true });
        else if (head === 'bronzeCap') homericHead(c, { head: 'bronze', face: 'faceG', beard: 'short' });
        else homericHead(c, { head, face: 'faceG', beard: scheme === 2 ? 'short' : 'greek' });
      },
      kit: (c) => {
        skirt(c, chiton, 1.035, 0.64, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
        band(c, heavy ? 'bronzeDark' : 'leatherDark', 0.99, 1.03, 0.156, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        if (heavy) pteruges(c);
        if (cloakTile) cloak(c, cloakTile, { yBot: 0.9 });
        homericArms(c, blazon, { length: 2.2, grip: 0.9 });
      },
    },
  };
}

/** A Cicone bowman (Od. 9.54 fought "with bronze-tipped spears", their light men with the bow): bare-legged, a hide over the shoulder, a leather cap. */
/** javelins: a bundle of spears in the right hand in place of the bow and arrows (the javelin men). */
function homericArcher(kind, H, r, javelins = false) {
  const scheme = Math.floor(r(2) * 3);
  const chiton = ['tunicOchre', 'linen', 'wool'][scheme];
  const capOn = r(3) < 0.6;
  const skin = scheme % 2 ? 'skinG2' : 'skinG';
  return {
    key: `foe:${kind}:${chiton}:${capOn ? 'cap' : 'bare'}${javelins ? ':jav' : ''}`,
    spec: {
      kind, H, shoulders: 0.98, bulk: 0.96,
      tiles: { hips: chiton, trunk: chiton, skin, sleeve: chiton, thigh: skin, shin: skin, foot: skin, neck: skin },
      sleeve: 'short',
      head: (c) => homericHead(c, { head: capOn ? 'leather' : 'bare', face: 'faceG', beard: scheme === 1 ? 'short' : 'greek' }),
      kit: (c) => {
        skirt(c, chiton, 1.035, 0.7, 0.158, 0.19, { thick: 0.008, flare: 0.06 });
        band(c, 'leatherDark', 0.995, 1.025, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        cloak(c, 'dogskin', { yBot: 1.05 });
        if (javelins) {
          bundleParts(c.add, B.weaponR, mat(c.U.weaponR), c.lo);
          return;
        }
        bowParts(c.add, B.itemL, B.nock, { M: mat(c.U.itemL) }, c.lo);
        arrowParts(c.add, B.weaponR, mat(c.U.weaponR), c.lo);
        quiverAtHip(c, true);
      },
    },
  };
}

/** The Cicones' war-leader: a plumed bronze helmet, a bronze corslet over purple, greaves, a lion-skin cloak and a sword. */
function homericChief(kind, H) {
  return {
    key: `foe:${kind}`,
    spec: {
      kind, H, shoulders: 1.1, hips: 1.04, bulk: 1.12,
      tiles: { hips: 'linenPurple', trunk: 'bronze', skin: 'skinG2', sleeve: 'linenPurple', thigh: 'skinG2', shin: 'skinG2', foot: 'leatherDark', neck: 'skinG2' },
      sleeve: 'short', greaves: true,
      head: (c) => homericHead(c, { head: 'bronze', face: 'faceG', beard: 'greek', cheeks: true, crest: true }),
      kit: (c) => {
        skirt(c, 'linenPurple', 1.035, 0.64, 0.17, 0.22, { thick: 0.01, flare: 0.06 });
        band(c, 'bronzeDark', 0.985, 1.035, 0.165, 0.11, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        pteruges(c);
        cloak(c, 'dogskin');
        scabbard(c, -1);
        xiphos(c);
      },
    },
  };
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
  const known = (x) => BLAZONS.includes(x) || HOMERIC_BLAZONS.includes(x);
  if (known(b)) return b;
  const k = 'blazon' + String(b).charAt(0).toUpperCase() + String(b).slice(1);
  return known(k) ? k : null;
}

/**
 * Resolves the variant for (kind, opts, seed). Returns { key, spec } where spec holds build
 * proportions, tiles, flags and head/kit builders.
 */
export function variantFor(kind, opts, seed) {
  const r = (salt) => hash01(seed, salt);
  const H = KINDS[kind].height;
  if (KIND_ALIAS[kind]) {
    // an Iliad kind dressed as an Odyssey one (its own height, the other's clothes)
    const v = variantFor(KIND_ALIAS[kind], opts, seed);
    return { key: `${kind}>${v.key}`, spec: { ...v.spec, kind, H } };
  }
  if (HERO_LOOKS[kind]) return heroVariant(kind, H, opts);
  if (kind === 'andromache' || kind === 'nurse') return trojanWoman(kind, H);
  if (kind === 'herald') return heraldVariant(kind, H, opts);
  if (kind === 'aphrodite') return aphroditeVariant(kind, H);
  if (kind === 'priam') return priamVariant(kind, H);
  if (kind === 'achaean' || kind === 'myrmidon') return achaeanVariant(kind, H, r, opts);
  if (kind === 'trojan' || kind === 'trojanLord') return trojanVariant(kind, H, r, opts, kind === 'trojanLord' ? 'lord' : r(4) < 0.22 ? 'heavy' : 'levy');
  if (kind === 'trojanArcher') return homericArcher(kind, H, r);
  if (kind === 'trojanShield') return trojanVariant(kind, H, r, opts, 'wall');
  if (kind === 'trojanSkirmisher') return homericArcher(kind, H, r, true);
  // The stock Thermopylae kinds (levy, sparabara, immortal, captain) are dressed as the
  // Odyssey's Bronze Age foes so no Persian ever appears, whichever spawner names them.
  if (kind === 'levy' || kind === 'sparabara') return homericFoe(kind, H, r, opts, 'levy');
  if (kind === 'immortal') return homericFoe(kind, H, r, opts, 'heavy');
  if (kind === 'cicone') return homericFoe(kind, H, r, opts, 'levy');
  if (kind === 'archer') return homericArcher(kind, H, r);
  if (kind === 'captain' || kind === 'chieftain') return homericChief(kind, H, r);
  if (kind === 'spartan') {
    // Odysseus' companions, Ithacan sailors and warriors of the Bronze Age (the kind keeps its
    // engine name). opts: look (0..11), blazon (a Homeric device), weapon: 'xiphos' (sword in
    // hand), variant: 'rower' (no arms, no helmet: at the oars and on the beach).
    const nLooks = COMPANION_LOOKS.length;
    const lookI = Number.isInteger(opts.look) ? ((opts.look % nLooks) + nLooks) % nLooks : Math.floor(r(1) * nLooks) % nLooks;
    const look = COMPANION_LOOKS[lookI];
    const nb = normBlazon(opts.blazon);
    const blazon = nb && HOMERIC_BLAZONS.includes(nb) ? nb : HOMERIC_BLAZONS[(lookI * 3) % HOMERIC_BLAZONS.length];
    const rower = opts.variant === 'rower';
    const weapon = rower ? 'none' : opts.weapon === 'xiphos' || opts.weapon === 'sword' ? 'xiphos' : 'dory';
    const skin = lookI % 3 === 1 ? 'skinG2' : 'skinG';
    const head = rower ? 'bare' : look.head;
    const corslet = look.thorax === 'bronze' && !rower;
    const linen = look.thorax === 'linen' && !rower;
    return {
      key: `spartan:${lookI}:${rower ? 'rower' : blazon + ':' + weapon}`,
      spec: {
        kind, H, shoulders: 1.04, bulk: 1.03, weapon, look: lookI,
        tiles: { hips: look.chiton, trunk: corslet ? 'bronze' : linen ? 'linen' : look.chiton, skin, sleeve: look.chiton, thigh: skin, shin: skin, foot: lookI % 2 ? 'leather' : skin, neck: skin },
        sleeve: 'short', greaves: look.greaves && !rower,
        ...(rower ? { right: null, left: null, weaponLen: null, style: 'civil' } : {}),
        head: (c) => homericHead(c, { head, face: 'faceG', beard: lookI % 4 === 3 ? 'short' : 'greek', cheeks: lookI === 6 }),
        kit: (c) => {
          skirt(c, look.chiton, 1.035, 0.66, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
          if (corslet) band(c, 'bronzeDark', 0.985, 1.035, 0.158, 0.106, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          else band(c, 'leatherDark', 0.995, 1.02, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          if (corslet || linen) pteruges(c);
          if (look.cloak && !rower) cloak(c, look.cloak, { yBot: 0.9 });
          if (look.sword && !rower) scabbard(c, 1);
          if (rower) return;
          aspisParts(c.add, B.itemL, { face: blazon, M: mat(c.U.itemL) }, c.lo);
          if (weapon === 'xiphos') xiphos(c);
          else bronzeSpear(c, { length: 2.4, grip: 1.0 });
        },
      },
    };
  }
  if (kind === 'telemachus') {
    // Telemachus: young, beardless; chiton, cloak and spear (Od. 2.10, 17.62); variant 'armed'
    // for the slaying (22.109-115: a bronze helmet, a shield, two spears).
    const armed = opts.variant === 'armed';
    return {
      key: `telemachus:${armed ? 'armed' : 'plain'}`,
      spec: {
        kind, H, shoulders: 0.98, bulk: 0.95,
        tiles: { hips: 'linenPurple', trunk: 'linenPurple', skin: 'skinG', sleeve: 'linenPurple', thigh: 'skinG', shin: 'skinG', foot: 'leather', neck: 'skinG' },
        sleeve: 'short', greaves: armed,
        style: armed ? 'hoplite' : 'staff',
        left: armed ? 'aspis' : null,
        head: (c) => {
          buildHead(c, { face: 'faceY', beard: null, hair: armed ? 'long' : 'curly', ears: false, fine: true });
          if (armed) homericHelm(c, { cheeks: true, crest: true });
        },
        kit: (c) => {
          skirt(c, 'linenPurple', 1.035, 0.64, 0.158, 0.195, { thick: 0.008, flare: 0.07 });
          band(c, 'leatherDark', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          cloak(c, 'woolRed', { yBot: armed ? 0.9 : 0.62 });
          if (armed) aspisParts(c.add, B.itemL, { face: 'blazonBird', M: mat(c.U.itemL) }, c.lo);
          bronzeSpear(c, { length: 2.25, grip: armed ? 0.95 : 0.82 });
        },
      },
    };
  }
  if (kind === 'herdsman') {
    // Eumaeus the swineherd (Od. 14.23-24: cutting oxhide for sandals; 14.529-531: a thick
    // cloak, a goatskin) and Philoetius the cowherd: rough tunics, leather caps, spears.
    const which = opts.variant === 'eumaeus' || opts.variant === 'philoetius' ? opts.variant : r(1) < 0.5 ? 'eumaeus' : 'philoetius';
    const eu = which === 'eumaeus';
    const tunic = eu ? 'wool' : 'feltDark';
    return {
      key: `herdsman:${which}`,
      spec: {
        kind, H, shoulders: 1.02, bulk: 1.0,
        tiles: { hips: tunic, trunk: tunic, skin: 'skinG2', sleeve: tunic, thigh: 'skinG2', shin: 'skinG2', foot: 'leather', neck: 'skinG2' },
        sleeve: 'none', style: 'staff',
        head: (c) => {
          buildHead(c, { face: eu ? 'faceO' : 'faceG', beard: eu ? 'greek' : 'short', beardTile: eu ? 'hairWhite' : undefined, hair: 'long', hairTile: eu ? 'hairWhite' : undefined, ears: true });
          kyne(c, 'leather', eu ? 0 : 0.02);
        },
        kit: (c) => {
          skirt(c, tunic, 1.035, 0.68, 0.16, 0.2, { thick: 0.01, flare: 0.08 });
          band(c, 'leather', 0.995, 1.025, 0.155, 0.104, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          cloak(c, eu ? 'dogskin' : 'wool', { yBot: eu ? 0.95 : 0.8 });
          bronzeSpear(c, { length: 2.0, grip: 0.8, butt: 'knob' });
        },
      },
    };
  }
  if (kind === 'laertes') {
    // Laertes in his orchard (Od. 24.227-231): a filthy patched tunic, stitched oxhide gaiters
    // against the scratches, gloves against the thorns, a goatskin cap; old and bent. Variant
    // 'armed' (24.498-499): a spear, a bronze helmet.
    const armed = opts.variant === 'armed';
    return {
      key: `laertes:${armed ? 'armed' : 'plain'}`,
      spec: {
        kind, H, shoulders: 0.98, bulk: 0.92,
        tiles: { hips: 'patched', trunk: 'patched', skin: 'skinG2', sleeve: 'patched', thigh: 'skinG2', shin: 'skinG2', foot: 'leatherDark', neck: 'skinG2', hand: 'leatherDark' },
        sleeve: 'long', gaiters: 'leather', boots: true,
        style: armed ? 'levy' : 'elder',
        right: 'spear', left: null,
        weaponLen: armed ? [1.4, 0.8] : [0.62, 0.52],
        head: (c) => {
          buildHead(c, { face: 'faceO', beard: 'greek', beardTile: 'hairWhite', hair: 'long', hairTile: 'hairWhite', ears: true });
          if (armed) homericHelm(c, { cheeks: true });
          else kyne(c, 'dogskin', 0.03);
        },
        kit: (c) => {
          skirt(c, 'patched', 1.035, 0.6, 0.158, 0.2, { thick: 0.01, flare: 0.08 });
          band(c, 'leather', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          if (armed) bronzeSpear(c, { length: 2.2, grip: 0.9 });
          else hoe(c);
        },
      },
    };
  }
  if (kind === 'circe') {
    // Circe (Od. 10.543-545): a great silvery robe, fine and graceful, a golden girdle at the
    // waist, a veil; long braided hair; a slender wand (10.238, 10.293).
    return {
      key: 'circe',
      spec: {
        kind, H, shoulders: 0.88, hips: 1.02, bulk: 0.9, female: true,
        tiles: { hips: 'peplosW', trunk: 'peplosW', skin: 'skinF', sleeve: 'peplosW', thigh: 'skinF', shin: 'skinF', foot: 'skinF', neck: 'skinF' },
        sleeve: 'short', style: 'goddess',
        right: 'spear', left: null, weaponLen: [0.45, 0.1],
        head: (c) => {
          buildHead(c, { face: 'faceF', beard: null, hair: 'female', ears: false, fine: true });
          circlet(c, 'gold', { y: 0.118, h: 0.014, k: 1.07 });
        },
        kit: (c) => {
          skirt(c, 'peplosW', 1.06, 0.03, 0.165, 0.3, { thick: 0.008, flare: 0.22, depth: 0.82 });
          overfold(c, 'peplosW', 1.37, 1.02);
          band(c, 'gold', 1.04, 1.07, 0.142, 0.1, 0.0, B.spine, { extra: { boneFn: c.torsoBone } });
          wand(c);
        },
      },
    };
  }
  if (kind === 'hermes') {
    // Hermes (Od. 10.277-279): like a young man with the first down on his lip; the petasos,
    // a short chlamys, golden winged sandals (5.44-46), the herald's staff (kerykeion).
    return {
      key: 'hermes',
      spec: {
        kind, H, shoulders: 1.0, bulk: 0.94,
        tiles: { hips: 'linenPlain', trunk: 'linenPlain', skin: 'skinG', sleeve: 'linenPlain', thigh: 'skinG', shin: 'skinG', foot: 'leather', neck: 'skinG' },
        sleeve: 'short', style: 'staff',
        right: 'spear', left: null, weaponLen: [0.6, 0.4],
        head: (c) => {
          buildHead(c, { face: 'faceY', beard: null, hair: 'curly', ears: false });
          petasos(c, { wings: true });
        },
        kit: (c) => {
          skirt(c, 'linenPlain', 1.035, 0.72, 0.156, 0.19, { thick: 0.008, flare: 0.06 });
          band(c, 'leatherDark', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          cloak(c, 'woolRed', { yBot: 0.98 });
          ankleWings(c);
          kerykeion(c);
        },
      },
    };
  }
  if (kind === 'athena') {
    // Athena: the helmet pushed up off the face, the aegis over a long peplos, spear and shield.
    return {
      key: 'athena',
      spec: {
        kind, H, shoulders: 0.92, hips: 1.02, bulk: 0.95, female: true,
        tiles: { hips: 'peplosA', trunk: 'peplosA', skin: 'skinF', sleeve: 'peplosA', thigh: 'skinF', shin: 'skinF', foot: 'leather', neck: 'skinF' },
        sleeve: 'short', style: 'levy',
        head: (c) => {
          buildHead(c, { face: 'faceF', beard: null, hair: 'female', braid: false, ears: false, fine: true });
          // the Corinthian helmet pushed up off the face onto the crown, its face to the sky
          corinthian(c, 'horsehair', mat(c.U.head).multiply(mat([0, 0.135, -0.07], [-0.7, 0, 0])));
        },
        kit: (c) => {
          skirt(c, 'peplosA', 1.06, 0.03, 0.168, 0.3, { thick: 0.008, flare: 0.22, depth: 0.82 });
          band(c, 'gold', 1.04, 1.07, 0.146, 0.104, 0.0, B.spine, { extra: { boneFn: c.torsoBone } });
          aegisCape(c);
          aspisParts(c.add, B.itemL, { face: 'blazonGorgon', M: mat(c.U.itemL) }, c.lo);
          bronzeSpear(c, { length: 2.5, grip: 1.05 });
        },
      },
    };
  }
  if (kind === 'tiresias') {
    // Tiresias among the dead (Od. 11.90-91): the blind Theban seer with his golden staff, a
    // long robe, pale as the shades.
    return {
      key: 'tiresias',
      spec: {
        kind, H, shoulders: 0.98, bulk: 0.92,
        tiles: { hips: 'ash', trunk: 'ash', skin: 'ash', sleeve: 'ash', thigh: 'ash', shin: 'ash', foot: 'ash', neck: 'ash' },
        sleeve: 'long', style: 'elder',
        right: 'spear', left: null, weaponLen: [0.75, 0.95],
        head: (c) => buildHead(c, { face: 'faceO', beard: 'saka', beardTile: 'hairWhite', hair: 'long', hairTile: 'hairWhite', ears: true }),
        kit: (c) => {
          skirt(c, 'ash', 1.035, 0.05, 0.162, 0.28, { thick: 0.008, flare: 0.16, depth: 0.78 });
          cloak(c, 'ash', { yBot: 0.3 });
          band(c, 'leatherDark', 0.995, 1.02, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          shaft(c, { len: 1.62, grip: 0.86, r: 0.013, tile: 'gold', knob: 0.022, taper: 1 });
        },
      },
    };
  }
  if (kind === 'lotophage') {
    // a gentle Lotus-Eater (Od. 9.91-97): a loose bright robe, garlands, barefoot, unarmed
    const scheme = Math.floor(r(1) * 3);
    const robe = ['robeA', 'tunicRed', 'tunicOchre'][scheme];
    return {
      key: `lotophage:${robe}`,
      spec: {
        kind, H, shoulders: 0.98, bulk: 0.96,
        tiles: { hips: robe, trunk: robe, skin: 'skinG2', sleeve: robe, thigh: 'skinG2', shin: 'skinG2', foot: 'skinG2', neck: 'skinG2' },
        sleeve: 'short', style: 'civil', right: null, left: null, weaponLen: null,
        head: (c) => {
          buildHead(c, { face: scheme === 1 ? 'faceY' : 'faceG', beard: scheme === 1 ? null : 'short', hair: 'curly', ears: false });
          circlet(c, 'flowers', { round: true, y: 0.11, k: 1.08, r: 0.017 });
        },
        kit: (c) => {
          skirt(c, robe, 1.035, 0.1, 0.165, 0.28, { thick: 0.008, flare: 0.16, depth: 0.78 });
          neckGarland(c);
        },
      },
    };
  }
  if (kind === 'irus') {
    // Irus the beggar (Od. 18.1-7): big to look at, but no strength in him; rags, bare fists
    return {
      key: 'irus',
      spec: {
        kind, H, shoulders: 1.08, hips: 1.1, bulk: 1.22, belly: 1,
        tiles: { hips: 'rags', trunk: 'rags', skin: 'skinG', sleeve: 'rags', thigh: 'skinG', shin: 'skinG', foot: 'skinG', neck: 'skinG' },
        sleeve: 'short', style: 'brawler', right: null, left: null, weaponLen: null,
        head: (c) => buildHead(c, { face: 'faceG', beard: 'short', hair: 'curly', ears: true }),
        kit: (c) => {
          skirt(c, 'rags', 1.035, 0.6, 0.18, 0.22, { thick: 0.01, flare: 0.1 });
          band(c, 'leatherDark', 0.99, 1.015, 0.19, 0.15, 0.02, B.pelvis, { extra: { boneFn: c.torsoBone } });
          cloak(c, 'rags', { yBot: 0.85 });
        },
      },
    };
  }
  if (kind === 'phaeacian') {
    // a young Phaeacian athlete at the games (Od. 8.110-130): a short chiton or a loincloth,
    // a fillet in the hair, no arms. variant: 'chiton' | 'loincloth'
    const loin = opts.variant ? opts.variant === 'loincloth' : r(1) < 0.5;
    const skin = r(2) < 0.5 ? 'skinG' : 'skinG2';
    return {
      key: `phaeacian:${loin ? 'loincloth' : 'chiton'}:${skin}`,
      spec: {
        kind, H, shoulders: 1.04, bulk: 0.98,
        tiles: { hips: loin ? 'linenPlain' : 'tunicBlue', trunk: loin ? skin : 'tunicBlue', skin, sleeve: loin ? skin : 'tunicBlue', thigh: skin, shin: skin, foot: skin, neck: skin },
        sleeve: loin ? 'none' : 'short', style: 'civil', right: null, left: null, weaponLen: null,
        head: (c) => {
          buildHead(c, { face: 'faceY', beard: null, hair: 'curly', ears: false });
          circlet(c, loin ? 'crimson' : 'linenPlain', { y: 0.1, h: 0.014, k: 1.05 });
        },
        kit: (c) => {
          if (loin) skirt(c, 'linenPlain', 1.0, 0.8, 0.158, 0.17, { thick: 0.006, flare: 0.02 });
          else skirt(c, 'tunicBlue', 1.035, 0.74, 0.156, 0.19, { thick: 0.008, flare: 0.06 });
          band(c, 'leatherDark', 0.99, 1.012, 0.152, 0.102, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
        },
      },
    };
  }
  if (kind === 'kinsman' || kind === 'eupeithes') {
    // the suitors' kinsmen, come for revenge (Od. 24.463-471), led by Eupeithes (Antinous' father)
    const eup = kind === 'eupeithes';
    const scheme = eup ? 3 : Math.floor(r(2) * 3);
    const chiton = ['linenPurple', 'tunicBlue', 'tunicOchre', 'tunicRed'][scheme];
    const corslet = eup || r(3) < 0.5;
    const blazon = normBlazon(opts.blazon) || (eup ? 'blazonLion' : HOMERIC_BLAZONS[Math.floor(r(1) * HOMERIC_BLAZONS.length)]);
    const skin = scheme % 2 ? 'skinG2' : 'skinG';
    return {
      key: `${kind}:${blazon}:${chiton}:${corslet ? 'c' : 'l'}`,
      spec: {
        kind, H, shoulders: 1.04, bulk: eup ? 1.06 : 1.02,
        tiles: { hips: chiton, trunk: corslet ? 'bronze' : chiton, skin, sleeve: chiton, thigh: skin, shin: skin, foot: 'leather', neck: skin },
        sleeve: 'short', greaves: true,
        head: (c) => homericHead(c, eup
          ? { head: 'bronze', face: 'faceO', beard: 'greek', beardTile: 'hairWhite', hairTile: 'hairWhite', plume: true, cheeks: true }
          : { head: 'bronze', face: 'faceG', beard: scheme === 1 ? 'short' : 'greek', crest: true, cheeks: scheme !== 2 }),
        kit: (c) => {
          skirt(c, chiton, 1.035, 0.64, 0.16, 0.2, { thick: 0.008, flare: 0.07 });
          band(c, corslet ? 'bronzeDark' : 'leatherDark', 0.985, 1.035, 0.158, 0.106, -0.004, B.pelvis, { extra: { boneFn: c.torsoBone } });
          cloak(c, eup ? 'crimson' : scheme === 0 ? 'woolRed' : 'feltDark', { yBot: 0.88 });
          homericArms(c, blazon, { length: 2.3, grip: 0.95 });
        },
      },
    };
  }
  if (kind === 'levy' || kind === 'sparabara' || kind === 'archer') {
    const kissian = kind === 'levy' && (opts.variant ? opts.variant === 'kissian' : r(1) < 0.5);
    const scheme = Math.floor(r(2) * 3);
    const tunic = ['tunicRed', 'tunicBlue', 'tunicOchre'][scheme];
    const trousers = scheme === 1 ? 'trouserDiamond' : 'trouserStripe';
    const coat = kind === 'levy' && r(3) < 0.45 ? 'scaleIron' : 'tunicOchre';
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
          buildHead(c, { face: 'faceG', beard: 'persian', hair: 'bun', ears: kissian });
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
          buildHead(c, { face: 'faceG', beard: 'persian', hair: 'bun', ears: !tiaraOn });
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
          // the dead of Troy still bear their round shields (Od. 11.40-41)
          aspisParts(c.add, B.itemL, { face: 'blazonSpiral', M: mat(c.U.itemL) }, c.lo);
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
