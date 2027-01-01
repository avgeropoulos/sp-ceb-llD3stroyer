// The Ransom (Book XXIV, game/story.js scripts.priam): the last chapter and its leg, old saves, an unarmed
// hero, and the script: Hermes leads Priam past the watch, its alarm and the halt, the gate, the knees of
// Achilles, Hector on the wagon, and "Fight again" from the hut.
// node --test iliad/tests/unit/chapter-priam.test.mjs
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
const { CHAPTERS, END_CARDS, LEGS, LINES, REWARDS, chapterNumber, progressChapter, progressRecord } = await import(GAME + 'game/chapters.js');
const { createStory, WATCH } = await import(GAME + 'game/story.js');
const { evalRun } = await import(GAME + 'game/trials.js');
const { ENEMIES } = await import(GAME + 'game/rules.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');

const N = chapterNumber('priam');
const DT = 1 / 30;

test('the Ransom is the last chapter; the last leg buries Hector', () => {
  assert.equal(N, CHAPTERS.length);
  assert.equal(CHAPTERS[N - 2].id, 'games');
  assert.equal(CHAPTERS[N - 1].hero, 'priam');
  assert.equal(CHAPTERS[N - 1].loadout.noAttack, true);
  assert.deepEqual(LEGS.slice(-2).map((l) => l.to), ['priam', 'home']);
  for (const k of [...LEGS.at(-2).lines, ...LEGS.at(-1).lines]) assert.ok(LINES[k].cite, `${k}: cite`);
  assert.equal(LEGS.at(-1).lines.at(-1), 'hectorBuried');
  assert.ok(!LINES.priamCome, 'the map no longer tells what is played');
  assert.match(END_CARDS.priam.cite, /^Iliad 24\./);
  assert.ok(!REWARDS.priam, 'nothing is played after it');
});

test('a war finished before the Ransom goes on to it; finished with it, it is finished', () => {
  assert.equal(progressChapter({ chapter: 11, id: 'games', done: true }), N);
  assert.equal(progressChapter({ chapter: 11, id: 'games', done: false }), N - 1);
  assert.equal(progressChapter({ ...progressRecord(N), done: true }), N);
});

test('the trials: under the watch\'s alarm, and on his knees at the first try', () => {
  const run = (stats) => evalRun('priam', { won: true, time: 300, hpLost: 0, retries: 0, stats }).stars;
  assert.deepEqual(run({ alarmPeak: 0, stillBreaks: 0 }), [true, true, true]);
  assert.deepEqual(run({ alarmPeak: 0.6, stillBreaks: 1 }), [true, false, false]);
});

test('noAttack: blows, throws and rage are ignored, he raises no guard, and he can kneel', () => {
  const ctx = createHeadlessCtx({ EventBus, createRng });
  const h = createHarness(ctx);
  ctx.loop(() => h.tick());
  h.reset();
  const p = h.player;
  const seen = [];
  for (const n of ['swing', 'weaponSwitch']) ctx.events.on(n, () => seen.push(n));
  const tryAll = () => {
    for (const type of ['slash', 'thrust', 'bash', 'throw', 'draw', 'rage']) {
      ctx.actions.push({ type, dir: 0, power: 1 });
      h.step(20);
    }
  };
  p.setLoadout(CHAPTERS[N - 1].loadout);
  seen.length = 0;
  p.rage = 1;
  ctx.input.shield = true;
  tryAll();
  assert.deepEqual(seen, []);
  assert.equal(p.shieldRaise, 0);
  const eye = ctx.camera.position.y;
  p.kneeling = true;
  h.step(90);
  assert.ok(Math.abs(eye - ctx.camera.position.y - 0.62) < 0.05, 'the eye sinks');
  // the next hero strikes again
  p.kneeling = false;
  ctx.input.shield = false;
  p.setLoadout(CHAPTERS[0].loadout);
  seen.length = 0;
  tryAll();
  assert.ok(seen.includes('swing'));
});

