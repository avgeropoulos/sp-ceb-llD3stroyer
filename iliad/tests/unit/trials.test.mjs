// The trials of each chapter (game/trials.js): three per chapter, the first the clear, every stat a
// known one and set by the chapter's script (game/story.js); evalTrials' truth tables, the medals,
// the laurels kept in the lasting save (game/meta.js), and the story's results card hand-off.
// Run: node --test iliad/tests/unit/trials.test.mjs
import { register } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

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
const { TRIALS, STAT_KEYS, RUN_KEYS, CHAPTER_KEYS, PAR, MEDALS, passes, evalTrials, evalMedals, trialStats, evalRun, starCount, clockTime } = await import(GAME + 'game/trials.js');
const { CHAPTERS } = await import(GAME + 'game/chapters.js');
const { emptyMeta, migrate, recordRun } = await import(GAME + 'game/meta.js');
const { EventBus } = await import(GAME + 'core/events.js');
const { createStory } = await import(GAME + 'game/story.js');
const { createLedger } = await import(GAME + 'game/ledger.js');
const STORY_SRC = readFileSync(new URL(GAME + 'game/story.js', import.meta.url), 'utf8');

const F3 = [false, false, false];

test('trials: every chapter has exactly three, the first is the clear, each stat is known', () => {
  assert.deepEqual(Object.keys(TRIALS).sort(), CHAPTERS.map((c) => c.id).sort(), 'one entry per chapter, no strays');
  for (const c of CHAPTERS) {
    const ts = TRIALS[c.id];
    assert.equal(ts.length, 3, c.id);
    assert.deepEqual({ stat: ts[0].stat, op: ts[0].op, value: ts[0].value }, { stat: 'won', op: '==', value: 1 }, `${c.id}: star 1 is the clear`);
    assert.equal(new Set(ts.map((t) => t.id)).size, 3, `${c.id}: ids unique`);
    for (const t of ts) {
      assert.ok(STAT_KEYS.includes(t.stat), `${c.id}.${t.id}: ${t.stat} in STAT_KEYS`);
      assert.ok(['<=', '>=', '=='].includes(t.op), `${c.id}.${t.id}: op ${t.op}`);
      assert.ok(Number.isFinite(t.value), `${c.id}.${t.id}: value`);
      assert.ok(typeof t.label === 'string' && t.label.length > 4, `${c.id}.${t.id}: label`);
    }
    assert.ok(PAR[c.id] > 0, `${c.id}: a par time`);
  }
  assert.equal(new Set(STAT_KEYS).size, STAT_KEYS.length, 'no stat twice');
});

test("trials: each chapter stat a trial tests is set in the chapter's script (S.stats.<name> in story.js)", () => {
  const used = new Set();
  for (const ts of Object.values(TRIALS)) for (const t of ts) if (t.stat !== 'won') used.add(t.stat);
  for (const k of used) {
    if (RUN_KEYS.includes(k)) {
      // derived by trialStats() from the payload; perfects and maxChain the story tallies itself
      if (k === 'perfects' || k === 'maxChain') assert.match(STORY_SRC, new RegExp(`S\\.stats\\.${k}\\b`), k);
      continue;
    }
    assert.ok(CHAPTER_KEYS.includes(k), k);
    assert.match(STORY_SRC, new RegExp(`S\\.stats\\.${k}\\s*(=|\\+\\+|\\+=)`), `${k} is set in story.js`);
  }
});

test('trials: evalTrials truth tables', () => {
  const le = { stat: 'time', op: '<=', value: 10 };
  const ge = { stat: 'perfects', op: '>=', value: 3 };
  const eq = { stat: 'surgeHits', op: '==', value: 0 };
  // <=
  assert.equal(passes({ time: 9.99 }, le), true);
  assert.equal(passes({ time: 10 }, le), true);
  assert.equal(passes({ time: 10.01 }, le), false);
  assert.equal(passes({ time: Infinity }, le), false);
  // >=
  assert.equal(passes({ perfects: 2 }, ge), false);
  assert.equal(passes({ perfects: 3 }, ge), true);
  assert.equal(passes({ perfects: 4 }, ge), true);
  // ==
  assert.equal(passes({ surgeHits: 0 }, eq), true);
  assert.equal(passes({ surgeHits: 1 }, eq), false);
  // a stat not set (a part skipped from a checkpoint), or not a number, fails every op
  for (const t of [le, ge, eq]) {
    assert.equal(passes({}, t), false);
    assert.equal(passes({ [t.stat]: '0' }, t), false);
    assert.equal(passes({ [t.stat]: NaN }, t), false);
    assert.equal(passes(null, t), false);
  }
  assert.equal(passes({ time: 1 }, { stat: 'time', op: '<', value: 10 }), false, 'an unknown op fails');
  // all eight combinations of three trials
  const trials = [{ stat: 'won', op: '==', value: 1 }, ge, le];
  for (let mask = 0; mask < 8; mask++) {
    const s = { won: mask & 1 ? 1 : 0, perfects: mask & 2 ? 3 : 2, time: mask & 4 ? 10 : 11 };
    assert.deepEqual(evalTrials(s, trials), [!!(mask & 1), !!(mask & 2), !!(mask & 4)], `mask ${mask}`);
  }
  assert.deepEqual(evalTrials({ won: 1 }, undefined), F3, 'no trials: none won');
  assert.deepEqual(evalTrials({ won: 1 }, [trials[0]]), [true, false, false]);
  assert.equal(starCount([true, false, true]), 2);
  assert.equal(starCount(null), 0);
});

