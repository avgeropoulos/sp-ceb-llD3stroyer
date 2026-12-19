// The lasting save (game/meta.js): migrate() on garbage, null and an old iliad.best; the reducers
// leave their input untouched; kleosFor is deterministic; spendKleos refuses an overdraft.
// Run: node --test iliad/tests/unit/meta.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';

const M = await import('../../src/main/assets/game/js/game/meta.js');
const { META_KEY, META_VERSION, emptyMeta, migrate, recordRun, addCounters, spendKleos, kleosFor, kleosLeft } = M;

const deepFreeze = (o) => {
  if (o && typeof o === 'object') {
    for (const v of Object.values(o)) deepFreeze(v);
    Object.freeze(o);
  }
  return o;
};
const run = (over = {}) => ({ id: 'plague', number: 1, won: true, score: 1234, kills: 7, time: 95.5, hpLost: 30, perfects: 3, combos: { twin: 2 }, maxChain: 5, retries: 0, difficulty: 'hero', ...over });

test('meta: key, version and the empty save', () => {
  assert.equal(META_KEY, 'iliad.meta');
  assert.equal(META_VERSION, 1);
  const m = emptyMeta();
  assert.equal(m.v, 1);
  assert.equal(m.kleos, 0);
  assert.equal(m.spent, 0);
  assert.deepEqual(m.chapters, {});
  assert.deepEqual(m.counters, { kills: 0, perfects: 0, combos: {}, rages: 0, spearKills: 0, deaths: 0 });
  assert.deepEqual(m.armoury, { owned: [], equipped: {} });
  assert.deepEqual(m.siege, { bestWave: 0, bestScore: 0 });
  assert.deepEqual(m.daily, { date: null, streak: 0, done: false });
  assert.notEqual(emptyMeta().counters, emptyMeta().counters, 'a fresh object each call');
});

test('meta: migrate never throws on null, garbage or a corrupt shape', () => {
  for (const raw of [null, undefined, 0, 42, 'x', '{"kleos":5}', [], [1, 2], true, NaN]) {
    assert.deepEqual(migrate(raw, null), emptyMeta(), String(raw));
  }
  const bad = {
    v: 'nine', kleos: -5, spent: Infinity, chapters: { plague: { best: 'lots', bestTime: -1, clears: NaN, medals: [1, 'gold'] }, x: null },
    counters: { kills: '12', perfects: null, combos: { twin: -3, fury: 2, bad: 'x' }, deaths: Infinity }, achievements: [], heroes: 'h',
    armoury: { owned: ['spear', 3], equipped: [] }, siege: null, daily: { date: 5, streak: '2', done: 'yes' }, record: 7,
  };
  const m = migrate(bad, { score: 999 });
  assert.equal(m.v, 1);
  assert.equal(m.kleos, 0);
  assert.equal(m.spent, 0, 'spent never above kleos');
  assert.deepEqual(m.chapters.plague, { best: 0, bestTime: 0, clears: 0, stars: [false, false, false], medals: ['gold'] });
  assert.deepEqual(m.chapters.x, { best: 0, bestTime: 0, clears: 0, stars: [false, false, false], medals: [] });
  assert.deepEqual(m.counters, { kills: 12, perfects: 0, combos: { twin: 0, fury: 2, bad: 0 }, rages: 0, spearKills: 0, deaths: 0 });
  assert.deepEqual(m.record, { score: 0, kills: 0, day: 0 }, 'a save exists: the old best is not folded in again');
  assert.deepEqual(m.achievements, {});
  assert.deepEqual(m.heroes, {});
  assert.deepEqual(m.armoury, { owned: ['spear'], equipped: {} });
  assert.deepEqual(m.siege, { bestWave: 0, bestScore: 0 });
  assert.deepEqual(m.daily, { date: null, streak: 2, done: false });
  // Everything walks through JSON (platform.storage).
  assert.deepEqual(JSON.parse(JSON.stringify(m)), m);
});

test('meta: the first run folds the old iliad.best into the record and the kill counter', () => {
  const m = migrate(null, { score: 4200, kills: 31, day: 3 });
  assert.deepEqual(m.record, { score: 4200, kills: 31, day: 3 });
  assert.equal(m.counters.kills, 31);
  assert.equal(m.kleos, 0);
  assert.deepEqual(migrate(null, { score: 'x', kills: -2 }).record, { score: 0, kills: 0, day: 0 });
  assert.deepEqual(migrate(null, 'garbage'), emptyMeta());
});

