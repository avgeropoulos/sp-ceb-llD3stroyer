/**
 * WebAudio engine (DESIGN.md §11 audio/audio.js): synthesized SFX, ambience beds, music and
 * voice dispatch. sfx.js and loops.js render sounds once into AudioBuffers, in a module worker
 * when possible, else time-sliced on the main thread. The files are the Greeks' recorded voice
 * lines (audio/voice/*.ogg, listed in voicebank.js), decoded when first needed, and the three
 * music cues (audio/music/*.ogg, listed in musicbank.js), decoded one at a time when wanted; the
 * procedural music loops of loops.js are rendered only when a cue can't be had.
 *
 * Graph: voices → sfx bus ─┐                      ┌→ convolver (the place's room) → sfx bus
 *        music cues → hand → fade → music bus → duck ─┼→ master → limiter → out
 *        beds  → ambience bus → duck → muffle ─┘
 *        voice clips → pan → voice bus ─┘ (+ reverb send)
 *        distant host events → low-pass → ambience bus (+ reverb)
 *        the Sirens' song → low-pass → pan → ambience bus
 * A place (AMBIENCE) picks the beds, the room, the place's own sounds and how the beds pan.
 *
 * audio subscribes itself to the bus events (§12) and is the only caller of platform.voice.say.
 */
import { createRng, clamp, lerp, smoothstep } from '../core/math.js';
import { LEONIDAS_X } from '../game/campaign.js';
import { HEROES, heroOf } from '../game/chapters.js';
import { SFX, SFX_NAMES, sfxLength, sfxRate, renderSfxGen } from './sfx.js';
import { LOOPS, MUSIC_NAMES, AMBIENCE_LAYERS, ROOMS, loopLength, renderLoopGen, renderImpulse, roomImpulse } from './loops.js';
import { MUSICBANK } from './musicbank.js';

export { SFX, SFX_NAMES, LOOPS, MUSIC_NAMES, AMBIENCE_LAYERS, MUSICBANK };

/** Text-to-speech pitch and rate per speaker. */
export const SPEAKERS = {
  Odysseus: { pitch: 0.84, rate: 0.92 },
  Eurylochus: { pitch: 0.95, rate: 1.0 },
  Polyphemus: { pitch: 0.5, rate: 0.78 },
  Telemachus: { pitch: 1.12, rate: 1.04 },
  Athena: { pitch: 1.3, rate: 0.9 },
  Narrator: { pitch: 0.92, rate: 0.95 },
  Hermes: { pitch: 1.18, rate: 1.08 },
  Circe: { pitch: 1.22, rate: 0.86 },
  Tiresias: { pitch: 0.6, rate: 0.8 },
  Achilles: { pitch: 0.78, rate: 0.9 },
  Sirens: { pitch: 1.45, rate: 0.8 },
  Euryalus: { pitch: 1.02, rate: 1.06 },
  Irus: { pitch: 0.9, rate: 1.1 },
  Antinous: { pitch: 0.98, rate: 1.02 },
  Eurymachus: { pitch: 1.0, rate: 1.0 },
  Laertes: { pitch: 0.7, rate: 0.82 },
  Nausicaa: { pitch: 1.35, rate: 1.0 },
  Penelope: { pitch: 1.25, rate: 0.9 },
  Eurycleia: { pitch: 1.1, rate: 0.85 },
  Elpenor: { pitch: 0.95, rate: 0.9 },
  Companion: { pitch: 1.0, rate: 1.04 },
  Helios: { pitch: 1.05, rate: 0.88 },
  Zeus: { pitch: 0.62, rate: 0.82 },
  Anticlea: { pitch: 1.15, rate: 0.84 },
  // the Iliad
  Achaean: { pitch: 1.0, rate: 1.04 },
  Thersites: { pitch: 1.18, rate: 1.16 },
  Diomedes: { pitch: 0.92, rate: 1.0 },
  Dolon: { pitch: 1.14, rate: 1.18 },
  Nestor: { pitch: 0.66, rate: 0.84 },
  Socus: { pitch: 0.96, rate: 1.04 },
  Menelaus: { pitch: 0.9, rate: 0.98 },
  Patroclus: { pitch: 0.98, rate: 0.9 },
  Antilochus: { pitch: 1.08, rate: 1.06 },
  Iris: { pitch: 1.36, rate: 1.02 },
  Xanthus: { pitch: 0.72, rate: 0.82 },
  Lycaon: { pitch: 1.1, rate: 1.06 },
  Asteropaeus: { pitch: 0.94, rate: 1.0 },
  Scamander: { pitch: 0.48, rate: 0.76 },
  Priam: { pitch: 0.64, rate: 0.82 },
  Hecuba: { pitch: 1.12, rate: 0.86 },
  Hector: { pitch: 0.82, rate: 0.94 },
  Ajax: { pitch: 0.7, rate: 0.96 },
  Agamemnon: { pitch: 0.78, rate: 0.9 },
  Thetis: { pitch: 1.24, rate: 0.86 },
  Aeneas: { pitch: 0.9, rate: 0.96 },
  Paris: { pitch: 1.04, rate: 1.02 },
  Helen: { pitch: 1.28, rate: 0.9 },
  Pandarus: { pitch: 1.0, rate: 1.06 },
  Aphrodite: { pitch: 1.34, rate: 0.92 },
  Ares: { pitch: 0.56, rate: 0.9 },
  Apollo: { pitch: 0.96, rate: 0.86 },
  Andromache: { pitch: 1.2, rate: 0.88 },
  Idaeus: { pitch: 0.86, rate: 0.92 },
  Teucer: { pitch: 1.0, rate: 1.04 },
  Sarpedon: { pitch: 0.8, rate: 0.94 },
  Glaucus: { pitch: 0.94, rate: 0.98 },
  Euphorbus: { pitch: 1.06, rate: 1.04 },
  Automedon: { pitch: 0.98, rate: 1.02 },
};
const DEFAULT_SPEAKER = { pitch: 0.9, rate: 0.95 };

/**
 * Where each speaker of recorded lines stands, relative to the player's place in the line (x
 * right, −z toward the enemy): Leonidas on his left (§13), Dienekes a little to his right, the
 * herald and the lookout ahead and farther off. `pan` is how far the voice may pan; `gain` its
 * level; `wet` its send into the pass's reverb.
 */
export const VOICE_PLACES = {
  // Odysseus is the player: his own voice is centred and dry.
  Odysseus: { x: 0, z: 0, pan: 0, gain: 1, wet: 0.06 },
  Eurylochus: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
  Telemachus: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
  Polyphemus: { x: 0.3, z: -14, pan: 0.25, gain: 1, wet: 0.4 },
  Athena: { x: 0, z: -6, pan: 0, gain: 1, wet: 0.45 },
  Tiresias: { x: 0, z: -5, pan: 0, gain: 1, wet: 0.5 },
  Achilles: { x: 1, z: -4, pan: 0.2, gain: 1, wet: 0.15 },
  Sirens: { x: 4, z: -18, pan: 0.5, gain: 1, wet: 0.55 },
  Circe: { x: 0, z: -4, pan: 0, gain: 1, wet: 0.25 },
  Hermes: { x: 1, z: -4, pan: 0.2, gain: 1, wet: 0.2 },
  Euryalus: { x: 2, z: -5, pan: 0.3, gain: 1, wet: 0.2 },
  Irus: { x: 1, z: -4, pan: 0.2, gain: 1, wet: 0.2 },
  Antinous: { x: -2, z: -6, pan: 0.3, gain: 1, wet: 0.2 },
  Eurymachus: { x: 2, z: -6, pan: 0.3, gain: 1, wet: 0.2 },
  Laertes: { x: -1, z: -3, pan: 0.2, gain: 1, wet: 0.12 },
  Nausicaa: { x: 1, z: -4, pan: 0.2, gain: 1, wet: 0.15 },
  Penelope: { x: 0, z: -4, pan: 0.1, gain: 1, wet: 0.2 },
  Eurycleia: { x: 0, z: -3, pan: 0.1, gain: 1, wet: 0.2 },
  Elpenor: { x: 0, z: -5, pan: 0, gain: 1, wet: 0.5 },
  // One of the crew by the fire on Thrinacia; the gods speaking on Olympus, heard from afar.
  Companion: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
  Helios: { x: 0, z: -8, pan: 0, gain: 1, wet: 0.5 },
  Zeus: { x: 0, z: -8, pan: 0, gain: 1, wet: 0.55 },
  Anticlea: { x: 0, z: -5, pan: 0, gain: 1, wet: 0.5 },
  // the Iliad: the men around the hero, the gods and the river from further off
  Achaean: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
  Thersites: { x: 2, z: -5, pan: 0.3, gain: 1, wet: 0.15 },
  Diomedes: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
  Dolon: { x: 1, z: -4, pan: 0.2, gain: 1, wet: 0.15 },
  Nestor: { x: -1, z: -4, pan: 0.2, gain: 1, wet: 0.15 },
  Socus: { x: 1, z: -8, pan: 0.2, gain: 1, wet: 0.2 },
  Menelaus: { x: -2, z: 6, pan: 0.3, gain: 1, wet: 0.2 },
  Patroclus: { x: 2, z: -3, pan: 0.3, gain: 1, wet: 0.12 },
  Antilochus: { x: 2, z: -3, pan: 0.3, gain: 1, wet: 0.12 },
  Iris: { x: 0, z: -6, pan: 0, gain: 1, wet: 0.45 },
  Xanthus: { x: 2, z: -3, pan: 0.2, gain: 1, wet: 0.2 },
  Lycaon: { x: 0, z: -3, pan: 0.1, gain: 1, wet: 0.15 },
  Asteropaeus: { x: 1, z: -8, pan: 0.2, gain: 1, wet: 0.2 },
  Scamander: { x: 0, z: -10, pan: 0, gain: 1, wet: 0.6 },
  Priam: { x: 0, z: -10, pan: 0, gain: 1, wet: 0.45 },
  Hecuba: { x: 0, z: -10, pan: 0, gain: 1, wet: 0.45 },
  Hector: { x: 0, z: -6, pan: 0.1, gain: 1, wet: 0.2 },
  Ajax: { x: -2, z: 4, pan: 0.3, gain: 1, wet: 0.15 },
  Agamemnon: { x: 1, z: -5, pan: 0.2, gain: 1, wet: 0.2 },
  Thetis: { x: 0, z: -6, pan: 0, gain: 1, wet: 0.5 },
  Aeneas: { x: 1, z: -7, pan: 0.2, gain: 1, wet: 0.2 },
  Paris: { x: 1, z: -8, pan: 0.2, gain: 1, wet: 0.2 },
  Helen: { x: 0, z: -6, pan: 0.1, gain: 1, wet: 0.25 },
  Pandarus: { x: 2, z: -12, pan: 0.3, gain: 1, wet: 0.25 },
  Aphrodite: { x: 0, z: -6, pan: 0, gain: 1, wet: 0.45 },
  Ares: { x: 0, z: -8, pan: 0, gain: 1, wet: 0.5 },
  Apollo: { x: 0, z: -8, pan: 0, gain: 1, wet: 0.5 },
  Andromache: { x: 0, z: -5, pan: 0.1, gain: 1, wet: 0.25 },
  Idaeus: { x: 1, z: -6, pan: 0.2, gain: 1, wet: 0.2 },
  Teucer: { x: -2, z: 3, pan: 0.3, gain: 1, wet: 0.12 },
  Sarpedon: { x: 1, z: -8, pan: 0.2, gain: 1, wet: 0.2 },
  Glaucus: { x: -1, z: -8, pan: 0.2, gain: 1, wet: 0.2 },
  Euphorbus: { x: 1, z: -7, pan: 0.2, gain: 1, wet: 0.2 },
  Automedon: { x: LEONIDAS_X, z: 0, pan: 0.35, gain: 1, wet: 0.1 },
};
const DEFAULT_PLACE = { x: 0, z: -2, pan: 0, gain: 0.95, wet: 0.14 };
/** The voice of the chapter's own hero, whoever he is: centred and dry, as the player's own (voicePlace). */
export const HERO_PLACE = Object.freeze({ x: 0, z: 0, pan: 0, gain: 1, wet: 0.05 });
/** A shade's voice (a line marked `shade` in chapters.js LINES): ahead and far into the reverb, as Tiresias. */
export const SHADE_PLACE = Object.freeze({ x: 0, z: -5, pan: 0, gain: 1, wet: 0.5 });
/**
 * Where `speaker` stands: a shade's line (`shade`) from SHADE_PLACE, the hero of `chapter`
 * (chapters.js heroOf) from HERO_PLACE, the rest from VOICE_PLACES.
 */
export function voicePlace(speaker, chapter, shade) {
  if (shade) return SHADE_PLACE;
  const h = HEROES[heroOf(chapter)];
  if (h && speaker === h.name) return HERO_PLACE;
  return VOICE_PLACES[speaker] || DEFAULT_PLACE;
}
// s: a line whose clip is still loading after this long is not started late (the next line, scheduled
// from the clip's length, would cut its end): it is spoken by TTS instead, and the payload's
// ttsSeconds tells the queue (game/story.js) to hold for the English.
const VOICE_LATE = 0.3;
// Bytes of decoded clips kept. The bank is far larger (140 lines, ~880 s: ~170 MB of mono float32 at
// 48 kHz) and one chapter alone can pass this (the Cyclops: ~114 s, ~21 MB), so a chapter's preload
// is fed in a window of PRELOAD_SHARE of it, topped up as its lines are said (see preloadVoice).
const CLIP_CACHE = 16 * 1048576;
const PRELOAD_SHARE = 0.65;
const PRELOAD_GUESS_S = 3; // s: assumed length of a preloaded clip given without its duration
const HOLD_REWIND = 0.15; // s: a line cut by the pause menu resumes this far before the cut

/**
 * Which of two decoded voice clips the cache drops first (true: `a` before `b`). Lines already
 * said go first, least recently used first. Then lines preloaded for an earlier chapter (`gen`
 * below the current preload's). Last, the current chapter's own preload, from the line wanted
 * LATEST: the opening lines are needed first and must not be the ones thrown out.
 */
export function evictsBefore(a, b, gen) {
  const pa = a.plays > 0, pb = b.plays > 0;
  if (pa !== pb) return pa;
  if (pa) return a.used < b.used;
  const oa = (a.gen || 0) < gen, ob = (b.gen || 0) < gen;
  if (oa !== ob) return oa;
  if (oa) return a.used < b.used;
  return (a.idx || 0) > (b.idx || 0);
}

const TAU = Math.PI * 2;

// Where each bed of a coastal place lies: the sea to the east (+X), the host down the pass (−Z),
// the scrub on the cliff (−X). dir: a world direction; amt: how far its centre pans; w: the
// half-spread of its two copies. 'wide' (at sea): every bed all round.
const COAST = {
  sea: { dir: [1, 0], amt: 0.7, w: 0.25 },
  din: { dir: [0, -1], amt: 0.6, w: 0.35 },
  cicadas: { dir: [-1, 0], amt: 0.35, w: 0.5 },
};
const WIDE = { w: 0.85 };
const CENTRE = { w: 0.6 };

/**
 * Places: { layers: bed → level, events: the place's own sounds (updateAmbientEvents), room:
 * loops.js ROOMS name, bearing: bed → where it lies (or 'wide'), sfx: lazy one-shots to render
 * when the place is entered }. The story names a place per chapter (game/story.js).
 */
