// The Odyssey's weapons and gear (game/player.js, game/combat.js): the loadout API, the bow
// (quick shots, held draws, arrow count, hits, playerArrow events, aim assist, the dry quiver),
// bare fists (hook, jab, reach, the narrower guard), the stone discus (distance by power and
// pitch, the fresh discus), the gear multipliers (swordMul, bowMul, bowPierce, armor,
// maxHpBonus) and moveLocked. Runs the real player + combat on the headless gameplay harness.
// Run: node --test odyssey/tests/unit/weapons-odyssey.test.mjs
import { register } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';

const LIB = new URL('../../src/main/assets/game/lib/three/', import.meta.url).href;
const hook = `
const LIB = ${JSON.stringify(LIB)};
export async function resolve(spec, context, next) {
  if (spec === 'three') return { url: LIB + 'three.module.js', shortCircuit: true };
  if (spec.startsWith('three/addons/')) return { url: LIB + 'addons/' + spec.slice(13), shortCircuit: true };
  return next(spec, context);
}`;
register(`data:text/javascript,${encodeURIComponent(hook)}`, import.meta.url);

const { EventBus } = await import('../../src/main/assets/game/js/core/events.js');
const { createRng } = await import('../../src/main/assets/game/js/core/math.js');
const { WEAPONS, TIMING, computeDamage } = await import('../../src/main/assets/game/js/game/rules.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');

const ctx = createHeadlessCtx({ EventBus, createRng });
const h = createHarness(ctx);
ctx.loop(() => h.tick());
// Events the harness does not log by itself.
const extra = [];
for (const name of ['playerArrow', 'discus', 'bowDry', 'bowDraw']) ctx.events.on(name, (payload) => extra.push({ name, payload }));
const evs = (name) => extra.filter((e) => e.name === name).map((e) => e.payload);

const P = () => h.player;
const close = (a, b, eps, msg = '') => assert.ok(Math.abs(a - b) <= eps, `${msg} ${a} ≠ ${b} (±${eps})`);
const DEFAULT_GEAR = { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 };

// A fresh battle with the Spartan default loadout, neutral gear and no events.
function fresh() {
  P().gear = { ...DEFAULT_GEAR };
  P().moveLocked = false;
  P().aimAssistOff = false;
  P().setLoadout({ spears: 4 });
  h.reset();
  extra.length = 0;
}
const foe = (x, z, o = {}) => h.spawn('levy', x, z, { blockChance: 0, hp: 1000, ...o });

test('loadout: the default keeps the Spartan kit; setLoadout sets the chapter and reset() keeps it', () => {
  fresh();
  assert.deepEqual([P().weapon, P().spearsLeft, P().arrows, P().loadout.bow, P().guardKind], ['sword', 4, 0, false, 'aspis']);

  P().setLoadout({ bow: true, arrows: 12 });
  assert.deepEqual([P().weapon, P().spearsLeft, P().arrows, P().maxArrows], ['sword', 2, 12, 12]);
  // The swap cycles sword → spear → bow → sword.
  const seen = [];
  for (let i = 0; i < 3; i++) {
    h.action({ type: 'switchWeapon' });
    h.stepTime(0.7);
    seen.push(P().weapon);
  }
  assert.deepEqual(seen, ['spear', 'bow', 'sword']);
  assert.equal(h.events('weaponSwitch').at(-1).payload.weapon, 'sword');
  // The bow in hand: no aspis.
  h.action({ type: 'switchWeapon', weapon: 'bow' });
  h.stepTime(0.4);
  assert.equal(P().guardKind, 'none');
  h.setShield(true);
  h.stepTime(0.3);
  assert.equal(P().shieldRaise, 0, 'no aspis with the bow');
  h.setShield(false);

  // reset() keeps the loadout (counts refilled, the weapon of the loadout in hand).
  P().arrows = 3;
  h.reset();
  assert.deepEqual([P().weapon, P().spearsLeft, P().arrows], ['sword', 2, 12]);

  // The boxing match: no sword, no shield, bare fists.
  P().setLoadout({ sword: false, shield: false, spears: 0, fists: true });
  assert.deepEqual([P().weapon, P().guardKind, P().spearsLeft], ['fists', 'fists', 0]);
  h.action({ type: 'switchWeapon' });
  h.step(2);
  assert.equal(P().weapon, 'fists', 'nothing else to take up');

  // The games: the discus in hand.
  P().setLoadout({ sword: false, spears: 0, discus: true, weapon: 'discus' });
  assert.deepEqual([P().weapon, P().hasDiscus, P().guardKind], ['discus', true, 'none']);

  // A weapon the loadout lacks is refused.
  P().setLoadout({ bow: false });
  h.action({ type: 'switchWeapon', weapon: 'bow' });
  h.step(2);
  assert.equal(P().weapon, 'sword');
  P().setLoadout({ spears: 4 });
});

