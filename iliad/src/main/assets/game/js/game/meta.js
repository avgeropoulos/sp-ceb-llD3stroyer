/**
 * The lasting save across runs (PURE: no DOM, no three): Kleos (glory), per-chapter records,
 * lifetime counters, and the slots the later systems fill (achievements, heroes, the armoury,
 * the Siege, the daily trial). game/ledger.js keeps it under META_KEY through platform.storage.
 *
 * Every reducer returns a new object and leaves its input untouched; migrate() never throws.
 * run = { id, won, score, kills, time, hpLost, perfects, combos: { id: n }, maxChain, retries,
 * difficulty, rages?, spearKills?, stats? } (stats: the chapter's own, game/trials.js).
 */
import { evalRun } from './trials.js';

export const META_KEY = 'iliad.meta';
export const META_VERSION = 1;

/** Kleos multiplier per difficulty (main.js settings.difficulty). */
export const KLEOS_DIFFICULTY = { story: 0.75, hero: 1, legend: 1.5 };

/** Kleos for a cleared chapter, on top of the score's share. */
export const KLEOS_CLEAR = 20;
/** Kleos per perfect block. */
export const KLEOS_PERFECT = 2;

/** A fresh save. */
export function emptyMeta() {
  return {
    v: META_VERSION,
    kleos: 0,
    spent: 0,
    chapters: {},
    counters: { kills: 0, perfects: 0, combos: {}, rages: 0, spearKills: 0, deaths: 0 },
    /** Best of any run: score, kills, the furthest chapter (folded in from the old iliad.best). */
    record: { score: 0, kills: 0, day: 0 },
    achievements: {},
    heroes: {},
    armoury: { owned: [], equipped: {} },
    siege: { bestWave: 0, bestScore: 0 },
    daily: { date: null, streak: 0, done: false },
  };
}

/** A finite, non-negative number (0 otherwise). */
function num(x) {
  const n = +x;
  return Number.isFinite(n) && n > 0 ? n : 0;
}
const isObj = (o) => !!o && typeof o === 'object' && !Array.isArray(o);

/** { key: count } with only finite non-negative counts. */
function countMap(o) {
  const out = {};
  if (!isObj(o)) return out;
  for (const k of Object.keys(o)) out[k] = num(o[k]);
  return out;
}

/**
 * The chapter's laurels: three booleans, one per trial (game/trials.js). An older save's count n
 * reads as the first n.
 */
function starsOf(x) {
  if (Array.isArray(x)) return [x[0] === true, x[1] === true, x[2] === true];
  const n = num(x);
  return [n >= 1, n >= 2, n >= 3];
}

function chapterRecord(c) {
  const r = isObj(c) ? c : {};
  return {
    best: num(r.best),
    bestTime: num(r.bestTime),
    clears: num(r.clears),
    stars: starsOf(r.stars),
    medals: Array.isArray(r.medals) ? r.medals.filter((m) => typeof m === 'string') : [],
  };
}

/**
 * A well-formed save from whatever storage held (null, garbage, an older shape). With no save yet,
 * the old iliad.best { score, kills, day } seeds the record and the kill counter.
 */
