// Enemy variety (game/ai.js, game/combat.js, game/rules.js, game/story.js): the shield wall's
// guard, the javelin men, the trojanLord's charge, Hector's unblockable blows and the champions'
// phases (championPhases, the boss bar's marks). Run headless.
// node --test iliad/tests/unit/enemy-variety.test.mjs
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

const GAME = '../../src/main/assets/game/js/';
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');
const { createAI, guardSucceeds, unblockableAt, CHARGE } = await import(GAME + 'game/ai.js');
const { ENEMIES } = await import(GAME + 'game/rules.js');
const { KINDS } = await import(GAME + 'gfx/characters/kinds.js');
const { CHAPTERS } = await import(GAME + 'game/chapters.js');
const { createStory } = await import(GAME + 'game/story.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');
const { validateEvent } = await import('../sandbox/gameplay-checks.js');

const DT = 1 / 30;

/** createAI with a stub player and a combat that records strikes and shots. */
function world() {
  const events = new EventBus();
  const strikes = [];
  const shots = [];
  const windups = [];
  const marks = [];
  const ctx = {
    events, rng: createRng(5), scene: new THREE.Scene(), actors: [], mode: 'battle', quality: 'low',
    time: { gnow: 0 },
    settings: { control: 'touch' },
    waves: { day: 1, dayWave: 0 },
    input: { shieldHeld: false, shieldPressedAt: -10 },
    player: { pos: new THREE.Vector3(0, 0, 0), yaw: 0, alive: true, hp: 100, maxHp: 100, shieldRaise: 0 },
    combat: {
      actorStrike: (a, atk) => {
        strikes.push({ t: ctx.time.gnow, a, heavy: atk.heavy, unblockable: atk.unblockable, shove: atk.shove, target: atk.target });
        return 'hit';
      },
      shootArrow: (a, target, projectile) => { shots.push({ t: ctx.time.gnow, a, target, projectile }); },
    },
  };
  events.on('enemyWindup', (e) => windups.push({ t: ctx.time.gnow, ...e }));
  events.on('storyFx', (e) => { if (e.kind === 'mark') marks.push({ t: ctx.time.gnow, ...e }); });
  const ai = createAI(ctx);
  const step = (s) => {
    for (let i = 0, n = Math.round(s / DT); i < n; i++) {
      ctx.time.gnow += DT;
      ai.update(DT);
    }
  };
  return { ctx, ai, strikes, shots, windups, marks, step };
}

const rngNever = { chance: () => assert.fail('no guard roll expected') };
const rngAlways = { chance: () => true };
const hitOf = (o) => ({ kind: 'slash', power: 0.6, ignoreGuard: false, ...o });

// ---- 1. The shield wall -------------------------------------------------------------------------

test('rules: the new kinds and flags', () => {
  assert.equal(ENEMIES.trojanShield.wall, true);
  assert.equal(ENEMIES.trojanShield.guard, 0.85);
  assert.equal(ENEMIES.trojanShield.hp, ENEMIES.trojan.hp);
  assert.equal(ENEMIES.trojanSkirmisher.role, 'archer');
  assert.equal(ENEMIES.trojanSkirmisher.projectile, 'spear');
  assert.deepEqual(ENEMIES.trojanSkirmisher.keep, [8, 12]);
  assert.equal(ENEMIES.trojanLord.charge, true);
  assert.equal(ENEMIES.hector.unblockableEvery, 3);
  for (const k of ['trojanShield', 'trojanSkirmisher']) assert.ok(KINDS[k] && KINDS[k].team === 'persian', k);
});

test('guardSucceeds: a wall turns every frontal blow but the D cut, a bash or a hard thrust', () => {
  const wall = ENEMIES.trojanShield;
  // a plain frontal cut: turned, with no roll
  assert.equal(guardSucceeds(hitOf(), wall, true, false, 0.3, rngNever), true);
  assert.equal(guardSucceeds(hitOf({ kind: 'thrust', power: 0.8 }), wall, true, false, 0.3, rngNever), true);
  // the overhead D cut (combat sets ignoreGuard from slashProfile's overShield), a bash, a hard thrust
  assert.equal(guardSucceeds(hitOf({ ignoreGuard: true }), wall, true, false, 1, rngNever), false);
  assert.equal(guardSucceeds(hitOf({ kind: 'bash' }), wall, true, false, 1, rngNever), false);
  assert.equal(guardSucceeds(hitOf({ kind: 'thrust', power: 0.81 }), wall, true, false, 1, rngNever), false);
  assert.equal(guardSucceeds(hitOf({ kind: 'spearThrust', power: 0.9 }), wall, true, false, 1, rngNever), false);
  // from the flank or behind, or staggered: it lands
  assert.equal(guardSucceeds(hitOf(), wall, false, false, 1, rngNever), false);
  assert.equal(guardSucceeds(hitOf(), wall, true, true, 1, rngNever), false);
  // anyone else rolls blockChance (and not at all with none)
  assert.equal(guardSucceeds(hitOf(), ENEMIES.trojan, true, false, 0, rngNever), false);
  let p = -1;
  assert.equal(guardSucceeds(hitOf(), ENEMIES.trojan, true, false, 0.3, { chance: (x) => { p = x; return false; } }), false);
  assert.equal(p, 0.3);
  assert.equal(guardSucceeds(hitOf(), ENEMIES.trojan, true, false, 0.3, rngAlways), true);
});

