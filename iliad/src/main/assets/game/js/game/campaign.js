/**
 * Campaign data for game/waves.js (DESIGN.md §13). PURE: plain data, no imports, no DOM.
 *
 * The Odyssey, as Odysseus tells it to the Phaeacians (Books 9-12), then his homecoming (Books 22
 * and 24). The engine's three "days" are the three parts of the voyage; each part is a list of
 * entries (a place, a time of day and its waves). Part III is Ithaca, fought in three phases.
 * Quotations follow the Greek of the Odyssey; book and line numbers are given with each one.
 */

/** World x of the ally line slots (z ≈ 0, §11). The player holds x = 0. */
export const ALLY_SLOTS = Object.freeze([-4.2, -2.8, -1.4, 1.4, 2.8, 4.2, 5.6]);
/** The leader of the companions holds the slot on the player's left (the engine's protected ally). */
export const LEONIDAS_X = -1.4;
/** Ithaca: only Telemachus and the loyal herdsman Philoetius stand by Odysseus (Od. 22.100-115). */
export const ITHACA_SLOTS = Object.freeze([-1.4, 1.4]);

/** The three parts of the voyage (the engine's days), as the menus and the pause screen name them. */
export const PARTS = Object.freeze({
  1: 'Ismarus',
  2: 'The Wanderings',
  3: 'Ithaca',
});

/**
 * Every spoken line. `speaker` is one of the voice speakers (audio/audio.js SPEAKERS). With no
 * recorded clips, every line is spoken in English by the phone's text-to-speech, and `greek`, the
 * Homeric original in capitals, is the subtitle above the English.
 */
export const VOICE = Object.freeze({
  // Od. 1.1
  muse: { speaker: 'Narrator', text: 'Tell me, Muse, of the man of many ways, who wandered far.', greek: 'ΑΝΔΡΑ ΜΟΙ ΕΝΝΕΠΕ, ΜΟΥΣΑ, ΠΟΛΥΤΡΟΠΟΝ' },
  // Od. 9.39-40
  ismarus: { speaker: 'Odysseus', text: 'From Ilios the wind bore me to the Cicones, to Ismarus.', greek: 'ΙΛΙΟΘΕΝ ΜΕ ΦΕΡΩΝ ΑΝΕΜΟΣ ΚΙΚΟΝΕΣΣΙ ΠΕΛΑΣΣΕΝ, ΙΣΜΑΡΩΙ' },
  // Od. 9.51
  cicones: { speaker: 'Odysseus', text: 'They came at dawn, as many as the leaves and flowers in their season.', greek: 'ΗΛΘΟΝ ΕΠΕΙΘ’ ΟΣΑ ΦΥΛΛΑ ΚΑΙ ΑΝΘΕΑ ΓΙΓΝΕΤΑΙ ΩΡΗΙ' },
  // Od. 9.252
  strangers: { speaker: 'Polyphemus', text: 'Strangers, who are you?', greek: 'Ω ΞΕΙΝΟΙ, ΤΙΝΕΣ ΕΣΤΕ;' },
  // Od. 9.366
  nobody: { speaker: 'Odysseus', text: 'Nobody is my name. Nobody, they call me.', greek: 'ΟΥΤΙΣ ΕΜΟΙ Γ’ ΟΝΟΜΑ· ΟΥΤΙΝ ΔΕ ΜΕ ΚΙΚΛΗΣΚΟΥΣΙ' },
  // Od. 9.408
  nobodyKills: { speaker: 'Polyphemus', text: 'Nobody is killing me, by guile and not by force!', greek: 'ΟΥΤΙΣ ΜΕ ΚΤΕΙΝΕΙ ΔΟΛΩΙ ΟΥΔΕ ΒΙΗΦΙΝ' },
  // after Od. 10.121-122 (Homer's 'they pelted', made 'they are pelting')
  rocks: { speaker: 'Eurylochus', text: 'They are pelting us from the cliffs with rocks a man could barely lift!', greek: 'ΑΠΟ ΠΕΤΡΑΩΝ ΑΝΔΡΑΧΘΕΣΙ ΧΕΡΜΑΔΙΟΙΣΙ ΒΑΛΛΟΥΣΙΝ' },
  // Od. 11.36-37
  shades: { speaker: 'Odysseus', text: 'The souls of the dead came thronging up out of Erebus.', greek: 'ΑΙ Δ’ ΑΓΕΡΟΝΤΟ ΨΥΧΑΙ ΥΠΕΞ ΕΡΕΒΕΥΣ ΝΕΚΥΩΝ' },
  // Od. 11.48-50: he draws his sword and keeps the dead from the blood
  sword: { speaker: 'Odysseus', text: 'I drew my sharp sword and sat, and would not let them near the blood.', greek: 'ΑΥΤΟΣ ΔΕ ΞΙΦΟΣ ΟΞΥ ΕΡΥΣΣΑΜΕΝΟΣ ΠΑΡΑ ΜΗΡΟΥ' },
  // Od. 22.5-6
  contest: { speaker: 'Odysseus', text: 'This contest is done. Now for another mark, that no man yet has hit.', greek: 'ΟΥΤΟΣ ΜΕΝ ΔΗ ΑΕΘΛΟΣ ΑΑΑΤΟΣ ΕΚΤΕΤΕΛΕΣΤΑΙ' },
  // Od. 22.35
  dogs: { speaker: 'Odysseus', text: 'You dogs! You thought I would never come home from the land of Troy.', greek: 'Ω ΚΥΝΕΣ, ΟΥ Μ’ ΕΤ’ ΕΦΑΣΚΕΘ’ ΥΠΟΤΡΟΠΟΝ ΟΙΚΑΔ’ ΙΚΕΣΘΑΙ' },
  // Od. 22.154-156
  storeroom: { speaker: 'Telemachus', text: 'Father, someone left the storeroom door open. They are arming!' },
  // Od. 24.469-471
  kinsmen: { speaker: 'Narrator', text: 'Eupeithes leads the kinsmen of the suitors, to avenge his son.' },
  // Od. 24.531
  athena: { speaker: 'Athena', text: 'Hold back from grievous war, men of Ithaca!', greek: 'ΙΣΧΕΣΘΕ ΠΤΟΛΕΜΟΥ, ΙΘΑΚΗΣΙΟΙ, ΑΡΓΑΛΕΟΙΟ' },
  // battle barks, said by the leader of the companions (Eurylochus; Telemachus on Ithaca)
  // Il. 5.529, a Homeric rallying cry
  holdTheLine: { speaker: 'Eurylochus', text: 'Friends, be men, and take up a valiant heart!', greek: 'Ω ΦΙΛΟΙ, ΑΝΕΡΕΣ ΕΣΤΕ, ΚΑΙ ΑΛΚΙΜΟΝ ΗΤΟΡ ΕΛΕΣΘΕ' },
  shieldsUp: { speaker: 'Eurylochus', text: 'Shields up!', greek: 'ΑΣΠΙΔΑΣ ΠΡΟΒΑΛΕΣΘΕ' },
  warcry: { speaker: 'Eurylochus', text: 'Alalai!', greek: 'ΑΛΑΛΑΙ' },
  // Od. 20.18, Odysseus to himself
  respite: { speaker: 'Odysseus', text: 'Endure, my heart. You have endured worse than this.', greek: 'ΤΕΤΛΑΘΙ ΔΗ, ΚΡΑΔΙΗ· ΚΑΙ ΚΥΝΤΕΡΟΝ ΑΛΛΟ ΠΟΤ’ ΕΤΛΗΣ' },
});