test('left for the Palaestra, the Ransom and the Games give back the sword and the blows', () => {
  const ctx = createHeadlessCtx({ EventBus, createRng });
  const h = createHarness(ctx);
  ctx.loop(() => h.tick());
  h.reset();
  const p = h.player;
  ctx.world = { setScene: () => ({}) };
  ctx.platform = null;
  ctx.audio = null;
  const story = createStory(ctx);
  let swings = 0;
  ctx.events.on('swing', () => swings++);
  for (const id of ['priam', 'games']) {
    story.start(chapterNumber(id));
    assert.equal(p.weapon, 'fists', id);
    assert.equal(p.loadout.noAttack, id === 'priam');
    // main.js resetAll: the story stops, then the player is reset for the new mode
    story.stop();
    p.reset({ mode: 'training' });
    assert.equal(p.loadout.noAttack, false, id);
    assert.equal(p.loadout.shield, true, id);
    assert.equal(p.weapon, 'sword', id);
    swings = 0;
    ctx.actions.push({ type: 'slash', dir: 0, power: 1 });
    h.step(20);
    assert.equal(swings, 1, id);
  }
});

/** The story with stand-in actors that walk to where they are sent; `platform` holds its saves. */
function rig(view = 'first', platform = null) {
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
  const ctx = { view, events, player, actors, ai, scene, characters, viewmodel, rng: createRng(7), world, platform, audio: null, time: { now: 0 } };
  events.on('chapterStart', (e) => starts.push(e));
  events.on('voice', (e) => said.push(e.key));
  const story = createStory(ctx);
  const obj = () => (story.objective ? story.objective.text : '');
  const step = () => {
    for (const a of actors) {
      if (!a.hasGoal) continue;
      const d = Math.hypot(a.gx - a.pos.x, a.gz - a.pos.z);
      if (d < 0.1) continue;
      const k = Math.min(1, ((a.goalRun ? 3.6 : 1.6) * a.speedMul * DT) / d);
      a.pos.x += (a.gx - a.pos.x) * k;
      a.pos.z += (a.gz - a.pos.z) * k;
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
  const find = (name) => actors.findLast((a) => a.name === name);
  const near = (name) => {
    const a = find(name);
    player.pos.set(a.pos.x, 0, a.pos.z + 1.8);
  };
  return { story, player, events, actors, said, starts, scenes, times, props, pushes, hidden, scene, obj, step, until, find, near };
}

/** To the walk behind Hermes; `beside` keeps the king at his shoulder. */
function toTheWalk(r) {
  r.story.start(N);
  r.until(() => /Follow Hermes/.test(r.obj()));
  return r.find('Hermes');
}
const beside = (r) => () => {
  const g = r.find('Hermes');
  if (g && g.alive && !/Stand still/.test(r.obj())) r.player.pos.set(g.pos.x, 0, g.pos.z - 1.8);
};

test('beside Hermes no one sees him; he halts for the watch, and comes to the gate', () => {
  const r = rig();
  const before = r.scene.children.length; // the objective marker
  const hermes = toTheWalk(r);
  assert.equal(r.hidden.at(-1), true, 'nothing in his hands');
  assert.equal(r.story.bareHead, true);
  assert.equal(r.player.front, Math.PI);
  const z = hermes.pos.z;
  for (let i = 0; i < 300; i++) r.step();
  assert.ok(hermes.pos.z - z < 8 && hermes.pos.z > z, 'Hermes waits for him');
  r.until(() => /Stand still/.test(r.obj()), 60, beside(r));
  r.until(() => /to the ships/.test(r.obj()), 60);
  assert.equal(r.story.stats.alarmPeak, 0);
  r.until(() => r.scenes.some((s) => s.sets[0] === 'camp'), 90, beside(r));
  assert.equal(r.story.stats.alarmPeak, 0);
  r.until(() => /hut of Achilles/.test(r.obj()), 60);
  r.until(() => /Go to Achilles/.test(r.obj()), 90, beside(r));
  assert.ok(!hermes.alive);
  r.near('Achilles');
  r.until(() => /Kneel/.test(r.obj()), 10);
  for (let i = 0; i < 30; i++) r.step();
  for (let i = 0; i < 90; i++) {
    r.player.pos.x += i % 60 < 30 ? 0.06 : -0.06;
    r.step();
  }
  assert.ok(!r.player.kneeling, 'not while he walks');
  r.until(() => r.player.kneeling, 5);
  assert.equal(r.player.moveLocked, true);
  assert.ok(r.story.stats.stillBreaks >= 1);
  r.until(() => /Go to your son/.test(r.obj()), 120);
  assert.equal(r.player.kneeling, false);
  assert.equal(r.player.moveLocked, false);
  assert.ok(r.find('Hector'));
  r.near('Hector');
  r.until(() => r.story.state === 'complete', 60);
  for (const k of ['priamKneels', 'priamKiss', 'bothWeep', 'achillesJars', 'hectorLifted', 'priamDays', 'achillesTruce']) assert.ok(r.said.includes(k), k);
  r.story.stop();
  assert.equal(r.hidden.at(-1), false);
  assert.equal(r.player.front, 0);
  assert.equal(r.scene.children.length, before, 'the torches are out');
});

test('stirring while the watch goes by raises the alarm; standing still lets it die away', () => {
  const r = rig();
  toTheWalk(r);
  r.until(() => /Stand still/.test(r.obj()), 60, beside(r));
  const watch = r.actors.filter((a) => a.kind === 'achaean');
  const near = () => Math.min(...watch.map((a) => Math.hypot(a.pos.x - r.player.pos.x, a.pos.z - r.player.pos.z)));
  r.until(() => near() < WATCH.sees - 1, 30);
  const x = r.player.pos.x;
  for (let i = 0; i < 24; i++) {
    r.player.pos.x = x + (i % 2) * 0.1 + i * 0.03;
    r.step();
  }
  const peak = r.story.stats.alarmPeak;
  assert.ok(peak > 0.1 && peak < 1, `alarm ${peak}`);
  assert.ok(r.story.objective.progress, 'shown as a bar');
  r.until(() => !r.story.objective.progress, 10);
  assert.equal(r.story.state, 'playing');
  assert.ok(r.story.stats.alarmPeak < peak + 0.1);
});

test('seen away from Hermes, he is seized; the retry goes straight to the walk', () => {
  const r = rig();
  toTheWalk(r);
  const watch = r.actors.find((a) => a.kind === 'achaean');
  r.until(() => r.story.state !== 'playing', 8, () => r.player.pos.set(watch.pos.x + 2, 0, watch.pos.z));
  assert.ok(r.said.includes('sentryCall'));
  r.until(() => r.story.state !== 'playing' && r.story.state !== 'failing', 30);
  r.said.length = 0;
  r.story.start(N, { retry: true });
  assert.equal(r.starts.at(-1).resume, null);
  assert.equal(r.player.moveLocked, false);
  r.until(() => /Follow Hermes/.test(r.obj()), 2);
  assert.ok(!r.said.includes('priamNight'), 'the meeting is not told again');
});

test('"Fight again" from the hut starts before the gate', () => {
  const r = rig('third');
  r.story._S.checkpoint = { index: N - 1, part: 'hut' };
  r.story.start(N, { retry: true });
  assert.equal(r.starts.at(-1).resume, 'hut');
  r.until(() => /hut of Achilles/.test(r.obj()), 60);
  assert.ok(r.said.includes('guardsSleep') && !r.said.includes('priamNight'));
});

test('the Ransom finished on a save finished at the Games is saved as the end', () => {
  const end = { chapter: N, id: 'priam', done: true };
  for (const old of [{ chapter: 11, id: 'games', done: true }, { chapter: N, id: 'priam', done: false }, end]) {
    const store = { 'iliad.progress': old };
    const writes = [];
    const storage = {
      load: (k, d) => (k in store ? store[k] : d),
      save: (k, v) => {
        store[k] = v;
        writes.push(k);
      },
    };
    const r = rig('first', { storage });
    r.story._S.checkpoint = { index: N - 1, part: 'hut' };
    r.story.start(N, { retry: true });
    r.until(() => /Go to Achilles/.test(r.obj()), 120, beside(r));
    r.near('Achilles');
    r.until(() => /Go to your son/.test(r.obj()), 150);
    r.near('Hector');
    r.until(() => r.story.state === 'complete', 60);
    assert.deepEqual(store['iliad.progress'], end);
    assert.equal(writes.includes('iliad.progress'), old !== end, 'written once, not again on a replay');
  }
});
