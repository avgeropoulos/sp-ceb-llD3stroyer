// Farewell (Books VI-VII, game/story.js scripts.farewell): its place in the war, old saves, its data, and
// the script: Andromache at the gate, the helmet on the ground, the prayer, then the duel with Ajax to
// six blows or nightfall, and "Fight again" from the duel.
// node --test iliad/tests/unit/chapter-farewell.test.mjs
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
const { CHAPTERS, LEGS, LINES, REWARDS, chapterNumber, progressChapter } = await import(GAME + 'game/chapters.js');
const { createStory } = await import(GAME + 'game/story.js');
const { evalRun } = await import(GAME + 'game/trials.js');
const { ENEMIES } = await import(GAME + 'game/rules.js');
const { KINDS, variantFor, childParts, helmetParts } = await import(GAME + 'gfx/characters/kinds.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');

const N = chapterNumber('farewell');
const DT = 1 / 30;

test('the Farewell comes after the Duel and Diomedes and before the Night Raid, with its own leg of the map', () => {
  const ids = CHAPTERS.map((c) => c.id);
  assert.equal(ids[N - 3], 'duel');
  assert.equal(ids[N - 2], 'diomedes');
  assert.equal(ids[N], 'dolon');
  assert.equal(CHAPTERS[N - 1].hero, 'hector');
  const to = LEGS.map((l) => l.to);
  assert.deepEqual(to, [...ids, 'home']);
  const walls = LEGS[to.indexOf('farewell')];
  const fires = LEGS[to.indexOf('dolon')];
  assert.equal(walls.path.at(-1), 'troy');
  assert.equal(fires.path[0], 'troy', 'the next leg goes on from there');
  assert.ok(walls.lines.length >= 3 && fires.lines.length >= 3);
  for (const k of [...walls.lines, ...fires.lines]) assert.ok(LINES[k].cite, `${k}: cite`);
  assert.ok(!LINES.andromache, 'the map no longer tells what is played');
  assert.ok(!REWARDS.farewell, 'the belt of Ajax is no gear: Hector is played nowhere else');
});

test('a save from before the Farewell resumes at the same chapter by its id', () => {
  assert.equal(progressChapter({ chapter: 4, id: 'dolon', done: false }), chapterNumber('dolon'));
  assert.equal(chapterNumber('dolon'), N + 1);
  assert.equal(progressChapter({ chapter: 10, id: 'games', done: true }), chapterNumber('games') + 1, 'the last chapter then; the next one is open');
});

test('the new bodies: Hector bare-headed, the women, the heralds; Ajax the champion fights by stats of his own', () => {
  assert.equal(variantFor('hector', { variant: 'bareHead' }, 1).key, 'hero:hector:bareHead');
  for (const k of ['andromache', 'nurse', 'herald']) assert.ok(KINDS[k] && ENEMIES[k] && variantFor(k, {}, 1).spec, k);
  assert.notEqual(variantFor('herald', {}, 1).key, variantFor('herald', { variant: 'achaean' }, 1).key);
  assert.ok(ENEMIES.ajaxBoss.wall && ENEMIES.ajaxBoss.charge && ENEMIES.ajaxBoss.boss);
  assert.ok(!ENEMIES.ajax.wall, 'the ally Ajax is as he was');
  for (const parts of [childParts, helmetParts]) {
    for (const lo of [false, true]) {
      let n = 0;
      parts((pt, tile, bone) => {
        n++;
        assert.ok(pt && tile && bone === 0);
      }, lo);
      assert.ok(n > 2);
    }
  }
});

test('the trials: six blows, two perfect blocks', () => {
  const run = (stats) => evalRun('farewell', { won: true, time: 300, hpLost: 5, retries: 0, stats }).stars;
  assert.deepEqual(run({ ajaxHits: 6, perfects: 2 }), [true, true, true]);
  assert.deepEqual(run({ ajaxHits: 5, perfects: 2 }), [true, false, true]);
  assert.deepEqual(run({}), [true, false, false]);
});