export const AMBIENCE = {
  coastBattle: { layers: { wind: 0.4, sea: 0.42, din: 0.85 }, events: ['drums', 'horns'], room: 'pass', bearing: COAST },
  coastCalm: { layers: { wind: 0.55, sea: 0.62, cicadas: 0.4 }, events: ['gulls'], room: 'pass', bearing: COAST },
  // The Phaeacians' games: a calm shore with the crowd watching from the side.
  games: { layers: { wind: 0.5, sea: 0.5, cicadas: 0.3, murmur: 0.3 }, events: ['gulls'], room: 'pass', bearing: { ...COAST, murmur: { dir: [-1, 0], amt: 0.45, w: 0.4 } } },
  orchard: { layers: { wind: 0.5, cicadas: 0.6, sea: 0.16 }, events: [], room: 'pass', bearing: COAST },
  sea: { layers: { wind: 0.62, swell: 0.6, wash: 0.5 }, events: ['gulls'], room: 'sea', bearing: 'wide', sfx: ['oar', 'creak'] },
  // The Sirens' water (Od. 12.168-169): the wind dropped, a windless calm; the oars and the wash carry it.
  seaCalm: { layers: { wind: 0.14, swell: 0.5, wash: 0.6 }, events: [], room: 'sea', bearing: 'wide', sfx: ['oar', 'creak'] },
  cave: { layers: { cave: 0.75 }, events: ['drips', 'bleats'], room: 'cave', bearing: {}, sfx: ['drip', 'bleat', 'crackle', 'snore'] },
  underworld: { layers: { shades: 0.8, wind: 0.12 }, events: ['moans'], room: 'underworld', bearing: { shades: { circle: 40, amt: 0.5, w: 0.45 } }, sfx: ['moan'] },
  hall: { layers: { murmur: 0.6, hearth: 0.32 }, events: [], room: 'hall', bearing: { hearth: { fire: true, amt: 0.6, w: 0.3 } }, sfx: ['crackle'] },
  hallSilent: { layers: { hearth: 0.45 }, events: [], room: 'hall', bearing: { hearth: { fire: true, amt: 0.6, w: 0.3 } }, sfx: ['crackle'] },
  // Thrinacia (Od. 12.265-266): the sea on the strand, the evening's crickets, and out on the
  // pasture the lowing of the Sun's cattle.
  pasture: { layers: { wind: 0.5, sea: 0.45, cicadas: 0.25 }, events: ['lows'], room: 'pass', bearing: COAST, sfx: ['low', 'crackle'] },
  // Zeus' squall (12.403-414): the West Wind shrieking in the rigging, the sea running high, rain.
  storm: { layers: { wind: 1, swell: 0.9, wash: 0.7, rain: 0.8 }, events: [], room: 'sea', bearing: 'wide', sfx: ['oar', 'creak', 'thunder', 'crackle'] },
  // The courtyard before the hall: out of doors, the suitors' talk, a little wind.
  courtyard: { layers: { murmur: 0.5, wind: 0.3, cicadas: 0.15 }, events: [], room: 'pass', bearing: COAST, sfx: ['crackle'] },
  none: { layers: {}, events: [], room: 'pass', bearing: {} },
};
/** The old names main.js and the menus use: 'battle' is the chapter's own place if it has one. */
export const AMBIENCE_ALIASES = { battle: 'coastBattle', calm: 'coastCalm' };

/** The preset a setAmbience name stands for (unknown names: 'none'). */
export function resolveAmbience(name, chapterPlace = null) {
  if (name === 'battle' && chapterPlace && AMBIENCE[chapterPlace]) return chapterPlace;
  const n = AMBIENCE_ALIASES[name] || name;
  return Object.prototype.hasOwnProperty.call(AMBIENCE, n) ? n : 'none';
}

const CROWDS = new Set(['din', 'murmur']); // beds crowdSwell lifts
const LOW_SKIP_SFX = new Set(['moan']); // not at LOW (the moans are off there)
const BED_BUDGET = 6 * 1048576; // bytes of ambience loops kept (trimBeds)
const FIRE_RANGE = 14; // m: fires heard crackling
const SIREN_LP = 900, SIREN_LEVEL = 0.9;
const VERB_RETURN = 0.55; // the reverb's return into the SFX bus, before the room's own trim
/** Each room's return trim and how much wetter (or drier) the voices are in it. */
export const ROOM_RETURN = { pass: 1, cave: 1.1, hall: 0.9, sea: 0.6, underworld: 1.15 };
export const ROOM_VOICE = { pass: 1, cave: 1.6, hall: 1.15, sea: 0.5, underworld: 1.4 };
const ROOM_XFADE = 1; // s: MEDIUM/HIGH crossfade between rooms

/** Clamps setLure's amount (exported for tests). */
export const lureAmount = (v) => (typeof v === 'number' && Number.isFinite(v) ? Math.min(1, Math.max(0, v)) : 0);

/** Combo stings are transposed by musical intervals so each combo has its own colour. */
const COMBO_RATE = { twin: 1, fury: 1.125, storm: 1.335, cleave: 0.75, xcut: 1.189, answer: 0.89, drive: 0.84, wall: 0.75 };

const MAX_VOICES = 24;
const AI_VOL = 0.5; // AI-vs-AI events
/** The heartbeat (and hud's low-HP vignette and drain) start below this fraction of max HP. */
export const LOW_HP = 0.3;
/** Heartbeat interval (s) at severity 0 (just under LOW_HP) and 1 (near death); hud matches it. */
const HB_SLOW = 0.95, HB_FAST = 0.58;
const MUSIC_FADE = 2.5, AMB_FADE = 3;
const BUS_TRIM = { music: 0.8, ambience: 0.5 };
// Footsteps come from the player's gait ('footfall', game/player.js), one per foot plant.
// The ground under them: a surface's own step (rendered lazily, when a chapter sets it) or the
// generic one until it is ready.
export const SURFACE_STEP = Object.freeze({ sand: 'stepSand', grass: 'stepGrass', stone: 'stepStone', wood: 'stepWood' });
const STONE_SETS = new Set(['cave', 'megaron', 'courtyard']);
const GRASS_SETS = new Set(['aiaia', 'orchard', 'lotus', 'thrinacia']);
/** The surface a chapter's scene ({ base, sets }) is walked on: sea → wood (the deck), else by set. */
export function surfaceOf(scene) {
  if (!scene) return null;
  if (scene.base === 'sea') return 'wood';
  const sets = scene.sets || [];
  if (sets.some((n) => STONE_SETS.has(n))) return 'stone';
  if (sets.some((n) => GRASS_SETS.has(n))) return 'grass';
  if (scene.base === 'interior') return 'stone';
  return 'sand';
}
const ALLY_X = [-4.2, -2.8, -1.4, 1.4, 2.8, 4.2]; // line slots that catch arrows on their shields
const SFX_STEPS = new Set(Object.values(SURFACE_STEP));
const PROJECTILE_KINDS = new Set(['spear', 'throw', 'spearThrow', 'projectile', 'arrow']);
// Render order behind the title screen: UI first, then combat, then the rest.
const SFX_ORDER = ['uiTap', 'uiConfirm', 'whoosh', 'whooshHeavy', 'flesh', 'fleshHeavy', 'clang', 'wicker', 'wood', 'parry', 'shieldUp',
  'bash', 'guardBreak', 'hurt', 'grunt', 'death', 'step', 'arrowThud', 'arrowShield', 'spearThrow', 'spearWhistle', 'spearHit',
  'spearGround', 'splash', 'scream', 'comboSting', 'heartbeat', 'draw', 'drum', 'gull', 'horn', 'volley', 'warcry'];
// The ambience beds render behind the title screen. The procedural music loops render only when a
// recorded cue can't be had: all three when this engine can't decode the cues at all (the title and
// battle loops at boot, as before), else the one a failed or late cue needs.
const PRELOAD_LOOPS = ['wind', 'sea', 'cicadas', 'din'];
const SYNTH_MUSIC_AT_BOOT = ['title', 'battle'];

// The recorded music cues (MUSICBANK): seamless 48 kHz stereo Ogg Opus loops.
const CUE_RATE = 48000;
/**
 * Integrated loudness (BS.1770, LUFS) of the procedural loops as the game plays them (the mono loop
 * on both channels), measured by spartan/tools/music (render.mjs --reference, master.py
 * --measure-reference; tests/unit/music-cues.test.mjs measures it again). Each recorded cue is
 * trimmed from its MUSICBANK lufs to the level of the loop it replaces, so voices and SFX keep the
 * balance they had against the music.
 */
export const MUSIC_REF_LUFS = Object.freeze({ title: -16.4, battle: -16.0, lastStand: -20.8 });
/** The music bus's gain while someone speaks: deeper under the recorded cues (louder peaks, LRA ~10 LU). */
export const MUSIC_DUCK = Object.freeze({ synth: 0.55, file: 0.42 });

/**
 * The music follows the fight (battle and the Palaestra only): `level` 0..1 rises toward its
 * target with `attack` and falls with `release` (time constants, s). The target is the hostiles
 * within `near` metres (`full` of them is all of it) plus a hits term: each blow dealt, taken or
 * blocked adds `hit`, up to `hitMax`, decaying with `hitDecay`. It drives the music's gain
 * (`gain` at calm .. at full) and, above LOW, a low-pass on it (`tone` Hz at calm, open at full),
 * so a lull lets the music sink back and a melee brings it forward. Updated every `every` frames.
 */
export const MUSIC_INTENSITY = Object.freeze({
  near: 10, full: 4, hit: 0.22, hitMax: 0.6, hitDecay: 2.5, attack: 0.3, release: 6,
  gain: Object.freeze([0.8, 1.15]), tone: 2200, every: 4,
});

/** Advances the music intensity `level` toward `target` over `dt` seconds (attack up, release down). */
export function stepIntensity(level, target, dt) {
  const I = MUSIC_INTENSITY;
  if (!(dt > 0)) return level;
  const tc = target > level ? I.attack : I.release;
  return level + (target - level) * (1 - Math.exp(-dt / tc));
}

/** Target intensity for `near` hostiles close by and the hits term. */
export function intensityTarget(near, hits) {
  return clamp(near / MUSIC_INTENSITY.full + hits, 0, 1);
}

/** The music's gain at intensity `level`. */
export const intensityGain = (level) => lerp(MUSIC_INTENSITY.gain[0], MUSIC_INTENSITY.gain[1], clamp(level, 0, 1));

/** The music's low-pass (Hz) at intensity `level`: exponential from MUSIC_INTENSITY.tone to `open`. */
export function intensityTone(level, open) {
  const k = clamp(level, 0, 1);
  return MUSIC_INTENSITY.tone * Math.pow(open / MUSIC_INTENSITY.tone, k);
}
const CUE_TAIL = 10; // s: a cue that gives way plays on from a copy this long, so its full buffer goes at once
const CUE_WAIT = 3; // s: a wanted cue still loading after this long gets its procedural loop as a stand-in
const WAIT_STEP = 0.1; // s: the most one tick adds to that wait (a stalled main thread can't render a stand-in either)
const CUE_LEAD = 0.05; // s: music starts and hand-offs are scheduled this far ahead
const HANDOFF = 0.02; // s: crossfade from a cue's buffer to its copy (the same samples, within a frame)
const TAIL_CUT = 0.25; // s: an older copy still fading when another cue hands off fades out this fast
const HANDOFF_WAIT = 1000; // ms: a handed-off source that hasn't reported its end by then is released anyway

const isGen = (fn) => fn && fn.constructor && fn.constructor.name === 'GeneratorFunction';
const num = (v, d) => (typeof v === 'number' && Number.isFinite(v) ? v : d);
/** Files are relative to the game root (index.html's folder). */
const gameUrl = (file) => new URL('../../' + String(file).replace(/^\/+/, ''), import.meta.url).href;

/** Gain that brings recorded cue `name` from its mastered loudness to the procedural loop's. */
/** Kinds whose wind-up gets the heavy warning (the Saka axe, and the Odyssey's chiefs and giants). */
const HEAVY_KINDS = new Set(['captain', 'chieftain', 'cyclops', 'giant', 'lord']);

export function cueLevel(name) {
  const e = MUSICBANK[name], ref = MUSIC_REF_LUFS[name];
  return e && typeof ref === 'number' ? Math.pow(10, (ref - e.lufs) / 20) : 1;
}