test('bow: a full draw looses one arrow along the view that strikes a foe ahead (playerArrow events)', () => {
  fresh();
  P().setLoadout({ bow: true, arrows: 3, weapon: 'bow' });
  extra.length = 0;
  const f = foe(0, -10);
  h.action({ type: 'throw', power: 1 });
  h.stepTime(1.2);
  const loosed = evs('playerArrow').filter((e) => e.phase === 'loosed');
  assert.equal(loosed.length, 1);
  const L = loosed[0];
  close(L.power, 1, 1e-9, 'power');
  close(L.speed, WEAPONS.bow.speed[1], 1e-6, 'full-draw speed');
  close(L.dir.length(), 1, 1e-9, 'unit dir');
  assert.ok(L.dir.z < -0.99, `along the view (${L.dir.toArray()})`);
  close(L.origin.y, 1.6, 0.05, 'from near the eye');
  assert.equal(P().arrows, 2, 'one arrow spent');
  const end = evs('playerArrow').filter((e) => e.phase === 'end');
  assert.equal(end.length, 1);
  assert.equal(end[0].target, f, 'it ends in the foe');
  const hit = h.events('hit').find((e) => e.payload.target === f);
  assert.ok(hit && hit.payload.byPlayer && hit.payload.kind === 'arrow', 'a player hit');
  const head = hit.payload.critical;
  close(f.hitsTaken[0].damage, 42 * (head ? 1.6 : 1), 1e-6, 'damage 42·power (×1.6 on the head)');
  assert.ok(P().state === 'idle' || P().state === 'nock');
});

test('bow: a tap is a quick shot (power 0.55, ≈35 m/s); a held draw grows with the hold', () => {
  fresh();
  P().setLoadout({ bow: true, arrows: 5, weapon: 'bow' });
  extra.length = 0;
  h.action({ type: 'thrust', power: 0.9 });
  h.step(2);
  assert.equal(P().state, 'aim', 'the quick draw');
  h.stepTime(TIMING.bow.quickDraw + 0.05);
  let l = evs('playerArrow').filter((e) => e.phase === 'loosed');
  assert.equal(l.length, 1);
  close(l[0].power, WEAPONS.bow.quickPower, 1e-9);
  close(l[0].speed, 35, 1e-6);
  assert.equal(P().state, 'nock');
  h.stepTime(TIMING.bow.nock + 0.05);
  assert.equal(P().state, 'idle', 'the next arrow is on the string');

  // Held: 'draw', then a release with no power of its own looses at the draw reached.
  extra.length = 0;
  h.action({ type: 'draw', src: 'key' });
  h.stepTime(0.35);
  close(P().bowDraw, 0.35 / TIMING.bow.fullDraw, 0.04, 'half drawn');
  assert.equal(evs('playerArrow').filter((e) => e.phase === 'loosed').length, 0, 'nothing loosed while held');
  h.stepTime(0.6);
  close(P().bowDraw, 1, 1e-9, 'full draw');
  h.action({ type: 'throw', src: 'key', power: undefined });
  h.step(2);
  l = evs('playerArrow').filter((e) => e.phase === 'loosed');
  assert.equal(l.length, 1);
  close(l[0].power, 1, 1e-9);
  assert.equal(P().bowDraw, 0);

  // A cancelled draw looses nothing.
  h.stepTime(0.6);
  extra.length = 0;
  h.action({ type: 'draw' });
  h.stepTime(0.3);
  h.action({ type: 'drawCancel' });
  h.stepTime(0.3);
  assert.equal(evs('playerArrow').filter((e) => e.phase === 'loosed').length, 0);
  assert.equal(P().state, 'idle');
  assert.equal(P().arrows, 3);
});