test('trials: the medals and trialStats', () => {
  assert.deepEqual(MEDALS.map((m) => m.id), ['untouched', 'swift', 'noRetreat']);
  const s = trialStats({ won: true, time: PAR.alone, hpLost: 0, retries: 0, kills: 4, stats: { perfects: 3, maxChain: 7, maxHp: 100, attacked: true } });
  assert.deepEqual(evalMedals(s, 'alone'), ['untouched', 'swift', 'noRetreat']);
  assert.deepEqual(evalMedals({ ...s, time: PAR.alone + 0.5 }, 'alone'), ['untouched', 'noRetreat']);
  assert.deepEqual(evalMedals(s, 'nowhere'), ['untouched', 'noRetreat'], 'no par, no Speed of Achilles');
  assert.deepEqual(evalMedals({ ...s, won: 0 }, 'alone'), [], 'a lost run earns none');
  assert.equal(s.perfects, 3);
  assert.equal(s.maxChain, 7);
  assert.equal(s.attacked, undefined, 'only known stats are kept');
  assert.equal(trialStats({ hpLost: 30, stats: { maxHp: 120 } }).hpLostPct, 25);
  assert.equal(trialStats({ hpLost: 30, maxHp: 200 }).hpLostPct, 15);
  assert.equal(trialStats({ hpLost: -5 }).hpLost, 0);
  // picked up at a checkpoint: only the part after it was timed, so no time trial or par
  const resumed = trialStats({ won: true, time: 20, resume: 'flood', retries: 1 });
  assert.equal(resumed.time, Infinity);
  // and its health lost counts only from the checkpoint: no Untouched
  assert.deepEqual(evalRun('hector', { won: true, hpLost: 0, retries: 1, resume: 'duel', time: 50, stats: { hectorAnswer: 1 } }).medals, []);
  assert.deepEqual(evalRun('hector', { won: true, hpLost: 0, retries: 1, time: 50, stats: { hectorAnswer: 1 } }).medals, ['untouched', 'swift']);
  assert.deepEqual(evalRun('quarrel', { won: true, time: 20, resume: 'x', stats: { stillBreaks: 0 } }).stars, [true, true, false]);
  assert.deepEqual(evalRun('quarrel', { won: true, time: 170, stats: { stillBreaks: 0 } }).stars, [true, true, true]);
  assert.deepEqual(evalRun('quarrel', { won: true, time: 170, stats: { stillBreaks: 2 } }).stars, [true, false, true]);
  assert.equal(clockTime(95.4), '1:35');
  assert.equal(clockTime(0), '–');
});

test('meta: the laurels are kept per trial (the best of each) and the medals as a union', () => {
  assert.deepEqual(migrate({ chapters: { quarrel: { stars: 2 } } }).chapters.quarrel.stars, [true, true, false], 'an old count reads as the first n');
  assert.deepEqual(migrate({ chapters: { quarrel: { stars: [true, 'yes', true, true] } } }).chapters.quarrel.stars, [true, false, true]);
  const run = (over) => ({ id: 'river', won: true, score: 500, kills: 5, time: 400, hpLost: 10, retries: 1, difficulty: 'hero', ...over });
  let m = recordRun(emptyMeta(), run({ stats: { surgeHits: 0, asteropaeusSpear: 0 } }));
  assert.deepEqual(m.chapters.river.stars, [true, true, false]);
  assert.deepEqual(m.chapters.river.medals, []);
  m = recordRun(m, run({ stats: { surgeHits: 3, asteropaeusSpear: 1 }, retries: 0 }));
  assert.deepEqual(m.chapters.river.stars, [true, true, true], 'a laurel once won stays');
  assert.deepEqual(m.chapters.river.medals, ['noRetreat']);
  m = recordRun(m, run({ stats: {}, hpLost: 0, retries: 0, time: 100 }));
  assert.deepEqual(m.chapters.river.medals, ['noRetreat', 'untouched', 'swift']);
  // a fall earns no laurel
  const lost = recordRun(emptyMeta(), run({ won: false, stats: { surgeHits: 0 } }));
  assert.equal(lost.chapters.river, undefined);
});