/** Barks the leader of the companions says in battle (Telemachus says them on Ithaca). */
export const LEONIDAS_BATTLE_LINES = Object.freeze(['holdTheLine', 'shieldsUp', 'warcry']);
/** Who leads the companions in each part. */
export const LEADERS = Object.freeze({ 1: 'Eurylochus', 2: 'Eurylochus', 3: 'Telemachus' });

/** Melee kinds a wave can contain (archers are listed separately and never count toward `alive`). */
export const MELEE_KINDS = Object.freeze([
  'levy', 'sparabara', 'immortal', 'captain',
  'cicone', 'chieftain', 'cyclops', 'giant', 'shade', 'suitor', 'lord',
]);
/** Heavy kinds: a wave sends them in with the press, in the second half of its men. */
export const HEAVY_KINDS = Object.freeze(['captain', 'chieftain', 'lord']);

/**
 * The campaign. Parts 1-2 are lists of entries with waves; Part 3 is three phases.
 * Wave fields: kind counts, `alive` (max melee alive at once), `volleyEvery` (s, 0/absent = none),
 * `behindShare` (share of the men who come from behind), `subtitle`.
 * Entry fields beyond Thermopylae's: `allySlots` (where the companions stand), `volley`
 * ('arrows' | 'rocks', what a volley throws), `volleyLines` (said at the first volley).
 * `vanguard`: the first `count` men of the entry's first wave stand in a rank at z ≈ `z` through
 * the intro and set out at waveStart.
 */