test('bow: an empty quiver clicks dry and the sword comes back after a beat', () => {
  fresh();
  P().setLoadout({ bow: true, arrows: 1, weapon: 'bow' });
  extra.length = 0;
  h.action({ type: 'throw', power: 0.8 });
  h.stepTime(0.5);
  assert.equal(P().arrows, 0);
  h.stepTime(TIMING.bow.nock + TIMING.bow.dryDelay + 0.4);
  assert.equal(P().weapon, 'sword', 'auto-switch back to the sword');
  // Taking the bow with none left is refused; a dry bow (story arrows: 0) clicks.
  h.action({ type: 'switchWeapon', weapon: 'bow' });
  h.step(2);
  assert.equal(P().weapon, 'sword');
  P().setLoadout({ bow: true, arrows: 0, weapon: 'bow', sword: false, spears: 0 });
  assert.equal(P().weapon, 'fists', 'no arrows: the bow is not taken up');
});

test('bow: the aim assist pulls a near miss onto the foe (≤ 3.5°), unless turned off', () => {
  const run = (off) => {
    fresh();
    P().setLoadout({ bow: true, arrows: 2, weapon: 'bow' });
    P().aimAssistOff = off;
    const f = foe(0, -20);
    P().yaw = 0.045; // ~2.6° to the left of him: a 0.9 m miss at 20 m
    h.action({ type: 'throw', power: 1 });
    h.stepTime(1.2);
    return f.hitsTaken.length;
  };
  assert.equal(run(false), 1, 'assisted: a hit');
  assert.equal(run(true), 0, 'unassisted: a miss');
  ctx.settings.aimAssist = false;
  fresh();
  ctx.settings.aimAssist = false;
  P().setLoadout({ bow: true, arrows: 2, weapon: 'bow' });
  const f = foe(0, -20);
  P().yaw = 0.045;
  h.action({ type: 'throw', power: 1 });
  h.stepTime(1.2);
  assert.equal(f.hitsTaken.length, 0, 'settings.aimAssist = false');
  ctx.settings.aimAssist = true;
});

test('bow: an arrow into the ground stops there (playerArrow end, no target)', () => {
  fresh();
  P().setLoadout({ bow: true, arrows: 2, weapon: 'bow' });
  extra.length = 0;
  P().pitch = -0.4;
  h.action({ type: 'thrust' });
  h.stepTime(1);
  const end = evs('playerArrow').find((e) => e.phase === 'end');
  assert.ok(end && end.target === null && Math.abs(end.point.y) < 0.05, 'stuck in the ground');
});

