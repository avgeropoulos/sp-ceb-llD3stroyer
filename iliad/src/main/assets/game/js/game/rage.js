/**
 * The hero's wrath. PURE: no DOM, no three.js.
 *
 * The meter (0..1) fills as the player fights: hits, kills, blocks, combos, and a little from the
 * blows he takes. When it is full the RAGE button (or V) unleashes it for the tier's duration,
 * while the meter drains: the player's blows strike for damageMul, every cut catches each foe in
 * its arc, every hit staggers, a kill heals healPerKill, and blows on him hurt takenMul as much.
 * Nothing fills the meter while it burns. player.js owns the state; combat.js reads its perks.
 *
 * The rage grows with the war (RAGE_TIERS, rageTier): each chapter starts at its tier (the story
 * emits 'dayStart' { day: tier }) and a scripted escalation may raise it one more ('phase'). The
 * tiers bring a longer rage, kills that feed it, a faster meter, and at the last arrows that cannot
 * hurt and a war cry that hurls back every foe around the player.
 */
export const RAGE = Object.freeze({
  duration: 8,      // s (player time), the first tier's
  damageMul: 2,
  takenMul: 0.5,
  stagger: 0.6,     // s: the least stagger a blow deals while raging
  healPerKill: 6,
  shockRadius: 4,   // m: the last stand's war cry
  gain: Object.freeze({
    hit: 0.04,
    kill: 0.1,
    block: 0.05,
    perfect: 0.12,
    combo: 0.06,
    hurt: 0.03,
  }),
});

/**
 * The rage's tiers, weakest first. Each lists every perk, so the player and
 * combat read one row. `perk` is what the HUD announces when the tier is reached.
 */
export const RAGE_TIERS = Object.freeze([
  Object.freeze({ tier: 1, name: 'The might of Athena', duration: RAGE.duration, damageMul: RAGE.damageMul, takenMul: RAGE.takenMul,
    healPerKill: RAGE.healPerKill, gainMul: 1, killExtend: 0, arrowProof: false, shockwave: false, perk: '' }),
  Object.freeze({ tier: 2, name: 'Menis: the wrath', duration: 10, damageMul: 2, takenMul: 0.5,
    healPerKill: 6, gainMul: 1, killExtend: 1, arrowProof: false, shockwave: false,
    perk: 'longer, and kills feed it' }),
  Object.freeze({ tier: 3, name: 'Fury of Ares', duration: 10, damageMul: 2, takenMul: 0.5,
    healPerKill: 10, gainMul: 1.5, killExtend: 1, arrowProof: false, shockwave: false,
    perk: 'fills faster, kills heal more' }),
  Object.freeze({ tier: 4, name: 'Fire of Hephaestus', duration: 12, damageMul: 2.5, takenMul: 0.35,
    healPerKill: 12, gainMul: 1.5, killExtend: 1.5, arrowProof: true, shockwave: true,
    perk: 'arrow-proof, and the war cry hurls foes back' }),
]);

/**
 * The tier for a point in the war: day 1 → 1, 2 → 2, 3 or more → 3, and 3 or more with phase 'C'
 * → 4. The story sends a chapter's tier (chapters.js CHAPTERS[].tier, 1-3) as the day. Anything
 * unknown (the Palaestra) is the first tier.
 * @param {number} day
 * @param {string|null} phase
 */
export function rageTier(day, phase) {
  const t = day >= 3 ? (phase === 'C' ? 4 : 3) : day === 2 ? 2 : 1;
  return RAGE_TIERS[t - 1];
}

/**
 * The meter after a gain of `kind` (a RAGE.gain key; unknown kinds add nothing) scaled by `mul`,
 * clamped to 0..1.
 * @param {number} level
 * @param {string} kind
 * @param {number} [mul]
 * @returns {number}
 */
export function gainRage(level, kind, mul = 1) {
  const g = (RAGE.gain[kind] || 0) * (Number.isFinite(mul) ? mul : 1);
  const v = (Number.isFinite(level) ? level : 0) + g;
  return v < 0 ? 0 : v > 1 ? 1 : v;
}

/** Can the rage be unleashed now? A full meter, not already raging. */
export function canUnleash(level, raging) {
  return !raging && level >= 1 - 1e-9;
}