export function createAudio(ctx) {
  const rng = createRng(0x5a17);
  const hasWindow = typeof window !== 'undefined';
  let ac = null;
  try {
    const AC = hasWindow ? window.AudioContext || window.webkitAudioContext : null;
    if (AC) ac = new AC({ latencyHint: 'interactive' });
  } catch (err) {
    console.warn('audio: no AudioContext', err);
    ac = null;
  }

  const stats = { renderMs: 0, jobsDone: 0, bytes: 0, workers: 0, startedAt: now(), doneAt: 0, readyAt: {}, played: 0, stolen: 0, dropped: 0, bedsReleased: 0 };
  const log = [];
  let wantRunning = true; // false between suspend() and resume()
  let resumeAt = -1e9; // when unlock()/resume() last asked the context to run

  // ------------------------------------------------------------------------------------------
  // Graph

  let master, limiter, sfxBus, voiceBus, musicBus, musicTone = null, musicLift, musicDuck, ambBus, ambDuck, ambMuffle, verbIn, distIn, analyser = null;
  // The reverb: cur { conv, ret, seconds }; old: the room fading out (MEDIUM/HIGH); swap: LOW's
  // pending IR swap; pass: the boot convolver, kept (detached, it costs no CPU) because setting a
  // convolver's buffer is a synchronous FFT on the main thread (~7 ms per 0.8 s of IR on a desktop,
  // several times that on a phone): most of the chapters go back to it for free.
  // ready: { name, v } a room's convolver built ahead, detached (preparePlace).
  const room = { name: 'pass', want: 'pass', cur: null, old: null, oldUntil: 0, swap: null, pass: null, ready: null };
  const OPEN = ac ? Math.min(20000, ac.sampleRate * 0.45) : 20000; // an open low-pass
  if (ac) {
    try {
      buildGraph();
    } catch (err) {
      console.warn('audio: graph failed', err);
      ac = null;
    }
  }
  // The recorded music cues need fetch and a 48 kHz decoder: an OfflineAudioContext, or the game's
  // own context if it runs at 48 kHz (decoding in a 44.1 kHz context resamples the loop as a
  // one-shot: a sample short, with a click at the wrap).
  const OAC = hasWindow ? window.OfflineAudioContext || window.webkitOfflineAudioContext : null;
  const canCue = !!ac && typeof fetch === 'function' && (!!OAC || ac.sampleRate === CUE_RATE);

  function gain(v, to) {
    const g = ac.createGain();
    g.gain.value = v;
    if (to) g.connect(to);
    return g;
  }

  function buildGraph() {
    limiter = ac.createDynamicsCompressor();
    limiter.threshold.value = -5;
    limiter.knee.value = 3;
    limiter.ratio.value = 14;
    limiter.attack.value = 0.002;
    limiter.release.value = 0.18;
    limiter.connect(ac.destination);
    master = gain(0.9, limiter);
    sfxBus = gain(1, master);
    voiceBus = gain(1, master);
    musicDuck = gain(1, master);
    // The fight's intensity shapes the music (MUSIC_INTENSITY): a gain before the duck and, above
    // LOW, a low-pass before that, which dulls it in a lull. LOW keeps the gain only (one biquad
    // less on the audio thread for the whole game).
    musicLift = gain(1, musicDuck);
    if (ctx.quality !== 'low') {
      musicTone = ac.createBiquadFilter();
      musicTone.type = 'lowpass';
      musicTone.frequency.value = OPEN;
      musicTone.Q.value = 0.5;
      musicTone.connect(musicLift);
    }
    musicBus = gain(0.5, musicTone || musicLift);
    ambMuffle = ac.createBiquadFilter();
    ambMuffle.type = 'lowpass';
    ambMuffle.frequency.value = OPEN;
    ambMuffle.Q.value = 0.5;
    ambMuffle.connect(master);
    ambDuck = gain(1, ambMuffle);
    ambBus = gain(0.6, ambDuck);
    // The pass between cliff and sea: a short stereo convolution reverb shared by all SFX (a place
    // changes it with setRoom).
    const [l, r] = renderImpulse(ac.sampleRate, roomImpulse('pass', ctx.quality));
    const ir = ac.createBuffer(2, l.length, ac.sampleRate);
    ir.copyToChannel(l, 0);
    ir.copyToChannel(r, 1);
    verbIn = gain(1);
    room.pass = room.cur = makeVerb(ir, VERB_RETURN);
    // The Persian host far down the pass: dull and reverberant.
    const far = ac.createBiquadFilter();
    far.type = 'lowpass';
    far.frequency.value = 1500;
    far.Q.value = 0.6;
    far.connect(ambBus);
    distIn = gain(1, far);
    distIn.connect(gain(0.8, verbIn));
    stats.bytes += l.length * 8;
  }

  // ------------------------------------------------------------------------------------------
  // Rendering: a priority queue of jobs, served by one or two module workers, or by time
  // slices in update() when workers are unavailable.

  const bufs = new Map(); // 'sfx:name' → AudioBuffer[]; 'loop:name' → AudioBuffer
  const jobs = [];
  const waiters = new Map();
  const pool = []; // { w, job, sentAt, turns, ok }
  let seq = 0, reqId = 0, idleResolvers = [];

  const busy = (key) => pool.some((s) => s.job && s.job.key === key);

  function queue(kind, name, prio, opts = null) {
    if (!ac) return;
    const key = kind + ':' + name;
    if (bufs.has(key) || busy(key)) return;
    const j = jobs.find((x) => x.key === key);
    if (j) {
      if (prio < j.prio) {
        j.prio = prio;
        sortJobs();
      }
      return;
    }
    jobs.push({ key, kind, name, prio, seq: seq++, gen: null, opts });
    sortJobs();
    dispatch();
  }

  function sortJobs() {
    jobs.sort((a, b) => a.prio - b.prio || a.seq - b.seq);
  }

  function whenReady(key, fn) {
    if (bufs.has(key)) {
      fn();
      return;
    }
    let list = waiters.get(key);
    if (!list) waiters.set(key, (list = []));
    list.push(fn);
  }

  function install(job, list) {
    if (!bufs.has(job.key)) {
      for (const b of list) stats.bytes += b.length * b.numberOfChannels * 4;
      bufs.set(job.key, job.kind === 'sfx' ? list : list[0]);
      stats.readyAt[job.key] = Math.round(now() - stats.startedAt);
      if (job.kind === 'loop' && LOOPS[job.name].kind === 'ambience') trimBeds();
    }
    stats.jobsDone++;
    const ws = waiters.get(job.key);
    if (ws) {
      waiters.delete(job.key);
      for (const fn of ws) {
        try {
          fn();
        } catch (err) {
          console.error('audio: ready callback failed', err);
        }
      }
    }
    checkIdle();
  }

  function checkIdle() {
    if (jobs.length || pool.some((s) => s.job)) return;
    if (!stats.doneAt) stats.doneAt = now();
    const rs = idleResolvers;
    idleResolvers = [];
    for (const r of rs) r();
  }

  function startWorkers() {
    if (!ac || typeof Worker === 'undefined') return;
    const cores = hasWindow && window.navigator ? window.navigator.hardwareConcurrency || 4 : 4;
    for (let i = 0, n = cores >= 6 ? 2 : 1; i < n; i++) {
      try {
        const slot = { w: new Worker(new URL('./worker.js', import.meta.url), { type: 'module' }), job: null, sentAt: 0, turns: 0, ok: false };
        slot.w.onmessage = (e) => onWorkerMessage(slot, e.data);
        slot.w.onerror = (e) => {
          if (e && e.preventDefault) e.preventDefault();
          workerDown(slot, 'error');
        };
        slot.w.onmessageerror = () => workerDown(slot, 'messageerror');
        pool.push(slot);
      } catch {
        break;
      }
    }
    stats.workers = pool.length;
  }

  function workerDown(slot, why) {
    const i = pool.indexOf(slot);
    if (i < 0) return;
    pool.splice(i, 1);
    stats.workers = pool.length;
    try {
      slot.w.terminate();
    } catch { /* already gone */ }
    if (slot.job) {
      slot.job.gen = null;
      jobs.push(slot.job);
      slot.job = null;
      sortJobs();
    }
    if (!pool.length) console.warn(`audio: render worker unavailable (${why}); rendering on the main thread`);
    dispatch();
  }

  function dispatch() {
    for (const slot of pool) {
      if (slot.job || !jobs.length) continue;
      const job = (slot.job = jobs.shift());
      job.id = ++reqId;
      slot.sentAt = now();
      slot.turns = 0;
      slot.w.postMessage({ id: job.id, kind: job.kind, name: job.name, sr: ac.sampleRate, opts: job.opts });
    }
  }

  /**
   * A worker that never answers (e.g. a WebView that can't load it) is replaced by time slices.
   * It needs both elapsed time and many event-loop turns, so a busy main thread that simply
   * hasn't read the reply yet doesn't count.
   */
  function watchdog() {
    for (let i = pool.length - 1; i >= 0; i--) {
      const slot = pool[i];
      if (!slot.job) continue;
      slot.turns++;
      if (slot.turns > 60 && now() - slot.sentAt > (slot.ok ? 30000 : 3000)) workerDown(slot, 'no response');
    }
  }

  function onWorkerMessage(slot, res) {
    const job = slot.job;
    if (!job || res.id !== job.id) return;
    slot.job = null;
    slot.ok = true;
    if (res.error) {
      console.error(`audio: rendering ${job.key} failed`, res.error);
      stats.jobsDone++;
      checkIdle();
    } else {
      stats.renderMs += res.ms;
      let list;
      if (job.kind === 'ir') {
        // A room's IR: one stereo buffer.
        const b = ac.createBuffer(2, res.chans[0].length, res.sr);
        res.chans.forEach((data, c) => b.copyToChannel(data, c));
        list = [b];
      } else {
        list = res.chans.map((data) => {
          const b = ac.createBuffer(1, data.length, res.sr);
          b.copyToChannel(data, 0);
          return b;
        });
      }
      install(job, list);
    }
    dispatch();
  }

  /** Main-thread render of one job, writing straight into AudioBuffer memory. */
  function* mainJob(job) {
    const list = [];
    if (job.kind === 'ir') {
      const chans = renderImpulse(ac.sampleRate, job.opts);
      const b = ac.createBuffer(2, chans[0].length, ac.sampleRate);
      chans.forEach((data, c) => b.copyToChannel(data, c));
      list.push(b);
    } else if (job.kind === 'sfx') {
      const sr = sfxRate(job.name, ac.sampleRate);
      for (let v = 0; v < SFX[job.name].variants; v++) {
        const b = ac.createBuffer(1, sfxLength(job.name, sr), sr);
        yield* renderSfxGen(job.name, b.getChannelData(0), sr, v);
        list.push(b);
        yield;
      }
    } else {
      const b = ac.createBuffer(1, loopLength(job.name), LOOPS[job.name].sr);
      yield* renderLoopGen(job.name, b.getChannelData(0));
      list.push(b);
    }
    return list;
  }

  function pumpMain(budgetMs) {
    if (!jobs.length) return;
    const t0 = now();
    while (jobs.length && now() - t0 < budgetMs) {
      const job = jobs[0];
      if (!job.gen) job.gen = mainJob(job);
      let r;
      try {
        r = job.gen.next();
      } catch (err) {
        console.error(`audio: rendering ${job.key} failed`, err);
        jobs.shift();
        stats.jobsDone++;
        continue;
      }
      if (r.done) {
        jobs.shift();
        install(job, r.value);
      }
    }
    stats.renderMs += now() - t0;
    checkIdle();
  }

  /** Renders an SFX now (cheap ones only), used if a sound is needed before its turn. */
  function renderNow(name) {
    const key = 'sfx:' + name;
    const i = jobs.findIndex((j) => j.key === key);
    const job = i >= 0 ? jobs.splice(i, 1)[0] : { key, kind: 'sfx', name, gen: null };
    const t0 = now();
    const gen = job.gen || mainJob(job);
    let r;
    while (!(r = gen.next()).done);
    stats.renderMs += now() - t0;
    install(job, r.value);
  }

  function getSfx(name) {
    const key = 'sfx:' + name;
    const list = bufs.get(key);
    if (list) return list;
    // A place's lazy sounds are never rendered on the spot: the first call queues them (in the
    // worker) and is dropped.
    if (!isGen(SFX[name].render) && !SFX[name].lazy) {
      renderNow(name);
      return bufs.get(key);
    }
    queue('sfx', name, SFX[name].lazy ? 1 : -1);
    return null;
  }

  if (ac) {
    startWorkers();
    SFX_ORDER.forEach((name, i) => queue('sfx', name, i < 2 ? 0 : i < 16 ? 2 : 3));
    // The places' sounds (SFX lazy) render when a place or an emitter first wants them.
    for (const name of Object.keys(SFX)) if (!SFX[name].lazy) queue('sfx', name, 3);
    for (const name of PRELOAD_LOOPS) queue('loop', name, 4);
    if (!canCue) for (const name of SYNTH_MUSIC_AT_BOOT) queue('loop', name, 4);
  }

  // ------------------------------------------------------------------------------------------
  // Voices

  const voices = [];
  const lastStart = new Map();
  const lastVariant = new Map();
  const S = { pan: 0, gain: 1, lp: 0, wet: 0 };

  /** Pan, gain, air absorption and reverb send for a world position, relative to the camera. */
  function spatial(at) {
    const cam = ctx.camera;
    const ax = num(at.x, num(at[0], 0)), ay = num(at.y, num(at[1], 0)), az = num(at.z, num(at[2], 0));
    if (!cam || !cam.matrixWorld) {
      S.pan = 0; S.gain = 1; S.lp = 0; S.wet = 0;
      return;
    }
    const e = cam.matrixWorld.elements;
    const dx = ax - e[12], dy = ay - e[13], dz = az - e[14];
    const d = Math.max(1e-3, Math.hypot(dx, dy, dz));
    const side = (dx * e[0] + dy * e[1] + dz * e[2]) / d;
    const front = -(dx * e[8] + dy * e[9] + dz * e[10]) / d;
    S.pan = clamp(side * Math.min(1, d / 2.5), -1, 1) * 0.85;
    const REF = 3;
    S.gain = d <= REF ? 1 : REF / (REF + (d - REF));
    let lp = 0;
    if (front < -0.3) {
      S.gain *= 0.82;
      lp = 7000;
    }
    if (d > 15) lp = Math.min(lp || 16000, clamp(16000 - (d - 15) * 260, 1800, 16000));
    S.lp = lp;
    S.wet = clamp((d - 2) / 35, 0, 0.5);
  }

  function kill(v) {
    if (v.dying) return;
    v.dying = true;
    const t = ac.currentTime;
    try {
      v.gain.gain.cancelScheduledValues(t);
      v.gain.gain.setTargetAtTime(0, t, 0.01);
      v.src.stop(t + 0.06);
    } catch { /* already stopped */ }
  }

  /** Enforces the per-sound cap and the global voice cap. Returns false to drop the new sound. */
  function makeRoom(name, cap, prio) {
    const t = ac.currentTime + 0.05;
    let same = 0, oldest = null, live = 0;
    for (let i = 0; i < voices.length; i++) {
      const v = voices[i];
      if (v.dying) continue;
      live++;
      if (v.name === name && v.start <= t) {
        same++;
        if (!oldest || v.start < oldest.start) oldest = v;
      }
    }
    if (same >= cap && oldest) {
      kill(oldest);
      live--;
      stats.stolen++;
    }
    while (live >= MAX_VOICES) {
      let victim = null;
      for (let i = 0; i < voices.length; i++) {
        const v = voices[i];
        if (v.dying) continue;
        if (!victim || v.prio < victim.prio || (v.prio === victim.prio && v.start < victim.start)) victim = v;
      }
      if (!victim || victim.prio > prio) return false;
      kill(victim);
      live--;
      stats.stolen++;
    }
    return true;
  }

  /** True while sounds may be scheduled: running, or resuming right after a gesture/resume(). */
  function live() {
    if (!ac) return false;
    if (ac.state === 'running') return true;
    return ac.state === 'suspended' && wantRunning && now() - resumeAt < 400;
  }

  /**
   * Plays a one-shot. opts: { volume = 1, rate = 1, at: Vector3|null } plus internal extras:
   * pan, delay (s), prio, bus ('sfx'|'ambience'|'distant'), send (reverb), exact (no jitter),
   * variant. Returns a handle { stop() } or null if nothing was played.
   */
  function playSfx(name, opts) {
    if (!live()) return null;
    const spec = SFX[name];
    if (!spec) {
      warnOnce('unknown sound ' + name);
      return null;
    }
    const o = opts || {};
    const list = getSfx(name);
    if (!list) {
      stats.dropped++;
      return null;
    }
    const delay = Math.max(0, num(o.delay, 0));
    const when = ac.currentTime + delay;
    const last = lastStart.get(name);
    if (last !== undefined && Math.abs(when - last) < 0.012) return null;
    let volume = Math.max(0, num(o.volume, 1));
    let rate = clamp(num(o.rate, 1), 0.25, 4);
    if (!o.exact) {
      rate *= 1 + (rng.next() - 0.5) * 0.07;
      volume *= 1 - rng.next() * 0.12;
    }
    let pan = clamp(num(o.pan, 0), -1, 1), lp = 0, send = num(o.send, 0.14);
    if (o.at) {
      spatial(o.at);
      volume *= S.gain;
      pan = S.pan;
      lp = S.lp;
      send += S.wet;
    }
    if (volume < 0.004) return null;
    const prio = num(o.prio, spec.prio);
    if (!makeRoom(name, spec.cap, prio)) {
      stats.dropped++;
      return null;
    }
    let vi = o.variant == null ? Math.floor(rng.next() * list.length) : o.variant % list.length;
    if (list.length > 1 && o.variant == null && vi === lastVariant.get(name)) vi = (vi + 1) % list.length;
    lastVariant.set(name, vi);

    const src = ac.createBufferSource();
    src.buffer = list[vi];
    src.playbackRate.value = rate;
    const g = gain(volume);
    let head = src;
    if (lp > 0) {
      const f = ac.createBiquadFilter();
      f.type = 'lowpass';
      f.frequency.value = lp;
      f.Q.value = 0.5;
      src.connect(f);
      head = f;
    }
    head.connect(g);
    let out = g;
    if (pan && ac.createStereoPanner) {
      const p = ac.createStereoPanner();
      p.pan.value = pan;
      g.connect(p);
      out = p;
    }
    out.connect(o.bus === 'distant' ? distIn : o.bus === 'ambience' ? ambBus : sfxBus);
    let sg = null;
    if (send > 0.01 && o.bus !== 'distant') {
      sg = gain(send, verbIn);
      out.connect(sg);
    }
    const v = { name, src, gain: g, out, sg, head, prio, start: when, dying: false };
    voices.push(v);
    src.onended = () => {
      const i = voices.indexOf(v);
      if (i >= 0) voices.splice(i, 1);
      try {
        src.disconnect();
        if (head !== src) head.disconnect();
        g.disconnect();
        if (out !== g) out.disconnect();
        if (sg) sg.disconnect();
      } catch { /* already disconnected */ }
    };
    src.start(when);
    lastStart.set(name, when);
    stats.played++;
    if (log.length >= 200) log.shift();
    log.push({ name, volume, rate, pan, delay, at: !!o.at, bus: o.bus || 'sfx', t: when });
    return { stop: () => kill(v) };
  }

  const warned = new Set();
  function warnOnce(msg) {
    if (warned.has(msg)) return;
    warned.add(msg);
    console.warn('audio: ' + msg);
  }

  // ------------------------------------------------------------------------------------------
  // Music. The cues are the recorded loops of musicbank.js, fetched and decoded when wanted (the
  // title already at boot), with a 48 kHz OfflineAudioContext, one at a time. Decoded, a cue is
  // samples × channels × 4 bytes (battle: 23 MB from its mono file, 46 MB in stereo), so only one is ever held: a cue that
  // gives way is swapped, sample-aligned, for a copy of its next CUE_TAIL seconds and its buffer is
  // released before the next one is decoded; that copy fades out under the next cue. A cue that
  // can't be fetched or decoded, or is still loading CUE_WAIT s of running game after it was
  // wanted, has its procedural loop (loops.js) stand in, rendered only then; a late recording
  // takes over from it.
  //
  // A player: { name, source: 'file'|'synth', src, hand, gain, buf, level, t0, len, tail, tailEnd,
  //             fadeEnd, env, ended }. src → hand (the hand-off) → gain (fades, cue level) → music bus.

  // waited: seconds of running game (ticks, each counted up to WAIT_STEP) the wanted cue has not played from its file.
  const music = { want: 'none', waited: 0, tickAt: -1, cur: null, outs: [], ahead: null, synthWait: new Set(), history: [] };
  /** name → { name, entry, state: 'idle'|'loading'|'ready'|'failed', buf, loopEnd, why } */
  const cues = new Map(MUSIC_NAMES.map((name) => [name, { name, entry: MUSICBANK[name] || null, state: MUSICBANK[name] ? 'idle' : 'failed', buf: null, loopEnd: 0, why: '' }]));
  const mstats = { decodes: 0, failed: 0, fallbacks: 0, standIns: 0, bytes: 0, peak: 0, decodeMs: 0 };
  const cueHeld = new Map(); // every decoded music buffer we hold (cues, copies) → bytes
  const ending = []; // cue sources handed off to their copy, until they have stopped: { name, src, hand, buf, at }
  let decoding = null; // the cue being fetched and decoded
  let offline = null; // { ch, ctx }: the 48 kHz OfflineAudioContext cues are decoded with
  let disposed = false;
  // Low memory (DESIGN.md §15 'auto' picks low for ≤ 3 GB): a cue that had to come from its stereo
  // fallback is down-mixed to one channel (the bank's own files are mono already).
  const deviceMemory = hasWindow && window.navigator ? num(window.navigator.deviceMemory, 8) : 8;
  const monoCues = ctx.quality === 'low' || deviceMemory <= 3;

  function note(ev, name, source) {
    if (music.history.length >= 40) music.history.shift();
    music.history.push({ ev, cue: name, source: source || null, t: ac ? +ac.currentTime.toFixed(3) : 0, mb: +(mstats.bytes / 1e6).toFixed(2) });
  }

  function hold(b) {
    if (!b || cueHeld.has(b)) return;
    const n = b.length * b.numberOfChannels * 4;
    cueHeld.set(b, n);
    mstats.bytes += n;
    if (mstats.bytes > mstats.peak) mstats.peak = mstats.bytes;
  }

  function unhold(b) {
    const n = cueHeld.get(b);
    if (n === undefined) return;
    cueHeld.delete(b);
    mstats.bytes -= n;
  }

  const players = () => (music.cur ? [music.cur, ...music.outs] : music.outs);
  /** A recording of cue `name` is or may become playable (two voice clips that wouldn't decode mean
   *  this engine can't decode Ogg Opus: no more cues are fetched then). */
  const cueAvailable = (name) => {
    const c = cues.get(name);
    return canCue && !!c && (c.state === 'ready' || (c.state !== 'failed' && !clipsBroken()));
  };

  /** Drops a decoded cue nobody plays any more. */
  function releaseCue(c) {
    if (!c.buf || players().some((p) => p.buf === c.buf) || ending.some((e) => e.buf === c.buf)) return;
    unhold(c.buf);
    c.buf = null;
    c.loopEnd = 0;
    c.state = 'idle';
    note('released', c.name);
  }

  /** Value of a piecewise-linear envelope [[t, v], …] at time t. */
  function envAt(env, t) {
    if (t <= env[0][0]) return env[0][1];
    for (let i = 1; i < env.length; i++) {
      const [t1, v1] = env[i];
      if (t <= t1) {
        const [t0, v0] = env[i - 1];
        return t1 > t0 ? v0 + (v1 - v0) * (t - t0) / (t1 - t0) : v1;
      }
    }
    return env[env.length - 1][1];
  }

  /** Schedules a player's gain as the envelope `pts` (ascending, the first at or after now). */
  function setEnv(p, pts) {
    const P = p.gain.gain;
    P.cancelScheduledValues(pts[0][0]);
    P.setValueAtTime(pts[0][1], pts[0][0]);
    for (let i = 1; i < pts.length; i++) P.linearRampToValueAtTime(pts[i][1], pts[i][0]);
    p.env = pts;
  }

  /** Ramps a player's gain to `to` over [start, start + dur], following its envelope until then. */
  function fadeTo(p, to, start, dur) {
    const t = ac.currentTime;
    const s = Math.max(start, t);
    const pts = [[t, envAt(p.env, t)]];
    for (const q of p.env) if (q[0] > t && q[0] < s) pts.push(q);
    if (s > t) pts.push([s, envAt(p.env, s)]);
    pts.push([s + dur, to]);
    setEnv(p, pts);
  }

  /** Fades a player out from `at` (never later than already planned) and stops it after. */
  function fadeOut(p, at) {
    const s = Math.max(at, ac.currentTime);
    if (p.fadeEnd <= s + MUSIC_FADE + 1e-6) return;
    fadeTo(p, 0, s, MUSIC_FADE);
    p.fadeEnd = s + MUSIC_FADE;
    try {
      p.src.stop(p.fadeEnd + 0.05);
    } catch { /* not started */ }
  }

  /** Starts `buf` looping, fading in to the cue's level while whatever played before fades out. */
  function startCue(name, source, buf, loopEnd) {
    if (music.cur) retire(music.cur);
    const when = ac.currentTime + CUE_LEAD;
    const src = ac.createBufferSource();
    src.buffer = buf;
    src.loop = true;
    if (loopEnd) {
      src.loopStart = 0;
      src.loopEnd = loopEnd;
    }
    const g = gain(0, musicBus);
    const hand = gain(1, g);
    src.connect(hand);
    const level = source === 'file' ? cueLevel(name) : 1;
    const len = loopEnd ? Math.round(loopEnd * buf.sampleRate) : buf.length;
    const p = { name, source, src, hand, gain: g, buf, level, t0: when, len, tail: false, tailEnd: Infinity, fadeEnd: Infinity, env: [[0, 0]], ended: false };
    src.onended = () => endPlayer(p);
    src.start(when);
    setEnv(p, [[when, 0], [when + MUSIC_FADE, level]]);
    for (const o of music.outs) fadeOut(o, when);
    music.cur = p;
    note('start', name, source);
  }

  /**
   * The playing cue gives way to another (or to silence). A recording is swapped for a copy of what
   * comes next, so its buffer can go now; then it fades out under the next cue, or by itself before
   * the copy runs out. A procedural loop just plays on until then.
   */
  function retire(p) {
    if (music.cur === p) music.cur = null;
    if (!music.outs.includes(p)) music.outs.push(p);
    if (p.source === 'file' && !p.tail) {
      if (ac.state !== 'running') {
        endPlayer(p, true); // nobody hears it: stop it and release its buffer at once
        return;
      }
      try {
        toTail(p);
      } catch (err) {
        warnOnce('music hand-off failed: ' + ((err && err.message) || err));
        endPlayer(p, true);
        return;
      }
    }
    const t = ac.currentTime;
    fadeOut(p, music.want === 'none' ? t : (p.tail ? p.tailEnd : t + CUE_TAIL) - MUSIC_FADE - 0.05);
  }

  /** Reads `out.length` frames of channel c from frame `at`. */
  function readChannel(buf, c, at, out) {
    if (typeof buf.copyFromChannel === 'function') buf.copyFromChannel(out, c, at);
    else out.set(buf.getChannelData(c).subarray(at, at + out.length));
  }

  /**
   * Swaps a playing recorded cue for a copy of its next CUE_TAIL seconds, sample-aligned, through a
   * 20 ms crossfade of the two (the same samples), and lets the full buffer go when it has stopped.
   */
  function toTail(p) {
    const buf = p.buf, rate = buf.sampleRate, len = p.len;
    const T = ac.currentTime + CUE_LEAD;
    // One copy at a time: a copy still fading from an earlier change (cues switched in quick
    // succession) goes in a quarter of a second.
    for (const o of music.outs) {
      if (o === p || !o.tail || o.fadeEnd <= T + TAIL_CUT) continue;
      fadeTo(o, 0, ac.currentTime, TAIL_CUT);
      o.fadeEnd = ac.currentTime + TAIL_CUT;
      try {
        o.src.stop(o.fadeEnd + 0.02);
      } catch { /* not started */ }
    }
    const n = Math.min(len, Math.round(CUE_TAIL * rate));
    let idx = ((T - p.t0) * rate) % len; // where the cue's source is at T, in frames
    if (idx < 0) idx += len;
    const from = Math.floor(idx);
    const tb = ac.createBuffer(buf.numberOfChannels, n + 1, rate);
    for (let c = 0; c < buf.numberOfChannels; c++) {
      const d = tb.getChannelData(c);
      for (let k = 0, at = from; k < d.length; at = 0) {
        const m = Math.min(d.length - k, len - at); // wraps at the loop end, as the source would
        readChannel(buf, c, at, d.subarray(k, k + m));
        k += m;
      }
    }
    hold(tb);
    const ts = ac.createBufferSource();
    ts.buffer = tb;
    const th = gain(0, p.gain);
    ts.connect(th);
    th.gain.setValueAtTime(0, T);
    th.gain.linearRampToValueAtTime(1, T + HANDOFF);
    p.hand.gain.setValueAtTime(1, T);
    p.hand.gain.linearRampToValueAtTime(0, T + HANDOFF);
    const old = { name: p.name, src: p.src, hand: p.hand, buf, at: now() + (CUE_LEAD + HANDOFF) * 1000 + HANDOFF_WAIT };
    ending.push(old);
    old.src.onended = () => finishHandoff(old);
    try {
      old.src.stop(T + HANDOFF + 0.01);
    } catch { /* not started */ }
    ts.onended = () => endPlayer(p);
    ts.start(T, (idx - from) / rate);
    Object.assign(p, { src: ts, hand: th, buf: tb, tail: true, tailEnd: T + n / rate });
    note('tail', p.name, p.source);
  }

  /** A handed-off cue source has stopped (or never said so): release it and its buffer. */
  function finishHandoff(o) {
    const i = ending.indexOf(o);
    if (i < 0) return;
    ending.splice(i, 1);
    try {
      o.src.disconnect();
      o.hand.disconnect();
    } catch { /* already disconnected */ }
    try {
      o.src.buffer = null;
    } catch { /* ignore */ }
    const c = cues.get(o.name);
    if (c && c.buf === o.buf) releaseCue(c);
    pump();
  }

  function endPlayer(p, stopNow) {
    if (p.ended) return;
    p.ended = true;
    if (stopNow) {
      try {
        p.src.stop();
      } catch { /* not started */ }
    }
    if (music.cur === p) music.cur = null;
    const i = music.outs.indexOf(p);
    if (i >= 0) music.outs.splice(i, 1);
    try {
      p.src.disconnect();
      p.hand.disconnect();
      p.gain.disconnect();
    } catch { /* already disconnected */ }
    try {
      p.src.buffer = null;
    } catch { /* ignore */ }
    if (p.tail) unhold(p.buf);
    else if (p.source === 'file') {
      const c = cues.get(p.name);
      if (c && c.buf === p.buf) releaseCue(c);
    }
    note('end', p.name, p.source);
    if (!disposed) pump();
  }

  /** Decodes at 48 kHz whatever the game's context runs at. `channels`: the file's (the offline
   *  context's own channel count costs nothing much, but a mono cue gets a mono context). */
  function decodeCue(data, channels) {
    let dc = null;
    const ch = channels === 1 ? 1 : 2;
    if (OAC) {
      try {
        offline = offline && offline.ch === ch ? offline : { ch, ctx: new OAC(ch, 1, CUE_RATE) };
        dc = offline.ctx;
      } catch { /* no offline context after all */ }
    }
    if (!dc && ac.sampleRate === CUE_RATE) dc = ac;
    if (!dc) return Promise.reject(new Error('no 48 kHz decoder'));
    return new Promise((resolve, reject) => {
      const p = dc.decodeAudioData(data, resolve, (err) => reject(err || new Error('decode failed')));
      if (p && typeof p.catch === 'function') p.catch(() => {});
    });
  }

  /** Down-mixes a decoded stereo cue to one channel (low memory), releasing the stereo buffer. */
  function toMono(buf) {
    const n = buf.length;
    const m = ac.createBuffer(1, n, buf.sampleRate);
    hold(m);
    const d = m.getChannelData(0);
    const B = 65536, a = new Float32Array(B), b = new Float32Array(B);
    for (let i = 0; i < n; i += B) {
      const k = Math.min(B, n - i);
      readChannel(buf, 0, i, a.subarray(0, k));
      readChannel(buf, 1, i, b.subarray(0, k));
      for (let j = 0; j < k; j++) d[i + j] = 0.5 * (a[j] + b[j]);
    }
    unhold(buf);
    return m;
  }

  /** Fetches and decodes one file of a cue to exactly its loop; `channels` is what the bank says it holds. */
  function fetchCue(c, file, channels) {
    return Promise.resolve()
      .then(() => fetch(gameUrl(file)))
      .then((r) => {
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        return r.arrayBuffer();
      })
      .then((data) => {
        // The compressed file (~1 MB) is only needed until the decoder has it: drop our reference
        // now, not when the chain settles, so it isn't held through the decode as well.
        const p = decodeCue(data, channels);
        data = null;
        return p;
      })
      .then((buf) => {
        if (buf.sampleRate !== CUE_RATE) throw new Error(`decoded at ${buf.sampleRate} Hz`);
        // Exactly the loop; a decoder that left the end padding on gets loopEnd instead.
        const extra = buf.length - c.entry.samples;
        if (extra < 0 || extra >= 960) throw new Error(`decoded ${buf.length} samples, not ${c.entry.samples}`);
        return buf;
      });
  }

  /**
   * Fetches and decodes a cue: one at a time, and only once no other cue's buffer is held. The bank's
   * file is a mono variant (half the memory); if it can't be fetched or decoded, the stereo file it was
   * derived from is tried once before the procedural stand-in.
   */
  function load(c) {
    if (decoding || c.state !== 'idle' || ending.length) return;
    for (const o of cues.values()) if (o !== c && o.state === 'ready') return;
    c.state = 'loading';
    decoding = c;
    const t0 = now();
    note('load', c.name);
    const e = c.entry;
    fetchCue(c, e.file, e.channels)
      .catch((err) => {
        if (!e.fallback || e.fallback === e.file || disposed) throw err;
        warnOnce(`music ${c.name}: ${e.file} unavailable (${(err && err.message) || err}); trying ${e.fallback}`);
        mstats.fallbacks++;
        note('fallback', c.name);
        return fetchCue(c, e.fallback, 2);
      })
      .then(
        (buf) => {
          decoding = null;
          if (disposed) return;
          hold(buf);
          // Only the stereo fallback can need this: stereo and mono are both held while it runs (the
          // stereo is let go before anything else happens), as low as that can go without a decoder
          // that down-mixes.
          if (monoCues && buf.numberOfChannels > 1) {
            try {
              buf = toMono(buf);
            } catch (err) {
              warnOnce('music down-mix failed: ' + ((err && err.message) || err));
            }
          }
          c.buf = buf;
          c.loopEnd = buf.length > e.samples ? e.samples / CUE_RATE : 0;
          c.state = 'ready';
          mstats.decodes++;
          mstats.decodeMs = Math.round(now() - t0);
          note('decoded', c.name);
        },
        (err) => {
          decoding = null;
          c.state = 'failed';
          c.why = String((err && err.message) || err);
          mstats.failed++;
          note('failed', c.name);
          if (!disposed) warnOnce(`music ${c.name} unavailable (${c.why}); playing the synthesized loop`);
        },
      )
      .then(pump)
      .catch((err) => warnOnce('music failed: ' + ((err && err.message) || err)));
  }

  /** The procedural loop of cue k: now if rendered, else when it is. */
  function standIn(k) {
    const key = 'loop:' + k;
    const b = bufs.get(key);
    if (b) {
      if (!(music.cur && music.cur.name === k)) {
        mstats.standIns++;
        startCue(k, 'synth', b, 0);
      }
      return;
    }
    if (music.synthWait.has(k)) return;
    music.synthWait.add(k);
    queue('loop', k, 1);
    whenReady(key, () => {
      music.synthWait.delete(k);
      pump();
    });
  }

  /** Brings the music toward music.want: releases, loads, starts, stands in. Idempotent; a call
   *  made while it runs (a player ending inside startCue) runs it once more afterwards. */
  let pumping = false, pumpAgain = false;
  function pump() {
    if (!ac || disposed) return;
    if (pumping) {
      pumpAgain = true;
      return;
    }
    pumping = true;
    try {
      do {
        pumpAgain = false;
        pumpOnce();
      } while (pumpAgain);
    } catch (err) {
      warnOnce('music failed: ' + ((err && err.message) || err)); // never into an onended handler or the game
    } finally {
      pumping = false;
    }
  }

  function pumpOnce() {
    const k = music.want;
    for (const c of cues.values()) if (c.state === 'ready' && c.name !== k && c.name !== music.ahead) releaseCue(c);
    const next = k !== 'none' ? k : music.ahead;
    if (next && cueAvailable(next) && cues.get(next).state === 'idle') load(cues.get(next));
    if (k === 'none') return;
    const c = cues.get(k);
    const cur = music.cur;
    if (cur && cur.name === k && (cur.source === 'file' || !cueAvailable(k))) return;
    if (c.state === 'ready') {
      startCue(k, 'file', c.buf, c.loopEnd); // also takes over from a stand-in
      return;
    }
    if (!cur && (!cueAvailable(k) || music.waited > CUE_WAIT)) standIn(k);
  }

  /** §11 setMusic('title'|'battle'|'lastStand'|'none'): crossfades to that cue. Never throws. */
  function setMusic(kind) {
    const k = MUSIC_NAMES.includes(kind) ? kind : 'none';
    if (k !== music.want) music.waited = 0;
    music.want = k;
    if (k !== 'none') music.ahead = null;
    if (!ac) return;
    try {
      if (music.cur && music.cur.name !== k) retire(music.cur);
      pump();
    } catch (err) {
      warnOnce('music failed: ' + ((err && err.message) || err));
    }
  }

  /** Per frame: releases hand-offs whose end never came, and keeps waiting cues moving. */
  function tickMusic() {
    try {
      const t = now();
      const gap = music.tickAt < 0 ? 0 : clamp((t - music.tickAt) / 1000, 0, WAIT_STEP);
      music.tickAt = t;
      for (let i = ending.length - 1; i >= 0; i--) if (t > ending[i].at) finishHandoff(ending[i]);
      if (music.want !== 'none' && !(music.cur && music.cur.source === 'file')) {
        music.waited += gap;
        pump();
      }
    } catch (err) {
      warnOnce('music failed: ' + ((err && err.message) || err));
    }
  }

  function musicStats() {
    const cur = music.cur;
    const by = (st) => [...cues.values()].filter((c) => c.state === st).map((c) => c.name);
    return {
      want: music.want,
      playing: cur ? cur.name : 'none',
      source: cur ? cur.source : null,
      level: cur ? cur.level : 0,
      loading: decoding ? decoding.name : null,
      ready: by('ready'),
      failed: by('failed'),
      outgoing: music.outs.length,
      mono: monoCues,
      bytes: mstats.bytes,
      peakBytes: mstats.peak,
      mb: mstats.bytes / 1048576,
      decodes: mstats.decodes,
      decodeMs: mstats.decodeMs,
      failures: mstats.failed,
      fallbacks: mstats.fallbacks,
      standIns: mstats.standIns,
      duck: mix.musicDuck,
      /** The music duck's gain as the context computes it now (follows the ramp toward `duck`). */
      duckGain: musicDuck ? musicDuck.gain.value : 1,
      history: music.history.slice(),
    };
  }

  // ------------------------------------------------------------------------------------------
  // Places: the beds of AMBIENCE presets, their rooms, and the sounds a place makes by itself
  // (drips, bleats, gulls, the host's drums, moans), plus emitters read from the world (fires,
  // the ship's oars, a sleeper's snore) and the Sirens' song.

  const lowQ = ctx.quality === 'low';
  // A bed's loop at this quality: LOW renders the simpler variant where there is one.
  const bedOf = (name) => (lowQ && LOOPS[name + 'Low'] ? name + 'Low' : name);
  const amb = {
    kind: 'none', preset: AMBIENCE.none, chapterPlace: null, t: 0,
    drumT: 6, hornT: 18, gullT: 4, dripT: 2, bleatT: 8, moanT: 6, lowT: 5, sleeper: null, snoreT: 1.5,
  };
  const layers = AMBIENCE_LAYERS.map((name) => ({ name, want: 0, scale: 1, nodes: null, level: 0, wantedAt: 0 }));
  const layerOf = (name) => layers.find((L) => L.name === name);

  /** Switches to a place (a preset name or an alias: see resolveAmbience). */
  function setAmbience(kind) {
    const name = resolveAmbience(kind, amb.chapterPlace);
    const changed = name !== amb.kind;
    amb.kind = name;
    amb.preset = AMBIENCE[name];
    if (changed) {
      // A new place's own sounds start a little after it fades in, not all on the first frame.
      amb.dripT = 1 + rng.next() * 2;
      amb.bleatT = 4 + rng.next() * 6;
      amb.lowT = 3 + rng.next() * 5;
      amb.moanT = 3 + rng.next() * 4;
      amb.gullT = 3 + rng.next() * 5;
    }
    const mix = amb.preset.layers;
    for (const L of layers) {
      L.want = mix[L.name] || 0;
      if (L.want > 0) L.wantedAt = now();
      if (!ac) continue;
      if (L.want > 0) {
        const bed = bedOf(L.name);
        queue('loop', bed, 1);
        whenReady('loop:' + bed, () => applyLayer(L));
      } else {
        applyLayer(L);
      }
    }
    if (!ac) return;
    for (const name of amb.preset.sfx || []) if (!(lowQ && LOW_SKIP_SFX.has(name))) queue('sfx', name, 1);
    setRoom(amb.preset.room);
    trimBeds();
  }

  function applyLayer(L, fade = AMB_FADE) {
    const target = L.want * L.scale;
    if (L.want > 0 && !L.nodes) {
      const b = bufs.get('loop:' + bedOf(L.name));
      if (!b) return;
      // A crowd can swell (crowdSwell) on a gain of its own, apart from the bed's level ramps.
      const sw = CROWDS.has(L.name) ? gain(1, ambBus) : null;
      const g = gain(0, sw || ambBus);
      const t = ac.currentTime;
      const srcs = [], pans = [];
      // Two decorrelated copies of the mono bed, half a loop apart, make it wide.
      for (let k = 0; k < 2; k++) {
        const s = ac.createBufferSource();
        s.buffer = b;
        s.loop = true;
        let node = s;
        if (ac.createStereoPanner) {
          const p = ac.createStereoPanner();
          s.connect(p);
          node = p;
          pans.push(p);
        }
        node.connect(g);
        s.start(t, k * b.duration * 0.5);
        srcs.push(s);
      }
      L.nodes = { g, sw, srcs, pans, lastPan: 9 };
      L.level = -1;
      updateLayerPan(L, true);
    }
    if (L.nodes && L.level !== target) {
      const t = ac.currentTime;
      const p = L.nodes.g.gain;
      p.cancelScheduledValues(t);
      p.setValueAtTime(p.value, t);
      p.linearRampToValueAtTime(target, t + fade);
      L.level = target;
      if (L.want === 0) {
        const nodes = L.nodes;
        for (const s of nodes.srcs) {
          try {
            s.stop(t + fade + 0.05);
          } catch { /* not started */ }
        }
        // Faded out: take its nodes off the bus too.
        nodes.srcs[0].onended = () => {
          for (const n of [nodes.g, nodes.sw, ...nodes.pans]) if (n) n.disconnect();
        };
        L.nodes = null;
      }
    }
  }

  /** Bytes of the ambience loops held (beds and the Sirens' song). */
  function bedBytes() {
    let b = 0;
    for (const [key, buf] of bufs) if (key.startsWith('loop:') && LOOPS[key.slice(5)].kind === 'ambience') b += buf.length * buf.numberOfChannels * 4;
    return b;
  }

  /**
   * Keeps the ambience loops under BED_BUDGET: beds no place wants now are released, the one
   * wanted longest ago first (a bed still fading out keeps playing from its source). A place
   * that wants one again renders it again, in the worker.
   */
  function trimBeds() {
    let bytes = bedBytes();
    if (bytes <= BED_BUDGET) return;
    const wanted = new Set();
    for (const L of layers) if (L.want > 0) wanted.add(bedOf(L.name));
    if (lure.nodes || lure.target > 0) wanted.add(bedOf('sirens'));
    const spare = layers.filter((L) => !wanted.has(bedOf(L.name)) && bufs.has('loop:' + bedOf(L.name))).sort((x, y) => x.wantedAt - y.wantedAt);
    const drop = spare.map((L) => bedOf(L.name));
    if (!wanted.has(bedOf('sirens')) && bufs.has('loop:' + bedOf('sirens'))) drop.unshift(bedOf('sirens'));
    for (const name of drop) {
      if (bytes <= BED_BUDGET) break;
      const buf = bufs.get('loop:' + name);
      const n = buf.length * buf.numberOfChannels * 4;
      bufs.delete('loop:' + name);
      bytes -= n;
      stats.bytes -= n;
      stats.bedsReleased++;
    }
  }

  /** Horizontal camera right vector → how far a world direction sits to the right (−1..1). */
  function sideOf(dx, dz) {
    const cam = ctx.camera;
    if (!cam || !cam.matrixWorld) return dx;
    const e = cam.matrixWorld.elements;
    const rl = Math.hypot(e[0], e[2]) || 1;
    return (dx * e[0] + dz * e[2]) / rl;
  }

  function camPos() {
    const cam = ctx.camera;
    const e = cam && cam.matrixWorld ? cam.matrixWorld.elements : null;
    return e ? [e[12], e[13], e[14]] : [0, 1.6, 0];
  }

  /** The lit fire nearest the camera within `range` m: [light, distance], or null. */
  function nearestFire(range) {
    const fires = ctx.world && ctx.world.fireLights;
    if (!fires) return null;
    const [cx, , cz] = camPos();
    let best = null, bd = range;
    for (const l of fires) {
      if (!(l.intensity > 0) || !l.position) continue;
      const d = Math.hypot(l.position.x - cx, l.position.z - cz);
      if (d < bd) {
        bd = d;
        best = l;
      }
    }
    return best ? [best, bd] : null;
  }

  function updateLayerPan(L, force) {
    if (!L.nodes || L.nodes.pans.length < 2) return;
    const bearing = amb.preset.bearing;
    const b = bearing === 'wide' ? WIDE : (bearing && bearing[L.name]) || CENTRE;
    let c = 0;
    if (b.dir) c = sideOf(b.dir[0], b.dir[1]) * b.amt;
    else if (b.circle) {
      // The pan centre walks slowly round the listener (the dead are everywhere and nowhere).
      const a = TAU * amb.t / b.circle;
      c = sideOf(Math.cos(a), Math.sin(a)) * b.amt;
    } else if (b.fire) {
      const f = nearestFire(30);
      if (f) {
        const [cx, , cz] = camPos();
        const dx = f[0].position.x - cx, dz = f[0].position.z - cz;
        c = f[1] > 0.5 ? clamp(sideOf(dx, dz) / f[1], -1, 1) * b.amt : 0;
      }
    }
    const w = b.w;
    if (!force && Math.abs(c - L.nodes.lastPan) < 0.02) return;
    L.nodes.lastPan = c;
    const t = ac.currentTime;
    L.nodes.pans[0].pan.setTargetAtTime(clamp(c - w, -1, 1), t, 0.08);
    L.nodes.pans[1].pan.setTargetAtTime(clamp(c + w, -1, 1), t, 0.08);
  }

  /** A war-drum figure from the far end of the pass. */
  function drumPattern(hits, beat, start, vol, prio = 0) {
    const pan = sideOf(0, -1) * 0.5;
    let t = start;
    for (let i = 0; i < hits; i++) {
      const accent = i % 4 === 0;
      playSfx('drum', { bus: 'distant', delay: t, volume: vol * (accent ? 1 : 0.6), pan: pan + (rng.next() - 0.5) * 0.2, prio, rate: accent ? 0.96 : 1.02 });
      t += beat * (i % 4 === 3 ? 1.5 : 1) * (1 + (rng.next() - 0.5) * 0.04);
    }
  }

  const evAt = { x: 0, y: 0, z: 0 };
  function updateAmbientEvents(dt) {
    const ev = amb.preset.events;
    if (!ev.length) return;
    if (ev.includes('drums')) {
      amb.drumT -= dt;
      if (amb.drumT <= 0) {
        drumPattern(6 + Math.floor(rng.next() * 9), 0.46 + rng.next() * 0.14, 0, 0.5 + rng.next() * 0.35);
        amb.drumT = 14 + rng.next() * 22;
      }
    }
    if (ev.includes('horns')) {
      amb.hornT -= dt;
      if (amb.hornT <= 0) {
        playSfx('horn', { bus: 'distant', volume: 0.3 + rng.next() * 0.25, rate: 0.9 + rng.next() * 0.14, pan: sideOf(0, -1) * 0.5, prio: 0 });
        amb.hornT = 30 + rng.next() * 40;
      }
    }
    if (ev.includes('gulls')) {
      amb.gullT -= dt;
      if (amb.gullT <= 0) {
        // On the coast they wheel over the sea (+X); at sea they are anywhere.
        const c = amb.preset.bearing === 'wide' ? (rng.next() - 0.5) * 1.4 : sideOf(1, 0) * 0.7 + (rng.next() - 0.5) * 0.5;
        playSfx('gull', { bus: 'ambience', volume: 0.35 + rng.next() * 0.4, rate: 0.9 + rng.next() * 0.2, pan: clamp(c, -1, 1), send: 0.2, prio: 0 });
        amb.gullT = 6 + rng.next() * 16;
      }
    }
    if (ev.includes('drips')) {
      amb.dripT -= dt;
      if (amb.dripT <= 0) {
        // Water drips from the roof somewhere in the cave, placed so the walls answer it.
        const [cx, , cz] = camPos();
        evAt.x = cx + (rng.next() - 0.5) * 14;
        evAt.y = 2.5 + rng.next() * 2;
        evAt.z = cz + (rng.next() - 0.5) * 16;
        playSfx('drip', { bus: 'ambience', at: evAt, volume: 0.4 + rng.next() * 0.5, rate: 0.85 + rng.next() * 0.3, send: 0.5, prio: 0 });
        amb.dripT = 2 + rng.next() * 5;
      }
    }
    if (ev.includes('bleats')) {
      amb.bleatT -= dt;
      if (amb.bleatT <= 0) {
        // The ewes and rams in the fold (cave.js 'flock').
        const set = ctx.world && ctx.world.set ? ctx.world.set('cave') : null;
        const f = (set && set.markers && set.markers.flock) || [-6.6, 0, -7.4];
        evAt.x = num(f[0], -6.6) + (rng.next() - 0.5) * 3;
        evAt.y = 0.8;
        evAt.z = num(f[2], -7.4) + (rng.next() - 0.5) * 4;
        playSfx('bleat', { bus: 'ambience', at: evAt, volume: 0.45 + rng.next() * 0.4, rate: 0.9 + rng.next() * 0.2, send: 0.3, prio: 0 });
        amb.bleatT = 8 + rng.next() * 12;
      }
    }
    if (ev.includes('lows')) {
      amb.lowT -= dt;
      if (amb.lowT <= 0) {
        // A cow of the Sun's herds out on the pasture (thrinacia.js 'herd').
        const set = ctx.world && ctx.world.set ? ctx.world.set('thrinacia') : null;
        const f = (set && set.markers && set.markers.herd) || [0.6, 0, -31];
        evAt.x = num(f[0], 0.6) + (rng.next() - 0.5) * 12;
        evAt.y = 1.2;
        evAt.z = num(f[2], -31) + (rng.next() - 0.5) * 14;
        playSfx('low', { bus: 'ambience', at: evAt, volume: 0.5 + rng.next() * 0.4, rate: 0.86 + rng.next() * 0.22, variant: 0, send: 0.25, prio: 0 });
        amb.lowT = 7 + rng.next() * 12;
      }
    }
    if (ev.includes('moans') && !lowQ) {
      amb.moanT -= dt;
      if (amb.moanT <= 0) {
        // A shade moans somewhere out in the dark beyond the trench.
        const [cx, , cz] = camPos();
        evAt.x = cx + (rng.next() - 0.5) * 24;
        evAt.y = 1.5;
        evAt.z = cz - 12 - rng.next() * 22;
        playSfx('moan', { bus: 'ambience', at: evAt, volume: 0.6 + rng.next() * 0.4, rate: 0.85 + rng.next() * 0.25, send: 0.5, prio: 0 });
        amb.moanT = 6 + rng.next() * 9;
      }
    }
  }

  /** The giant asleep: a snore from where he lies, every ~4 s (setSleeper). */
  function updateSleeper(dt) {
    const p = amb.sleeper;
    if (!p) return;
    amb.snoreT -= dt;
    if (amb.snoreT > 0) return;
    evAt.x = num(p.x, num(p[0], 0));
    evAt.y = num(p.y, num(p[1], 0)) + 1.2;
    evAt.z = num(p.z, num(p[2], 0));
    playSfx('snore', { bus: 'ambience', at: evAt, volume: 1, rate: 0.92 + rng.next() * 0.12, send: 0.35, prio: 0 });
    amb.snoreT = 3.6 + rng.next() * 1;
  }

  // Fires (world.fireLights): crackles from each lit fire within FIRE_RANGE m, at its place.
  const fireT = [0, 0];
  function updateFires(dt) {
    const fires = ctx.world && ctx.world.fireLights;
    if (!fires || !fires.length) return;
    if (lowQ) {
      // LOW: the nearest fire only, half as often.
      const f = nearestFire(FIRE_RANGE);
      if (!f) return;
      fireT[0] -= dt;
      if (fireT[0] <= 0) {
        crackleAt(f[0]);
        fireT[0] = 2 * (0.15 + rng.next() * 0.35);
      }
      return;
    }
    const [cx, , cz] = camPos();
    for (let i = 0; i < fires.length && i < fireT.length; i++) {
      const l = fires[i];
      if (!(l.intensity > 0) || !l.position || Math.hypot(l.position.x - cx, l.position.z - cz) > FIRE_RANGE) continue;
      fireT[i] -= dt;
      if (fireT[i] <= 0) {
        crackleAt(l);
        fireT[i] = 0.15 + rng.next() * 0.35;
      }
    }
  }
  function crackleAt(l) {
    evAt.x = l.position.x;
    evAt.y = l.position.y;
    evAt.z = l.position.z;
    playSfx('crackle', { bus: 'ambience', at: evAt, volume: 0.25 + rng.next() * 0.45, rate: 0.8 + rng.next() * 0.45, send: 0.15, prio: 0 });
  }

  // The ship (sea-and-sky's ship set: `stroke` = { phase, rowing }): two oars at each catch, the
  // hull's groans, and the wash along the hull rising with the stroke.
  const ship = { k: null, creakT: 4 };
  function updateShip(dt) {
    const set = ctx.world && ctx.world.set && ctx.world.scene === 'sea' ? ctx.world.set('ship') : null;
    const st = set ? set.stroke : null;
    const phase = st ? num(st.phase, NaN) : NaN;
    if (!st || !Number.isFinite(phase)) {
      ship.k = null;
      return;
    }
    const rowing = clamp(num(st.rowing, 0), 0, 1);
    const wash = layerOf('wash');
    const scale = 0.35 + 0.65 * rowing;
    if (wash && Math.abs(wash.scale - scale) > 0.05) {
      wash.scale = scale;
      if (wash.nodes) applyLayer(wash, 1);
    }
    const k = Math.floor(phase / TAU);
    if (ship.k !== null && k !== ship.k && rowing > 0.05) {
      if (lowQ) {
        playSfx('oar', { volume: 0.55 * rowing, pan: 0, send: 0.1, prio: 0 });
      } else {
        // Port and starboard catch together, within a few tens of ms of each other.
        playSfx('oar', { volume: 0.5 * rowing, pan: -0.65, delay: rng.next() * 0.03, send: 0.1, prio: 0 });
        playSfx('oar', { volume: 0.5 * rowing, pan: 0.65, delay: rng.next() * 0.03, send: 0.1, prio: 0, variant: 1 + Math.floor(rng.next() * 2) });
      }
    }
    ship.k = k;
    ship.creakT -= dt;
    if (ship.creakT <= 0) {
      playSfx('creak', { volume: 0.3 + 0.3 * rng.next(), pan: (rng.next() - 0.5) * 1.2, rate: 0.85 + rng.next() * 0.3, send: 0.1, prio: 0, variant: lowQ ? 0 : undefined });
      ship.creakT = 5 + rng.next() * 6;
    }
  }

  // The Sirens' song (setLure): its own loop, low-pass and panner on the ambience bus.
  const lure = { target: 0, at: null, nodes: null, quietSince: 0, duck: 1, lastPan: 9, lastLp: 0 };

  function setLure(amount, at) {
    lure.target = lureAmount(amount);
    if (at) lure.at = at;
    if (!ac || lure.target <= 0 || lure.nodes) return;
    const bed = bedOf('sirens');
    queue('loop', bed, 1);
    whenReady('loop:' + bed, startSirens);
  }

  function startSirens() {
    if (lure.nodes || lure.target <= 0) return;
    const b = bufs.get('loop:' + bedOf('sirens'));
    if (!b) return;
    const src = ac.createBufferSource();
    src.buffer = b;
    src.loop = true;
    const lp = ac.createBiquadFilter();
    lp.type = 'lowpass';
    lp.frequency.value = SIREN_LP;
    lp.Q.value = 0.5;
    const g = gain(0);
    src.connect(lp);
    lp.connect(g);
    let out = g;
    if (ac.createStereoPanner) {
      out = ac.createStereoPanner();
      g.connect(out);
    }
    out.connect(ambBus);
    src.start(ac.currentTime);
    lure.nodes = { src, lp, g, out };
    lure.lastPan = 9;
    lure.lastLp = 0;
    lure.quietSince = 0;
  }

  function updateLure() {
    const n = lure.nodes;
    const a = lure.target;
    lure.duck = 1 - 0.5 * Math.round(a * 20) / 20; // down to −6 dB, in steps (no ramp every frame)
    if (!n) return;
    const t = ac.currentTime;
    const level = a > 0 ? SIREN_LEVEL * (0.25 + 0.75 * a) : 0;
    if (Math.abs(n.g.gain.value - level) > 0.005 || n.lastLevel !== level) {
      if (n.lastLevel !== level) n.g.gain.setTargetAtTime(level, t, 0.3);
      n.lastLevel = level;
    }
    // The song opens from a muffled 900 Hz to the full band as it takes hold.
    const lp = SIREN_LP * Math.pow(OPEN / SIREN_LP, a);
    if (Math.abs(lp - lure.lastLp) > lure.lastLp * 0.04) {
      lure.lastLp = lp;
      n.lp.frequency.setTargetAtTime(lp, t, 0.25);
    }
    if (n.out !== n.g && lure.at) {
      const [cx, , cz] = camPos();
      const ax = num(lure.at.x, num(lure.at[0], 0)), az = num(lure.at.z, num(lure.at[2], 0));
      const d = Math.hypot(ax - cx, az - cz);
      const pan = d > 0.5 ? clamp(sideOf(ax - cx, az - cz) / d, -1, 1) * 0.8 : 0;
      if (Math.abs(pan - lure.lastPan) > 0.02) {
        lure.lastPan = pan;
        n.out.pan.setTargetAtTime(pan, t, 0.15);
      }
    }
    // Silent for a while: stop it, so its loop can be released.
    if (a > 0) lure.quietSince = 0;
    else if (!lure.quietSince) lure.quietSince = now();
    else if (now() - lure.quietSince > 2500) {
      try {
        n.src.stop();
        n.src.disconnect();
        n.out.disconnect();
      } catch { /* already stopped */ }
      lure.nodes = null;
      trimBeds();
    }
  }

  /** A brief swell of the crowds now playing (+6 dB at amount 1): a cheer goes up. */
  function crowdSwell(amount) {
    if (!ac) return;
    const a = clamp(num(amount, 1), 0, 1);
    const t = ac.currentTime;
    for (const L of layers) {
      if (!L.nodes || !L.nodes.sw) continue;
      const p = L.nodes.sw.gain;
      p.cancelScheduledValues(t);
      p.setValueAtTime(p.value, t);
      p.linearRampToValueAtTime(1 + a, t + 0.25);
      p.setTargetAtTime(1, t + 0.9, 0.6);
    }
  }

  // Rooms: the convolution reverb every send goes through. LOW keeps one convolver and swaps its
  // IR behind a short duck to silence; MEDIUM and HIGH crossfade into a second convolver for
  // ROOM_XFADE s, then drop the old one. Its IR is rendered in the worker (renderImpulse).
  function setRoom(name) {
    if (!ac || !ROOMS[name]) return;
    room.want = name;
    if (name === room.name && !room.swap) return;
    if (name === 'pass') {
      swapRoom('pass', null);
      return;
    }
    const key = 'ir:' + name;
    if (room.ready && room.ready.name === name) {
      swapRoom(name, null); // built ahead (preparePlace)
      return;
    }
    if (!bufs.has(key)) queue('ir', name, 0, roomImpulse(name, ctx.quality));
    whenReady(key, () => {
      if (room.want === name && room.name !== name) swapRoom(name, bufs.get(key));
    });
  }

  function makeVerb(buf, level) {
    const conv = ac.createConvolver();
    conv.normalize = false;
    conv.buffer = buf;
    const ret = gain(level, sfxBus);
    conv.connect(ret);
    verbIn.connect(conv);
    return { conv, ret, seconds: buf.duration };
  }

  /** A kept convolver (the pass's, or one built ahead) back in the send path at `level`. */
  function attachVerb(v, level) {
    verbIn.connect(v.conv);
    v.ret.connect(sfxBus);
    const t = ac.currentTime;
    v.ret.gain.cancelScheduledValues(t);
    v.ret.gain.setValueAtTime(level, t);
    return v;
  }

  /** Takes a convolver out of the send path (with no input it is not processed). */
  function dropVerb(v) {
    try {
      verbIn.disconnect(v.conv);
    } catch { /* not connected */ }
    v.ret.disconnect();
    if (v !== room.pass) v.conv.disconnect();
  }

  /** The convolver to switch to for room `name` (the kept pass, one built ahead, or null: build it). */
  function keptVerb(name) {
    if (name === 'pass') return room.pass;
    const r = room.ready;
    if (r && r.name === name) {
      room.ready = null;
      return r.v;
    }
    return null;
  }

  /**
   * Gets a place ready ahead of need, e.g. behind the voyage chart: renders its beds, its lazy
   * sounds and its room's IR in the worker, and builds the room's convolver detached, so the
   * chapter's start pays no FFT on the main thread.
   */
  function preparePlace(place) {
    const p = AMBIENCE[resolveAmbience(place)];
    if (!ac || !p) return;
    for (const bed of Object.keys(p.layers)) queue('loop', bedOf(bed), 2);
    for (const name of p.sfx || []) if (!(lowQ && LOW_SKIP_SFX.has(name))) queue('sfx', name, 2);
    const name = p.room;
    if (name === 'pass' || name === room.name || (room.ready && room.ready.name === name)) return;
    const key = 'ir:' + name;
    if (!bufs.has(key)) queue('ir', name, 2, roomImpulse(name, ctx.quality));
    whenReady(key, () => {
      if (room.name === name || (room.ready && room.ready.name === name) || !bufs.has(key)) return;
      if (room.ready) dropVerb(room.ready.v);
      const v = makeVerb(bufs.get(key), 0);
      dropVerb(v);
      v.conv.connect(v.ret);
      room.ready = { name, v };
    });
  }

  function swapRoom(name, buf) {
    if (!buf && name !== 'pass' && !(room.ready && room.ready.name === name)) return;
    const t = ac.currentTime;
    const level = VERB_RETURN * (ROOM_RETURN[name] ?? 1);
    room.name = name;
    if (lowQ) {
      const p = room.cur.ret.gain;
      p.cancelScheduledValues(t);
      p.setValueAtTime(p.value, t);
      p.linearRampToValueAtTime(0, t + 0.12);
      room.swap = { at: now() + 140, buf, level, kept: keptVerb(name) };
    } else {
      if (room.old) dropVerb(room.old);
      const old = room.cur;
      const kept = keptVerb(name);
      const nv = kept ? attachVerb(kept, 0) : makeVerb(buf, 0);
      const po = old.ret.gain, pn = nv.ret.gain;
      po.cancelScheduledValues(t);
      po.setValueAtTime(po.value, t);
      po.linearRampToValueAtTime(0, t + ROOM_XFADE);
      pn.setValueAtTime(0, t);
      pn.linearRampToValueAtTime(level, t + ROOM_XFADE);
      room.old = old;
      room.oldUntil = now() + ROOM_XFADE * 1000 + 100;
      room.cur = nv;
    }
    // Only the room in use keeps its IR (the pass's convolver holds its own).
    for (const k of [...bufs.keys()]) {
      if (k.startsWith('ir:') && k !== 'ir:' + name) {
        const b = bufs.get(k);
        stats.bytes -= b.length * b.numberOfChannels * 4;
        bufs.delete(k);
      }
    }
  }

  function updateRoom() {
    if (room.swap && now() >= room.swap.at) {
      // LOW: the return is silent now; a fresh convolver takes the new IR (one at a time).
      const { buf, level, kept } = room.swap;
      room.swap = null;
      dropVerb(room.cur);
      room.cur = kept ? attachVerb(kept, 0) : makeVerb(buf, 0);
      const t = ac.currentTime;
      room.cur.ret.gain.setValueAtTime(0, t);
      room.cur.ret.gain.linearRampToValueAtTime(level, t + 0.3);
    }
    if (room.old && now() >= room.oldUntil) {
      dropVerb(room.old);
      room.old = null;
    }
  }

  function placeStats() {
    return {
      preset: amb.kind,
      chapterPlace: amb.chapterPlace,
      layers: layers.filter((L) => L.nodes).map((L) => bedOf(L.name)),
      room: room.name,
      convolvers: (room.cur ? 1 : 0) + (room.old ? 1 : 0),
      // The pass's convolver kept out of the path (no input: not processed).
      dormant: (room.pass && room.cur !== room.pass && room.old !== room.pass ? 1 : 0) + (room.ready ? 1 : 0),
      irSeconds: room.cur ? room.cur.seconds : 0,
      bedBytes: ac ? bedBytes() : 0,
      beds: [...bufs.keys()].filter((k) => k.startsWith('loop:') && LOOPS[k.slice(5)].kind === 'ambience').map((k) => k.slice(5)),
      lure: lure.target,
      sirens: !!lure.nodes,
      sleeper: !!amb.sleeper,
    };
  }

  /** The giant asleep at `pos` (a live position, or null when he wakes). */
  function setSleeper(pos) {
    amb.sleeper = pos || null;
    amb.snoreT = 1.2;
    if (pos && ac) queue('sfx', 'snore', 1);
  }

  /** A chapter's own place (story.js sends it with chapterStart): the 'battle' alias resolves to it. */
  function onChapterStart(p) {
    dropSpeech();
    // Zeus' thunderbolt ends the last chapter (story-hud.js plays it): render it behind the fight.
    if (p && (p.id === 'laertes' || p.id === 'thrinacia') && ac && !bufs.has('sfx:thunder')) queue('sfx', 'thunder', 1);
    amb.chapterPlace = p && AMBIENCE[p.place] ? p.place : null;
    amb.sleeper = null;
    lure.target = 0;
    ship.k = null;
    if (amb.chapterPlace) setAmbience(amb.chapterPlace);
  }

  function placeMode(m) {
    if (m && (m.mode === 'title' || m.mode === 'voyage' || m.mode === 'training')) {
      amb.chapterPlace = null;
      amb.sleeper = null;
      lure.target = 0;
    }
  }

  // ------------------------------------------------------------------------------------------
  // Mix state: volumes, ducking, muffling, heartbeat

  const mix = { master: -1, sfx: -1, music: -1, duckUntil: 0, musicDuck: 1, ambDuck: 1, muffle: OPEN };
  // The music's intensity (MUSIC_INTENSITY): level, the hits term, the frame count and the real
  // time since the last update, and what was last sent (lift: gain, rounded; tone: Hz).
  const intensity = { level: 0, hits: 0, frame: 0, acc: 0, lift: 1, tone: OPEN };

  /** Every MUSIC_INTENSITY.every frames: the foes close by and the blows exchanged. */
  function updateIntensity(d) {
    const I = MUSIC_INTENSITY;
    intensity.acc += d;
    if (++intensity.frame < I.every) return;
    intensity.frame = 0;
    const dt = intensity.acc;
    intensity.acc = 0;
    const mode = ctx.mode;
    let lift = 1;
    let tone = OPEN;
    if (mode === 'battle' || mode === 'training' || mode === 'paused') {
      if (mode !== 'paused') {
        intensity.hits *= Math.exp(-dt / I.hitDecay);
        let near = 0;
        const p = ctx.player && ctx.player.pos;
        const actors = ctx.actors;
        if (p && actors) {
          const r2 = I.near * I.near;
          for (let i = 0; i < actors.length; i++) {
            const a = actors[i];
            if (!a || !a.alive || a.team !== 'persian' || a.role === 'dummy' || !a.pos) continue; // not the crew, nor the Lotus-Eaters, Phaeacians or feasting suitors
            const dx = a.pos.x - p.x;
            const dz = a.pos.z - p.z;
            if (dx * dx + dz * dz <= r2) near++;
          }
        }
        intensity.level = stepIntensity(intensity.level, intensityTarget(near, intensity.hits), dt);
      }
      lift = Math.round(intensityGain(intensity.level) * 100) / 100;
      tone = intensityTone(intensity.level, OPEN);
    } else {
      // Off the field (title, voyage, game over) the music plays as written.
      intensity.level = 0;
      intensity.hits = 0;
    }
    if (lift !== intensity.lift) {
      // The level is already smoothed (attack/release): a short glide only hides the steps.
      intensity.lift = lift;
      setParam(musicLift.gain, lift, 0.15);
    }
    if (musicTone && Math.abs(tone - intensity.tone) > intensity.tone * 0.03) {
      intensity.tone = tone;
      setParam(musicTone.frequency, tone, 0.15);
    }
  }
  /** A blow dealt, taken or blocked feeds the music's intensity. */
  function intensityHit() {
    intensity.hits = Math.min(MUSIC_INTENSITY.hitMax, intensity.hits + MUSIC_INTENSITY.hit);
  }
  // last: when the latest beat that has sounded began; iv: the interval after it; n: beats so far.
  const hb = { on: false, next: 0, sev: 0, last: -1, iv: HB_SLOW, queued: -1, queuedIv: HB_SLOW, n: 0, felt: -1 };

  function setParam(p, v, tc = 0.04) {
    const t = ac.currentTime;
    p.cancelScheduledValues(t);
    p.setTargetAtTime(v, t, tc);
  }

  function applyVolumes() {
    if (!ac) return;
    const s = ctx.settings || {};
    mix.master = clamp(num(s.master, 0.9), 0, 1);
    mix.sfx = clamp(num(s.sfx, 1), 0, 1);
    mix.music = clamp(num(s.music, 0.55), 0, 1);
    setParam(master.gain, mix.master);
    setParam(sfxBus.gain, mix.sfx);
    setParam(musicBus.gain, mix.music * BUS_TRIM.music);
    setParam(ambBus.gain, mix.sfx * BUS_TRIM.ambience);
  }

  function updateMix() {
    const s = ctx.settings || {};
    if (clamp(num(s.master, 0.9), 0, 1) !== mix.master || clamp(num(s.sfx, 1), 0, 1) !== mix.sfx || clamp(num(s.music, 0.55), 0, 1) !== mix.music) applyVolumes();
    const t = ac.currentTime;
    const mode = ctx.mode;
    const speaking = t < mix.duckUntil;
    // The Sirens' song pulls the music down too (to −6 dB as it takes hold).
    const md = Math.min(speaking ? (music.cur && music.cur.source === 'file' ? MUSIC_DUCK.file : MUSIC_DUCK.synth) : 1, lure.duck);
    const ad = (mode === 'paused' ? 0.45 : mode === 'gameover' ? 0.6 : 1) * (speaking ? 0.75 : 1);
    if (md !== mix.musicDuck) {
      mix.musicDuck = md;
      setParam(musicDuck.gain, md, speaking ? 0.08 : 0.4);
    }
    if (ad !== mix.ambDuck) {
      mix.ambDuck = ad;
      setParam(ambDuck.gain, ad, 0.3);
    }
    // Slow motion and failing health both dull the world around you.
    const scale = num(ctx.time && ctx.time.scale, 1);
    let cut = OPEN;
    if (scale < 0.95) cut = Math.min(cut, lerp(700, OPEN, smoothstep(0.08, 1, scale)));
    if (hb.on) cut = Math.min(cut, lerp(6000, 1800, hb.sev));
    if (Math.abs(cut - mix.muffle) > 50) {
      mix.muffle = cut;
      setParam(ambMuffle.frequency, cut, 0.12);
    }
  }

  // Footsteps from the player's gait (game/player.js 'footfall', one per foot plant: stick, lunges,
  // drift back to the line). If another module plays a step itself, these stop so steps are never
  // doubled.
  const steps = { pending: false, foot: 1, speed: 0, external: false, surface: null };
  function onFootfall(e) {
    steps.pending = true;
    steps.foot = e.foot === -1 ? -1 : 1;
    steps.speed = num(e.speed, 0);
  }
  function updateSteps() {
    const p = ctx.player;
    const mode = ctx.mode;
    const want = steps.pending;
    steps.pending = false;
    if (!want || steps.external || !p || (mode !== 'battle' && mode !== 'training') || p.alive === false) return;
    // Heavier and nearer at a sprint (3.8 → 7 m/s), a touch brighter too.
    const sprint = clamp((steps.speed - 3.8) / 3.2, 0, 1);
    playSfx(stepName(), { volume: 0.4 * (1 + 0.5 * sprint), rate: 1 + 0.05 * sprint, pan: 0.12 * steps.foot, prio: 0, send: 0.05 });
    // Winded after a sprint (player.gait.exert): a ragged breath between strides. Not at LOW.
    const g = p.gait;
    if (g && g.exert > 0.6 && !lowQ && amb.t >= breathAt) {
      breathAt = amb.t + 1.1 + 0.8 * (1 - g.exert);
      playSfx('breath', { volume: 0.25 + 0.25 * g.exert, prio: 1, send: 0.03 });
    }
  }
  let breathAt = 0;
  /** The step for the current surface once its variants are rendered, else the generic one. */
  function stepName() {
    const n = ctx.mode === 'training' ? null : SURFACE_STEP[steps.surface];
    return n && bufs.has('sfx:' + n) ? n : 'step';
  }
  /** Sets the ground the player walks on: a SURFACE_STEP key, or a scene ({ base, sets }) to derive it from. */
  function setSurface(v) {
    const name = typeof v === 'string' || v == null ? v : surfaceOf(v);
    steps.surface = SURFACE_STEP[name] ? name : null;
    if (!ac) return;
    // Render the variants now (in the worker), ahead of the first stride.
    if (steps.surface && !bufs.has('sfx:' + SURFACE_STEP[steps.surface])) queue('sfx', SURFACE_STEP[steps.surface], 1);
    if (!lowQ && !bufs.has('sfx:breath')) queue('sfx', 'breath', 2);
  }

  function updateHeartbeat() {
    const p = ctx.player;
    const mode = ctx.mode;
    let sev = 0;
    if (p && (mode === 'battle' || mode === 'training') && p.alive !== false && num(p.hp, 100) > 0) {
      const frac = num(p.hp, 100) / Math.max(1, num(p.maxHp, 100));
      if (frac <= LOW_HP) sev = 0.25 + 0.75 * clamp(1 - frac / LOW_HP, 0, 1);
    }
    hb.sev = sev;
    if (sev <= 0) {
      hb.on = false;
      hb.last = hb.queued = -1;
      return;
    }
    const t = ac.currentTime;
    if (!hb.on) {
      hb.on = true;
      hb.next = t + 0.05;
    }
    // A beat scheduled ahead has now sounded: it is the one hud's pulse and the haptic follow.
    if (hb.queued >= 0 && hb.queued <= t) {
      hb.last = hb.queued;
      hb.iv = hb.queuedIv;
      hb.queued = -1;
      if (hb.felt !== hb.last) {
        hb.felt = hb.last;
        if (ctx.events) ctx.events.emit('heartbeat', { sev, n: hb.n });
      }
    }
    if (hb.next < t + 0.12) {
      const at = Math.max(hb.next, t);
      const iv = lerp(HB_SLOW, HB_FAST, sev);
      playSfx('heartbeat', { volume: 0.55 + 0.45 * sev, rate: 1 + 0.08 * sev, delay: Math.max(0, hb.next - t), exact: true, prio: 4 });
      hb.n++;
      // Badly hurt: a short gasp in the gap after every 2nd beat (every 4th at LOW).
      if (sev > 0.4 && hb.n % (lowQ ? 4 : 2) === 0) playSfx('breath', { volume: 0.3 + 0.3 * sev, delay: at - t + 0.5 * iv, prio: 2, send: 0.03 });
      hb.queued = at;
      hb.queuedIv = iv;
      hb.next = at + iv;
    }
  }

  /**
   * 0..1 through the current heartbeat (since the last beat that sounded, over its interval), or
   * null while there is no audible heartbeat (audio locked, suspended or unavailable; HP above
   * LOW_HP). hud's low-HP pulse follows it so sight and sound beat together.
   */
  function heartbeatPhase() {
    if (!ac || ac.state !== 'running' || !hb.on || hb.last < 0) return null;
    const t = ac.currentTime;
    if (hb.queued >= 0 && hb.queued <= t) return clamp((t - hb.queued) / hb.queuedIv, 0, 0.999);
    return clamp((t - hb.last) / hb.iv, 0, 0.999);
  }

  // ------------------------------------------------------------------------------------------
  // Voice lines. The Greeks' lines are recorded clips (§13), decoded on first need or preloaded
  // for a battle, played one at a time like the text-to-speech they replace (a new line cuts
  // off the one being said). Anything else, or a clip that can't be had, goes to platform TTS.

  const clips = new Map(); // file → { file, buf, bytes, used, plays, failed, promise }
  const vstats = { started: 0, tts: 0, late: 0, failed: 0 };
  let clipBytes = 0;
  let decodeFails = 0;
  let speech = null; // the clip being said: { v, entry, src, g, out, sg, t0 }
  let held = null; // the line the pause menu cut: { v, entry, offset }
  let waiting = null; // a line whose clip is still loading: { v, sp, at }
  // The current preload (a chapter's lines in script order), fed into the cache a window at a time.
  let plan = []; // [{ file, dur }]
  let planAt = 0; // next index of `plan` to queue
  let planGen = 0; // bumps with every preloadVoice: entries carry the gen and index they were wanted at
  let ttsUntil = 0; // now() until which a TTS line may still be talking

  const voiceOff = () => !!ctx.settings && ctx.settings.voice === false;
  /** Clip files are relative to the game root (index.html's folder). */
  const clipUrl = gameUrl;

  function decode(data) {
    return new Promise((resolve, reject) => {
      // Callbacks for old WebKit; the promise newer engines also return is caught so it can't go unhandled.
      const p = ac.decodeAudioData(data, resolve, (err) => reject(err || new Error('decode failed')));
      if (p && typeof p.catch === 'function') p.catch(() => {});
    });
  }

  /** The decoded clip for `file` (loading it once): resolves to its cache entry, or rejects. */
  function loadClip(file) {
    let e = clips.get(file);
    if (e) {
      e.used = now();
      return e.promise;
    }
    e = { file, buf: null, bytes: 0, used: now(), plays: 0, failed: false, promise: null, gen: 0, idx: 0, est: 0 };
    clips.set(file, e);
    const entry = e;
    e.promise = Promise.resolve()
      .then(() => fetch(clipUrl(file)))
      .then((r) => {
        if (!r.ok) throw new Error(`HTTP ${r.status}`);
        return r.arrayBuffer();
      })
      .then((data) =>
        decode(data).catch((err) => {
          decodeFails++;
          throw err;
        }),
      )
      .then((buf) => {
        entry.buf = buf;
        entry.bytes = buf.length * buf.numberOfChannels * 4;
        clipBytes += entry.bytes;
        trimClips();
        return entry;
      })
      .catch((err) => {
        entry.failed = true;
        vstats.failed++;
        warnOnce(`voice clip ${file} unavailable (${(err && err.message) || err}); speaking it with text-to-speech`);
        throw err;
      });
    e.promise.catch(() => {}); // a preload nobody waits on
    return e.promise;
  }

  /**
   * Keeps decoded clips under CLIP_CACHE, in evictsBefore's order. The line being said (or held by
   * the pause menu) stays.
   */
  function trimClips() {
    while (clipBytes > CLIP_CACHE) {
      let victim = null;
      for (const e of clips.values()) {
        if (!e.buf || (speech && speech.entry === e) || (held && held.entry === e)) continue;
        if (!victim || evictsBefore(e, victim, planGen)) victim = e;
      }
      if (!victim) return;
      clipBytes -= victim.bytes;
      clips.delete(victim.file);
    }
  }

  /** Two clips that won't decode: this engine can't play Ogg Opus, so every line goes to TTS. */
  const clipsBroken = () => decodeFails >= 2;

  /** Pan for a speaker's place, from where the player stands and looks (−1 left … 1 right). */
  function placePan(place) {
    const p = ctx.player && ctx.player.pos;
    const dx = place.x - num(p && p.x, 0), dz = place.z - num(p && p.z, 0);
    const d = Math.hypot(dx, dz);
    return d < 0.3 ? 0 : clamp(sideOf(dx, dz) / d, -1, 1) * place.pan;
  }

  function duckFor(seconds) {
    mix.duckUntil = Math.max(mix.duckUntil, ac.currentTime + Math.max(0, seconds) + 0.25);
  }

  /** Fades out the clip being said (if any). */
  function cutSpeech() {
    const s = speech;
    if (!s) return;
    speech = null;
    const t = ac.currentTime;
    try {
      const p = s.g.gain;
      p.cancelScheduledValues(t);
      p.setValueAtTime(p.value, t);
      p.linearRampToValueAtTime(0, t + 0.08);
      s.src.stop(t + 0.1);
    } catch { /* already stopped */ }
  }

  /** Starts a decoded line `offset` s in, through the voice bus with a send into the pass. */
  function startClip(v, entry, offset) {
    const buf = entry.buf;
    if (!buf || !live() || voiceOff() || offset >= buf.duration - 0.05) return false;
    cutSpeech();
    if (ttsUntil > now()) stopTts();
    const place = voicePlace(v.speaker, ctx.waves && ctx.waves.chapter, v.shade);
    const pan = placePan(place);
    const t = ac.currentTime;
    const src = ac.createBufferSource();
    src.buffer = buf;
    const g = gain(0);
    src.connect(g);
    let out = g;
    if (pan && ac.createStereoPanner) {
      out = ac.createStereoPanner();
      out.pan.value = pan;
      g.connect(out);
    }
    out.connect(voiceBus);
    // The room makes voices wetter (the cave) or drier (the open sea).
    const sg = gain(place.wet * (ROOM_VOICE[room.name] ?? 1), verbIn);
    out.connect(sg);
    // A line resumed after the pause menu fades back in rather than clicking in mid-word.
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(place.gain, t + (offset > 0 ? 0.06 : 0.008));
    const s = { v, entry, src, g, out, sg, t0: t - offset };
    src.onended = () => {
      if (speech === s) speech = null;
      try {
        src.disconnect();
        g.disconnect();
        if (out !== g) out.disconnect();
        sg.disconnect();
      } catch { /* already disconnected */ }
    };
    src.start(t, offset);
    speech = s;
    entry.used = now();
    entry.plays++;
    vstats.started++;
    feedPlan(); // a preloaded line is being said: room for the next ones in the window
    duckFor(buf.duration - offset);
    if (log.length >= 200) log.shift();
    log.push({ name: 'voice', key: v.key || null, speaker: v.speaker, file: entry.file, volume: place.gain, pan, offset, t });
    return true;
  }

  /** A recorded line: now if decoded, else when it arrives (if that's soon), else TTS if it can't be had. */
  function sayClip(v, sp) {
    const file = v.clip.file;
    const e = clips.get(file);
    if (e && e.failed) {
      sayTts(v, sp);
      return;
    }
    cutSpeech();
    if (e && e.buf) {
      if (!startClip(v, e, 0)) sayTts(v, sp); // the audio context isn't running: say it in English
      return;
    }
    const w = (waiting = { v, sp, at: now() });
    duckFor(num(v.clip.dur, 2));
    loadClip(file).then(
      (entry) => {
        if (waiting !== w) return; // another line, the pause menu or voices off came first
        waiting = null;
        const lag = now() - w.at;
        if (lag > VOICE_LATE * 1000) {
          // Too late to start the clip on its schedule: say it in English rather than lose it.
          vstats.late++;
          sayTts(w.v, w.sp, lag / 1000);
        } else if (!startClip(w.v, entry, 0)) sayTts(w.v, w.sp);
      },
      () => {
        if (waiting !== w) return;
        waiting = null;
        sayTts(w.v, w.sp, (now() - w.at) / 1000);
      },
    );
  }

  /**
   * The English line through platform TTS (no-op there unless settings.voice). `lag`: seconds since
   * the line was handed over (a clip that failed or came late). Stamps v.ttsSeconds, the seconds
   * from the hand-over until the English ends, so the queue that sent it can wait for it.
   */
  function sayTts(v, sp, lag = 0) {
    const text = v.text == null ? '' : String(v.text);
    if (!text) return;
    if (ac) cutSpeech();
    const pv = ctx.platform && ctx.platform.voice;
    if (pv && typeof pv.say === 'function') {
      try {
        pv.say(text, { pitch: sp.pitch, rate: sp.rate });
        vstats.tts++;
      } catch (err) {
        console.warn('audio: voice failed', err);
      }
    }
    const secs = 0.5 + text.length / (14 * sp.rate);
    ttsUntil = now() + secs * 1000;
    try {
      v.ttsSeconds = secs + Math.max(0, lag);
    } catch { /* a frozen payload */ }
    // Duck the music and the world while someone speaks (TTS lives outside WebAudio).
    if (ac && !voiceOff()) duckFor(secs - 0.25);
  }

  function stopTts() {
    ttsUntil = 0;
    const pv = ctx.platform && ctx.platform.voice;
    try {
      if (pv && typeof pv.stop === 'function') pv.stop();
    } catch { /* ignore */ }
  }

  /** §12 `voice`: { key, text, speaker, greek?, clip?: { file, dur } }. Never throws. */
  function sayLine(v) {
    try {
      const sp = SPEAKERS[v.speaker] || DEFAULT_SPEAKER;
      const clip = v.clip && typeof v.clip.file === 'string' && v.clip.file ? v.clip : null;
      if (!v.text && !clip) return;
      held = null; // a new line replaces one the pause menu cut
      waiting = null;
      if (clip && ac && !clipsBroken()) {
        if (voiceOff()) cutSpeech(); // silent; the HUD still shows the subtitles
        else sayClip(v, sp);
        return;
      }
      sayTts(v, sp);
    } catch (err) {
      warnOnce('voice line failed: ' + ((err && err.message) || err));
    }
  }

  /** The pause menu stops the line being said; resume() takes it up again a little before the cut. */
  function holdSpeech() {
    if (waiting) {
      // still loading: say it from the start on Resume (from the cache by then, or loading again)
      held = { v: waiting.v, entry: null, offset: 0 };
      waiting = null;
    }
    const s = speech;
    if (!s) return;
    const offset = ac.currentTime - s.t0;
    cutSpeech();
    if (offset < s.entry.buf.duration - 0.3) held = { v: s.v, entry: s.entry, offset: Math.max(0, offset - HOLD_REWIND) };
  }

  /** A fresh start (story chapter, waves day, restart from the pause menu): what was being said is over. */
  function dropSpeech() {
    if (ttsUntil > now()) stopTts();
    if (!ac) return;
    held = null;
    waiting = null;
    cutSpeech();
  }

  function onMode(m) {
    // TTS lives outside WebAudio: stop it in the pause menu (pause button, back, blur) even with no
    // AudioContext. The English line is not taken up again on Resume (the subtitle has gone too).
    if (m && m.mode === 'paused' && ttsUntil > now()) stopTts();
    if (!ac) return;
    try {
      if (m.mode === 'paused') {
        holdSpeech();
      } else if ((m.mode === 'battle' || m.mode === 'training') && m.prev === 'paused' && m.resume !== false) {
        // Resume takes the cut line up again. Restart also leaves the pause menu into battle, but
        // the new chapter's chapterStart/dayStart (emitted before this) has already dropped `held`;
        // m.resume, when main.js sends it, says so directly.
        const h = held;
        held = null;
        if (h && h.entry) startClip(h.v, h.entry, h.offset);
        else if (h && !voiceOff()) sayClip(h.v, SPEAKERS[h.v.speaker] || DEFAULT_SPEAKER);
      } else {
        held = null;
        waiting = null;
        cutSpeech();
      }
    } catch (err) {
      warnOnce('voice pause failed: ' + ((err && err.message) || err));
    }
  }

  /**
   * Decodes clips ahead of need, in the order given (the order they will be said): waves asks for a
   * battle's barks and lines at each dayStart, the story for a chapter's lines. Items are file names
   * or { file, dur }. A new call replaces the last one's plan. Only a window of about PRELOAD_SHARE
   * of the cache is decoded at once (a chapter can be larger than the whole cache, and decoding it
   * all would evict its own opening lines); startClip tops it up as lines are said.
   */
  function preloadVoice(files) {
    if (!ac || voiceOff() || clipsBroken() || !Array.isArray(files) || typeof fetch !== 'function') return;
    planGen++;
    plan = [];
    planAt = 0;
    for (const f of files) {
      const file = typeof f === 'string' ? f : f && typeof f.file === 'string' ? f.file : '';
      if (!file || plan.some((p) => p.file === file)) continue;
      plan.push({ file, dur: f && Number(f.dur) > 0 ? Number(f.dur) : PRELOAD_GUESS_S });
    }
    feedPlan();
  }

  /** Decoded (or estimated, while loading) bytes of the current plan's lines not yet said. */
  function aheadBytes() {
    let b = 0;
    for (const e of clips.values()) if (e.gen === planGen && e.plays === 0 && !e.failed) b += e.buf ? e.bytes : e.est;
    return b;
  }

  /** Queues the plan's next lines while the window has room (at least one). */
  function feedPlan() {
    if (!ac || planAt >= plan.length || voiceOff() || clipsBroken()) return;
    const budget = CLIP_CACHE * PRELOAD_SHARE;
    let ahead = aheadBytes();
    while (planAt < plan.length) {
      const { file, dur } = plan[planAt];
      const e = clips.get(file);
      const est = e && e.buf ? e.bytes : dur * ac.sampleRate * 4; // mono float32
      if (ahead > 0 && ahead + est > budget) break;
      planAt++;
      ahead += est;
      loadClip(file);
      const entry = clips.get(file);
      entry.gen = planGen;
      entry.idx = planAt;
      entry.est = est;
      entry.plays = 0; // wanted again soon: not among the first to be evicted
    }
  }

  /** False when recorded lines can't be played (no WebAudio, or this engine can't decode them). */
  const canPlayClips = () => !!ac && !clipsBroken();

  // ------------------------------------------------------------------------------------------
  // Events (§12)

  const isPlayer = (e) => !!e.byPlayer || e.attacker === 'player';
  const posOf = (actor) => (actor && actor.pos ? actor.pos : null);
  const hiltGrip = () => !!(ctx.input && ctx.input.grip === 'hilt');
  const spearInHand = () => !!(ctx.player && ctx.player.weapon === 'spear' && ctx.player.hasSpearInHand);
  const tmpAt = { x: 0, y: 0, z: 0 };
  let whistle = null;

  function guardSound(actor) {
    if (!actor || actor.team === 'greek') return 'clang';
    const k = actor.kind;
    if (k === 'suitor') return 'clang';
    return k === 'captain' || k === 'chieftain' || k === 'cyclops' || k === 'giant' || k === 'lord' ? 'wood' : 'wicker';
  }

  const handlers = {
    footfall: onFootfall,
    swing(p) {
      const power = clamp(num(p.power, 0.6), 0, 1);
      if (p.kind === 'throw') playSfx('whoosh', { volume: 0.25, rate: 0.7 });
      else if (p.kind === 'bash') playSfx('whooshHeavy', { volume: 0.4 + 0.3 * power, rate: 0.82 });
      else if (p.kind === 'spearThrust') playSfx('whooshHeavy', { volume: 0.55 + 0.35 * power, rate: 1.05 + 0.15 * power });
      else if (p.kind === 'thrust') playSfx('whoosh', { volume: 0.5 + 0.35 * power, rate: 1.15 + 0.15 * power });
      else {
        const heavy = p.weapon === 'spear' || power > 0.75;
        playSfx(heavy ? 'whooshHeavy' : 'whoosh', { volume: 0.55 + 0.45 * power, rate: (heavy ? 0.95 : 0.9) + 0.22 * power });
      }
    },
    hit(h) {
      if (!h.target) return;
      const kind = h.kind || 'melee';
      if (kind !== 'bleed' && (isPlayer(h) || h.target === 'player' || h.target === ctx.player)) intensityHit();
      if (kind === 'bleed' || PROJECTILE_KINDS.has(kind)) return; // spearImpact / arrowHit sound those
      const mine = isPlayer(h);
      const at = h.point || posOf(h.target);
      const o = { volume: mine ? 1 : AI_VOL, at, prio: mine ? 3 : 1 };
      if (h.guarded) {
        playSfx(guardSound(h.target), o);
        return;
      }
      if (kind === 'bash') {
        playSfx('bash', o);
        return;
      }
      const heavy = h.killed || h.critical || kind === 'spearThrust' || kind === 'axe' || num(h.damage, 0) >= 45 || !!h.combo;
      if (h.critical) o.rate = 0.9;
      playSfx(heavy ? 'fleshHeavy' : 'flesh', o);
    },
    kill(k) {
      if (!k.target) return;
      const mine = isPlayer(k);
      const at = posOf(k.target);
      // Named allies (Leonidas on Day 3) fall at full volume, not as background AI-vs-AI.
      const vol = mine || (k.target.team === 'greek' && k.target.name) ? 1 : AI_VOL;
      // Into the Gulf: ai.js plays the scream at the lip and the splash at the water, in game time.
      if (k.cause === 'sea') return;
      playSfx('death', { volume: vol * 0.9, at, prio: vol === 1 ? 3 : 2, rate: k.target.team === 'greek' ? 0.92 : 1 });
    },
    block(b) {
      if (b.by === 'player') {
        intensityHit();
        const name = b.kind === 'guardBreak' ? 'guardBreak' : b.perfect ? 'parry' : 'clang';
        playSfx(name, { volume: 1, prio: 4, pan: 0 });
        return;
      }
      playSfx(guardSound(b.by), { volume: AI_VOL, at: b.point || posOf(b.by), prio: 1 });
    },
    shield(s) {
      if (s.up) playSfx('shieldUp', { volume: 0.8, prio: 2 });
    },
    playerHurt(p) {
      intensityHit();
      const pan = clamp(-Math.sin(num(p.relYaw, 0)) * 0.6, -0.6, 0.6);
      playSfx('hurt', { volume: 1, prio: 5 });
      if (p.kind === 'arrow') playSfx('arrowThud', { volume: 0.9, pan, prio: 4 });
      else playSfx(p.kind === 'axe' ? 'fleshHeavy' : 'flesh', { volume: 0.75, pan, prio: 4 });
    },
    playerDeath() {
      playSfx('death', { volume: 1, rate: 0.88, prio: 5 });
      hb.on = false;
    },
    enemyWindup(w) {
      if (!w.targetIsPlayer || !w.actor) return;
      const cap = HEAVY_KINDS.has(w.actor.kind);
      const p = posOf(w.actor);
      if (p) {
        tmpAt.x = num(p.x, 0);
        tmpAt.y = num(p.y, 0) + 1.6;
        tmpAt.z = num(p.z, 0);
      }
      playSfx('grunt', { at: p ? tmpAt : null, volume: cap ? 1.45 : 1, rate: cap ? 0.78 : 1, prio: 3 });
    },
    spearThrown(e) {
      const pr = e.projectile || {};
      const mine = pr.byPlayer !== false;
      playSfx('spearThrow', { volume: 1, prio: 4, at: mine ? null : pr.pos });
      whistle = playSfx('spearWhistle', { volume: 0.75, delay: 0.05, prio: 3, at: mine ? null : pr.pos });
    },
    spearImpact(e) {
      if (whistle) {
        whistle.stop();
        whistle = null;
      }
      const at = e.point || (e.projectile && e.projectile.pos) || null;
      const name = e.water ? 'splash' : e.target ? 'spearHit' : 'spearGround';
      playSfx(name, { volume: 1.5, at, prio: 4 });
    },
    arrowHit(a) {
      if (a.target === 'shield') playSfx('arrowShield', { volume: 1, prio: 3 });
      else if (a.target === 'player') playSfx('arrowThud', { volume: 0.9, prio: 3 });
      else playSfx('arrowThud', { volume: a.target ? 0.7 : 0.45, at: a.point || posOf(a.target), prio: a.target ? 1 : 0 });
    },
    volley(v) {
      if (v.phase === 'warning') playSfx('horn', { bus: 'distant', volume: 1.2, pan: sideOf(0, -1) * 0.4, prio: 4 });
      else if (v.phase === 'loosed') playSfx('volley', { volume: 1, prio: 5, exact: true });
      else if (v.phase === 'impact') arrowRain(clamp(num(v.duration, 1), 0.3, 3));
    },
    combo(c) {
      playSfx('comboSting', { volume: 0.9, rate: COMBO_RATE[c.id] || 1, prio: 5, exact: true });
    },
    waveStart() {
      playSfx('warcry', { volume: 1, prio: 5 });
      playSfx('horn', { bus: 'distant', delay: 1.3, volume: 0.8, rate: 0.95, pan: sideOf(0, -1) * 0.4, prio: 3 });
      drumPattern(10, 0.42, 1.8, 0.9, 2);
      amb.drumT = Math.max(amb.drumT, 16);
    },
    weaponSwitch() {
      playSfx('draw', { volume: 0.6, prio: 2 });
    },
    // Hilt grip only (docs-hilt-grip.md §F.2): the phone is in the swinging fist, so the lock moving
    // and the armed spear are also heard. Centred, never panned: in portrait the speakers sit at the
    // top and bottom and the fist covers one; the turn itself and the HUD arrows give the direction.
    lockOn(l) {
      if (!l.target || !hiltGrip()) return;
      if (l.reason === 'switch' || l.reason === 'acquire') playSfx('uiTap', { volume: 0.6, pan: 0 });
      else if (l.reason === 'threat') playSfx('uiTap', { volume: 0.8, pan: 0 });
    },
    gesture(g) {
      // The spear armed: a wind-up with the spear in hand (fx plays its haptic under the same rule).
      if (g.type !== 'windup' || !hiltGrip() || !spearInHand() || (ctx.fx && ctx.fx.cameraOverridden)) return;
      playSfx('uiConfirm', { volume: 0.5, pan: 0 });
    },
    dayStart(d) {
      // Without the recording, the procedural lastStand loop is rendered before the Kolonos.
      if (num(d.day, 1) >= 3 && !cueAvailable('lastStand')) queue('loop', 'lastStand', 2);
      // A new day, or a restart from the pause menu: whatever was being said is over.
      dropSpeech();
    },
    // The story's chapters (a start, a retry, or Restart from the pause menu) likewise.
    chapterStart: onChapterStart,
    voice: sayLine,
    modeChanged(m) {
      placeMode(m);
      onMode(m);
    },
  };

  /** The arrows that miss the player still rain down all along the line. */
  function arrowRain(dur) {
    const px = num(ctx.player && ctx.player.pos && ctx.player.pos.x, 0);
    for (let i = 0; i < 16; i++) {
      tmpAt.x = px + (rng.next() - 0.5) * 14;
      tmpAt.y = 0;
      tmpAt.z = (rng.next() - 0.6) * 9;
      playSfx('arrowThud', { at: tmpAt, delay: rng.next() * dur, volume: 0.45 + rng.next() * 0.4, prio: 0 });
    }
    for (let i = 0; i < 4; i++) {
      tmpAt.x = rng.pick(ALLY_X);
      tmpAt.y = 1.4;
      tmpAt.z = 0;
      playSfx('arrowShield', { at: tmpAt, delay: rng.next() * dur, volume: 0.55, prio: 0 });
    }
  }

  const offs = [];
  if (ctx.events && typeof ctx.events.on === 'function') {
    for (const name of Object.keys(handlers)) {
      const fn = handlers[name];
      offs.push(ctx.events.on(name, (payload) => fn(payload || {})));
    }
  }

  // ------------------------------------------------------------------------------------------
  // Lifecycle

  function unlock() {
    if (!ac) return;
    wantRunning = true;
    if (ac.state !== 'running' && ac.state !== 'closed') {
      resumeAt = now();
      ac.resume().catch(() => {});
    }
    try {
      // A silent sample started inside the gesture also unlocks WebKit.
      const s = ac.createBufferSource();
      s.buffer = ac.createBuffer(1, 1, ac.sampleRate);
      s.connect(ac.destination);
      s.start(0);
    } catch { /* ignore */ }
  }

  // Safety net: any gesture restarts a context the browser has suspended (autoplay policy,
  // an interruption), unless we suspended it ourselves. Costs one comparison per event.
  const onGesture = () => {
    if (wantRunning && ac.state !== 'running') unlock();
  };
  if (ac && hasWindow && window.addEventListener) {
    for (const n of ['pointerdown', 'touchend', 'keydown']) window.addEventListener(n, onGesture, { capture: true, passive: true });
  }

  function suspend() {
    if (!ac) return;
    wantRunning = false;
    if (ac.state === 'running') ac.suspend().catch(() => {});
  }

  function resume() {
    if (!ac) return;
    wantRunning = true;
    if (ac.state !== 'running' && ac.state !== 'closed') {
      resumeAt = now();
      ac.resume().catch(() => {});
    }
  }

  function update(dt) {
    if (!ac) return;
    if (pool.length) {
      watchdog();
      dispatch();
    }
    if (!pool.length) pumpMain(ctx.mode === 'battle' || ctx.mode === 'training' ? 3 : 8);
    if ((speech || held) && voiceOff()) {
      held = null;
      cutSpeech(); // voices turned off in the settings
    }
    tickMusic();
    if (ac.state !== 'running') return;
    const d = clamp(num(dt, 0), 0, 0.1);
    amb.t += d;
    for (const L of layers) if (L.nodes) updateLayerPan(L, false);
    updateRoom();
    updateSteps();
    updateHeartbeat();
    // A place's own sounds and its emitters stop behind the pause menu.
    if (ctx.mode !== 'paused') {
      updateAmbientEvents(d);
      updateFires(d);
      updateShip(d);
      updateSleeper(d);
    }
    updateLure();
    updateIntensity(d);
    updateMix();
  }

  /** Resolves when everything queued so far is rendered (drives time slices without a worker). */
  function prerender() {
    if (!ac) return Promise.resolve();
    return new Promise((resolve) => {
      idleResolvers.push(resolve);
      checkIdle();
      const step = () => {
        if (pool.length) watchdog();
        if (!pool.length) pumpMain(12);
        if (jobs.length || pool.some((sl) => sl.job)) setTimeout(step, pool.length ? 100 : 0);
      };
      step();
    });
  }

  if (ac) applyVolumes();

  // The title screen follows the boot: decode its cue ahead of need.
  if (canCue) {
    music.ahead = 'title';
    pump();
  }

  /** Public play() for other modules. One that plays 'step' itself takes over footsteps. */
  function play(name, opts) {
    if (name === 'step' || SFX_STEPS.has(name)) steps.external = true;
    return playSfx(name, opts);
  }

  return {
    unlock,
    play,
    setAmbience,
    setMusic,
    applyVolumes,
    suspend,
    resume,
    update,
    prerender,
    preloadVoice,
    canPlayClips,
    setRoom,
    setSurface,
    heartbeatPhase,
    preparePlace,
    setSleeper,
    setLure,
    crowdSwell,
    /** Queues a procedural loop (a bed, or a music cue's fallback) or an SFX for rendering ahead of need. */
    preload(name) {
      if (LOOPS[name]) queue('loop', bedOf(name), 2);
      else if (SFX[name]) queue('sfx', name, 2);
    },
    get context() {
      return ac;
    },
    /** Diagnostics: the music's intensity (level 0..1, its gain, its low-pass in Hz or null at LOW). */
    get musicIntensity() {
      return { level: intensity.level, lift: intensity.lift, tone: musicTone ? intensity.tone : null };
    },
    get state() {
      return ac ? ac.state : 'unavailable';
    },
    /** Diagnostics for tests and the debug overlay. */
    stats() {
      return {
        ...stats,
        state: ac ? ac.state : 'unavailable',
        sampleRate: ac ? ac.sampleRate : 0,
        voices: voices.reduce((n, v) => n + (v.dying ? 0 : 1), 0),
        pending: jobs.length + pool.reduce((n, s) => n + (s.job ? 1 : 0), 0),
        ready: bufs.size,
        mb: stats.bytes / 1048576,
        music: music.cur ? music.cur.name : 'none',
        cues: musicStats(),
        ambience: amb.kind,
        place: placeStats(),
        heartbeat: hb.on,
        voice: {
          ...vstats,
          speaking: speech ? speech.entry.file : null,
          held: held ? held.entry.file : null,
          loading: waiting ? waiting.v.clip.file : null,
          cached: [...clips.values()].filter((e) => e.buf).length,
          mb: clipBytes / 1048576,
          broken: clipsBroken(),
        },
      };
    },
    log,
    /** Test hook: a rendered buffer ('loop:<name>' or an SFX name + variant), or null. */
    getBuffer(name, variant = 0) {
      const b = bufs.get(LOOPS[name] ? 'loop:' + name : 'sfx:' + name);
      return Array.isArray(b) ? b[variant] || null : b || null;
    },
    /** Test hook: an AnalyserNode on the final output. */
    analyser() {
      if (!ac) return null;
      if (!analyser) {
        analyser = ac.createAnalyser();
        analyser.fftSize = 2048;
        limiter.connect(analyser);
      }
      return analyser;
    },
    dispose() {
      for (const off of offs) off();
      if (ac) cutSpeech();
      disposed = true;
      for (const p of players().slice()) endPlayer(p, true);
      for (const o of ending.slice()) finishHandoff(o);
      for (const c of cues.values()) releaseCue(c);
      if (hasWindow && window.removeEventListener) for (const n of ['pointerdown', 'touchend', 'keydown']) window.removeEventListener(n, onGesture, { capture: true });
      for (const slot of pool) slot.w.terminate();
      pool.length = 0;
      if (ac) ac.close().catch(() => {});
    },
  };
}

function now() {
  return typeof performance !== 'undefined' ? performance.now() : Date.now();
}
