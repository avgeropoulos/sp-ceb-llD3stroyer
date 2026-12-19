// The per-run event ledger (game/ledger.js): a synthetic chapter's events become the stored save
// (game/meta.js) under iliad.meta; corrupt storage never throws; and the story's chapterComplete
// payload (game/story.js) carries the fields the ledger reads, as gameplay-checks' §12 schema says.
// Run: node --test iliad/tests/unit/ledger.test.mjs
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
const { createLedger } = await import('../../src/main/assets/game/js/game/ledger.js');
const { META_KEY, emptyMeta } = await import('../../src/main/assets/game/js/game/meta.js');
const { createStory } = await import('../../src/main/assets/game/js/game/story.js');
const { CHAPTERS } = await import('../../src/main/assets/game/js/game/chapters.js');
const { validateEvent } = await import('../sandbox/gameplay-checks.js');

/** platform.storage over a Map, JSON in and out as platform.js does. */
function memoryStorage(init = {}) {
  const map = new Map(Object.entries(init));
  return {
    map,
    load(key, fallback) {
      if (!map.has(key)) return fallback;
      try {
        return JSON.parse(map.get(key));
      } catch (err) {
        return fallback;
      }
    },
    save(key, value) {
      map.set(key, JSON.stringify(value));
    },
  };
}

function fakeCtx(init, difficulty = 'hero') {
  const storage = memoryStorage(init);
  const events = new EventBus();
  return { events, platform: { storage }, settings: { difficulty }, storage };
}

const target = { takeHit() {} };

function playChapter(ev, over = {}) {
  ev.emit('chapterStart', { chapter: 1, id: CHAPTERS[0].id, title: 'x', tier: 1, place: null, resume: null, hero: 'achilles' });
  ev.emit('hit', { target, attacker: 'player', byPlayer: true, damage: 10, killed: false });
  ev.emit('hit', { target, attacker: null, byPlayer: false, damage: 10, killed: false });
  ev.emit('kill', { target, attacker: 'player', byPlayer: true, kind: 'slash', spear: false, cause: 'weapon' });
  ev.emit('kill', { target, attacker: 'player', byPlayer: true, kind: 'spearThrust', spear: true, cause: 'weapon' });
  ev.emit('kill', { target, attacker: null, byPlayer: false, kind: 'slash', spear: false, cause: 'weapon' });
  ev.emit('block', { by: 'player', attacker: target, perfect: true, kind: 'melee' });
  ev.emit('block', { by: 'player', attacker: target, perfect: false, kind: 'melee' });
  ev.emit('combo', { id: 'twin', name: 'The Dioscuri', seq: [], mult: 1.5, bonus: 150 });
  ev.emit('combo', { id: 'twin', name: 'The Dioscuri', seq: [], mult: 1.5, bonus: 150 });
  ev.emit('combo', { id: 'fury', name: 'Rage of Ajax', seq: [], mult: 1.8, bonus: 180 });
  ev.emit('rage', { on: true });
  ev.emit('rage', { on: false });
  ev.emit('scoreChanged', { score: 500, chain: 6, kills: 2 });
  ev.emit('scoreChanged', { score: 600, chain: 0, kills: 2 });
  ev.emit('playerHurt', { damage: 12, hp: 88, from: null, kind: 'melee', relYaw: 0 });
  ev.emit('playerHurt', { damage: 8, hp: 80, from: null, kind: 'melee', relYaw: 0 });
}

