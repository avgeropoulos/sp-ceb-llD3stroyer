// The Duel (Books III-IV, game/story.js scripts.duel): its place in the war, old saves, its data, and
// the script from the oath to the end of the battle: Paris' spear on the shield, the throw, the
// crest, the mist, Pandarus' arrow (never the death of him), and "Fight again" from the truce.
// node --test iliad/tests/unit/chapter-duel.test.mjs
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
const { CHAPTERS, LEGS, LINES, chapterNumber, progressChapter, progressRecord } = await import(GAME + 'game/chapters.js');
const { createStory } = await import(GAME + 'game/story.js');
const { evalRun } = await import(GAME + 'game/trials.js');
const { ENEMIES } = await import(GAME + 'game/rules.js');
const { difficultyTakenMul } = await import(GAME + 'game/player.js');
const { KINDS, variantFor } = await import(GAME + 'gfx/characters/kinds.js');
const { CLOTH_TILES } = await import(GAME + 'gfx/characters/atlas.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');

const N = chapterNumber('duel');

test('the Duel comes after Thersites and before Diomedes and the Farewell, with its own leg of the map', () => {
  const ids = CHAPTERS.map((c) => c.id);
  assert.equal(ids[N - 2], 'thersites');
  assert.equal(ids[N], 'diomedes');
  assert.equal(ids[N + 1], 'farewell');
  const to = LEGS.map((l) => l.to);
  assert.deepEqual(to, [...ids, 'home']);
  const oaths = LEGS[to.indexOf('duel')];
  const fires = LEGS[to.indexOf('farewell')];
  assert.ok(oaths.lines.length >= 3 && fires.lines.length >= 3);
  assert.equal(oaths.lines.filter((k) => fires.lines.includes(k)).length, 0, 'no line told twice');
  for (const k of [...oaths.lines, ...fires.lines]) assert.ok(LINES[k].cite, `${k}: cite`);
});

test('a save from before the Duel resumes at the same chapter by its id', () => {
  assert.equal(progressChapter({ chapter: 3, id: 'dolon', done: false }), chapterNumber('dolon'));
  assert.equal(progressChapter({ chapter: 9, id: 'games', done: true }), chapterNumber('games') + 1, 'the last chapter then; the next one is open');
  assert.deepEqual(progressRecord(N), { chapter: N, id: 'duel', done: false });
});

test('Paris has a body of his own (the leopard skin) and stats; he is no champion to be feared', () => {
  assert.ok(KINDS.paris && ENEMIES.paris);
  assert.equal(variantFor('paris', {}, 1).key, 'hero:paris:dory');
  assert.ok(CLOTH_TILES.includes('leopard'));
  assert.ok(ENEMIES.paris.hp < ENEMIES.hector.hp && !ENEMIES.paris.heavy);
});

test('the trials: the shield and the throw', () => {
  const run = (stats) => evalRun('duel', { won: true, time: 300, hpLost: 5, retries: 0, stats }).stars;
  assert.deepEqual(run({ spearCaught: 1, parisSpeared: 1 }), [true, true, true]);
  assert.deepEqual(run({ spearCaught: 0, parisSpeared: 1 }), [true, false, true]);
  assert.deepEqual(run({}), [true, false, false], 'resumed at the truce: neither was played');
});