test('takeHit: a trojanShield turns a frontal cut and shows its shield; the D cut and the flank land', () => {
  const w = world();
  w.ctx.player.pos.set(0, 0, 50); // far: no engagement
  const a = w.ai.spawnEnemy('trojanShield', 0, 0, { facing: 0 }); // faces +Z
  const fromFront = { x: 0, z: -1 };
  let r = a.takeHit(hitOf({ damage: 30, dir: fromFront }));
  assert.equal(r.guarded, true);
  assert.ok(Math.abs(r.damage - 30 * 0.15) < 1e-9);
  r = a.takeHit(hitOf({ damage: 30, dir: fromFront, ignoreGuard: true }));
  assert.equal(r.guarded, false, 'the overhead D cut');
  r = a.takeHit(hitOf({ damage: 5, dir: { x: 1, z: 0 } }));
  assert.equal(r.guarded, false, 'the flank');
  // the guard is up while it holds the loose ranks or advances
  const b = w.ai.spawnEnemy('trojanShield', 3, -30, { facing: 0 });
  w.step(0.5);
  assert.equal(b.guardOn, true);
});

// ---- 2. Unblockable blows -------------------------------------------------------------------------

test('unblockableAt: every third blow', () => {
  const at = [];
  for (let n = 1; n <= 9; n++) if (unblockableAt(n, 3)) at.push(n);
  assert.deepEqual(at, [3, 6, 9]);
  assert.equal(unblockableAt(3, 0), false);
  assert.equal(unblockableAt(0, 3), false);
});

test("Hector: every third wind-up at the player is unblockable, telegraphed by the event and a 'mark'", () => {
  const w = world();
  const h = w.ai.spawnEnemy('hector', 0, -1.6, { trainer: true }); // a trainer winds up on its own clock
  w.step(14);
  const mine = w.windups.filter((e) => e.actor === h);
  assert.ok(mine.length >= 4, `${mine.length} wind-ups`);
  mine.forEach((e, i) => assert.equal(e.unblockable === true, (i + 1) % 3 === 0, `wind-up ${i + 1}`));
  for (const e of mine) assert.equal(validateEvent('enemyWindup', e), null);
  assert.equal(w.marks.length, mine.filter((e) => e.unblockable).length);
  const ss = w.strikes.filter((s) => s.a === h);
  ss.forEach((s, i) => assert.equal(s.unblockable, (i + 1) % 3 === 0, `strike ${i + 1}`));
  // a kind without the flag never is
  const w2 = world();
  const t = w2.ai.spawnEnemy('trojan', 0, -1.6, { trainer: true });
  w2.step(10);
  assert.ok(w2.windups.filter((e) => e.actor === t).length >= 3);
  assert.ok(w2.windups.every((e) => !e.unblockable) && w2.marks.length === 0);
});

// ---- 3. Combat: unblockable, the shove, the javelin ---------------------------------------------

const hctx = createHeadlessCtx({ EventBus, createRng });
const h = createHarness(hctx);
hctx.loop(() => h.tick());

/** A foe 1.4 m in front of the player and the shield held long enough to be up (not perfect). */
function blocking() {
  h.reset();
  const f = h.spawn('trojanLord', 0, -1.4, { blockChance: 0, hp: 1000 });
  h.setShield(true);
  h.stepTime(0.6);
  assert.equal(h.player.tryBlock(f), 'block');
  return f;
}