test('ledger: a chapter played and cleared writes iliad.meta with counters, a record and Kleos', () => {
  const ctx = fakeCtx();
  const L = createLedger(ctx);
  assert.deepEqual(L.meta, emptyMeta());
  playChapter(ctx.events);
  assert.equal(L.run.kills, 2, 'only the player\'s kills');
  assert.equal(L.run.spearKills, 1);
  assert.equal(L.run.hits, 1);
  assert.equal(L.run.perfects, 1);
  assert.deepEqual(L.run.combos, { twin: 2, fury: 1 });
  assert.equal(L.run.rages, 1);
  assert.equal(L.run.maxChain, 6);
  assert.equal(L.run.hpLost, 20);
  assert.equal(ctx.storage.map.has(META_KEY), false, 'nothing saved mid-run');
  const id = CHAPTERS[0].id;
  ctx.events.emit('chapterComplete', { id, number: 1, next: 2, kills: 2, score: 1250, stats: {}, time: 88.5, hpLost: 20, retries: 1, resume: null, difficulty: 'hero' });
  const saved = ctx.storage.load(META_KEY, null);
  assert.ok(saved, 'saved');
  assert.deepEqual(saved, L.meta);
  // floor(1250 / 100) + 2 × 1 perfect + 20 for the clear
  assert.equal(saved.kleos, 34);
  assert.deepEqual(L.lastResult, { kleosGained: 34, newBest: true });
  assert.deepEqual(saved.chapters[id], { best: 1250, bestTime: 88.5, clears: 1, stars: [true, false, true], medals: ['swift'] });
  assert.deepEqual(saved.counters, { kills: 2, perfects: 1, combos: { twin: 2, fury: 1 }, rages: 1, spearKills: 1, deaths: 0 });
  assert.deepEqual(saved.record, { score: 1250, kills: 2, day: 1 });

  // A second, lower clear on legend: Kleos grows ×1.5, the best stands, no new best.
  ctx.settings.difficulty = 'legend';
  playChapter(ctx.events);
  ctx.events.emit('chapterComplete', { id, number: 1, next: 2, kills: 2, score: 900, stats: {}, time: 70, hpLost: 20, retries: 0, resume: null, difficulty: 'legend' });
  assert.deepEqual(L.lastResult, { kleosGained: Math.floor((9 + 2 + 20) * 1.5), newBest: false });
  assert.equal(L.meta.kleos, 34 + 46);
  assert.deepEqual(L.meta.chapters[id], { best: 1250, bestTime: 70, clears: 2, stars: [true, false, true], medals: ['swift', 'noRetreat'] });
  assert.equal(L.meta.counters.kills, 4);

  // A fall: the counters and a death are kept, no Kleos.
  playChapter(ctx.events);
  ctx.events.emit('gameOver', { day: 1, wave: 0, kills: 2, score: 300, title: 'x', reason: null });
  const after = ctx.storage.load(META_KEY, null);
  assert.equal(after.kleos, 80);
  assert.equal(after.counters.deaths, 1);
  assert.equal(after.counters.kills, 6);
  assert.equal(after.counters.spearKills, 3);
  assert.equal(after.chapters[id].clears, 2);

  // A new ledger (the next launch) reads the same save back.
  const L2 = createLedger({ events: new EventBus(), platform: { storage: ctx.storage } });
  assert.deepEqual(L2.meta, after);
});

test('ledger: a clear resumed from a checkpoint counts but leaves the fastest time alone', () => {
  const ctx = fakeCtx();
  const L = createLedger(ctx);
  const id = CHAPTERS[0].id;
  playChapter(ctx.events);
  ctx.events.emit('chapterComplete', { id, number: 1, next: 2, kills: 2, score: 1000, stats: {}, time: 300, hpLost: 20, retries: 0, resume: null, difficulty: 'hero' });
  assert.equal(L.meta.chapters[id].bestTime, 300);
  // "Fight again" from a checkpoint: story.js times the run from the checkpoint.
  ctx.events.emit('chapterStart', { chapter: 1, id, title: 'x', tier: 1, place: null, resume: 'x', hero: 'achilles' });
  assert.equal(L.run.resume, 'x');
  ctx.events.emit('chapterComplete', { id, number: 1, next: 2, kills: 1, score: 400, stats: {}, time: 25, hpLost: 0, retries: 1, resume: 'x', difficulty: 'hero' });
  // Its health lost counts from the checkpoint too, so it earns no Untouched.
  assert.deepEqual(L.meta.chapters[id], { best: 1000, bestTime: 300, clears: 2, stars: [true, false, false], medals: ['noRetreat'] });
  assert.equal(L.run.resume, null, 'the next run starts fresh');
});