/** The story with stand-in actors that walk at once to where they are sent. */
function rig(view = 'first') {
  const events = new EventBus();
  const actors = [];
  const said = [];
  const starts = [];
  const scenes = [];
  const times = [];
  const props = [];
  const pushes = [];
  const scene = new THREE.Scene();
  const hidden = [];
  const player = {
    pos: new THREE.Vector3(), yaw: 0, front: 0, rage: 0, alive: true, hp: 100, maxHp: 100, shieldRaise: 0, weapon: 'spear', moveLocked: false,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    setLoadout(l) {
      this.weapon = l.weapon;
      this.loadout = l;
    },
    push: (x, z, m) => pushes.push([x, z, m]),
  };
  const make = (kind, x, z, team, role, o = {}) => {
    const hp = ENEMIES[o.stats || kind].hp;
    const a = { kind, name: o.name || '', stats: ENEMIES[o.stats || kind], alive: true, team, role, state: 'advance', hp, maxHp: hp, facing: 0, pos: new THREE.Vector3(x, 0, z), homeX: x, homeZ: z };
    actors.push(a);
    return a;
  };
  const ai = {
    spawnEnemy: (k, x, z, o) => make(k, x, z, 'persian', 'melee', o),
    spawnNpc: (k, x, z, o) => make(k, x, z, o.team, 'npc', o),
    spawnAlly: (x, o) => make(o.kind, x, 0, 'greek', 'ally', o),
    ensureAllies() {},
    playClip() {},
  };
  const world = {
    setScene: (s) => {
      scenes.push(s);
      return {};
    },
    setTimeOfDay: (t) => times.push(t),
  };
  const characters = {
    createProp: (name) => {
      const m = new THREE.Object3D();
      m.name = name;
      props.push(m);
      return m;
    },
  };
  const viewmodel = { setHidden: (h) => hidden.push(h) };
  const ctx = { view, events, player, actors, ai, scene, characters, viewmodel, rng: createRng(7), world, platform: null, audio: null, time: { now: 0 } };
  events.on('chapterStart', (e) => starts.push(e));
  events.on('voice', (e) => said.push(e.key));
  const story = createStory(ctx);
  const obj = () => (story.objective ? story.objective.text : '');
  const step = () => {
    for (const a of actors) {
      if (!a.hasGoal || !a.goal) continue;
      const k = Math.min(1, (3 * DT) / Math.max(1e-6, Math.hypot(a.goal.x - a.pos.x, a.goal.z - a.pos.z)));
      a.pos.x += (a.goal.x - a.pos.x) * k;
      a.pos.z += (a.goal.z - a.pos.z) * k;
    }
    story.update(DT);
  };
  const until = (pred, max = 120, each = null) => {
    for (let t = 0; !pred() && t < max; t += DT) {
      if (each) each();
      step();
    }
    assert.ok(pred(), `within ${max} s (objective: "${obj()}")`);
  };
  const find = (name) => actors.find((a) => a.name === name);
  const near = (name) => {
    const a = find(name);
    player.pos.set(a.pos.x, 0, a.pos.z + 1.8);
  };
  return { story, player, events, actors, said, starts, scenes, times, props, pushes, hidden, scene, obj, step, until, find, near };
}

/** From the gate to the helmet. */
function toTheHelmet(r) {
  r.story.start(N);
  r.until(() => /Go to Andromache/.test(r.obj()));
  r.near('Andromache');
  r.until(() => /Take off your helmet/.test(r.obj()), 150);
}

test('the farewell: the helmet comes off when he stands still, he holds his son, prays, and gives him back', () => {
  const r = rig();
  toTheHelmet(r);
  assert.ok(r.said.includes('andromacheAll') && r.said.includes('astyanaxCries'));
  assert.equal(r.story.bareHead, false);
  // He does not stand still: it stays on.
  for (let i = 0; i < 120; i++) {
    r.player.pos.x += 0.1;
    r.step();
  }
  assert.equal(r.story.bareHead, false);
  r.until(() => r.story.bareHead, 4);
  assert.equal(r.player.weapon, 'fists');
  const helmet = r.props.find((m) => m.name === 'helmet');
  const boy = r.props.find((m) => m.name === 'astyanax');
  assert.ok(helmet.parent && boy.parent);
  r.until(() => r.story.holding, 20); // the nurse comes after him first
  assert.equal(r.hidden.at(-1), true, 'his own hands make room for the boy');
  r.until(() => /Pray for your son/.test(r.obj()), 20);
  assert.ok(Math.hypot(boy.position.x - r.player.pos.x, boy.position.z - r.player.pos.z) < 0.9, 'in his arms');
  const y = boy.position.y;
  r.until(() => r.said.includes('hectorPrays'), 10);
  for (let i = 0; i < 40; i++) r.step();
  assert.ok(boy.position.y > y + 0.1, 'lifted up');
  r.until(() => !r.story.holding, 30);
  r.until(() => r.scenes.some((s) => s.sets[0] === 'plain'), 60);
  assert.ok(!helmet.parent && !boy.parent, 'nothing is left behind');
  for (const a of r.actors) if (a.kind === 'andromache' || a.kind === 'nurse') assert.ok(!a.alive, `${a.kind} has gone home`);
  r.until(() => r.find('Ajax'));
  assert.equal(r.story.bareHead, false, 'the helmet is on again');
  assert.equal(r.player.weapon, 'spear');
  assert.equal(r.hidden.at(-1), false);
  assert.equal(r.player.front, Math.PI, 'a lock without a foe looks to the ships');
});

test('changing weapon takes the helmet off at once; leaving mid-scene puts everything back', () => {
  const r = rig('third');
  toTheHelmet(r);
  r.events.emit('weaponSwitch', { weapon: 'sword' });
  r.until(() => r.story.bareHead, 0.4);
  r.until(() => r.story.holding, 10);
  r.story.stop();
  assert.equal(r.story.bareHead, false);
  assert.equal(r.story.holding, false);
  assert.equal(r.hidden.at(-1), false);
  assert.ok(r.props.every((m) => !m.parent));
});