test('actorStrike: an unblockable blow goes through a raised shield; a perfect parry still stops it', () => {
  let f = blocking();
  let hp = h.player.hp;
  assert.equal(hctx.combat.actorStrike(f, { target: 'player', reach: 2, damage: 10, halfAngle: 0.5 }), 'block');
  assert.equal(h.player.hp, hp, 'blocked');
  assert.equal(hctx.combat.actorStrike(f, { target: 'player', reach: 2, damage: 10, halfAngle: 0.5, unblockable: true }), 'hit');
  assert.ok(h.player.hp < hp, 'unblockable: hurt through the shield');
  // the perfect window
  h.reset();
  f = h.spawn('trojanLord', 0, -1.4, { blockChance: 0, hp: 1000 });
  h.stepTime(0.4);
  h.setShield(true);
  h.step(1);
  hp = h.player.hp;
  assert.equal(hctx.combat.actorStrike(f, { target: 'player', reach: 2, damage: 10, halfAngle: 0.5, unblockable: true }), 'perfect');
  assert.equal(h.player.hp, hp);
  h.setShield(false);
});

test("actorStrike: a charge's heavy blow breaks a plain block and shoves the player back", () => {
  const f = blocking();
  const z0 = h.player.pos.z;
  assert.equal(hctx.combat.actorStrike(f, { target: 'player', reach: 2, damage: 20, halfAngle: 0.5, heavy: true, shove: CHARGE.shove }), 'guardBreak');
  h.setShield(false);
  h.stepTime(0.5);
  assert.ok(h.player.pos.z - z0 > 0.6 * (CHARGE.shove + 0.25), `shoved ${h.player.pos.z - z0}`);
});

test('shootArrow: a javelin flies as the dory, hurts by the thrower\'s damage, and the shield takes it', () => {
  h.reset();
  const s = h.spawn('trojanSkirmisher', 0, -10, { blockChance: 0, hp: 1000 });
  s.stats = ENEMIES.trojanSkirmisher;
  const hp = h.player.hp;
  const p = hctx.combat.shootArrow(s, 'player', 'spear');
  assert.ok(p && p.kind === 'arrow' && p.javelin === true && p.damage === ENEMIES.trojanSkirmisher.damage);
  assert.ok(p.vel.length() < 25, 'slower than an arrow');
  h.stepUntil(() => !p.alive, 240);
  assert.ok(Math.abs(hp - h.player.hp - ENEMIES.trojanSkirmisher.damage) < 1e-6, `hurt ${hp - h.player.hp}`);
  const hurt = h.events('playerHurt').at(-1).payload;
  assert.equal(validateEvent('playerHurt', hurt), null);
  // facing it with the shield up: blocked
  h.reset();
  const s2 = h.spawn('trojanSkirmisher', 0, -10, { blockChance: 0, hp: 1000 });
  s2.stats = ENEMIES.trojanSkirmisher;
  h.setShield(true);
  h.stepTime(0.6);
  const hp2 = h.player.hp;
  const p2 = hctx.combat.shootArrow(s2, 'player', 'spear');
  h.stepUntil(() => !p2.alive, 240);
  assert.equal(h.player.hp, hp2);
  assert.ok(h.events('arrowHit').some((e) => e.payload.target === 'shield'));
  h.setShield(false);
  // an archer's arrow is unchanged
  const a = hctx.combat.shootArrow(s2, 'player');
  assert.ok(a && a.javelin === false && a.damage === 8 && a.vel.length() > 30);
});

// ---- 4. The javelin men and the charge in the AI --------------------------------------------------

test('javelin men keep 8-12 m from the player and throw spears at him, outside the director', () => {
  const w = world();
  const s = w.ai.spawnEnemy('trojanSkirmisher', 0, -4);
  assert.equal(s.role, 'archer');
  assert.equal(s.attackClip, 'throw');
  w.step(4);
  const d = Math.hypot(s.pos.x, s.pos.z);
  assert.ok(d >= 7 && d <= 12.5, `backed off to ${d.toFixed(2)} m`);
  w.step(8);
  assert.ok(w.shots.length >= 1, 'threw');
  for (const sh of w.shots) {
    assert.equal(sh.target, w.ctx.player);
    assert.equal(sh.projectile, 'spear');
  }
  const ev = w.windups.filter((e) => e.actor === s);
  assert.ok(ev.length >= 1 && ev.every((e) => e.targetIsPlayer === true), 'telegraphed at the player');
  assert.equal(w.ai.director.lastWindupAt, -1e9, 'no director token spent');
  // far off, they close in to the band
  const w2 = world();
  const far = w2.ai.spawnEnemy('trojanSkirmisher', 0, -20);
  w2.step(6);
  const d2 = Math.hypot(far.pos.x, far.pos.z);
  assert.ok(d2 <= 12.5 && d2 >= 7, `closed to ${d2.toFixed(2)} m`);
});

