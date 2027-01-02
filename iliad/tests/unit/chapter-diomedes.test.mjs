// Diomedes (Book V, game/story.js scripts.diomedes): its place in the war, old saves, its data, the
// rule that only an opening wounds a god (ai.js woundOpens, actor.woundGate), and the script from the
// mist to the dark cloud: Pandarus' arrow, Athena, Aeneas and Aphrodite, the retreat with his face
// to the foe, the three wounds of Ares, and "Fight again" from the checkpoint.
// node --test iliad/tests/unit/chapter-diomedes.test.mjs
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
const { CHAPTERS, LEGS, LINES, END_CARDS, REWARDS, HEROES, chapterNumber, progressChapter, progressRecord } = await import(GAME + 'game/chapters.js');
const { createStory } = await import(GAME + 'game/story.js');
const { evalRun, TRIALS, PAR } = await import(GAME + 'game/trials.js');
const { ENEMIES } = await import(GAME + 'game/rules.js');
const { createAI, woundOpens } = await import(GAME + 'game/ai.js');
const { difficultyTakenMul } = await import(GAME + 'game/player.js');
const { KINDS, HERO_LOOKS, variantFor, baseKind } = await import(GAME + 'gfx/characters/kinds.js');
const { clipFor } = await import(GAME + 'game/voiceclips.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');

const N = chapterNumber('diomedes');
const DT = 1 / 30;
const SAID = ['dioOpen', 'pandarusShot', 'pandarusBoast', 'dioPrays', 'athenaMist', 'athenaWarn', 'dioLion', 'pandarusFalls', 'aeneasStands', 'dioStone',
  'aphroditeShields', 'dioAphrodite', 'aphroditeWound', 'apolloWarns', 'aresComes', 'dioGiveGround', 'athenaReins', 'athenaCap', 'athenaStrike', 'aresWound', 'aresRises'];

test('Diomedes comes after the Duel and before the Farewell, with its own leg of the map', () => {
  const ids = CHAPTERS.map((c) => c.id);
  assert.equal(ids[N - 2], 'duel');
  assert.equal(ids[N], 'farewell');
  const c = CHAPTERS[N - 1];
  assert.deepEqual([c.hero, c.tier, c.combat, c.scene.sets[0], c.scene.time], ['diomedes', 2, true, 'plain', 'noon']);
  assert.ok(HEROES.diomedes && HERO_LOOKS.diomedes, 'he is a hero the player can be');
  assert.deepEqual(Object.keys(c.checkpoints), ['ares']);
  assert.deepEqual(c.checkpoints.ares.scene, c.scene);
  const to = LEGS.map((l) => l.to);
  assert.deepEqual(to, [...ids, 'home']);
  const joined = LEGS[to.indexOf('diomedes')];
  const walls = LEGS[to.indexOf('farewell')];
  assert.ok(joined.lines.length >= 2 && walls.lines.length >= 3);
  assert.equal(joined.lines.filter((k) => walls.lines.includes(k)).length, 0, 'no line told twice');
  for (const k of [...joined.lines, ...walls.lines]) assert.ok(LINES[k] && LINES[k].cite, `${k}: cite`);
  assert.ok(!LINES.diomedes, 'the map no longer only tells what is now played');
  assert.match(END_CARDS.diomedes.cite, /^Iliad 5\./);
  assert.ok(!REWARDS.diomedes, 'no gear: nothing changes in the chapters after it');
});

test('every line of the chapter is Book V, cited, and has its recorded clip', () => {
  for (const k of SAID) {
    const l = LINES[k];
    assert.ok(l, k);
    assert.match(l.cite, /^5\.\d+/, `${k}: cite ${l.cite}`);
    assert.ok(clipFor(k), `${k}: clip`);
  }
  assert.deepEqual([...new Set(SAID.map((k) => LINES[k].speaker))].sort(), ['Apollo', 'Athena', 'Diomedes', 'Narrator', 'Pandarus']);
});

