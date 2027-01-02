/**
 * The trials of each chapter (PURE: no DOM, no three): three laurels and the named medals a cleared
 * chapter can earn. game/story.js sends the stats with 'chapterResults' (ui/story-hud.js shows
 * them) and game/meta.js keeps the best of each in the chapter's record.
 *
 * A trial is { id, label, stat, op: '<=' | '>=' | '==', value }. The first laurel of every chapter
 * is the clear itself. The stats are the run's (RUN_KEYS, filled by trialStats() from the
 * chapterComplete payload) or the chapter's own, which story.js sets in S.stats where they happen.
 */

/** Stats every run has: trialStats() derives them from the chapterComplete payload. */
export const RUN_KEYS = Object.freeze(['won', 'time', 'hpLost', 'hpLostPct', 'retries', 'kills', 'perfects', 'maxChain']);

/** Stats a chapter script sets in S.stats (game/story.js). */
export const CHAPTER_KEYS = Object.freeze([
  'stillBreaks', // quarrel, priam: times he moved after he began to stand still before Athena, or to kneel
  'shipsLost', // thersites: runners that reached the ships
  'thersitesTime', // thersites: s from "Silence Thersites" to the blow, his warning line not counted
  'spearCaught', // duel: 1 if Paris' spear was taken on the shield
  'parisSpeared', // duel: 1 if the throw at Paris struck him
  'backTurned', // diomedes: 1 if he turned his back on Ares while he gave ground
  'aresParries', // diomedes: blows that wounded Ares just after a perfect block of his
  'ajaxHits', // farewell: blows landed on Ajax before nightfall, past his shield
  'dolonGap', // dolon: m Dolon still had to run to the Trojan watch when he was caught
  'rhesusAsleep', // dolon: 1 if Rhesus died in his sleep
  'shoutWait', // trench: s spent waiting on the three shouts, the lines between them not counted
  'drives', // returns: Charge of the Myrmidons (combo 'drive') landed
  'aeneasHurt', // returns: 1 if Aeneas fell below 45% health before Poseidon lifted him away
  'surgeHits', // river: surges of the river that struck him
  'asteropaeusSpear', // river: 1 if Asteropaeus died to a thrown spear
  'hectorGap', // hector: the furthest Hector got ahead in the chase, m
  'hectorAnswer', // hector: 1 if Hector died to the Death of Hector (combo 'answer', the execute)
  'raceMargin', // games: s the nearest rival still had to run when he crossed the line
  'ajaxSlipped', // games: 1 if Athena had to trip Ajax in the dung
  'alarmPeak', // priam: 0..1, the highest the alarm of the watch rose on the way to the ships
]);

/** Every stat a trial may test. */
export const STAT_KEYS = Object.freeze([...RUN_KEYS, ...CHAPTER_KEYS]);

const WON = Object.freeze({ id: 'won', label: 'Clear the chapter', stat: 'won', op: '==', value: 1 });
const t = (id, label, stat, op, value) => Object.freeze({ id, label, stat, op, value });

/**
 * Three trials per chapter. Values are first guesses, to be set by playtest (the times above all:
 * a chapter's length is mostly its spoken lines).
 */
export const TRIALS = Object.freeze({
  quarrel: Object.freeze([WON, t('still', 'Stand still for Athena at the first try', 'stillBreaks', '==', 0), t('quick', 'Finish within 3:00', 'time', '<=', 180)]),
  thersites: Object.freeze([WON, t('ships', 'No runner reaches the ships', 'shipsLost', '==', 0), t('sceptre', 'Strike Thersites within 20 s', 'thersitesTime', '<=', 20)]),
  duel: Object.freeze([WON, t('shield', 'Catch Paris\' spear on your shield', 'spearCaught', '==', 1), t('throw', 'Strike Paris with your thrown spear', 'parisSpeared', '==', 1)]),
  diomedes: Object.freeze([WON, t('facing', 'Give ground without turning your back', 'backTurned', '==', 0), t('parry', 'Wound Ares after a perfect block', 'aresParries', '>=', 1)]),
  farewell: Object.freeze([WON, t('blows', 'Land six blows on Ajax before nightfall', 'ajaxHits', '>=', 6), t('blocks', 'Two perfect blocks', 'perfects', '>=', 2)]),
  dolon: Object.freeze([WON, t('dolon', 'Catch Dolon 20 m short of the Trojan watch', 'dolonGap', '>=', 20), t('rhesus', 'Kill Rhesus before the camp wakes', 'rhesusAsleep', '==', 1)]),
  alone: Object.freeze([WON, t('hurt', 'Lose no more than 40% of your health', 'hpLostPct', '<=', 40), t('blocks', 'Three perfect blocks', 'perfects', '>=', 3)]),
  trench: Object.freeze([WON, t('shouts', 'Give the three shouts without delay', 'shoutWait', '<=', 6), t('quick', 'Finish within 2:00', 'time', '<=', 120)]),
  returns: Object.freeze([WON, t('drive', 'Land the Charge of the Myrmidons', 'drives', '>=', 1), t('aeneas', 'Bring Aeneas below 45% before he is lifted away', 'aeneasHurt', '==', 1)]),
  river: Object.freeze([WON, t('surges', 'No surge of the river strikes you', 'surgeHits', '==', 0), t('spear', 'Kill Asteropaeus with a thrown spear', 'asteropaeusSpear', '==', 1)]),
  hector: Object.freeze([WON, t('chase', 'Never let Hector get 15 m ahead', 'hectorGap', '<=', 15), t('answer', 'Finish Hector with the Death of Hector', 'hectorAnswer', '==', 1)]),
  games: Object.freeze([WON, t('margin', 'Win by 3 s or more', 'raceMargin', '>=', 3), t('fair', 'Win before Athena trips Ajax', 'ajaxSlipped', '==', 0)]),
  priam: Object.freeze([WON, t('unseen', 'Keep the alarm of the watch below half', 'alarmPeak', '<=', 0.45), t('still', 'Kneel to Achilles without faltering', 'stillBreaks', '==', 0)]),
});

