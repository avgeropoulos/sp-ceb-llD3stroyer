/**
 * Campaign data for game/waves.js (DESIGN.md §13). PURE: plain data, no imports, no DOM.
 * Sources: Herodotus 7.210–7.228, Plutarch (Moralia 225C–D), Diodorus 11.9.
 */

/** World x of the ally line slots (z ≈ 0, §11). The player holds x = 0. */
export const ALLY_SLOTS = Object.freeze([-4.2, -2.8, -1.4, 1.4, 2.8, 4.2, 5.6]);
/** Leonidas holds the slot on the player's left. */
export const LEONIDAS_X = -1.4;

/**
 * Every spoken line. `speaker` is one of the §12 voice speakers. The Greeks speak Greek from
 * recorded clips (audio/voicebank.js: the variants, their Greek and English); `text` and `greek`
 * here are the fallback when a line has no clip. The Narrator stays English text-to-speech.
 */
export const VOICE = Object.freeze({
  herald: { speaker: 'Herald', text: 'Thus says King Xerxes to Leonidas: hand over your arms.' },
  molonLabe: { speaker: 'Leonidas', text: 'Come and take them.', greek: 'ΜΟΛΩΝ ΛΑΒΕ' },
  arrowsHideSun: { speaker: 'Trachinian', text: 'Their arrows are so many they hide the sun!' },
  fightInShade: { speaker: 'Dienekes', text: 'Good news. Then we shall fight in the shade.' },
  holdTheLine: { speaker: 'Leonidas', text: 'Hold the line!' },
  shieldsUp: { speaker: 'Leonidas', text: 'Shields up!' },
  warcry: { speaker: 'Leonidas', text: 'Alalai!' },
  immortals: { speaker: 'Lookout', text: 'The Immortals! Hydarnes leads them!' },
  anopaia: {
    speaker: 'Lookout',
    text: 'The Phocians have abandoned the Anopaia path! Ephialtes is leading the Immortals over the mountain!',
  },
  breakfast: { speaker: 'Leonidas', text: 'Eat your breakfast as men who will dine in Hades.' },
  tegeans: { speaker: 'Narrator', text: 'The Tegeans take the line.' },
  swords: { speaker: 'Dienekes', text: 'Our spears are broken. Swords!' },
  respite: { speaker: 'Leonidas', text: 'You proved yourselves brave men.' },
  kolonos: { speaker: 'Dienekes', text: 'Fall back to the hillock! Close ranks, all of you!' }, // Herodotus 7.225
});

/** Lines Leonidas speaks in battle; Dienekes takes them over once Leonidas has fallen. */
export const LEONIDAS_BATTLE_LINES = Object.freeze(['holdTheLine', 'shieldsUp', 'warcry', 'respite']);

/** Melee kinds a wave can contain (archers are listed separately and never count toward `alive`). */
export const MELEE_KINDS = Object.freeze(['levy', 'sparabara', 'immortal', 'captain']);

/**
 * The campaign. Days 1–2 are lists of waves; Day 3 is three phases.
 * Wave fields: kind counts, `alive` (max melee alive at once), `volleyEvery` (s, 0/absent = none).
 * A wave with archers only gets volleys while some of them stand; fewer archers, thinner volleys.
 * `vanguard`: the first `count` men of the entry's first wave stand in a rank at z ≈ `z` through
 * the intro (the herald's audience) and set out at waveStart.
 */
