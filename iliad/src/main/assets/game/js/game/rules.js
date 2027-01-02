/**
 * Gameplay rules (DESIGN.md §7). PURE: timings, weapon and enemy stats, damage, hit geometry,
 * targeting and ballistics. No DOM, no three.js; points are duck-typed { x, y, z }.
 * Every `yaw` here uses the camera convention (0 faces -Z, positive turns left).
 */
import { angleDiff, clamp, wrapAngle, yawTo } from '../core/math.js';

/** Seconds of pdt. strike = when damage resolves; total = attack length; cancelAfter = earliest buffered follow-up. */
export const TIMING = {
  slash: { strike: 0.10, total: 0.34, cancelAfter: 0.16 },
  thrust: { strike: 0.11, total: 0.38, cancelAfter: 0.20 },
  spearThrust: { strike: 0.13, total: 0.44, cancelAfter: 0.24 },
  bash: { strike: 0.09, total: 0.45, cancelAfter: 0.30, cooldown: 0.9 },
  throw: { windup: 0.14, total: 0.60, redraw: 0.6 }, // motion throws skip windup (spawn after 0.03)
  shieldRaise: 0.14, shieldLower: 0.18, shieldDip: 0.45,
  perfectBlockWindow: 0.22, perfectNeedsDown: 0.25, critWindow: 1.0,
  // Boxing (Od. 18.88-107): a hook with the right, a straight jab.
  hook: { strike: 0.12, total: 0.38, cancelAfter: 0.2 },
  jab: { strike: 0.08, total: 0.27, cancelAfter: 0.14 },
  // The bow: a tap draws briefly (quickDraw) and looses; a held draw reaches full power at
  // fullDraw; nocking the next arrow takes nock; with the quiver empty the sword comes back
  // after dryDelay. The discus: an un-held throw winds up for windup; a fresh discus is in hand
  // reload after the last one lands.
  bow: { quickDraw: 0.16, fullDraw: 0.7, minDraw: 0.12, nock: 0.45, dryDelay: 0.6 },
  discus: { windup: 0.3, motionWindup: 0.05, reload: 1.5 },
};

export const WEAPONS = {
  sword: { reach: 2.1, slashDamage: 34, thrustDamage: 40, thrustHalfAngle: 0.35 },
  spear: { reach: 3.0, slashDamage: 22, thrustDamage: 55, thrustHalfAngle: 0.24, throwDamage: 200, throwSpeed: [20, 34] },
  shield: { reach: 1.6, halfAngle: 0.44, bashDamage: 8, bashKnockback: 0.9, bashStagger: 1.1, rebashImmunity: 2.5 },
  // The great horn bow (Od. 8.215-228, 21.11-41). damage = arrowDamage·power (×headMul on the
  // head, which is critical); speed runs from speed[0] at quickPower to speed[1] at a full draw
  // (m/s); arrows fall at gravity·g. aimAssist: the most the flight turns toward a foe (rad).
  // A pierce (gear.bowPierce) needs piercePower and reaches pierceReach beyond the first body.
  bow: { arrowDamage: 42, headMul: 1.6, quickPower: 0.55, speed: [35, 55], minSpeed: 20, gravity: 0.35,
    aimAssist: 0.061, aimCone: 0.14, aimRange: 70, piercePower: 0.9, pierceReach: 3.0, guardPower: 0.8 },
  // Bare fists (the boxing match with Irus): short, light blows; the guard covers a narrower arc.
  fists: { reach: 1.1, hookDamage: 14, jabDamage: 10, hookHalfAngle: 0.6, jabHalfAngle: 0.3, guardHalfAngle: 0.9 },
  // The Phaeacian games' stone discus (Od. 8.186-198): launch speed by power (m/s), the lift
  // the arm gives over the view pitch (rad), the elevation used when the view can't pitch (the
  // motion grips), and the skid after touchdown.
  discus: { speed: [11.5, 18.6], lift: 0.08, motionPitch: 0.6, tapPower: 0.6, skidKeep: 0.3, friction: 6 },
};