test('the trojanLord charge: a 0.8 s tell from 5-8 m, then a run into a heavy, shoving blow', () => {
  const w = world();
  const a = w.ai.spawnEnemy('trojanLord', 0, -7);
  let tell = null;
  for (let i = 0; i < 90 && !tell; i++) {
    w.step(DT);
    tell = w.windups.find((e) => e.actor === a && e.kind === 'charge');
  }
  assert.ok(tell, 'a charge');
  assert.equal(validateEvent('enemyWindup', tell), null);
  assert.equal(tell.targetIsPlayer, true);
  const d0 = Math.hypot(a.pos.x, a.pos.z);
  assert.ok(d0 >= CHARGE.min && d0 <= CHARGE.max, `from ${d0.toFixed(2)} m`);
  assert.ok(tell.timeToStrike >= CHARGE.tell && tell.timeToStrike <= CHARGE.tell + CHARGE.runMax);
  // the tell: he stands
  const p0 = a.pos.clone();
  w.step(CHARGE.tell - 0.1);
  assert.ok(a.pos.distanceTo(p0) < 0.25, `still during the tell (${a.pos.distanceTo(p0).toFixed(2)} m)`);
  assert.equal(w.strikes.length, 0);
  // the run and the blow
  w.step(CHARGE.runMax + 0.3);
  const s = w.strikes.find((x) => x.a === a);
  assert.ok(s, 'the blow');
  assert.ok(s.t - tell.t >= CHARGE.tell - 1e-6, `${(s.t - tell.t).toFixed(2)} s after the tell`);
  assert.ok(s.t - tell.t <= CHARGE.tell + CHARGE.runMax + 2 * DT);
  assert.equal(s.heavy, true);
  assert.equal(s.shove, CHARGE.shove);
  assert.equal(s.target, 'player');
  assert.ok(Math.hypot(a.pos.x, a.pos.z) <= ENEMIES.trojanLord.reach + 0.1, 'he reached the player');
  assert.equal(a.charge, 0);
  // no second charge inside CHARGE.gap
  w.step(4);
  assert.equal(w.windups.filter((e) => e.actor === a && e.kind === 'charge').length, 1);
});

test('the charge tell: x1.15 in motion mode, like every other wind-up at the player', () => {
  const w = world();
  w.ctx.settings.control = 'motion';
  const a = w.ai.spawnEnemy('trojanLord', 0, -7);
  for (let i = 0; i < 90 && a.charge === 0; i++) w.step(DT);
  assert.equal(a.charge, 1);
  assert.ok(Math.abs(a.chargeTell - CHARGE.tell * 1.15) < 1e-9, `tell ${a.chargeTell}`);
  w.step(CHARGE.tell + 0.05);
  assert.equal(a.charge, 1, 'still telling past CHARGE.tell');
  w.step(CHARGE.tell * 0.15);
  assert.equal(a.charge, 2);
});

test('the spear cam holds a charge, and its end re-tells it for SPEARCAM_GRACE', () => {
  const w = world();
  w.ctx.fx = { cameraOverridden: false };
  const a = w.ai.spawnEnemy('trojanLord', 0, -7);
  for (let i = 0; i < 90 && a.charge !== 2; i++) w.step(DT);
  assert.equal(a.charge, 2);
  w.step(0.1);
  w.ctx.fx.cameraOverridden = true;
  const p0 = a.pos.clone();
  w.step(2);
  assert.equal(a.charge, 2, 'held');
  assert.ok(a.pos.distanceTo(p0) < 0.6, `stopped during the cam (${a.pos.distanceTo(p0).toFixed(2)} m)`);
  assert.equal(w.strikes.length, 0);
  w.ctx.fx.cameraOverridden = false;
  const n = w.windups.length;
  w.ctx.events.emit('spearCam', { phase: 'end' });
  const re = w.windups.slice(n).find((e) => e.actor === a);
  assert.ok(re && re.kind === 'charge' && re.timeToStrike >= 0.5, 're-telegraphed');
  assert.equal(validateEvent('enemyWindup', re), null);
  assert.equal(a.charge, 1);
  w.step(0.5 - 2 * DT);
  assert.equal(w.strikes.length, 0, 'no blow inside the grace');
  w.step(CHARGE.runMax + 0.3);
  assert.ok(w.strikes.find((x) => x.a === a && x.shove === CHARGE.shove), 'the blow after');
});