/** A story with no world: complete() at once, then the end card's seconds. */
function storyCtx(holds) {
  const events = new EventBus();
  const storage = new Map();
  const player = { gear: {}, maxHp: 100, hp: 100, alive: true, kills: 2, score: 900, pos: { x: 0, y: 0, z: 0 }, setLoadout() {} };
  const ctx = {
    events, player, actors: [], world: { setScene: () => ({}) }, audio: null, settings: { difficulty: 'hero' },
    platform: { storage: { load: (k, f) => (storage.has(k) ? JSON.parse(storage.get(k)) : f), save: (k, v) => storage.set(k, JSON.stringify(v)) } },
  };
  if (holds) ctx.storyHud = { holdsResults: true };
  const story = createStory(ctx);
  ctx.ledger = createLedger(ctx);
  const log = [];
  for (const name of ['chapterResults', 'chapterComplete']) events.on(name, (e) => log.push([name, e]));
  return { ctx, story, log, events };
}

test('story: chapterResults carries the trials; with the card up chapterComplete waits for finish()', () => {
  const r = storyCtx(true);
  r.story.start(1);
  for (let i = 0; i < 30; i++) r.story.update(1 / 30);
  r.events.emit('block', { by: 'player', perfect: true });
  r.events.emit('scoreChanged', { score: 100, chain: 4, kills: 0 });
  r.story._S.stats.stillBreaks = 0;
  r.story.complete();
  for (let i = 0; i < 12 * 30; i++) r.story.update(1 / 30);
  assert.equal(r.story.state, 'results');
  assert.deepEqual(r.log.map((e) => e[0]), ['chapterResults']);
  const res = r.log[0][1];
  assert.equal(res.id, CHAPTERS[0].id);
  assert.equal(res.trials, TRIALS[CHAPTERS[0].id]);
  assert.deepEqual(res.stars, [true, true, true]);
  assert.deepEqual(res.prevStars, F3);
  assert.equal(res.stats.perfects, 1);
  assert.equal(res.stats.maxChain, 4);
  assert.equal(res.stats.maxHp, 100);
  assert.equal(res.newBest, true);
  assert.equal(res.kleosGained, 9 + 2 + 20);
  assert.ok(res.medals.includes('noRetreat'));
  assert.equal(r.ctx.ledger.meta.kleos, 0, 'nothing recorded before Continue');
  assert.equal(r.story.finish(), true);
  assert.equal(r.story.state, 'done');
  assert.equal(r.story.finish(), false, 'once');
  assert.deepEqual(r.log.map((e) => e[0]), ['chapterResults', 'chapterComplete']);
  const rec = r.ctx.ledger.meta.chapters[CHAPTERS[0].id];
  assert.deepEqual(rec.stars, [true, true, true]);
  assert.equal(r.ctx.ledger.meta.kleos, 31);
  r.story.stop();
});

test('story: with no results card chapterComplete follows chapterResults at once; leaving the card counts the clear', () => {
  const r = storyCtx(false);
  r.story.start(1);
  r.story.complete();
  for (let i = 0; i < 12 * 30; i++) r.story.update(1 / 30);
  assert.equal(r.story.state, 'done');
  assert.deepEqual(r.log.map((e) => e[0]), ['chapterResults', 'chapterComplete']);

  const q = storyCtx(true);
  q.story.start(1);
  q.story.complete();
  for (let i = 0; i < 12 * 30; i++) q.story.update(1 / 30);
  assert.equal(q.story.state, 'results');
  q.ctx.mode = 'title'; // Quit from the pause menu
  q.story.stop();
  assert.deepEqual(q.log.map((e) => e[0]), ['chapterResults', 'chapterComplete']);
  assert.equal(q.ctx.ledger.meta.chapters[CHAPTERS[0].id].clears, 1);
  assert.equal(q.log[1][1].left, true, 'main.js does not sail on');

  // Restart from the pause menu: stop() runs with the mode already 'battle'; the clear still counts.
  const b = storyCtx(true);
  b.story.start(1);
  b.story.complete();
  for (let i = 0; i < 12 * 30; i++) b.story.update(1 / 30);
  b.ctx.mode = 'battle';
  b.story.stop();
  assert.deepEqual(b.log.map((e) => e[0]), ['chapterResults', 'chapterComplete']);
  assert.equal(b.log[1][1].left, true);
  assert.equal(b.ctx.ledger.meta.chapters[CHAPTERS[0].id].clears, 1);
});

test('story: perfect blocks after the clear add no Kleos the results card does not show', () => {
  const r = storyCtx(true);
  r.story.start(1);
  r.story.complete();
  r.events.emit('block', { by: 'player', perfect: true }); // the end card
  for (let i = 0; i < 12 * 30; i++) r.story.update(1 / 30);
  assert.equal(r.story.state, 'results');
  for (let i = 0; i < 5; i++) r.events.emit('block', { by: 'player', perfect: true }); // the results card
  const shown = r.log[0][1].kleosGained;
  r.story.finish();
  assert.equal(r.ctx.ledger.meta.kleos, shown);
  assert.equal(r.ctx.ledger.lastResult.kleosGained, shown);
  r.story.stop();
});