/** Seconds, metres, m/s. */
export const ENEMIES = {
  levy: { hp: 55, guard: 0.25, damage: 10, windup: 0.85, interval: [3.0, 4.5], walk: 1.4, run: 2.4, reach: 1.9, attackClip: 'thrust' },
  sparabara: { hp: 70, guard: 0.70, damage: 12, windup: 0.90, interval: [3.2, 4.8], walk: 1.2, run: 2.0, reach: 2.2, attackClip: 'thrust' },
  immortal: { hp: 90, guard: 0.45, damage: 16, windup: 0.70, interval: [2.4, 3.4], walk: 1.5, run: 2.8, reach: 2.2, attackClip: 'overhead' },
  captain: { hp: 180, guard: 0.30, damage: 28, windup: 1.00, interval: [3.5, 5.0], walk: 1.3, run: 2.2, reach: 1.8, attackClip: 'axe', heavy: true },
  archer: { hp: 40, guard: 0, damage: 8, windup: 1.20, interval: [4.0, 6.0], walk: 1.4, run: 2.4, reach: 45, attackClip: 'shoot' },
  spartan: { hp: 150, guard: 0.60, damage: 30, windup: 0.60, interval: [1.6, 2.6], walk: 1.4, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  dummy: { hp: Infinity, guard: 0, damage: 0 },
  helot: { hp: 1, guard: 0, damage: 0, walk: 3.5 },
  // The Odyssey's foes (gfx/characters/kinds.js BASE_KIND).
  cicone: { hp: 60, guard: 0.3, damage: 11, windup: 0.85, interval: [3.0, 4.4], walk: 1.45, run: 2.5, reach: 2.0, attackClip: 'thrust' },
  chieftain: { hp: 190, guard: 0.3, damage: 26, windup: 1.0, interval: [3.4, 4.8], walk: 1.3, run: 2.3, reach: 1.9, attackClip: 'axe', heavy: true },
  // the Cyclops: slow, huge blows from far off, and a great deal of killing (Od. 9.289-293)
  cyclops: { hp: 1700, guard: 0.15, damage: 34, windup: 1.35, interval: [3.0, 4.2], walk: 1.25, run: 2.0, reach: 3.6, attackClip: 'axe', heavy: true, boss: true },
  giant: { hp: 420, guard: 0.15, damage: 30, windup: 1.25, interval: [3.2, 4.6], walk: 1.3, run: 2.1, reach: 3.0, attackClip: 'axe', heavy: true },
  shade: { hp: 80, guard: 0.4, damage: 15, windup: 0.75, interval: [2.6, 3.6], walk: 1.5, run: 2.7, reach: 2.1, attackClip: 'overhead' },
  suitor: { hp: 65, guard: 0.45, damage: 12, windup: 0.85, interval: [2.8, 4.2], walk: 1.45, run: 2.6, reach: 2.2, attackClip: 'thrust' },
  lord: { hp: 200, guard: 0.35, damage: 24, windup: 0.9, interval: [3.0, 4.4], walk: 1.4, run: 2.5, reach: 1.9, attackClip: 'axe', heavy: true },
  // Odysseus' people and the gods (story NPCs; allies when they fight at his side)
  telemachus: { hp: 130, guard: 0.5, damage: 24, windup: 0.65, interval: [1.8, 2.8], walk: 1.45, run: 3.0, reach: 2.5, attackClip: 'thrust' },
  herdsman: { hp: 110, guard: 0.4, damage: 20, windup: 0.7, interval: [2.0, 3.0], walk: 1.4, run: 2.8, reach: 2.3, attackClip: 'thrust' },
  laertes: { hp: 100, guard: 0.35, damage: 26, windup: 0.8, interval: [2.4, 3.4], walk: 1.1, run: 2.2, reach: 2.3, attackClip: 'thrust' },
  athena: { hp: 9999, guard: 0.95, damage: 60, windup: 0.6, interval: [2.0, 3.0], walk: 1.5, run: 3.2, reach: 2.7, attackClip: 'thrust' },
  hermes: { hp: 9999, guard: 0, damage: 0, walk: 1.6, run: 3.6 },
  tiresias: { hp: 9999, guard: 0, damage: 0, walk: 0.9, run: 1.2 },
  lotophage: { hp: 30, guard: 0, damage: 0, walk: 1.0, run: 2.0 },
  phaeacian: { hp: 60, guard: 0, damage: 0, walk: 1.5, run: 3.6 },
  // Circe's spell (Od. 10.237-238): slow to cast, struck back by the moly
  circe: { hp: 160, guard: 0.2, damage: 16, windup: 1.1, interval: [3.0, 4.4], walk: 1.3, run: 2.2, reach: 2.6, attackClip: 'cast' },
  // Irus boxes with bare fists (Od. 18.95-99): big but slow and weak
  irus: { hp: 90, guard: 0.2, damage: 9, windup: 0.95, interval: [2.4, 3.6], walk: 1.3, run: 2.2, reach: 1.4, attackClip: 'punch' },
  kinsman: { hp: 75, guard: 0.45, damage: 13, windup: 0.85, interval: [2.8, 4.2], walk: 1.45, run: 2.6, reach: 2.3, attackClip: 'thrust' },
  eupeithes: { hp: 170, guard: 0.4, damage: 20, windup: 0.85, interval: [2.8, 4.0], walk: 1.35, run: 2.4, reach: 2.3, attackClip: 'thrust', heavy: true },
  // ---- The Iliad ----
  achilles: { hp: 220, guard: 0.6, damage: 34, windup: 0.6, interval: [1.6, 2.4], walk: 1.5, run: 3.2, reach: 2.7, attackClip: 'thrust' },
  odysseus: { hp: 180, guard: 0.6, damage: 30, windup: 0.6, interval: [1.6, 2.6], walk: 1.45, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  ajax: { hp: 320, guard: 0.8, damage: 34, windup: 0.65, interval: [1.6, 2.6], walk: 1.35, run: 2.8, reach: 2.7, attackClip: 'thrust' },
  // Ajax against Hector (Il. 7.206-282), the player Hector: his shield "like a tower" (wall) turns every
  // frontal blow but the overhead cut, the bash and the hard thrust; slow, heavy blows, and a charge
  ajaxBoss: { hp: 700, guard: 0.8, damage: 16, windup: 1.0, interval: [2.6, 3.8], walk: 1.35, run: 2.6, reach: 2.6, attackClip: 'thrust', heavy: true, boss: true, wall: true, charge: true, unblockableEvery: 4 },
  menelaus: { hp: 200, guard: 0.6, damage: 30, windup: 0.6, interval: [1.6, 2.6], walk: 1.45, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  diomedes: { hp: 220, guard: 0.6, damage: 32, windup: 0.6, interval: [1.6, 2.6], walk: 1.45, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  antilochus: { hp: 160, guard: 0.5, damage: 26, windup: 0.6, interval: [1.8, 2.8], walk: 1.5, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  // Hector: the best of the Trojans, hard to hit and quick with the spear (Il. 22.273-330)
  hector: { hp: 560, guard: 0.55, damage: 22, windup: 0.75, interval: [2.2, 3.2], walk: 1.5, run: 2.9, reach: 2.5, attackClip: 'thrust', heavy: true, boss: true, unblockableEvery: 3 },
  // Paris: fair to look at, no match for Menelaus (Il. 3.43-45, 3.346-380)
  paris: { hp: 420, guard: 0.4, damage: 15, windup: 0.85, interval: [2.6, 3.8], walk: 1.45, run: 2.8, reach: 2.4, attackClip: 'thrust' },
  // Ares against Diomedes (Il. 5.846-863): a god, whom only an opening wounds (story.js sets
  // actor.woundGate; ai.js woundOpens). Slow, heavy blows, a charge, and a longer reel from the bash.
  ares: { hp: 900, guard: 0.9, damage: 16, windup: 1.0, interval: [2.4, 3.4], walk: 1.4, run: 2.7, reach: 2.9, attackClip: 'thrust', heavy: true, boss: true, charge: true, unblockableEvery: 4, bashStagger: 0.9 },
  aphrodite: { hp: 999, guard: 0, damage: 0, walk: 1.2, run: 2.6 },
  agamemnon: { hp: 260, guard: 0.6, damage: 30, windup: 0.65, interval: [1.8, 2.8], walk: 1.4, run: 2.9, reach: 2.6, attackClip: 'thrust' },
  thetis: { hp: 999, guard: 0, damage: 0, walk: 1.0, run: 2.0 },
  patroclus: { hp: 220, guard: 0.6, damage: 34, windup: 0.6, interval: [1.6, 2.4], walk: 1.5, run: 3.2, reach: 2.7, attackClip: 'thrust' },
  priam: { hp: 100, guard: 0, damage: 0, walk: 0.9, run: 1.6 },
  andromache: { hp: 60, guard: 0, damage: 0, walk: 1.2, run: 2.4 },
  nurse: { hp: 60, guard: 0, damage: 0, walk: 1.1, run: 2.0 },
  herald: { hp: 60, guard: 0, damage: 0, walk: 1.2, run: 2.2 },
  achaean: { hp: 160, guard: 0.6, damage: 24, windup: 0.65, interval: [1.8, 2.8], walk: 1.45, run: 3.0, reach: 2.6, attackClip: 'thrust' },
  myrmidon: { hp: 200, guard: 0.65, damage: 28, windup: 0.6, interval: [1.6, 2.6], walk: 1.5, run: 3.1, reach: 2.6, attackClip: 'thrust' },
  trojan: { hp: 60, guard: 0.3, damage: 11, windup: 0.85, interval: [3.0, 4.4], walk: 1.45, run: 2.5, reach: 2.2, attackClip: 'thrust' },
  trojanLord: { hp: 170, guard: 0.45, damage: 20, windup: 0.8, interval: [2.6, 3.8], walk: 1.4, run: 2.6, reach: 2.4, attackClip: 'thrust', heavy: true, charge: true },
  trojanArcher: { hp: 40, guard: 0, damage: 9, windup: 1.2, interval: [3.6, 5.2], walk: 1.4, run: 2.4, reach: 45, attackClip: 'shoot' },
  thracian: { hp: 60, guard: 0.3, damage: 11, windup: 0.85, interval: [3.0, 4.4], walk: 1.45, run: 2.5, reach: 2.0, attackClip: 'thrust' },
  rhesus: { hp: 160, guard: 0.3, damage: 22, windup: 1.0, interval: [3.4, 4.8], walk: 1.3, run: 2.3, reach: 1.9, attackClip: 'axe', heavy: true },
  dolon: { hp: 40, guard: 0, damage: 0, walk: 1.5, run: 2.4 },
  lycaon: { hp: 30, guard: 0, damage: 0, walk: 1.0, run: 2.0 },
  thersites: { hp: 60, guard: 0, damage: 0, walk: 1.2, run: 2.4 },
  // A shield wall (wall): the frontal guard turns every blow but the overhead cut (D), a bash or a
  // thrust past 0.8 power (ai.js guardSucceeds).
  trojanShield: { hp: 60, guard: 0.85, damage: 11, windup: 0.85, interval: [3.0, 4.4], walk: 1.45, run: 2.5, reach: 2.2, attackClip: 'thrust', wall: true },
  // Javelin men: role 'archer', they keep keep[0]..keep[1] m from the player and throw spears at him.
  trojanSkirmisher: { hp: 45, guard: 0.1, damage: 12, windup: 1.0, interval: [3.6, 5.0], walk: 1.5, run: 2.8, reach: 14, attackClip: 'throw', role: 'archer', projectile: 'spear', keep: [8, 12] },
  // a head of Scylla striking down from her cave (Od. 12.245-250)
  scyllaHead: { hp: 140, guard: 0, damage: 18, windup: 0.9, interval: [2.6, 4.0], walk: 2.5, run: 4.0, reach: 3.5, attackClip: 'snatch' },
};

/**
 * Limits on attacks whose target is the player, by day. engageDelay = [min, span] s: a newly
 * engaged enemy waits min + span·rnd before its first wind-up (short on Days 1–2 so the first
 * waves press the player before they die, the full 0.8–1.4 s on Day 3).
 */
export const DIRECTOR = {
  1: { engaged: 2, windups: 1, rate: 0.30, gap: 0.6, engageDelay: [0.3, 0.4] },
  2: { engaged: 3, windups: 2, rate: 0.40, gap: 0.4, engageDelay: [0.3, 0.4] },
  3: { engaged: 4, windups: 2, rate: 0.40, ratePerWave: 0.04, rateMax: 0.9, gap: 0.3, engageDelay: [0.8, 0.6] },
};

const TOKENS = ['R', 'UR', 'U', 'UL', 'L', 'DL', 'D', 'DR'];
const SECTOR = Math.PI / 4;

/**
 * Screen-space slash direction (0 = rightward, PI/2 = up, ±PI = left, -PI/2 = down) to one of
 * eight 45° tokens centred on their angles. A non-finite dir gives 'R'.
 */
export function dirToken(dir) {
  if (!Number.isFinite(dir)) return 'R';
  const i = Math.round(wrapAngle(dir) / SECTOR);
  return TOKENS[((i % 8) + 8) % 8];
}

/** Token sets (§3.4). Combo steps are Sets of tokens. */
export const TOKEN_SETS = {
  Rish: new Set(['R', 'UR', 'DR']),
  Lish: new Set(['L', 'UL', 'DL']),
  Uish: new Set(['U', 'UL', 'UR']),
  Dish: new Set(['D', 'DL', 'DR']),
};

const PROFILES = {};
for (const token of TOKENS) {
  const vertical = token === 'U' || token === 'D';
  const horizontal = token === 'R' || token === 'L';
  PROFILES[token] = Object.freeze({
    token,
    category: horizontal ? 'horizontal' : vertical ? 'vertical' : 'diagonal',
    halfAngle: horizontal ? 0.70 : vertical ? 0.35 : 0.55,
    damageMul: horizontal ? 1.0 : vertical ? 1.35 : 1.15,
    overShield: token === 'D',
  });
}

/**
 * Slash shape for a direction: horizontal cuts are wide, verticals narrow and heavy, and the
 * overhead chop (D) goes over the shield. Returns a shared frozen object.
 * @returns {{ token: string, category: 'horizontal'|'diagonal'|'vertical', halfAngle: number, damageMul: number, overShield: boolean }}
 */
export function slashProfile(dir) {
  return PROFILES[dirToken(dir)];
}

/**
 * Horizontal sector test. dist = |target - origin| in XZ; angle = signed angleDiff(yaw, yawTo(dx, dz))
 * (positive = target on the left). Hit iff the target's circle reaches into the sector.
 * @returns {{ hit: boolean, dist: number, angle: number }} `out` if given.
 */
export function sectorHit(origin, yaw, reach, halfAngle, target, radius = 0, out) {
  const dx = target.x - origin.x;
  const dz = target.z - origin.z;
  const dist = Math.hypot(dx, dz);
  const angle = dist > 1e-9 ? angleDiff(yaw, yawTo(dx, dz)) : 0;
  const hit = dist - radius <= reach && Math.abs(angle) - Math.atan2(radius, Math.max(dist, 0.01)) <= halfAngle;
  const o = out || {};
  o.hit = hit;
  o.dist = dist;
  o.angle = angle;
  return o;
}

/**
 * Best target in a cone: the living actor minimizing |angle| + 0.15·dist with |angle| ≤ maxAngle
 * and dist ≤ maxDist (centre to centre, XZ). `filter(actor)` may reject candidates.
 */
export function pickTarget(actors, origin, yaw, maxAngle, maxDist, filter) {
  let best = null;
  let bestScore = Infinity;
  if (!actors) return null;
  for (let i = 0; i < actors.length; i++) {
    const a = actors[i];
    if (!a || !a.alive || !a.pos) continue;
    if (filter && !filter(a)) continue;
    const dx = a.pos.x - origin.x;
    const dz = a.pos.z - origin.z;
    const dist = Math.hypot(dx, dz);
    if (dist > maxDist) continue;
    const angle = dist > 1e-9 ? Math.abs(angleDiff(yaw, yawTo(dx, dz))) : 0;
    if (angle > maxAngle) continue;
    const score = angle + 0.15 * dist;
    if (score < bestScore) {
      bestScore = score;
      best = a;
    }
  }
  return best;
}

// Smaller root of rr·t² + 2·b·t + c = 0 (entry into a sphere/cylinder), or NaN.
function entryRoot(rr, b, c) {
  const h = b * b - rr * c;
  if (h < 0 || rr <= 1e-14) return NaN;
  return (-b - Math.sqrt(h)) / rr;
}

function sphereEntry(p0x, p0y, p0z, dx, dy, dz, rr, cx, cy, cz, r) {
  const ox = p0x - cx;
  const oy = p0y - cy;
  const oz = p0z - cz;
  return entryRoot(rr, dx * ox + dy * oy + dz * oz, ox * ox + oy * oy + oz * oz - r * r);
}

/**
 * First parameter t ∈ [0, 1] where the segment p0→p1 enters the capsule with axis a→b and
 * radius r, 0 if p0 starts inside, or -1 if it never touches it.
 */
export function segmentCapsule(p0, p1, a, b, r) {
  const bax = b.x - a.x;
  const bay = b.y - a.y;
  const baz = b.z - a.z;
  const oax = p0.x - a.x;
  const oay = p0.y - a.y;
  const oaz = p0.z - a.z;
  const baba = bax * bax + bay * bay + baz * baz;
  const baoa = bax * oax + bay * oay + baz * oaz;
  const r2 = r * r;

  // Inside already?
  const h0 = baba > 1e-14 ? clamp(baoa / baba, 0, 1) : 0;
  const qx = oax - bax * h0;
  const qy = oay - bay * h0;
  const qz = oaz - baz * h0;
  if (qx * qx + qy * qy + qz * qz <= r2) return 0;

  const dx = p1.x - p0.x;
  const dy = p1.y - p0.y;
  const dz = p1.z - p0.z;
  const rr = dx * dx + dy * dy + dz * dz;
  if (rr <= 1e-14) return -1;

  let best = Infinity;
  // Cylinder body (flat ends are covered by the end spheres).
  if (baba > 1e-14) {
    const bard = bax * dx + bay * dy + baz * dz;
    const rdoa = dx * oax + dy * oay + dz * oaz;
    const oaoa = oax * oax + oay * oay + oaz * oaz;
    const qa = baba * rr - bard * bard;
    if (qa > 1e-12 * baba * rr) {
      const t = entryRoot(qa, baba * rdoa - baoa * bard, baba * oaoa - baoa * baoa - r2 * baba);
      if (t >= 0) {
        const y = baoa + t * bard;
        if (y >= 0 && y <= baba) best = t;
      }
    }
  }
  const ta = sphereEntry(p0.x, p0.y, p0.z, dx, dy, dz, rr, a.x, a.y, a.z, r);
  if (ta >= 0 && ta < best) best = ta;
  const tb = sphereEntry(p0.x, p0.y, p0.z, dx, dy, dz, rr, b.x, b.y, b.z, r);
  if (tb >= 0 && tb < best) best = tb;
  return best <= 1 ? best : -1;
}

/**
 * Launch pitch (low arc) that carries a projectile at `speed` over a horizontal distance `dxz`
 * and a height change `dy` under gravity `g`, or null when out of range.
 */
export function ballisticPitch(speed, dxz, dy, g = 9.81) {
  if (!(speed > 0)) return null;
  const x = Math.abs(dxz);
  const v2 = speed * speed;
  const disc = v2 * v2 - g * (g * x * x + 2 * dy * v2);
  if (disc < 0) return null;
  return Math.atan2(v2 - Math.sqrt(disc), g * x);
}

/** base·(0.65 + 0.7·power)·comboMul·(crit ? 1.6 : 1), with power clamped to [0, 1]. */
export function computeDamage({ base, power = 0, comboMul = 1, crit = false }) {
  const p = Number.isFinite(power) ? clamp(power, 0, 1) : 0;
  return base * (0.65 + 0.7 * p) * comboMul * (crit ? 1.6 : 1);
}