test('the boy goes from arms to arms: Hector is held for the talk, and they come to him if he walks off after it', () => {
  for (const view of ['first', 'third']) {
    const r = rig(view);
    r.story.start(N);
    r.until(() => /Go to Andromache/.test(r.obj()));
    r.near('Andromache');
    r.until(() => r.said.includes('andromachePleads'), 30);
    r.until(() => /Take off your helmet/.test(r.obj()), 150, () => assert.equal(r.player.moveLocked, true, 'held for the talk'));
    assert.equal(r.player.moveLocked, false, 'free to stir, or to stand still');
    const gap = (o) => Math.hypot(o.pos.x - r.player.pos.x, o.pos.z - r.player.pos.z);
    const boy = r.props.find((m) => m.name === 'astyanax');
    r.player.pos.x += 20;
    r.until(() => r.story.holding, 30);
    assert.ok(gap(r.find('The nurse')) < 4, `${view}: the nurse has come to him`);
    assert.ok(gap({ pos: boy.position }) < 4, `${view}: the boy with her`);
    r.until(() => /Pray for your son/.test(r.obj()), 20);
    assert.equal(r.player.moveLocked, false);
    r.player.pos.z += 15;
    r.until(() => !r.story.holding, 60);
    assert.ok(gap(r.find('Andromache')) < 2.5, `${view}: his mother has come to him`);
    assert.equal(r.player.moveLocked, false);
    r.story.stop();
  }
});

/** To the fight with Ajax, by "Fight again". */
function toAjax(r) {
  r.story._S.checkpoint = { index: N - 1, part: 'duelAjax' };
  r.story.start(N, { retry: true });
  assert.equal(r.starts.at(-1).resume, 'duelAjax');
  r.until(() => /blows on Ajax/.test(r.obj()));
  const ajax = r.find('Ajax');
  assert.equal(ajax.team, 'persian');
  assert.equal(ajax.stats, ENEMIES.ajaxBoss);
  assert.equal(ajax.protected, true);
  r.near('Ajax');
  return ajax;
}

test('the duel: only blows past the shield tell; he shoves you off after each; six end it', () => {
  const r = rig();
  const ajax = toAjax(r);
  assert.ok(!r.said.includes('andromacheMeets'), 'the farewell is not said again');
  const blow = (o = {}) => {
    r.events.emit('hit', { target: ajax, byPlayer: true, guarded: false, damage: 30, kind: 'slash', ...o });
    for (let i = 0; i < 30; i++) r.step();
  };
  blow({ guarded: true });
  blow({ kind: 'bash', damage: 4 });
  blow({ kind: 'bleed', damage: 3 }); // the crossing cuts bleed him even when the shield took both
  blow({ damage: 3, stun: true });
  blow({ byPlayer: false });
  assert.equal(r.story.stats.ajaxHits, 0);
  blow();
  assert.equal(r.story.stats.ajaxHits, 1);
  assert.equal(r.pushes.length, 1);
  assert.ok(ajax.hp < ajax.maxHp && ajax.hp > ajax.maxHp * 0.8);
  r.events.emit('hit', { target: ajax, byPlayer: true, damage: 30, kind: 'slash' });
  r.events.emit('hit', { target: ajax, byPlayer: true, damage: 30, kind: 'slash' });
  assert.equal(r.story.stats.ajaxHits, 2, 'one blow of a sweep');
  for (let i = 0; i < 30; i++) r.step();
  for (let i = 0; i < 4; i++) blow();
  assert.equal(r.story.stats.ajaxHits, 6);
  r.until(() => /Give Ajax your sword/.test(r.obj()), 60);
  assert.deepEqual(r.times, ['moonlit']);
  assert.equal(ajax.team, 'neutral');
  assert.ok(ajax.alive && ajax.hp > 0);
  assert.equal(r.player.moveLocked, false);
  for (const k of ['idaeusNight', 'ajaxYields', 'hectorGifts']) assert.ok(r.said.includes(k), k);
  r.near('Ajax');
  r.until(() => r.story.state === 'complete', 40);
  assert.equal(r.player.loadout.sword, false, 'the sword is Ajax\'s now');
  assert.ok(r.said.includes('giftsGiven'));
});

test('if night falls first the heralds part them all the same', () => {
  const r = rig();
  toAjax(r);
  r.until(() => /Night is falling/.test(r.story.objective ? r.story.objective.sub : ''), 80);
  r.until(() => r.times.length > 0, 40);
  assert.equal(r.story.stats.ajaxHits, 0);
  r.until(() => /Give Ajax/.test(r.obj()), 60);
  r.near('Ajax');
  r.until(() => r.story.state === 'complete', 40);
});