test('a save from before this chapter resumes at the same chapter by its id', () => {
  // the Farewell was chapter 4 and is now 5; the Night Raid was 5 and is now 6
  assert.equal(progressChapter({ chapter: 4, id: 'farewell', done: false }), chapterNumber('farewell'));
  assert.equal(chapterNumber('farewell'), N + 1);
  assert.equal(progressChapter({ chapter: 5, id: 'dolon', done: false }), chapterNumber('dolon'));
  assert.equal(progressChapter({ chapter: 3, id: 'duel', done: false }), N - 1, 'still at the Duel: Diomedes comes next');
  assert.equal(progressChapter({ chapter: 12, id: 'priam', done: true }), CHAPTERS.length, 'a finished war stays finished');
  assert.equal(progressChapter({ chapter: 2, id: 'thersites', done: false }), 2, 'the chapters before it keep their numbers');
  assert.deepEqual(progressRecord(N), { chapter: N, id: 'diomedes', done: false });
});

test('Ares and Aphrodite have bodies and stats; Ares is a champion', () => {
  for (const k of ['ares', 'aphrodite']) assert.ok(KINDS[k] && ENEMIES[k], k);
  assert.equal(variantFor('ares', {}, 1).key, 'hero:ares:dory');
  assert.equal(variantFor('aphrodite', {}, 1).key, 'aphrodite');
  assert.ok(KINDS.ares.height > KINDS.ajax.height, 'a god stands over the tallest man');
  assert.equal(baseKind('ares'), 'captain');
  const a = ENEMIES.ares;
  assert.ok(a.boss && a.heavy && a.charge && a.unblockableEvery > 0);
  assert.ok(a.bashStagger >= 0.8, 'a bash opens him long enough for a blow');
  assert.equal(KINDS.aphrodite.weapon, null);
});

test('the trials: the retreat and the parry; a par time', () => {
  const run = (stats) => evalRun('diomedes', { won: true, time: 300, hpLost: 5, retries: 0, stats }).stars;
  assert.deepEqual(run({ backTurned: 0, aresParries: 2 }), [true, true, true]);
  assert.deepEqual(run({ backTurned: 1, aresParries: 0 }), [true, false, false]);
  assert.deepEqual(run({ backTurned: 0, aresParries: 0 }), [true, true, false]);
  assert.equal(TRIALS.diomedes.length, 3);
  assert.ok(PAR.diomedes > 0);
});

// ---- only an opening wounds a god ---------------------------------------------------------------

const blow = (o) => ({ kind: 'slash', power: 0.6, byPlayer: true, ignoreGuard: false, critical: false, ...o });

test('woundOpens: the overhead cut, the hard thrust, a critical blow, or any blow while he reels', () => {
  assert.equal(woundOpens(blow(), false), false, 'a plain cut finds no opening');
  assert.equal(woundOpens(blow({ kind: 'thrust', power: 0.8 }), false), false);
  assert.equal(woundOpens(blow({ ignoreGuard: true }), false), true, 'combat.js sets ignoreGuard for the D cut, a thrust past 0.8, a guard-breaking combo, a thrown spear');
  assert.equal(woundOpens(blow({ critical: true }), false), true);
  assert.equal(woundOpens(blow(), true), true, 'staggered by a perfect block or a bash, or floored');
  // what never wounds
  assert.equal(woundOpens(blow({ kind: 'bash', ignoreGuard: true }), true), false, 'the bash opens the way; it is no wound');
  assert.equal(woundOpens(blow({ kind: 'bleed' }), true), false);
  assert.equal(woundOpens(blow({ kind: 'parry', ignoreGuard: true }), false), false);
  assert.equal(woundOpens(blow({ byPlayer: false, ignoreGuard: true }), true), false, 'no ally or scripted blow');
  assert.equal(woundOpens(null, true), false);
  // gate 2: shut
  assert.equal(woundOpens(blow({ ignoreGuard: true, critical: true }), true, 2), false);
  // gate 3: on his guard against the blows that pass it; only a reeling god is wounded
  assert.equal(woundOpens(blow({ ignoreGuard: true, critical: true }), false, 3), false);
  assert.equal(woundOpens(blow(), true, 3), true);
  assert.equal(woundOpens(blow({ kind: 'bash' }), true, 3), false);
});