test('fists: a hook and a jab, light and short; the raised fists guard a narrower arc', () => {
  fresh();
  P().setLoadout({ sword: false, shield: false, spears: 0, fists: true });
  const f = foe(0, -1.0);
  h.action({ type: 'slash', dir: Math.PI, power: 0.6 });
  h.stepTime(0.5);
  assert.equal(f.hitsTaken.length, 1, 'the hook lands');
  close(f.hitsTaken[0].damage, computeDamage({ base: WEAPONS.fists.hookDamage, power: 0.6 }), 1e-9, 'hook');
  assert.equal(h.events('swing').at(-1).payload.weapon, 'fists');
  h.action({ type: 'thrust', power: 0.6 });
  h.stepTime(0.4);
  assert.equal(f.hitsTaken.length, 2, 'the jab lands');
  close(f.hitsTaken[1].damage, computeDamage({ base: WEAPONS.fists.jabDamage, power: 0.6 }), 1e-9, 'jab');
  assert.ok(f.hitsTaken[1].damage < 15, 'low damage');

  // Out of a fist's reach (1.1 m) the jab finds no one.
  fresh();
  P().setLoadout({ sword: false, shield: false, spears: 0, fists: true });
  const far = foe(0, -1.9);
  P().moveLocked = true; // no lunge
  h.action({ type: 'thrust', power: 0.6 });
  h.stepTime(0.4);
  assert.equal(far.hitsTaken.length, 0, 'out of reach');
  P().moveLocked = false;

  // The guard: holding SHIELD raises the fists; frontal blows are blocked, within ±0.9 rad.
  fresh();
  P().setLoadout({ sword: false, shield: false, spears: 0, fists: true });
  const front = foe(0, -1.2);
  const side = foe(-Math.sin(1.1) * 1.2, -Math.cos(1.1) * 1.2);
  h.setShield(true);
  h.stepTime(0.4);
  assert.ok(P().shieldRaise > 0.9, 'fists up');
  assert.equal(P().tryBlock(front), 'block');
  assert.equal(P().tryBlock(side), 'none', 'a narrower arc than the aspis');
  // No bash without a shield.
  h.action({ type: 'bash', power: 0.9 });
  h.stepTime(0.3);
  assert.equal(h.events('swing').filter((e) => e.payload.kind === 'bash').length, 0);
  h.setShield(false);
});

test('fists: a counter after a perfect guard knocks the foe down', () => {
  fresh();
  P().setLoadout({ sword: false, shield: false, spears: 0, fists: true });
  const f = foe(0, -1.0);
  h.stepTime(0.4);
  h.setShield(true);
  h.step(1);
  ctx.combat.actorStrike(f, { target: 'player', reach: 2, damage: 10 });
  h.setShield(false);
  h.stepTime(0.25);
  h.action({ type: 'thrust', power: 0.6 });
  h.stepTime(0.3);
  const counter = f.hitsTaken.at(-1);
  assert.ok(counter && counter.critical && counter.knockdown, 'critical, and he goes down');
});

test('discus: distance grows with power, best near 35°; a fresh discus 1.5 s after landing', () => {
  const throwAt = (power, pitch) => {
    fresh();
    P().setLoadout({ sword: false, spears: 0, discus: true, weapon: 'discus' });
    extra.length = 0;
    P().pitch = pitch;
    h.action({ type: 'throw', power });
    h.stepTime(5);
    const landed = evs('discus').find((e) => e.phase === 'landed');
    assert.ok(landed, 'it lands');
    return landed;
  };
  const best = 35 * Math.PI / 180 - WEAPONS.discus.lift; // the view pitch that launches at 35°
  const strong = throwAt(1, best);
  assert.ok(strong.distance >= 32 && strong.distance <= 36, `strong ${strong.distance}`);
  const thrown = evs('discus').find((e) => e.phase === 'thrown');
  close(Math.hypot(strong.point.x - thrown.origin.x, strong.point.z - thrown.origin.z), strong.distance, 1e-6, 'distance on the ground from the origin');
  assert.ok(evs('discus').some((e) => e.phase === 'rest'), 'it skids to a stop');
  const weak = throwAt(0.1, best);
  assert.ok(weak.distance >= 12 && weak.distance <= 18, `weak ${weak.distance}`);
  const flat = throwAt(1, 0);
  assert.ok(flat.distance < strong.distance - 8, `a flat throw falls short (${flat.distance})`);
  const steep = throwAt(1, 1.0);
  assert.ok(steep.distance < strong.distance - 3, `a steep one too (${steep.distance})`);

  // The hand is empty until a fresh discus comes, 1.5 s after the landing; it hits no one.
  fresh();
  P().setLoadout({ sword: false, spears: 0, discus: true, weapon: 'discus' });
  const f = foe(0, -8);
  extra.length = 0;
  P().pitch = best;
  h.action({ type: 'thrust' });
  h.stepTime(TIMING.discus.windup + 0.05);
  assert.equal(P().hasDiscus, false, 'thrown');
  h.action({ type: 'throw', power: 1 });
  h.stepUntil(() => evs('discus').some((e) => e.phase === 'landed'), 600);
  assert.equal(evs('discus').filter((e) => e.phase === 'thrown').length, 1, 'no second throw with an empty hand');
  h.stepTime(TIMING.discus.reload - 0.1);
  assert.equal(P().hasDiscus, false);
  h.stepTime(0.2);
  assert.equal(P().hasDiscus, true, 'a fresh discus');
  assert.equal(f.hitsTaken.length, 0, 'the discus hits no one');
});