/**
 * Par times in s for the Speed of Achilles medal. First guesses, to be set by playtest: the e2e
 * campaign bot (tests/e2e/iliad-campaign.mjs, god mode, no detours) took 140, 98, 151, 199, 203, 172,
 * 161, 79, 158, 127, 167, 51 and 193 s, a floor no player beats by much.
 */
export const PAR = Object.freeze({ quarrel: 150, thersites: 115, duel: 185, diomedes: 240, farewell: 250, dolon: 210, alone: 190, trench: 100, returns: 220, river: 190, hector: 210, games: 60, priam: 215 });

/** The named medals: test(stats, chapterId). */
export const MEDALS = Object.freeze([
  Object.freeze({ id: 'untouched', label: 'Untouched', test: (s) => !s.resumed && s.hpLost === 0 }),
  Object.freeze({ id: 'swift', label: 'Speed of Achilles', test: (s, id) => PAR[id] > 0 && s.time <= PAR[id] }),
  Object.freeze({ id: 'noRetreat', label: 'No retreat', test: (s) => s.retries === 0 }),
]);

/** Whether one trial holds for the stats (a stat not set fails it). */
export function passes(stats, trial) {
  const v = stats ? stats[trial.stat] : undefined;
  if (typeof v !== 'number' || Number.isNaN(v)) return false;
  if (trial.op === '<=') return v <= trial.value;
  if (trial.op === '>=') return v >= trial.value;
  if (trial.op === '==') return v === trial.value;
  return false;
}

/** [bool, bool, bool]: which of the three trials the stats meet (all false without trials). */
export function evalTrials(stats, trials) {
  const out = [false, false, false];
  if (!Array.isArray(trials)) return out;
  for (let i = 0; i < 3 && i < trials.length; i++) out[i] = passes(stats, trials[i]);
  return out;
}

/** The ids of the medals the stats earn on chapter `id`. */
export function evalMedals(stats, id) {
  const out = [];
  if (!stats || !stats.won) return out;
  for (const m of MEDALS) if (m.test(stats, id)) out.push(m.id);
  return out;
}

const fin = (x) => (Number.isFinite(+x) && +x > 0 ? +x : 0);

/**
 * The flat stats the trials test, from a chapterComplete payload or a ledger run:
 * { won, stats, time, hpLost, retries, kills, perfects?, maxChain?, maxHp?, resume? }. A run picked
 * up at a checkpoint timed only the part after it, so it meets no time trial (time Infinity); its
 * health lost counts only from the checkpoint too, so it earns no Untouched (resumed 1).
 */
export function trialStats(run) {
  const r = run && typeof run === 'object' ? run : {};
  const own = r.stats && typeof r.stats === 'object' ? r.stats : {};
  const out = {};
  for (const k of CHAPTER_KEYS) if (typeof own[k] === 'number') out[k] = own[k];
  const hpLost = fin(r.hpLost);
  const maxHp = fin(r.maxHp ?? own.maxHp);
  out.won = r.won === false ? 0 : 1;
  out.time = r.resume ? Infinity : fin(r.time);
  out.resumed = r.resume ? 1 : 0;
  out.hpLost = hpLost;
  out.hpLostPct = maxHp > 0 ? (100 * hpLost) / maxHp : hpLost;
  out.retries = fin(r.retries);
  out.kills = fin(r.kills);
  out.perfects = fin(own.perfects ?? r.perfects);
  out.maxChain = fin(own.maxChain ?? r.maxChain);
  return out;
}

/** { stars: [bool, bool, bool], medals: [id] } for a run of chapter `id`. */
export function evalRun(id, run) {
  const s = trialStats(run);
  return { stars: evalTrials(s, TRIALS[id]), medals: evalMedals(s, id) };
}

/** How many of the three are true. */
export const starCount = (stars) => (Array.isArray(stars) ? stars.filter(Boolean).length : 0);

/** m:ss (the results card, the Chapters grid); a dash for no time. */
export function clockTime(sec) {
  if (!Number.isFinite(sec) || sec <= 0) return '–';
  const s = Math.round(sec);
  return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}