/** createAI with a stub player far away, as enemy-variety.test.mjs builds it. */
function world() {
  const events = new EventBus();
  const ctx = {
    events, rng: createRng(5), scene: new THREE.Scene(), actors: [], mode: 'battle', quality: 'low', time: { gnow: 0 }, settings: { control: 'touch' },
    waves: { day: 1, dayWave: 0 }, input: { shieldHeld: false, shieldPressedAt: -10 },
    player: { pos: new THREE.Vector3(0, 0, 50), yaw: 0, alive: true, hp: 100, maxHp: 100, shieldRaise: 0 },
    combat: { actorStrike: () => 'hit', shootArrow() {} },
  };
  return { ctx, ai: createAI(ctx) };
}

test('takeHit: with the gate, a plain blow is turned and does no harm; an opening wounds; the flank is no opening', () => {
  const w = world();
  const a = w.ai.spawnEnemy('ares', 0, 0, { facing: 0 });
  a.woundGate = 1;
  a.protected = true;
  const front = { x: 0, z: -1 };
  let r = a.takeHit(blow({ damage: 40, dir: front }));
  assert.deepEqual([r.damage, r.guarded, a.hp], [0, true, a.maxHp]);
  // a turned blow does not move him either: no combo's shove, no stagger of the rage
  r = a.takeHit(blow({ damage: 40, dir: front, stagger: 0.9, knockback: 1.5, knockdown: true }));
  assert.deepEqual([r.guarded, a.state === 'stagger' || a.state === 'knockdown', a.kbx, a.kbz], [true, false, 0, 0]);
  r = a.takeHit(blow({ damage: 40, dir: { x: 0, z: 1 } }));
  assert.deepEqual([r.damage, r.guarded, a.hp], [0, true, a.maxHp], 'a god has no blind side');
  r = a.takeHit(blow({ damage: 40, dir: front, ignoreGuard: true, stagger: 0.9, knockback: 1.5 }));
  assert.deepEqual([r.damage, r.guarded], [40, false]);
  assert.equal(a.hp, a.maxHp - 40);
  assert.ok(a.state !== 'stagger' && a.kbx === 0 && a.kbz === 0, 'a wound does not make him reel: only the bash and the perfect block do');
  // the bash: no wound, but he reels, and then a plain cut lands
  r = a.takeHit(blow({ kind: 'bash', damage: 8, dir: front, ignoreGuard: true, stagger: 0.9 }));
  assert.deepEqual([r.damage, r.guarded, a.state], [0, false, 'stagger'], 'not "guarded": the bash did what it is for');
  r = a.takeHit(blow({ damage: 30, dir: front }));
  assert.deepEqual([r.damage, r.guarded], [30, false]);
  // the perfect block's own stagger (combat.js actorStrike: kind 'parry', no damage) opens him too
  const b = w.ai.spawnEnemy('ares', 3, 0, { facing: 0 });
  b.woundGate = 1;
  b.takeHit(blow({ kind: 'parry', damage: 0, dir: front, ignoreGuard: true, stagger: 1.4 }));
  assert.equal(b.state, 'stagger');
  assert.equal(b.takeHit(blow({ damage: 30, dir: front })).damage, 30);
  // on his guard (3): the blow that passes a guard is turned now; he must be made to reel
  const g = w.ai.spawnEnemy('ares', 6, 0, { facing: 0 });
  g.woundGate = 3;
  r = g.takeHit(blow({ damage: 30, dir: front, ignoreGuard: true }));
  assert.deepEqual([r.damage, r.guarded], [0, true]);
  g.takeHit(blow({ kind: 'bash', damage: 8, dir: front, ignoreGuard: true, stagger: 0.9 }));
  assert.equal(g.takeHit(blow({ damage: 30, dir: front })).damage, 30);
  // shut: nothing wounds
  b.woundGate = 2;
  r = b.takeHit(blow({ damage: 30, dir: front, ignoreGuard: true, critical: true }));
  assert.deepEqual([r.damage, r.guarded], [0, true]);
  // protected: the last blow leaves him standing
  a.takeHit(blow({ damage: 1e6, dir: front, ignoreGuard: true }));
  assert.ok(a.alive && a.hp === 1);
});