test('a stagger stops a charge; a plain trojan never charges', () => {
  const w = world();
  const a = w.ai.spawnEnemy('trojanLord', 0, -7);
  for (let i = 0; i < 90 && a.charge === 0; i++) w.step(DT);
  assert.equal(a.charge, 1);
  a.takeHit({ kind: 'bash', damage: 1, power: 0.5, dir: { x: 0, z: -1 }, stagger: 1 });
  assert.equal(a.state, 'stagger');
  assert.equal(a.charge, 0);
  w.step(1.2);
  assert.equal(w.strikes.filter((s) => s.shove > 0).length, 0);
  const w2 = world();
  w2.ai.spawnEnemy('trojan', 0, -7);
  w2.step(6);
  assert.ok(w2.windups.every((e) => e.kind === undefined));
});

// ---- 5. championPhases in the story --------------------------------------------------------------

/** The real story with stand-ins: every foe spawns dead except the named champions. */
function storyRun(champions) {
  const events = new EventBus();
  const fx = [];
  const player = {
    pos: new THREE.Vector3(), yaw: 0, rage: 0, alive: true,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    boonOffer: null, setLoadout() {}, pickBoon() { this.boonOffer = null; return true; },
  };
  const named = {};
  const ai = {
    spawnEnemy: (kind, x, z, opts = {}) => {
      const live = champions.includes(opts.name);
      const a = { kind, alive: live, team: 'persian', role: 'melee', hp: live ? 100 : 0, maxHp: 100, pos: new THREE.Vector3(x, 0, z), stats: ENEMIES[kind] };
      if (live) named[opts.name] = a;
      return a;
    },
    spawnAlly: (x) => ({ alive: true, team: 'greek', role: 'ally', pos: new THREE.Vector3(x, 0, 0) }),
    spawnNpc: (kind, x, z) => ({ kind, alive: true, team: 'neutral', role: 'npc', pos: new THREE.Vector3(x, 0, z) }),
    ensureAllies() {}, playClip() {},
  };
  const ctx = { events, player, actors: [], ai, rng: createRng(7), world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  events.on('storyFx', (e) => fx.push(e));
  events.on('respite', () => { player.boonOffer = ['a', 'b', 'c']; });
  const story = createStory(ctx);
  const until = (pred, max = 600) => {
    for (let t = 0; !pred() && t < max; t += DT) story.update(DT);
    assert.ok(pred(), `within ${max} s`);
  };
  const step = (s) => { for (let i = 0, n = Math.round(s / DT); i < n; i++) story.update(DT); };
  return { story, fx, named, until, step };
}

test('Achilles Returns: Aeneas is lifted away below 45% and Hector below 80%, as before', () => {
  const r = storyRun(['Aeneas', 'Hector']);
  r.story.start(CHAPTERS.findIndex((c) => c.id === 'returns') + 1);
  r.until(() => r.named.Aeneas && r.named.Aeneas.boss === true);
  const aen = r.named.Aeneas;
  assert.equal(aen.maxHp, 180, 'Aeneas has 1.8 times a lord\'s health');
  assert.deepEqual(aen.bossPhases, [0.45]);
  aen.hp = aen.maxHp * 0.46;
  r.step(2);
  assert.ok(aen.alive && !aen.removeMe, 'still fighting at 46%');
  aen.hp = aen.maxHp * 0.44;
  r.step(0.2);
  assert.ok(!aen.alive && aen.removeMe, 'gone at 44%');
  const mist = r.fx.filter((e) => e.kind === 'mist');
  assert.equal(mist.length, 1);
  assert.deepEqual(mist[0].at, [aen.pos.x, 1.2, aen.pos.z]);
  // Hector, after Polydorus
  r.until(() => r.named.Hector && r.named.Hector.boss === true);
  const hec = r.named.Hector;
  assert.deepEqual(hec.bossPhases, [0.8]);
  hec.hp = 81;
  r.step(2);
  assert.ok(hec.alive, 'still fighting at 81%');
  hec.hp = 79;
  r.step(0.2);
  assert.ok(!hec.alive && hec.removeMe, 'snatched away at 79%');
  assert.equal(r.fx.filter((e) => e.kind === 'mist').length, 2);
  r.until(() => r.story.state === 'done');
});

test('Achilles Returns: Aeneas goes after 45 s even unhurt (the old time limit)', () => {
  const r = storyRun(['Aeneas']);
  r.story.start(CHAPTERS.findIndex((c) => c.id === 'returns') + 1);
  r.until(() => r.named.Aeneas && r.named.Aeneas.boss === true);
  const aen = r.named.Aeneas;
  r.step(44);
  assert.ok(aen.alive);
  r.step(1.5);
  assert.ok(!aen.alive && aen.removeMe);
});