export const DAYS = [
  {
    day: 1, time: 'morning', title: 'The First Day', subtitle: 'The Medes and Kissians', allies: true,
    intro: ['herald', 'molonLabe'],
    vanguard: { count: 4, z: -16 },
    waves: [
      { levy: 8, alive: 4, subtitle: 'Medes and Kissians' },
      { levy: 12, alive: 5, subtitle: 'Many men, but few warriors' },
      { levy: 12, archer: 2, alive: 6, volleyEvery: 0, subtitle: 'Bowmen behind them' },
      { levy: 6, sparabara: 6, alive: 6, subtitle: 'A wall of wicker shields' },
    ],
  },
  {
    day: 1, time: 'dusk', title: 'The Immortals', subtitle: "Hydarnes leads the King's Ten Thousand",
    intro: ['immortals'],
    waves: [
      { immortal: 8, archer: 3, volleyEvery: 30, alive: 6, subtitle: 'The Ten Thousand' },
      { immortal: 10, captain: 1, archer: 3, volleyEvery: 24, alive: 7, subtitle: 'A Saka axeman leads them',
        // Hydarnes himself (Herodotus 7.83, 7.211): driven off, not slain; he lives to lead the Anopaia march.
        boss: { kind: 'immortal', name: 'Hydarnes', title: 'Commander of the Ten Thousand', hp: 540, damage: 30, guard: 0.4, scale: 1.18, delay: 16 } },
    ],
    // Herodotus 7.212
    endCard: 'Three times, it is said, the King leapt from his throne in fear for his army.',
    endSource: 'Herodotus 7.212',
  },
  {
    day: 2, time: 'noon', title: 'The Second Day', subtitle: 'The Greeks hold the pass city by city', allies: true,
    intro: [],
    waves: [
      { levy: 8, sparabara: 6, archer: 3, volleyEvery: 26, alive: 7, subtitle: 'Fresh levies and shield-bearers' },
      { immortal: 8, sparabara: 4, captain: 1, archer: 3, volleyEvery: 22, alive: 8, subtitle: 'The Immortals again' },
      { levy: 6, immortal: 8, captain: 1, archer: 4, volleyEvery: 20, alive: 9, subtitle: 'Picked men of every nation' },
    ],
  },
  {
    // Herodotus 7.211: the Lakedaimonians' ruse, the turn and the slaughter of the pursuers.
    day: 2, time: 'afternoon', title: 'The Feigned Retreat', subtitle: 'They turn their backs, as if in flight',
    intro: [],
    waves: [
      { levy: 16, alive: 10, subtitle: 'The Persians pursue with a great shout' },
      { levy: 6, immortal: 10, archer: 3, volleyEvery: 22, alive: 10, subtitle: 'Then the Spartans wheel about' },
    ],
    endCard: 'They turned their backs as if in flight, and when the barbarians pursued with shouting and clatter, they wheeled about and slew them past counting.',
    endSource: 'Herodotus 7.211',
  },
  {
    // Diodorus 11.10: on the last night Leonidas led the Greeks against the Persian camp.
    day: 2, time: 'nightfall', title: 'The Night Raid', subtitle: 'Leonidas leads a sally into the dark',
    intro: ['warcry'],
    waves: [
      { levy: 14, alive: 10, subtitle: 'The camp wakes in terror' },
      { levy: 4, immortal: 10, captain: 1, alive: 9, subtitle: "The King's own guard" },
    ],
    endCard: 'In the dark the Persians ran together and slew one another, taking their own men for Greeks.',
    endSource: 'Diodorus 11.10',
  },
  {
    day: 3, time: 'dawn', battleTime: 'morning', title: 'The Third Day', subtitle: 'The Anopaia path',
    intro: ['anopaia', 'breakfast'],
    phases: [
      {
        id: 'A', title: 'Into the wider pass', subtitle: 'They go out beyond the wall to meet them',
        respite: { seconds: 12, heal: 0.2, refill: true, helot: true, allies: false },
        waves: [
          { levy: 8, immortal: 6, alive: 10, volleyEvery: 18, subtitle: 'Driven on with whips' },
          { levy: 8, immortal: 8, alive: 10, volleyEvery: 16, subtitle: 'Driven on with whips' },
          { levy: 8, immortal: 10, alive: 10, volleyEvery: 14, subtitle: 'Driven on with whips' },
        ],
      },
      {
        id: 'B', title: "Over Leonidas' body", subtitle: 'Leonidas has fallen', killAlly: 'Leonidas',
        noRefill: true, lull: 6, // 7.224–225: four times they drove the Persians back
        waves: [
          { immortal: 8, captain: 1, alive: 9, surge: true },
          { immortal: 8, captain: 1, alive: 9, surge: true },
          { immortal: 8, captain: 1, alive: 9, surge: true },
          { immortal: 8, captain: 1, alive: 9, surge: true },
        ],
      },
      {
        id: 'C', title: 'The Kolonos',
        // Herodotus 7.225
        subtitle: 'They defended themselves with swords, those who still had them, and with hands and teeth.',
        fade: 2, endless: true, swordOnly: true,
        intro: ['kolonos'], // spoken as the fade ends
        endlessWave: { levy: 0.3, immortal: 0.7, alive: 12, behindShare: 0.4 },
        // Volleys never overlap (each lasts 5.5 s from warning to end).
        volley: { first: 10, start: 10, step: 0.5, min: 7 },
      },
    ],
  },
];

/**
 * Respite rules for Days 1–2 (Day 3 phase A carries its own). Motion mode keeps a longer rest for
 * the sword arm. Every respite tops the bundle up to `spears` (dayStart refills it fully).
 */
export const RESPITE = Object.freeze({ motion: 18, touch: 10, readyAfter: 3, heal: 0.35, spears: 5 });

/**
 * Spawning rules (§13). The front ranks form up 20–26 m out (clear of the fight, a short walk);
 * archers come from further back and walk up to their firing line (z −26…−31). The next wave's
 * first men set out `respiteLead` s before a respite ends.
 */
export const SPAWN = Object.freeze({
  interval: [1.2, 2.0],
  front: { x: [-6, 7], z: [-26, -20] },
  archer: { x: [-6, 7], z: [-45, -35] },
  behind: { x: [-3, 3], z: [30, 40] },
  firstVolley: 12,
  respiteLead: 6,
});

/** Seconds a title card stays up; the HUD fades it. */
export const CARD_SECONDS = 5;

/** Seconds between a fatal blow and `gameOver`. */
export const GAME_OVER_DELAY = 3.2;

/** Index of the first DAYS entry of a day (1–3). */
export function firstEntryOfDay(day) {
  for (let i = 0; i < DAYS.length; i++) if (DAYS[i].day === day) return i;
  return 0;
}

/** Sum of melee enemies in a wave definition. */
export function meleeCount(wave) {
  let n = 0;
  for (const k of MELEE_KINDS) n += wave[k] || 0;
  return n;
}
