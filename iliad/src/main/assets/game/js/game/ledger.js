/**
 * The per-run event ledger: tallies a chapter's kills, perfect blocks, combos, rages and hurt from
 * the event bus, and at the chapter's end folds the run into the lasting save (game/meta.js),
 * which it keeps under META_KEY through ctx.platform.storage. Event handlers only; no frame work.
 *
 * ledger.meta is the current save, ledger.run the run in progress, and ledger.lastResult
 * { kleosGained, newBest } what the last cleared chapter earned (for the results screen).
 */
import { META_KEY, migrate, recordRun, addCounters, kleosFor } from './meta.js';

function freshRun() {
  return { id: null, number: 0, won: false, score: 0, kills: 0, hits: 0, time: 0, hpLost: 0, perfects: 0, combos: {}, maxChain: 0, rages: 0, spearKills: 0, retries: 0, resume: null, difficulty: 'hero' };
}

const fin = (x) => (Number.isFinite(x) && x > 0 ? x : 0);

export function createLedger(ctx) {
  const ev = ctx.events;
  const storage = () => (ctx.platform && ctx.platform.storage) || null;

  function load() {
    const s = storage();
    let raw = null;
    let legacy = null;
    try {
      raw = s ? s.load(META_KEY, null) : null;
      legacy = s && raw == null ? s.load('iliad.best', null) : null;
    } catch (err) {
      raw = null;
    }
    return migrate(raw, legacy);
  }

  function save() {
    const s = storage();
    if (!s) return;
    try {
      s.save(META_KEY, L.meta);
    } catch (err) {
      /* storage full or unavailable: the save stays in memory */
    }
  }

  const L = {
    meta: load(),
    run: freshRun(),
    lastResult: { kleosGained: 0, newBest: false },
    /** Rereads the save from storage (tests; a restored backup). */
    reload() {
      L.meta = load();
      return L.meta;
    },
    save,
  };

  /** The run's counters, as addCounters() takes them. */
  const runCounters = (r) => ({ kills: r.kills, perfects: r.perfects, combos: r.combos, rages: r.rages, spearKills: r.spearKills });

  ev.on('chapterStart', (e) => {
    const r = freshRun();
    r.id = (e && e.id) || null;
    r.number = (e && e.chapter) | 0;
    r.difficulty = (ctx.settings && ctx.settings.difficulty) || 'hero';
    r.resume = (e && typeof e.resume === 'string' && e.resume) || null;
    L.run = r;
  });
  ev.on('hit', (e) => {
    if (e && e.byPlayer && !e.stun) L.run.hits++;
  });
  ev.on('kill', (e) => {
    if (!e || !e.byPlayer) return;
    L.run.kills++;
    if (e.spear) L.run.spearKills++;
  });
  ev.on('block', (e) => {
    if (e && e.by === 'player' && e.perfect) L.run.perfects++;
  });
  ev.on('combo', (e) => {
    if (!e || typeof e.id !== 'string') return;
    const c = L.run.combos;
    c[e.id] = (c[e.id] || 0) + 1;
  });
  ev.on('rage', (e) => {
    if (e && e.on) L.run.rages++;
  });
  ev.on('scoreChanged', (e) => {
    if (e && e.chain > L.run.maxChain) L.run.maxChain = e.chain;
  });
  ev.on('playerHurt', (e) => {
    if (e) L.run.hpLost += fin(e.damage);
  });

  ev.on('chapterComplete', (e) => {
    const r = L.run;
    const p = e || {};
    if (typeof p.id === 'string') r.id = p.id;
    if (p.number) r.number = p.number | 0;
    r.won = true;
    r.score = fin(p.score);
    if (Number.isFinite(p.kills)) r.kills = Math.max(0, p.kills);
    if (Number.isFinite(p.time)) r.time = fin(p.time);
    if (Number.isFinite(p.hpLost)) r.hpLost = fin(p.hpLost);
    if (Number.isFinite(p.retries)) r.retries = fin(p.retries);
    if (typeof p.difficulty === 'string') r.difficulty = p.difficulty;
    // The chapter's own stats, for its trials (game/trials.js, meta.js recordRun).
    if (p.stats && typeof p.stats === 'object') r.stats = p.stats;
    // The perfect blocks story.js counted (none after the clear), so the Kleos matches the results card.
    if (p.stats && Number.isFinite(p.stats.perfects)) r.perfects = fin(p.stats.perfects);
    // A run resumed from a checkpoint timed only the part after it (story.js resets S.t).
    if ('resume' in p) r.resume = (typeof p.resume === 'string' && p.resume) || null;
    const prev = r.id && L.meta.chapters[r.id];
    const newBest = r.score > 0 && (!prev || r.score > prev.best);
    const kleosGained = kleosFor(r);
    L.meta = recordRun(L.meta, r);
    L.lastResult = { kleosGained, newBest };
    save();
    L.run = freshRun();
  });

  ev.on('gameOver', (e) => {
    const r = L.run;
    if (e && Number.isFinite(e.kills)) r.kills = Math.max(0, e.kills);
    L.meta = addCounters(L.meta, { ...runCounters(r), deaths: 1 });
    save();
    L.run = freshRun();
  });

  return L;
}