/** The story with stand-in actors that live until the test kills them. */
function rig({ difficulty = 'hero' } = {}) {
  const mul = difficultyTakenMul(difficulty);
  const events = new EventBus();
  const actors = [];
  const said = [];
  const starts = [];
  const loadouts = [];
  const player = {
    pos: new THREE.Vector3(), yaw: 0, rage: 0, alive: true, hp: 100, maxHp: 100, shieldRaise: 0, weapon: 'spear', hasSpearInHand: true, moveLocked: false,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    setLoadout(l, quiet) {
      loadouts.push({ ...l, quiet: !!quiet });
      this.weapon = l.weapon;
      this.hasSpearInHand = l.weapon === 'spear';
    },
    damage(n, info) {
      this.hp -= n * mul;
      events.emit('playerHurt', { damage: n * mul, kind: info.kind });
    },
  };
  const make = (kind, x, z, team, role, o = {}) => {
    const hp = ENEMIES[kind].hp;
    const a = { kind, name: o.name || '', alive: true, team, role, state: 'advance', hp, maxHp: hp, pos: new THREE.Vector3(x, 0, z), homeX: x, homeZ: z };
    actors.push(a);
    return a;
  };
  const ai = {
    spawnEnemy: (k, x, z, o) => make(k, x, z, 'persian', k === 'trojanArcher' ? 'archer' : 'melee', o),
    spawnNpc: (k, x, z, o) => make(k, x, z, o.team, 'npc', o),
    spawnAlly: (x, o) => make(o.kind, x, 0, 'greek', 'ally', o),
    ensureAllies() {},
    playClip() {},
  };
  const shots = [];
  const combat = {
    shootArrow(from, target, projectile) {
      const s = { from, projectile, alive: false, damage: 8 };
      shots.push(s);
      events.emit('arrowHit', { target: player.sidestep ? null : player.shieldRaise >= 0.4 ? 'shield' : 'player' });
      return s;
    },
  };
  const ctx = { events, player, settings: { difficulty }, actors, ai, combat, rng: createRng(7), world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  events.on('chapterStart', (e) => starts.push(e));
  events.on('voice', (e) => said.push(e.key));
  const story = createStory(ctx);
  const DT = 1 / 30;
  const obj = () => (story.objective ? story.objective.text : '');
  const until = (pred, max = 90, each = null) => {
    for (let t = 0; !pred() && t < max; t += DT) {
      if (each) each();
      story.update(DT);
    }
    assert.ok(pred(), `within ${max} s (objective: "${obj()}")`);
  };
  const find = (name) => actors.find((a) => a.name === name);
  return { story, player, events, actors, said, starts, loadouts, shots, obj, until, find };
}

/** Plays from the start to the mist. */
function toTheMist(r, { shield = true, hit = true } = {}) {
  r.story.start(N);
  r.until(() => /Walk out/.test(r.obj()));
  const paris = r.find('Paris');
  assert.equal(paris.team, 'neutral', 'nobody fights him during the oath');
  r.player.pos.set(0.6, 0, -7.5);
  r.until(() => /Raise your shield/.test(r.obj()));
  r.player.shieldRaise = shield ? 1 : 0;
  r.until(() => /Throw your spear/.test(r.obj()));
  assert.equal(r.shots[0].projectile, 'spear');
  r.player.shieldRaise = 0;
  const projectile = { byPlayer: true };
  r.events.emit('spearThrown', { projectile });
  if (hit) {
    paris.hp = 1; // a throw strong enough to end it
    r.events.emit('spearImpact', { projectile, target: paris });
  }
  r.until(() => /Fight Paris/.test(r.obj()));
  assert.equal(paris.team, 'persian');
  assert.equal(paris.role, 'melee');
  return paris;
}

test('the duel: the spear on the shield, the throw, the crest, and the mist', () => {
  const r = rig();
  const paris = toTheMist(r);
  assert.equal(r.story.stats.spearCaught, 1);
  assert.equal(r.story.stats.parisSpeared, 1);
  assert.equal(paris.hp, paris.maxHp * 0.7, 'the throw wounds him but does not end it');
  assert.equal(paris.protected, true);
  paris.hp = paris.maxHp * 0.29;
  r.events.emit('swing', {}); // the blow that breaks the blade
  r.until(() => /Seize his crest/.test(r.obj()));
  assert.equal(r.player.weapon, 'fists');
  assert.equal(paris.role, 'npc', 'he fights no more');
  r.player.pos.set(paris.pos.x, 0, paris.pos.z + 1.5);
  for (let i = 0; i < 90; i++) r.story.update(1 / 30);
  assert.ok(/Seize his crest/.test(r.obj()), 'the blow that broke the blade does not seize him');
  const z0 = r.player.pos.z;
  r.events.emit('swing', {});
  r.until(() => r.player.moveLocked);
  assert.equal(paris.team, 'neutral');
  r.until(() => !paris.alive, 30);
  assert.ok(r.player.pos.z > z0 + 3, 'dragged toward the Achaeans');
  assert.ok(Math.hypot(paris.pos.x - r.player.pos.x, paris.pos.z - r.player.pos.z) < 1.7, 'held before him');
  assert.equal(r.player.moveLocked, false);
  r.until(() => r.said.includes('agamemnonWins'));
});

test('a dodged spear and a missed throw cost the laurels, not the chapter; he may also just wait', () => {
  const r = rig();
  const paris = toTheMist(r, { shield: false, hit: false });
  assert.equal(r.story.stats.spearCaught, 0);
  assert.equal(r.story.stats.parisSpeared, 0);
  assert.ok(!r.said.includes('parisSpear') && !r.said.includes('parisSwerves'), 'no line tells what did not happen');
  assert.equal(paris.hp, paris.maxHp);
  const q = rig();
  q.story.start(N);
  q.until(() => q.find('Paris'));
  q.player.pos.set(0.6, 0, -7.5);
  q.until(() => /Fight Paris/.test(q.obj()), 120);
});

/** Plays up to "Raise your shield"; before(r) runs on the walk out. */
function toTheShield(r, before = () => {}) {
  r.story.start(N);
  r.until(() => /Walk out/.test(r.obj()));
  before(r);
  r.player.pos.set(0.6, 0, -7.5);
  r.until(() => /Raise your shield/.test(r.obj()));
  return r.find('Paris');
}

/** His only spear leaves his hand, as player.js leaves him: sword drawn, none left. */
function throwOnly(r) {
  const projectile = { byPlayer: true };
  r.player.hasSpearInHand = false;
  r.player.weapon = 'sword';
  r.events.emit('spearThrown', { projectile });
  return projectile;
}

test('a spear thrown on the walk out, or wide before Paris throws, is given back for the throw', () => {
  for (const when of ['walk', 'shield']) {
    const r = rig();
    const paris = toTheShield(r, when === 'walk' ? throwOnly : undefined);
    if (when === 'shield') throwOnly(r);
    r.until(() => /Throw your spear/.test(r.obj()));
    assert.ok(r.player.weapon === 'spear' && r.player.hasSpearInHand, when);
    for (let i = 0; i < 90; i++) r.story.update(1 / 30);
    assert.ok(/Throw your spear/.test(r.obj()), 'the early throw does not stand for this one');
    const projectile = throwOnly(r);
    paris.hp = 150;
    r.events.emit('spearImpact', { projectile, target: paris });
    r.until(() => /Fight Paris/.test(r.obj()));
    assert.equal(r.story.stats.parisSpeared, 1);
    assert.equal(paris.hp, paris.maxHp * 0.7);
  }
});

test('a spear that strikes Paris before it is asked for counts, and cannot end it', () => {
  const r = rig();
  const paris = toTheShield(r);
  const projectile = throwOnly(r);
  paris.hp = 1;
  r.events.emit('spearImpact', { projectile, target: paris });
  assert.equal(r.story.stats.parisSpeared, 1);
  assert.equal(paris.hp, paris.maxHp * 0.7);
  const seen = new Set();
  r.until(() => /Fight Paris/.test(r.obj()), 90, () => seen.add(r.obj()));
  assert.ok(!seen.has('Throw your spear'), 'not asked for again');
  r.until(() => r.said.includes('parisSwerves'), 5);
});

test('a blow before the throw does not skip it, and a throw never heals Paris', () => {
  const r = rig();
  const paris = toTheShield(r);
  paris.hp = paris.maxHp * 0.5;
  r.until(() => /Throw your spear/.test(r.obj()));
  for (let i = 0; i < 30; i++) r.story.update(1 / 30);
  assert.ok(/Throw your spear/.test(r.obj()));
  const a = throwOnly(r);
  paris.hp = 1;
  r.events.emit('spearImpact', { projectile: a, target: paris });
  assert.equal(paris.hp, paris.maxHp * 0.5);
  r.until(() => /Fight Paris/.test(r.obj()));
  const b = throwOnly(r);
  paris.hp = paris.maxHp * 0.35;
  r.events.emit('spearImpact', { projectile: b, target: paris });
  assert.equal(paris.hp, paris.maxHp * 0.35, 'in the fight a throw does its full harm');
});

test('only Paris\' own spear wins the shield laurel', () => {
  const r = rig();
  r.player.sidestep = true;
  toTheShield(r);
  r.until(() => /Throw your spear/.test(r.obj()));
  assert.equal(r.story.stats.spearCaught, 0);
  r.events.emit('arrowHit', { target: 'shield' }); // Pandarus' arrow, or an archer's
  assert.equal(r.story.stats.spearCaught, 0);
});

test('Pandarus\' arrow takes three tenths at most, on every difficulty', () => {
  for (const [difficulty, left] of [['story', 85], ['hero', 70], ['legend', 70]]) {
    const r = rig({ difficulty });
    r.story._S.checkpoint = { index: N - 1, part: 'truce' };
    r.story.start(N, { retry: true });
    r.until(() => r.player.hp < 100);
    assert.ok(Math.abs(r.player.hp - left) < 1e-9, `${difficulty}: ${r.player.hp}`);
  }
});

test('"Fight again" from the truce: the arrow cannot kill, and the battle ends the chapter', () => {
  const r = rig({ difficulty: 'legend' });
  toTheMist(r);
  const paris = r.find('Paris');
  paris.hp = 50;
  r.until(() => /Seize his crest/.test(r.obj()));
  r.player.pos.copy(paris.pos);
  r.until(() => !paris.alive, 60, () => r.events.emit('swing', {}));
  r.until(() => r.said.includes('pandarusTempted'), 60);
  r.player.alive = false;
  r.events.emit('playerDeath', {});
  r.player.alive = true;
  r.until(() => r.story.state === 'over', 30);

  r.actors.length = 0;
  r.said.length = 0;
  r.shots.length = 0;
  r.player.hp = 2;
  r.story.start(N, { retry: true });
  assert.equal(r.starts[1].resume, 'truce');
  assert.equal(r.starts[1].place, 'coastBattle');
  // the laurels won before the checkpoint come back with the resume
  assert.equal(r.story._S.stats.spearCaught, 1);
  assert.equal(r.story._S.stats.parisSpeared, 1);
  r.until(() => r.shots.length > 0);
  assert.ok(!r.find('Paris') && !r.said.includes('hectorTerms'), 'the duel is not fought again');
  assert.equal(r.shots[0].from.name, 'Pandarus');
  assert.deepEqual([r.loadouts.at(-1).spears, r.loadouts.at(-1).sword, r.loadouts.at(-1).weapon], [2, true, 'spear']);
  r.until(() => r.player.hp < 2);
  assert.ok(r.player.hp > 0, 'the arrow never kills');
  assert.equal(r.story._S.hpLost, 0, 'and does not count against Untouched');
  assert.equal(r.player.moveLocked, false);
  // two ranks: each comes on only when the one before it is down
  const foes = () => r.actors.filter((a) => a.alive && a.team === 'persian');
  r.until(() => foes().length > 0);
  assert.equal(foes().length, 4);
  for (const a of foes()) a.alive = false;
  r.until(() => /Scamandrius/.test(r.obj()));
  assert.deepEqual(foes().map((a) => a.kind).sort(), ['trojan', 'trojan', 'trojan', 'trojanArcher', 'trojanArcher', 'trojanLord']);
  for (const a of foes()) if (a.kind !== 'trojanArcher') a.alive = false;
  r.until(() => /archers/.test(r.obj()));
  for (const a of foes()) a.alive = false;
  r.until(() => r.story.state === 'complete');
  assert.ok(r.said.includes('duelEnd'));
  assert.ok(r.find('Agamemnon').protected);
});

test('a wound still bleeding does not answer "Throw your spear"; a fresh blow does', () => {
  const r = rig();
  const paris = toTheShield(r);
  r.until(() => /Throw your spear/.test(r.obj()));
  // three ticks of an earlier cut's bleed
  for (let i = 0; i < 3; i++) {
    paris.hp -= 3;
    r.events.emit('hit', { target: paris, byPlayer: true, kind: 'bleed', damage: 3, guarded: false });
    for (let k = 0; k < 15; k++) r.story.update(1 / 30);
  }
  assert.ok(/Throw your spear/.test(r.obj()), 'the bleed did not skip the throw');
  r.events.emit('hit', { target: paris, byPlayer: true, kind: 'slash', damage: 20, guarded: false });
  r.until(() => /Fight Paris/.test(r.obj()), 5);
});

test('leaving a chapter gives back the default arms without a draw sound', () => {
  const r = rig();
  r.story.start(N);
  r.story.stop();
  assert.equal(r.loadouts.at(-1).quiet, true);
});