export function migrate(raw, legacyBest) {
  const m = emptyMeta();
  if (!isObj(raw)) {
    if (isObj(legacyBest)) {
      m.record.score = num(legacyBest.score);
      m.record.kills = num(legacyBest.kills);
      m.record.day = num(legacyBest.day);
      m.counters.kills = m.record.kills;
    }
    return m;
  }
  m.kleos = num(raw.kleos);
  m.spent = Math.min(num(raw.spent), m.kleos);
  if (isObj(raw.chapters)) {
    for (const id of Object.keys(raw.chapters)) m.chapters[id] = chapterRecord(raw.chapters[id]);
  }
  const c = isObj(raw.counters) ? raw.counters : {};
  m.counters.kills = num(c.kills);
  m.counters.perfects = num(c.perfects);
  m.counters.combos = countMap(c.combos);
  m.counters.rages = num(c.rages);
  m.counters.spearKills = num(c.spearKills);
  m.counters.deaths = num(c.deaths);
  const r = isObj(raw.record) ? raw.record : {};
  m.record.score = num(r.score);
  m.record.kills = num(r.kills);
  m.record.day = num(r.day);
  if (isObj(raw.achievements)) m.achievements = { ...raw.achievements };
  if (isObj(raw.heroes)) m.heroes = { ...raw.heroes };
  const a = isObj(raw.armoury) ? raw.armoury : {};
  m.armoury.owned = Array.isArray(a.owned) ? a.owned.filter((x) => typeof x === 'string') : [];
  m.armoury.equipped = isObj(a.equipped) ? { ...a.equipped } : {};
  const s = isObj(raw.siege) ? raw.siege : {};
  m.siege.bestWave = num(s.bestWave);
  m.siege.bestScore = num(s.bestScore);
  const d = isObj(raw.daily) ? raw.daily : {};
  m.daily.date = typeof d.date === 'string' ? d.date : null;
  m.daily.streak = num(d.streak);
  m.daily.done = d.done === true;
  return m;
}

/** Kleos earned by a run: a hundredth of the score, perfect blocks and the clear, × difficulty. */
export function kleosFor(run) {
  if (!isObj(run)) return 0;
  const mul = KLEOS_DIFFICULTY[run.difficulty] ?? 1;
  const base = Math.floor(num(run.score) / 100) + KLEOS_PERFECT * Math.floor(num(run.perfects)) + (run.won ? KLEOS_CLEAR : 0);
  return Math.floor(base * mul);
}

/** Kleos not yet spent. */
export function kleosLeft(meta) {
  return Math.max(0, num(meta && meta.kleos) - num(meta && meta.spent));
}

/** The save with partial counters added: { kills, perfects, combos: { id: n }, rages, spearKills, deaths }. */
export function addCounters(meta, partial) {
  const c = meta.counters;
  const p = isObj(partial) ? partial : {};
  const combos = { ...c.combos };
  if (isObj(p.combos)) for (const k of Object.keys(p.combos)) combos[k] = num(combos[k]) + num(p.combos[k]);
  return {
    ...meta,
    counters: {
      kills: c.kills + num(p.kills),
      perfects: c.perfects + num(p.perfects),
      combos,
      rages: c.rages + num(p.rages),
      spearKills: c.spearKills + num(p.spearKills),
      deaths: c.deaths + num(p.deaths),
    },
  };
}

/**
 * The save after a run ends: its counters are added; a won run also earns its Kleos and updates
 * the chapter record (best score, fastest time, clears, each laurel ever won, the medals) and the
 * overall record. A run resumed from a checkpoint (run.resume set) timed only the part after it,
 * so it leaves bestTime alone (and meets no time trial).
 */
export function recordRun(meta, run) {
  if (!isObj(run)) return meta;
  let m = addCounters(meta, run);
  if (!run.won) return m;
  const id = typeof run.id === 'string' && run.id ? run.id : null;
  const chapters = { ...m.chapters };
  if (id) {
    const old = chapterRecord(chapters[id]);
    const time = run.resume ? 0 : num(run.time);
    const won = evalRun(id, run);
    const medals = old.medals.slice();
    for (const md of won.medals) if (!medals.includes(md)) medals.push(md);
    chapters[id] = {
      ...old,
      stars: old.stars.map((s, i) => s || won.stars[i]),
      medals,
      best: Math.max(old.best, num(run.score)),
      bestTime: time > 0 && (old.bestTime === 0 || time < old.bestTime) ? time : old.bestTime,
      clears: old.clears + 1,
    };
  }
  const r = m.record;
  m = {
    ...m,
    kleos: m.kleos + kleosFor(run),
    chapters,
    record: { score: Math.max(r.score, num(run.score)), kills: Math.max(r.kills, num(run.kills)), day: Math.max(r.day, num(run.number)) },
  };
  return m;
}

/** The save with n Kleos spent, or false if there is not enough left. */
export function spendKleos(meta, n) {
  const cost = num(n);
  if (cost > kleosLeft(meta)) return false;
  return { ...meta, spent: meta.spent + cost };
}