test('meta: a well-formed save survives migrate unchanged', () => {
  let m = recordRun(emptyMeta(), run());
  m = spendKleos(m, 5);
  assert.deepEqual(migrate(JSON.parse(JSON.stringify(m)), { score: 1e9 }), m);
});

test('meta: kleosFor is deterministic and scales with difficulty', () => {
  const r = run();
  assert.equal(kleosFor(r), kleosFor(run()));
  // floor(1234 / 100) + 2 × 3 perfects + 20 for the clear
  assert.equal(kleosFor(r), 12 + 6 + 20);
  assert.equal(kleosFor(run({ difficulty: 'story' })), Math.floor(38 * 0.75));
  assert.equal(kleosFor(run({ difficulty: 'legend' })), 57);
  assert.equal(kleosFor(run({ won: false })), 18);
  assert.equal(kleosFor(run({ difficulty: 'unknown' })), 38, 'an unknown difficulty counts as hero');
  assert.equal(kleosFor(null), 0);
  assert.equal(kleosFor({ score: -500, perfects: NaN }), 0);
});

test('meta: recordRun and addCounters are pure and fold the run in', () => {
  const before = deepFreeze(emptyMeta());
  const snap = JSON.stringify(before);
  const r = deepFreeze(run());
  const m = recordRun(before, r);
  assert.equal(JSON.stringify(before), snap, 'input untouched');
  assert.notEqual(m, before);
  assert.equal(m.kleos, 38);
  assert.deepEqual(m.chapters.plague, { best: 1234, bestTime: 95.5, clears: 1, stars: [false, false, false], medals: ['noRetreat'] });
  assert.equal(m.counters.kills, 7);
  assert.equal(m.counters.perfects, 3);
  assert.deepEqual(m.counters.combos, { twin: 2 });
  assert.deepEqual(m.record, { score: 1234, kills: 7, day: 1 });

  deepFreeze(m);
  const snap2 = JSON.stringify(m);
  // A slower, lower clear keeps the best and the fastest time; it still counts a clear.
  const m2 = recordRun(m, run({ score: 800, time: 120, combos: { twin: 1, fury: 1 } }));
  assert.equal(JSON.stringify(m), snap2, 'input untouched');
  assert.deepEqual(m2.chapters.plague, { best: 1234, bestTime: 95.5, clears: 2, stars: [false, false, false], medals: ['noRetreat'] });
  assert.deepEqual(m2.counters.combos, { twin: 3, fury: 1 });
  const m3 = recordRun(m2, run({ score: 2000, time: 80 }));
  assert.equal(m3.chapters.plague.best, 2000);
  assert.equal(m3.chapters.plague.bestTime, 80);
  // A clear resumed from a checkpoint timed only the part after it: no new fastest time.
  const m4 = recordRun(m3, run({ time: 25, resume: 'gate' }));
  assert.equal(m4.chapters.plague.bestTime, 80);
  assert.equal(m4.chapters.plague.clears, 4);

  // A lost run adds its counters but no Kleos and no clear.
  const lost = recordRun(m, run({ won: false }));
  assert.equal(lost.kleos, m.kleos);
  assert.deepEqual(lost.chapters, m.chapters);
  assert.equal(lost.counters.kills, 14);

  const c = addCounters(m, { kills: 2, deaths: 1, combos: { wall: 1 }, spearKills: 1, rages: 1, perfects: -4 });
  assert.equal(JSON.stringify(m), snap2, 'input untouched');
  assert.deepEqual(c.counters, { kills: 9, perfects: 3, combos: { twin: 2, wall: 1 }, rages: 1, spearKills: 1, deaths: 1 });
});

test('meta: spendKleos refuses an overdraft', () => {
  const m = deepFreeze(recordRun(emptyMeta(), run()));
  assert.equal(kleosLeft(m), 38);
  assert.equal(spendKleos(m, 39), false);
  const s = spendKleos(m, 30);
  assert.equal(s.spent, 30);
  assert.equal(m.spent, 0, 'input untouched');
  assert.equal(kleosLeft(s), 8);
  assert.equal(spendKleos(s, 9), false);
  assert.equal(spendKleos(s, 8).spent, 38);
});