export const DAYS = [
  {
    day: 1, time: 'morning', title: 'Ismarus', subtitle: 'The city of the Cicones', allies: true,
    intro: ['muse', 'ismarus'],
    vanguard: { count: 4, z: -16 },
    waves: [
      { cicone: 8, alive: 4, subtitle: 'We sacked the city and slew the men' },
      { cicone: 12, alive: 5, subtitle: 'Those who fled call their neighbours' },
      { cicone: 10, archer: 2, alive: 6, volleyEvery: 0, subtitle: 'Bowmen from the hills' },
    ],
  },
  {
    day: 1, time: 'dusk', title: 'The Cicones Return', subtitle: 'As many as the leaves and flowers in spring',
    intro: ['cicones'],
    volleyLines: ['shieldsUp'],
    waves: [
      { cicone: 10, chieftain: 1, archer: 3, volleyEvery: 26, alive: 6, subtitle: 'Horsemen, and men who fight on foot' },
      { cicone: 12, chieftain: 1, archer: 3, volleyEvery: 22, alive: 7, subtitle: 'As the sun turned toward the unyoking of oxen' },
    ],
    // Od. 9.62-63
    endCard: 'From there we sailed on, grieving at heart, glad to have escaped death, though we had lost our dear companions.',
    endSource: 'Odyssey 9.62-63',
  },
  {
    day: 2, time: 'dusk', title: 'The Cyclops', subtitle: 'Polyphemus, son of Poseidon', allies: true,
    intro: ['strangers', 'nobody'],
    waves: [
      { cyclops: 1, alive: 1, subtitle: 'Blind the Cyclops!' },
    ],
    // Od. 9.502-505
    endCard: 'Cyclops, if any mortal man asks who blinded your eye, say that Odysseus, sacker of cities, blinded you: the son of Laertes, whose home is in Ithaca.',
    endSource: 'Odyssey 9.502-505',
    endLines: ['nobodyKills'],
  },
  {
    day: 2, time: 'noon', title: 'The Laestrygonians', subtitle: 'Telepylus, the city of Lamus',
    intro: ['rocks'],
    volley: 'rocks',
    waves: [
      { giant: 2, alive: 2, volleyEvery: 20, subtitle: 'Not like men, but like the Giants' },
      { giant: 3, alive: 2, volleyEvery: 17, subtitle: 'They speared the men like fish' },
    ],
    // Od. 10.131-132
    endCard: 'Gladly we fled to the open sea, away from the beetling cliffs; but all the other ships were lost.',
    endSource: 'Odyssey 10.131-132',
  },
  {
    day: 2, time: 'underworld', title: 'The House of Hades', subtitle: 'Where the dead dwell without their wits',
    intro: ['shades', 'sword'],
    waves: [
      { shade: 12, alive: 6, subtitle: 'Brides and youths and old men who had suffered much' },
      { shade: 14, alive: 8, subtitle: 'Warriors in bloodied armour, killed by the bronze spear' },
    ],
    // Od. 11.489-491, Achilles to Odysseus
    endCard: 'I would rather be a hired man on earth, serving a poor man, than be king over all the perished dead.',
    endSource: 'Achilles, Odyssey 11.489-491',
  },
  {
    day: 3, time: 'afternoon', title: 'Ithaca', subtitle: 'The bow of Odysseus',
    allySlots: ITHACA_SLOTS,
    intro: ['contest', 'dogs'],
    phases: [
      {
        id: 'A', title: 'The Suitors', subtitle: 'Antinous falls first, the cup still in his hands',
        respite: { seconds: 12, heal: 0.25, refill: true, helot: true, allies: true },
        waves: [
          { suitor: 7, lord: 1, alive: 7, subtitle: 'Eurymachus draws his sword' },
          { suitor: 9, lord: 1, alive: 8, subtitle: 'Amphinomus rushes at Odysseus' },
          { suitor: 10, lord: 1, alive: 9, subtitle: 'Agelaus rallies them' },
        ],
      },
      {
        id: 'B', title: 'The Storeroom', subtitle: 'Melanthius brings them shields and spears',
        intro: ['storeroom'], lull: 6,
        waves: [
          { suitor: 8, alive: 8, behindShare: 0.5, surge: true },
          { suitor: 8, lord: 1, alive: 9, behindShare: 0.5, surge: true },
          { suitor: 10, lord: 1, alive: 9, behindShare: 0.5, surge: true },
        ],
      },
      {
        id: 'C', title: 'The Kinsmen', subtitle: 'Eupeithes leads the fathers and brothers of the slain',
        fade: 2, intro: ['kinsmen'],
        respite: { seconds: 10, heal: 0.3, refill: true, helot: true, allies: true },
        waves: [
          { suitor: 10, lord: 1, alive: 10, behindShare: 0.3, subtitle: 'Eupeithes, father of Antinous' },
          { suitor: 14, lord: 2, alive: 11, behindShare: 0.3, subtitle: 'The last of them' },
        ],
      },
    ],
    // Od. 24.546-548: the end of the Odyssey
    endLines: ['athena'],
    endCard: 'And Pallas Athena, daughter of Zeus who bears the aegis, set oaths of peace between them for all time to come.',
    endSource: 'Odyssey 24.546-548',
    victory: true,
  },
];

/**
 * Respite rules for Parts 1-2 (Part 3's phases carry their own). Motion mode keeps a longer rest
 * for the sword arm. Every respite tops the bundle up to `spears` (dayStart refills it fully).
 */
export const RESPITE = Object.freeze({ motion: 18, touch: 10, readyAfter: 3, heal: 0.35, spears: 5 });

/**
 * Spawning rules (§13). The front ranks form up 20-26 m out (clear of the fight, a short walk);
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