test('ledger: corrupt or missing storage never throws; an old iliad.best seeds the record', () => {
  const garbage = fakeCtx({ [META_KEY]: '{not json', 'iliad.best': JSON.stringify({ score: 777, kills: 9, day: 2 }) });
  const L = createLedger(garbage);
  // load() returns the fallback for unparsable JSON: a first run, so the old best is folded in.
  assert.deepEqual(L.meta.record, { score: 777, kills: 9, day: 2 });
  assert.equal(L.meta.counters.kills, 9);

  const odd = fakeCtx({ [META_KEY]: JSON.stringify({ kleos: 'many', counters: [], chapters: 5 }) });
  assert.deepEqual(createLedger(odd).meta, emptyMeta());

  const throwing = { events: new EventBus(), platform: { storage: { load() { throw new Error('io'); }, save() { throw new Error('full'); } } } };
  const T = createLedger(throwing);
  assert.deepEqual(T.meta, emptyMeta());
  playChapter(throwing.events);
  assert.doesNotThrow(() => throwing.events.emit('chapterComplete', { id: 'x', number: 1, score: 100 }));
  assert.equal(T.meta.kleos, 1 + 2 + 20, 'kept in memory');

  const none = { events: new EventBus() };
  const N = createLedger(none);
  playChapter(none.events);
  none.events.emit('gameOver', {});
  assert.equal(N.meta.counters.deaths, 1);
});

test("ledger: the story's chapterComplete matches the §12 schema and feeds the ledger", () => {
  const events = new EventBus();
  const player = { gear: {}, maxHp: 100, hp: 100, alive: true, kills: 3, score: 640, pos: { x: 0, y: 0, z: 0 }, setLoadout() {} };
  const ctx = { events, player, actors: [], world: { setScene: () => ({}) }, platform: { storage: memoryStorage() }, audio: null, settings: { difficulty: 'story' } };
  const story = createStory(ctx);
  const L = createLedger(ctx);
  let payload = null;
  events.on('chapterComplete', (e) => {
    payload = e;
  });
  story.start(1);
  story.start(1, { retry: true });
  for (let i = 0; i < 30; i++) story.update(1 / 30); // within the opening wait: no script steps
  events.emit('playerHurt', { damage: 15, hp: 85, from: null, kind: 'melee', relYaw: 0 });
  events.emit('playerHurt', { damage: 5, hp: 80, from: null, kind: 'arrow', relYaw: 0 });
  story.complete();
  const at = story.t;
  for (let i = 0; i < 9 * 30 && !payload; i++) story.update(1 / 30);
  assert.ok(payload, 'chapterComplete emitted');
  assert.equal(validateEvent('chapterComplete', payload), null);
  assert.equal(payload.id, CHAPTERS[0].id);
  assert.ok(Math.abs(payload.time - at) < 1e-9, 'time: game seconds to complete(), not the end card');
  assert.equal(payload.hpLost, 20);
  assert.equal(payload.retries, 1);
  assert.equal(payload.difficulty, 'story');
  assert.equal(payload.kills, 3);
  assert.equal(payload.score, 640);
  // floor(640 / 100) + 20, × 0.75 on story
  assert.equal(L.meta.kleos, Math.floor(26 * 0.75));
  assert.equal(L.meta.chapters[CHAPTERS[0].id].clears, 1);

  // The schema refuses a payload without the ledger's fields.
  const { time, ...noTime } = payload;
  assert.notEqual(validateEvent('chapterComplete', noTime), null);
  assert.notEqual(validateEvent('chapterComplete', { ...payload, difficulty: 'easy' }), null);
  assert.notEqual(validateEvent('chapterComplete', { ...payload, retries: -1 }), null);
  story.stop();
});