test('the gate is inert unless a chapter sets it: every other foe takes blows as before', () => {
  const w = world();
  for (const kind of ['trojan', 'trojanLord', 'hector', 'ares']) {
    const a = w.ai.spawnEnemy(kind, 0, 0, { facing: 0 });
    assert.equal(a.woundGate, 0, kind);
    a.blockChance = 0;
    const r = a.takeHit(blow({ damage: 12, dir: { x: 0, z: 1 } })); // from behind: no guard roll
    assert.deepEqual([r.damage, r.guarded], [12, false], kind);
    a.alive = false;
  }
});

// ---- the script ---------------------------------------------------------------------------------

/** The story with stand-in actors that live until the test kills them. */
function rig({ difficulty = 'hero', scene = null } = {}) {
  const mul = difficultyTakenMul(difficulty);
  const events = new EventBus();
  const actors = [];
  const said = [];
  const starts = [];
  const loadouts = [];
  const fx = [];
  const pushes = [];
  const player = {
    pos: new THREE.Vector3(), yaw: 0, pitch: 0, rage: 0, alive: true, hp: 100, maxHp: 100, shieldRaise: 0, weapon: 'spear', hasSpearInHand: true, moveLocked: false,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    setLoadout(l, quiet) {
      loadouts.push({ ...l, quiet: !!quiet });
    },
    damage(n, info) {
      this.hp -= n * mul;
      events.emit('playerHurt', { damage: n * mul, kind: info.kind });
    },
    heal(n) {
      this.hp = Math.min(this.maxHp, this.hp + n);
    },
    push(x, z, m) {
      pushes.push(m);
    },
  };
  const make = (kind, x, z, team, role, o = {}) => {
    const hp = ENEMIES[kind].hp;
    const a = { kind, name: o.name || '', alive: true, team, role, state: 'advance', hp, maxHp: hp, stats: ENEMIES[kind], speedMul: 1, woundGate: 0, height: 1.8, pos: new THREE.Vector3(x, 0, z), homeX: x, homeZ: z };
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
    shootArrow(from) {
      const s = { from, alive: false, damage: 9 };
      shots.push(s);
      return s;
    },
  };
  const ctx = { events, player, settings: { difficulty }, actors, ai, combat, scene, rng: createRng(7), world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  events.on('chapterStart', (e) => starts.push(e));
  events.on('voice', (e) => said.push(e.key));
  events.on('storyFx', (e) => fx.push(e.kind));
  const story = createStory(ctx);
  const obj = () => (story.objective ? story.objective.text : '');
  const sub = () => (story.objective ? story.objective.sub : '');
  const until = (pred, max = 120, each = null) => {
    for (let t = 0; !pred() && t < max; t += DT) {
      if (each) each();
      story.update(DT);
    }
    assert.ok(pred(), `within ${max} s (objective: "${obj()}")`);
  };
  const wait = (s) => {
    for (let t = 0; t < s; t += DT) story.update(DT);
  };
  const find = (name) => actors.find((a) => a.name === name && a.alive);
  const foes = () => actors.filter((a) => a.alive && a.team === 'persian' && a.role !== 'npc');
  const hit = (target, o = {}) => events.emit('hit', { target, byPlayer: true, kind: 'slash', damage: 40, guarded: false, ...o });
  return { story, player, events, actors, said, starts, loadouts, shots, fx, pushes, obj, sub, until, wait, find, foes, hit, ctx };
}

/** Plays from the start to "Strike the goddess". */
function toTheGoddess(r) {
  r.story.start(N);
  r.until(() => /Break the Trojan front/.test(r.obj()));
  assert.equal(r.foes().length, 4);
  assert.equal(r.actors.filter((a) => a.team === 'greek').length, 4, 'the Achaeans at his back');
  for (const a of r.foes()) a.alive = false;
  // Pandarus' arrow
  r.until(() => r.player.moveLocked, 5);
  assert.equal(r.shots.length, 0, 'held before it flies');
  r.until(() => r.shots.length === 1);
  assert.equal(r.shots[0].from.name, 'Pandarus');
  assert.equal(r.shots[0].damage, 0, 'the scripted wound does the harm, not the shaft');
  r.until(() => r.player.hp < 100, 5);
  assert.ok(Math.abs(r.player.hp - 70) < 1e-9);
  assert.equal(r.story._S.hpLost, 0, 'it cannot be turned, so it does not count against Untouched');
  assert.equal(r.player.moveLocked, false);
  assert.equal(r.find('Pandarus').team, 'neutral', 'nobody can strike him before his time');
  // Athena: healed, his fury full, the mist lifted
  r.until(() => r.find('Athena'));
  r.until(() => r.player.hp === 100 && r.player.rage === 1, 5);
  r.until(() => r.fx.includes('unveil'), 30);
  r.until(() => /Kill Pandarus/.test(r.obj()), 30);
  assert.ok(!r.find('Athena'), 'she is gone');
  assert.equal(r.player.moveLocked, false);
  const pan = r.find('Pandarus');
  assert.deepEqual([pan.team, pan.role], ['persian', 'archer']);
  pan.alive = false;
  r.until(() => /Fight Aeneas/.test(r.obj()), 5);
  const aen = r.find('Aeneas');
  assert.equal(aen.protected, true, 'his mother and Apollo will have him');
  assert.deepEqual(aen.bossPhases, [0.5]);
  return aen;
}

test('part one: the arrow, Athena, Pandarus, Aeneas under the stone, and the goddess wounded', () => {
  const r = rig();
  const aen = toTheGoddess(r);
  aen.hp = aen.maxHp * 0.49;
  r.events.emit('swing', {}); // the blow that brought him low
  r.until(() => /Strike the goddess/.test(r.obj()), 10);
  assert.deepEqual([aen.role, aen.team, aen.scripted], ['npc', 'persian', true]);
  const aph = r.find('Aphrodite');
  assert.equal(aph.team, 'neutral');
  assert.ok(Math.hypot(aph.pos.x - aen.pos.x, aph.pos.z - aen.pos.z) < 1.2, 'she stands over her son');
  r.player.pos.set(aph.pos.x, 0, aph.pos.z + 1.5);
  r.wait(3);
  assert.ok(/Strike the goddess/.test(r.obj()), 'the blow that felled Aeneas does not wound her');
  r.events.emit('swing', {});
  r.until(() => r.fx.includes('ichor'), 2);
  r.until(() => !aph.alive && !aen.alive, 30);
  assert.ok(r.fx.includes('mist') && r.fx.includes('cloud'), 'she flees in mist; Apollo takes him in a dark cloud');
  r.until(() => r.said.includes('apolloWarns'), 40);
  // the two men who stood before Pandarus must be driven off before the gods' gift and the checkpoint
  r.until(() => /Drive off the rest/.test(r.obj()), 5);
  for (const a of r.foes()) a.alive = false;
  r.until(() => /Give ground/.test(r.obj()), 60);
  assert.deepEqual(r.story._S.checkpoint.part, 'ares');
});

test('the goddess can be wounded with a thrown spear, but not by one thrown the other way', () => {
  const r = rig();
  const aen = toTheGoddess(r);
  aen.hp = 1;
  r.until(() => /Strike the goddess/.test(r.obj()), 10);
  const aph = r.find('Aphrodite');
  r.player.pos.set(aph.pos.x, 0, aph.pos.z + 10);
  r.player.yaw = Math.PI; // his back to her
  r.events.emit('spearThrown', { projectile: { byPlayer: true } });
  r.wait(2);
  assert.ok(/Strike the goddess/.test(r.obj()));
  r.player.yaw = 0;
  r.events.emit('spearThrown', { projectile: { byPlayer: true } });
  r.until(() => r.fx.includes('ichor'), 2);
});

test('Aeneas cannot be hurried out of the story, and the chapter does not wait for ever on him', () => {
  const r = rig();
  const aen = toTheGoddess(r);
  r.until(() => /Strike the goddess/.test(r.obj()), 90); // nobody touches him: the stone comes anyway
  assert.ok(aen.alive);
});

/** Starts at the checkpoint, as "Fight again" does. */
function atAres(r) {
  r.story._S.checkpoint = { index: N - 1, part: 'ares', stats: {} };
  r.story.start(N, { retry: true });
  r.until(() => /Give ground/.test(r.obj()), 5);
  return r.find('Ares');
}

/** Walks the hero back to the marker, his face to the foe. */
function giveGround(r) {
  const m = r.story.markerPoint();
  r.until(() => /Wound Ares/.test(r.obj()), 60, () => {
    if (r.player.pos.z < m.z) r.player.pos.z += 2.2 * DT;
  });
}

test('"Fight again" starts at Ares: the first part is not played again', () => {
  const r = rig();
  const ares = atAres(r);
  assert.equal(r.starts[0].resume, 'ares');
  assert.equal(r.starts[0].place, 'coastBattle');
  assert.ok(!r.said.includes('dioOpen') && !r.find('Pandarus') && !r.find('Aeneas'));
  assert.deepEqual([r.loadouts.at(-1).spears, r.loadouts.at(-1).weapon], [2, 'spear']);
  assert.equal(r.actors.filter((a) => a.team === 'greek').length, 4, 'his own line is there to fall back to');
  assert.deepEqual([ares.protected, ares.woundGate, ares.team, ares.role], [true, 2, 'persian', 'melee']);
  assert.equal(r.foes().length, 5, 'Ares and four of Hector\'s men');
  assert.equal(r.find('Hector').team, 'neutral');
});

test('the retreat: facing them he may take his time; a back turned is marked and the god comes on', () => {
  const r = rig();
  const ares = atAres(r);
  const m = r.story.markerPoint();
  assert.ok(m.z - r.player.pos.z > 15, 'a fair way back');
  // backing away, face to the foe
  r.until(() => r.player.pos.z > m.z - 8, 30, () => {
    r.player.pos.z += 2.2 * DT;
  });
  assert.equal(r.story.stats.backTurned, 0);
  assert.equal(ares.speedMul, 0.5);
  // standing with his back to them is not yet flight
  r.player.yaw = Math.PI;
  r.wait(2);
  assert.equal(r.story.stats.backTurned, 0);
  // running with his back to them
  r.until(() => r.story.stats.backTurned === 1, 3, () => {
    r.player.pos.z += 4 * DT;
  });
  assert.match(r.sub(), /Do not turn your back/);
  assert.ok(ares.speedMul > 1);
  // he turns again: the warning goes, and Ares slows
  r.player.yaw = 0;
  r.until(() => ares.speedMul === 0.5, 3, () => {
    r.player.pos.z += 1 * DT;
  });
  assert.match(r.sub(), /Keep your face to the foe/);
  giveGround(r);
  assert.equal(r.story.stats.backTurned, 1, 'the laurel is lost, not the chapter');
});

test('he cannot be wounded while he gives ground, nor killed by anything', () => {
  const r = rig();
  const ares = atAres(r);
  assert.equal(woundOpens(blow({ ignoreGuard: true }), true, ares.woundGate), false);
  for (const a of r.foes()) if (a !== ares) a.alive = false; // Hector's men killed early: no soft lock
  r.until(() => r.said.includes('athenaReins'), 60, () => {
    if (r.player.pos.z < r.story.markerPoint()?.z) r.player.pos.z += 2.2 * DT;
  });
  assert.ok(r.find('Athena'), 'she comes to his side');
  assert.equal(ares.role, 'npc', 'he waits while she speaks');
  r.until(() => /Wound Ares/.test(r.obj()), 30);
  assert.equal(ares.woundGate, 1);
  assert.ok(!r.find('Athena'), 'the cap of Hades: she is not seen again');
});

test('the fight: four blows through an opening to a wound, three wounds, and the dark cloud', () => {
  const r = rig();
  const ares = atAres(r);
  giveGround(r);
  assert.deepEqual([ares.team, ares.role, ares.boss], ['persian', 'melee', true]);
  assert.equal(ares.bossPhases.length, 2, 'the boss bar marks the wounds');
  assert.match(r.sub(), /Block late or bash him.*overhead/);
  assert.deepEqual(r.story.objective.progress, [0, 3]);
  // turned blows, a bash, a bleed and a rage stun are no wounds
  r.hit(ares, { guarded: true, damage: 0 });
  r.story.update(DT);
  assert.match(r.sub(), /Turned aside/);
  r.hit(ares, { kind: 'bash', damage: 8 });
  r.hit(ares, { kind: 'bleed', damage: 3 });
  r.hit(ares, { stun: true, damage: 0 });
  r.hit(ares, { byPlayer: false });
  assert.equal(ares.hp, ares.maxHp, 'the bar has not moved');
  // he reels: the cue, and Athena's word, once
  ares.state = 'stagger';
  r.story.update(DT);
  assert.match(r.sub(), /strike now/);
  r.until(() => r.said.includes('athenaStrike'), 30);
  // a flurry inside half a second is one blow
  r.hit(ares);
  r.hit(ares);
  assert.ok(Math.abs(ares.hp - ares.maxHp * (11 / 12)) < 1e-9);
  assert.equal(ares.woundGate, 1, 'a blow on a reeling god does not put him on his guard');
  ares.state = 'engage';
  r.story.update(DT);
  // a blow that passed his guard unaided (the overhead cut): it wounds, and he guards against the like for a while
  r.wait(0.6);
  r.hit(ares);
  assert.ok(Math.abs(ares.hp - ares.maxHp * (10 / 12)) < 1e-9);
  assert.equal(ares.woundGate, 3);
  r.hit(ares, { guarded: true, damage: 0 }); // as ai.js turns the next one
  r.story.update(DT);
  assert.match(r.sub(), /guards against that now/);
  r.until(() => ares.woundGate === 1, 2);
  ares.state = 'stagger'; // the rest of this test strikes him as he reels
  r.story.update(DT);
  const blows = (n) => {
    for (let i = 0; i < n; i++) {
      r.wait(0.6);
      r.hit(ares, { damage: 400 }); // however hard: one blow
    }
  };
  blows(2);
  r.until(() => r.fx.filter((k) => k === 'bellow').length === 1, 1);
  assert.deepEqual(r.story.objective.progress, [1, 3]);
  assert.ok(Math.abs(ares.hp - ares.maxHp * (8 / 12)) < 1e-9);
  // he roars: shut for a moment, the hero thrown back
  assert.equal(ares.woundGate, 2);
  assert.match(r.sub(), /roars/);
  r.until(() => ares.woundGate === 1, 4);
  assert.ok(ares.stats.interval[0] < ENEMIES.ares.interval[0], 'he comes on harder');
  assert.equal(ENEMIES.ares.interval[0], 2.4, 'the kind\'s own stats are not touched');
  // a perfect block, then a blow: the laurel
  r.events.emit('block', { by: 'player', perfect: true, attacker: ares });
  blows(1);
  assert.equal(r.story.stats.aresParries, 1);
  r.wait(2);
  blows(3);
  assert.equal(r.story.stats.aresParries, 1, 'a blow long after the block is not the answer to it');
  r.until(() => r.fx.filter((k) => k === 'bellow').length === 2, 1);
  r.until(() => ares.woundGate === 1, 4);
  assert.equal(ares.stats.unblockableEvery, 3);
  blows(4);
  r.until(() => r.fx.filter((k) => k === 'bellow').length === 3, 1);
  assert.ok(ares.alive && ares.hp >= 1, 'a god does not die');
  assert.equal(ares.role, 'npc');
  r.until(() => r.fx.includes('cloud'), 5);
  assert.ok(ares.alive, 'the cloud gathers about him first');
  r.until(() => !ares.alive, 2);
  r.until(() => r.story.state === 'complete', 60);
  assert.ok(r.said.includes('aresWound') && r.said.includes('aresRises'));
  assert.equal(r.story.stats.backTurned, 0);
});

test('a fall before Ares: "Fight again" comes back to him, with the laurels lost for that run', () => {
  const r = rig();
  const ares = atAres(r);
  giveGround(r);
  r.wait(1);
  r.hit(ares);
  r.player.alive = false;
  r.events.emit('playerDeath', {});
  r.player.alive = true;
  r.until(() => r.story.state === 'over', 30);
  r.actors.length = 0;
  r.story.start(N, { retry: true });
  assert.equal(r.starts.at(-1).resume, 'ares');
  r.until(() => /Give ground/.test(r.obj()), 5);
  const again = r.find('Ares');
  assert.ok(again !== ares && again.hp === again.maxHp && again.woundGate === 2);
  assert.equal(r.story.stats.aresParries, 0);
});

test('leaving the chapter: the haze, the marks of the gods and the held hero are all put back', () => {
  const scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0xb8c4cc, 0.0007);
  const marksIn = () => scene.children.filter((o) => o.name === 'godMark').length;
  const r = rig({ scene });
  r.story.start(N);
  r.until(() => /Break the Trojan front/.test(r.obj()));
  assert.ok(scene.fog.density > 0.005, 'a haze lies on the plain');
  for (const a of r.foes()) a.alive = false;
  r.until(() => r.find('Athena'));
  assert.equal(marksIn(), 0, 'no god is marked before the mist is lifted');
  r.until(() => r.fx.includes('unveil'), 30);
  assert.equal(marksIn(), 1);
  r.wait(2);
  assert.ok(Math.abs(scene.fog.density - 0.0007) < 1e-9, 'the mist is off his eyes');
  r.until(() => /Kill Pandarus/.test(r.obj()), 30);
  r.wait(0.1);
  assert.equal(marksIn(), 0, 'her mark goes with her');
  // left in the haze, and held
  r.story.start(N);
  r.until(() => r.player.moveLocked, 60, () => {
    for (const a of r.foes()) a.alive = false;
  });
  r.story.stop();
  assert.equal(r.player.moveLocked, false);
  assert.ok(Math.abs(scene.fog.density - 0.0007) < 1e-9);
  // left before Ares, with two gods marked
  atAres(r);
  r.until(() => r.said.includes('athenaReins'), 60, () => {
    if (r.player.pos.z < r.story.markerPoint()?.z) r.player.pos.z += 2.2 * DT;
  });
  assert.equal(marksIn(), 2, 'Ares and Athena');
  r.story.stop();
  assert.equal(marksIn(), 0);
  assert.equal(r.loadouts.at(-1).quiet, true);
});

test('Pandarus\' arrow takes three tenths at most, on every difficulty', () => {
  for (const [difficulty, left] of [['story', 85], ['hero', 70], ['legend', 70]]) {
    const r = rig({ difficulty });
    r.story.start(N);
    r.until(() => r.foes().length === 4);
    for (const a of r.foes()) a.alive = false;
    r.until(() => r.player.hp < 100);
    assert.ok(Math.abs(r.player.hp - left) < 1e-9, `${difficulty}: ${r.player.hp}`);
  }
});

test('his own line is a line: backing off to one side of the plain still ends the retreat', () => {
  const r = rig();
  atAres(r);
  const z0 = r.player.pos.z;
  // drift to the edge while backing away, as a thumb that does not pull the stick straight does
  r.player.pos.x = 8;
  r.until(() => !/Give ground/.test(r.obj()), 30, () => {
    r.player.pos.z += 0.12;
  });
  assert.ok(r.player.pos.z - z0 > 10, 'he had to give real ground');
  assert.equal(r.player.pos.x, 8, 'far from the middle of the plain');
});