test('gear: swordMul, bowMul, bowPierce, armor and maxHpBonus', () => {
  // Sword ×1.3 (the sword of Euryalus).
  fresh();
  P().gear.swordMul = 1.3;
  const a = foe(0, -1.5);
  h.action({ type: 'thrust', power: 0.5 });
  h.stepTime(0.5);
  close(a.hitsTaken[0].damage, computeDamage({ base: WEAPONS.sword.thrustDamage, power: 0.5 }) * 1.3, 1e-9, 'sword ×1.3');

  // Bow ×1.5 (the bow of Iphitus), and a hard shot through one foe into the next.
  fresh();
  P().gear.bowMul = 1.5;
  P().gear.bowPierce = true;
  P().setLoadout({ bow: true, arrows: 4, weapon: 'bow' });
  const first = foe(0, -8);
  const second = foe(0, -9.6);
  h.action({ type: 'throw', power: 1 });
  h.stepTime(1);
  assert.equal(first.hitsTaken.length, 1);
  assert.equal(second.hitsTaken.length, 1, 'pierced into the second');
  const crit = first.hitsTaken[0].critical;
  close(first.hitsTaken[0].damage, 42 * 1.5 * (crit ? 1.6 : 1), 1e-6, 'bow ×1.5');
  // Without bowPierce the arrow stops in the first.
  fresh();
  P().gear.bowPierce = false;
  P().setLoadout({ bow: true, arrows: 4, weapon: 'bow' });
  const f1 = foe(0, -8);
  const f2 = foe(0, -9.6);
  h.action({ type: 'throw', power: 1 });
  h.stepTime(1);
  assert.deepEqual([f1.hitsTaken.length, f2.hitsTaken.length], [1, 0]);

  // Armour turns 20%; maxHpBonus adds to maxHp at reset and setLoadout.
  fresh();
  P().gear.armor = 0.2;
  P().damage(10, {});
  close(P().hp, 92, 1e-9, 'armour');
  P().gear.maxHpBonus = 25;
  h.reset();
  assert.deepEqual([P().maxHp, P().hp], [125, 125]);
  P().gear.maxHpBonus = 0;
  P().setLoadout({ spears: 4 });
  assert.equal(P().maxHp, 100);
  P().gear = { ...DEFAULT_GEAR };
});

test('moveLocked: no walking (or lunging), but he still turns and fights', () => {
  fresh();
  P().moveLocked = true;
  ctx.input.moveZ = 1;
  ctx.input.lookYaw = 0.3;
  h.stepTime(0.5);
  ctx.input.moveZ = 0;
  close(P().pos.x, 0, 1e-9);
  close(P().pos.z, 0, 1e-9);
  close(P().yaw, 0.3, 1e-9, 'looks');
  const f = h.spawn('levy', -Math.sin(0.3) * 2.6, -Math.cos(0.3) * 2.6, { blockChance: 0, hp: 1000 });
  h.action({ type: 'thrust', power: 0.6 });
  h.stepTime(0.5);
  close(Math.hypot(P().pos.x, P().pos.z), 0, 1e-9, 'no lunge');
  assert.equal(f.hitsTaken.length, 0, 'just out of reach: no lunge to close it');
  P().moveLocked = false;
});
