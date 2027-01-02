/**
 * The story director (STORY.md): plays the chapters of the Iliad in Homer's order. It replaces
 * the Thermopylae wave campaign as ctx.waves (the HUD, menus and AI read the same getters).
 *
 * Each chapter is a generator script. It yields waiters that the runner polls each frame on game
 * time: a number (seconds), a function (until it returns true), or an object with done().
 * Background behaviours (boulders falling, the Sirens' pull) run as tasks beside the script.
 *
 * Events out: 'voice' (lines), 'objective' { text, sub, progress } (ui/story-hud.js), 'storyCard'
 * { kicker, title, sub, seconds, quote, cite }, 'curtain' { in, hold, out }, 'gameOver',
 * 'chapterComplete' { id, number, next, kills, score, stats, time, hpLost, retries, resume,
 * difficulty, left? } (time: game seconds from the start, or the checkpoint, to complete(); left: the
 * card was left by stop()), 'victory'.
 * 'chapterResults' (the results card, ui/story-hud.js) comes first, with the same payload and
 * { trials, stars, medals, prevStars, kleosGained, newBest } (game/trials.js); while the HUD holds
 * the card (storyHud.holdsResults) chapterComplete waits for finish() (Continue), else follows at once.
 * For the rage and the gifts of the gods (player.js): 'dayStart' { day: tier, story } at a combat
 * chapter's start, 'phase' { day, phase, story } at a scripted escalation, 'respite' { story } at a
 * lull of a combat chapter.
 */
import * as THREE from 'three';
import { CHAPTERS, LINES, END_CARDS, REWARDS, HEROES, chapterNumber, progressChapter, progressRecord, heroOf, earnedGear } from './chapters.js';
import { clipFor } from './voiceclips.js';
import { TRIALS, evalRun } from './trials.js';
import { kleosFor } from './meta.js';
import { ALLY_SLOTS } from './campaign.js';
import { clamp, yawTo, angleDiff } from '../core/math.js';
import { motionScale } from '../core/comfort.js';
import { difficultyTakenMul } from './player.js';

const GAME_OVER_DELAY = 3.2;
const HERO_NAMES = Object.freeze(Object.fromEntries(Object.entries(HEROES).map(([k, h]) => [k, h.name])));
const VOICE_GAP = 0.35;
const BARK_STALE = 4; // s: a bark still waiting behind a line this long is dropped
const END_CARD_SECONDS = 7;
/**
 * Gifts of the gods (respite()): offers per combat chapter, and s before the gods choose for him;
 * padWait in Iliad Heroes (ctx.view 'third', a controller), where the picker may have no input.
 */
export const RESPITE = Object.freeze({ max: 2, wait: 30, padWait: 8 });
const PI = Math.PI;
/**
 * The watch on the way to the ships (the Ransom): m a sentry sees by his torch, m from Hermes within
 * which no one sees Priam (24.437-439), s in sight until he is taken, s for the alarm to die away.
 */
export const WATCH = Object.freeze({ sees: 6, veil: 5, fill: 2.5, fade: 4 });
/** The sentries' shared torch meshes, made at the first one (sentry()). */
const torch = { glow: null, pool: null, stick: null, disc: null, rod: null };
/** player.gear with nothing earned (player.js): stop() puts it back, so story gear never leaks. */
const DEFAULT_GEAR = Object.freeze({ swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 });

/** Rough length of a line spoken by text-to-speech (as waves.js voiceSeconds). */
const ttsGuess = (line) => 0.7 + 0.062 * String((line && line.text) || '').length;

/**
 * Seconds a line holds the voice queue: its recorded clip's length and a breath, else a
 * text-to-speech estimate. `clips` false: recorded lines can't play here (audio.canPlayClips()),
 * so the English is spoken instead and gets at least its own length (TTS is QUEUE_FLUSH: the
 * next line would cut it).
 */
export function lineSeconds(line, clips = true) {
  const c = line && (line.clip || (line.key && clipFor(line.key)));
  if (c && c.dur > 0) return clips ? c.dur + VOICE_GAP : Math.max(c.dur, ttsGuess(line)) + VOICE_GAP;
  return ttsGuess(line) + VOICE_GAP;
}

/**
 * Seconds still to hold the queue for a line emitted `ago` seconds back, given what audio did with
 * it: audio stamps `ttsSeconds` on the payload when it falls back to TTS for that one line (a failed
 * fetch or decode, a context that isn't running), possibly a while after the emit. 0: no change.
 */
export function ttsHold(line, ago) {
  const s = line && Number(line.ttsSeconds);
  return s > 0 ? s + VOICE_GAP - ago : 0;
}

/** A foe the story counts as fighting the player (STORY.md: what hostilesAlive() counts). */
export const isHostile = (a) => !!a && a.alive && a.team === 'persian' && (a.role === 'melee' || a.role === 'archer');

/**
 * 'fightCleared' (the last blow, gfx/fx.js): the hostiles alive drop to 0, and at least `min`
 * different ones were alive within the last `window` game seconds, so a lone straggler or a pair
 * does not earn it. One per clear: the record empties at each clear.
 */
export const CLEAR = Object.freeze({ window: 20, min: 3 });

/**
 * Watches the hostiles for the moment the last one falls. step(t, actors) is called each playing
 * frame and returns true on the frame of a clear that counts. Each living hostile's last-seen time
 * is kept in a Map, so its size is the foes of one fight (emptied at each clear).
 */
export function createClearWatch(opts = CLEAR) {
  const seen = new Map();
  let prev = 0;
  return {
    step(t, actors) {
      let n = 0;
      for (let i = 0; i < actors.length; i++) {
        const a = actors[i];
        if (!isHostile(a)) continue;
        n++;
        seen.set(a, t);
      }
      const dropped = n === 0 && prev > 0;
      prev = n;
      if (!dropped) return false;
      let recent = 0;
      for (const at of seen.values()) if (t - at <= opts.window) recent++;
      seen.clear();
      return recent >= opts.min;
    },
    reset() {
      seen.clear();
      prev = 0;
    },
  };
}

/** Seconds a story beat's condition must hold (or be gone) before the letterbox follows it. */
export const BEAT_HOLD = 0.4;

/**
 * Hysteresis for 'storyBeat': `st` { on, t } follows `want` once it has differed for BEAT_HOLD
 * game seconds, so a line ending and the next starting, or a foe that dies as another spawns, does
 * not flick the letterbox. Returns true when `st.on` changed.
 */
export function stepBeat(st, want, dt, hold = BEAT_HOLD) {
  if (!!want === st.on) {
    st.t = 0;
    return false;
  }
  st.t += dt > 0 ? dt : 0;
  if (st.t < hold - 1e-9) return false;
  st.on = !!want;
  st.t = 0;
  return true;
}

/** The voice payload of line `key` (game/chapters.js LINES), with its recorded clip if there is one. */
export function voiceLine(key) {
  const L = LINES[key];
  if (!L) return null;
  const out = { key, text: L.text, speaker: L.speaker };
  if (L.greek) out.greek = L.greek;
  if (L.shade) out.shade = true;
  const clip = clipFor(key);
  if (clip) out.clip = clip;
  return out;
}

/**
 * Where each chapter is heard (audio.js AMBIENCE): its beds, its own sounds and its room. Sent with
 * chapterStart, so the chapter's place is up from its first frame; the scripts change it as the
 * story moves (the Bow: the feast's talk dies at the turn to violence).
 */
export const PLACES = Object.freeze({
  quarrel: 'coastCalm', returns: 'coastBattle', thersites: 'coastCalm', duel: 'coastCalm', diomedes: 'coastBattle', farewell: 'coastCalm', dolon: 'coastCalm', alone: 'coastBattle', trench: 'coastBattle', river: 'coastBattle', hector: 'coastBattle', games: 'games', priam: 'coastCalm',
});

/** 1-based chapter number clamped to the campaign. */
const clampChapter = (n) => clamp(Number.isFinite(n) ? Math.floor(n) : 1, 1, CHAPTERS.length);

/** Where a marker is, with a fallback: markers are [x, y, z] (or arrays of them). */
function mk(markers, name, fallback) {
  const m = markers && markers[name];
  if (Array.isArray(m) && m.length === 3 && typeof m[0] === 'number') return m;
  return fallback;
}
function mkList(markers, name, fallback) {
  const m = markers && markers[name];
  if (Array.isArray(m) && m.length && Array.isArray(m[0])) return m;
  return fallback;
}

/** @param {object} ctx shared context (§4) */
export function createStory(ctx) {
  const ev = ctx.events;
  const S = {
    index: 0, // 0-based chapter index
    chapter: null,
    state: 'idle', // 'playing' | 'failing' | 'complete' | 'results' | 'done' | 'over' | 'idle'
    t: 0, // game seconds into the chapter
    gen: null,
    waiter: null,
    sent: undefined,
    tasks: [],
    markers: {},
    objective: null,
    overAt: -1,
    completeAt: -1,
    hpLost: 0, // health lost this chapter (chapterComplete reports it)
    retries: 0, // "Fight again" starts of this chapter in a row
    retryIndex: -1, // the chapter the retries count
    resume: null, // the checkpoint part this start picked up, or null
    kills: 0,
    stats: {},
    checkpoint: null, // { index, part }: where "Fight again" picks a chapter up (see checkpoint())
    respites: 0, // gifts offered this chapter (respite())
    bareHead: false, // Hector's helmet lies on the ground (6.472), or old Priam has none: the body and the helmet view follow
    holding: false, // he has his son in his arms
  };
  const voiceQ = [];
  let voiceBusy = 0;
  const cleanups = [];
  const clearWatch = createClearWatch();
  // The story beat (letterbox and the HUD stepping back, hud.js): the player held in place, or a
  // line of the story told with nobody to fight.
  const beat = { on: false, t: 0 };
  const BEAT_ON = Object.freeze({ on: true });
  const BEAT_OFF = Object.freeze({ on: false });

  // ---- the objective marker: a golden beam and ring over a point (or an actor) ----
  const marker = buildMarker();
  if (ctx.scene) ctx.scene.add(marker.group);
  let markerTarget = null; // [x, y, z] | actor
  let markerY = 0;

  function buildMarker() {
    const group = new THREE.Group();
    group.name = 'storyMarker';
    group.visible = false;
    const mat = new THREE.MeshBasicMaterial({ color: 0xffd27a, transparent: true, opacity: 0.32, depthWrite: false, blending: THREE.AdditiveBlending, fog: false });
    const beam = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.22, 7, 10, 1, true), mat);
    beam.position.y = 3.5;
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xffc860, transparent: true, opacity: 0.7, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false });
    const ring = new THREE.Mesh(new THREE.RingGeometry(0.55, 0.68, 40).rotateX(-PI / 2), ringMat);
    ring.position.y = 0.04;
    const chev = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.34, 4).rotateX(PI), ringMat);
    chev.position.y = 2.6;
    group.add(beam, ring, chev);
    return { group, beam, ring, chev, mat, ringMat };
  }

  function setMarker(target, y = 0) {
    markerTarget = target || null;
    markerY = y;
    marker.group.visible = !!target;
  }

  function markerPos(out) {
    const t = markerTarget;
    if (!t) return null;
    if (t.pos) {
      out.set(t.pos.x, t.pos.y || groundY(t.pos.x, t.pos.z), t.pos.z);
      if (t.height) out.y += 0;
    } else out.set(t[0], Number.isFinite(t[1]) ? t[1] : groundY(t[0], t[2]), t[2]);
    out.y += markerY;
    return out;
  }

  const tmpV = new THREE.Vector3();
  function updateMarker(dt) {
    if (!markerTarget) return;
    if (markerTarget.alive === false) {
      setMarker(null);
      return;
    }
    markerPos(tmpV);
    marker.group.position.copy(tmpV);
    const t = ctx.time.now;
    marker.chev.position.y = 2.6 + Math.sin(t * 3) * 0.18;
    marker.ring.scale.setScalar(1 + 0.08 * Math.sin(t * 4));
    // Fade the beam when the player stands at it.
    const p = ctx.player && ctx.player.pos;
    const d = p ? Math.hypot(p.x - tmpV.x, p.z - tmpV.z) : 99;
    marker.mat.opacity = clamp((d - 1.5) / 6, 0.06, 0.32);
    if (dt < 0) marker.group.visible = false;
  }

  const groundY = (x, z) => (ctx.world && ctx.world.groundHeight ? ctx.world.groundHeight(x, z) : 0);

  // ---- voice ----
  function line(key) {
    return voiceLine(key);
  }
  /** Queues lines; returns a waiter that is done when the last has been said. */
  function say(...keys) {
    for (const k of keys.flat()) {
      const l = line(k);
      if (l) voiceQ.push(l);
    }
    return { done: () => voiceQ.length === 0 && voiceBusy <= 0 };
  }
  /** False when recorded lines can't play here: every line is then spoken by TTS. */
  function clipsPlay() {
    const a = ctx.audio;
    return !a || typeof a.canPlayClips !== 'function' || a.canPlayClips();
  }
  // The line last handed to audio and when (S.t): a TTS fallback on it can lengthen its hold.
  let saying = null;
  let sayingAt = 0;
  let sayingBark = false; // the line being said is gameplay feedback, not the story told
  function emitLine(l, isBark = false) {
    ev.emit('voice', l);
    saying = l;
    sayingBark = isBark || l.bark !== undefined;
    sayingAt = S.t;
    voiceBusy = Math.max(voiceBusy, lineSeconds(l, clipsPlay()), ttsHold(l, 0));
  }
  /** Drops the lines still waiting: the story has moved past them. The one being said ends. */
  function hush() {
    voiceQ.length = 0;
  }
  /**
   * Says one line soon (barks: gameplay feedback). When nothing is being said it goes at once;
   * otherwise it waits at the head of the queue for the line being said to end rather than cutting
   * it off. Only one bark waits: a newer one replaces it, and it is dropped if still waiting
   * after BARK_STALE seconds (the moment it answered has passed).
   */
  function bark(key) {
    const l = line(key);
    if (!l) return;
    if (voiceBusy <= VOICE_GAP && !voiceQ.length) {
      emitLine(l, true);
      return;
    }
    l.bark = S.t;
    if (voiceQ.length && voiceQ[0].bark !== undefined) voiceQ[0] = l;
    else voiceQ.unshift(l);
  }
  function stepVoice(dt) {
    if (voiceBusy > 0) voiceBusy -= dt;
    if (saying) voiceBusy = Math.max(voiceBusy, ttsHold(saying, S.t - sayingAt));
    while (voiceQ.length && voiceQ[0].bark !== undefined && S.t - voiceQ[0].bark > BARK_STALE) voiceQ.shift();
    if (voiceBusy <= 0 && voiceQ.length) emitLine(voiceQ.shift());
  }
  // ---- objective ----
  function objective(text, opts = {}) {
    S.objective = { text, sub: opts.sub || '', progress: opts.progress || null };
    ev.emit('objective', S.objective);
    if ('marker' in opts) setMarker(opts.marker, opts.markerY || 0);
  }
  function progress(p, sub) {
    if (!S.objective) return;
    S.objective.progress = p;
    if (sub !== undefined) S.objective.sub = sub;
    ev.emit('objective', S.objective);
  }
  function clearObjective() {
    S.objective = null;
    setMarker(null);
    ev.emit('objective', null);
  }

  function card(title, sub, kicker, seconds = 4.5) {
    ev.emit('storyCard', { title, sub, kicker, seconds });
  }
  function curtain(inS = 0.6, hold = 0.8, outS = 1.0) {
    ev.emit('curtain', { in: inS, hold, out: outS });
  }

  // ---- helpers for scripts ----
  const player = () => ctx.player;
  const ai = () => ctx.ai;
  function distTo(target) {
    const p = player().pos;
    const x = target.pos ? target.pos.x : target[0];
    const z = target.pos ? target.pos.z : target[2];
    return Math.hypot(p.x - x, p.z - z);
  }
  /** Waiter: the player within r of the target. */
  function reach(target, r = 1.6) {
    return () => player().alive && distTo(target) <= r;
  }
  function wait(s) {
    const until = S.t + s;
    return () => S.t >= until;
  }
  /** Waiter: every one of `actors` is dead (or gone). */
  function allDead(actors) {
    return () => actors.every((a) => !a.alive);
  }
  function enemy(kind, x, z, opts = {}) {
    const a = ai().spawnEnemy(kind, x, z, opts);
    if (opts.name) a.name = opts.name;
    return a;
  }
  /** Spawns n foes of a kind spread around (x, z). */
  function band(kind, n, x, z, spread = 3, opts = {}) {
    const out = [];
    for (let i = 0; i < n; i++) {
      const r = ctx.rng.next();
      const dx = (i - (n - 1) / 2) * (spread / Math.max(1, n - 1)) * 2 * 0.7 + (r - 0.5) * 0.8;
      out.push(enemy(kind, x + dx, z - ctx.rng.next() * spread, { delay: opts.delay ? opts.delay + i * 0.25 : i * 0.25, ...opts }));
    }
    return out;
  }
  function npc(kind, x, z, opts = {}) {
    return ai().spawnNpc(kind, x, z, opts);
  }
  function play(a, clip, opts = {}) {
    ai().playClip(a, clip, opts);
  }
  function faceTo(a, x, z) {
    a.faceTo = Math.atan2(x - a.pos.x, z - a.pos.z);
    a.hasFace = true;
  }
  function facePlayer(a) {
    const p = player().pos;
    faceTo(a, p.x, p.z);
  }
  /** Kills an actor without the player (a scripted death). */
  function slay(a, dir = 'back') {
    if (!a || !a.alive) return;
    a.takeHit({ damage: 1e6, kind: 'thrust', dir: { x: 0, z: dir === 'back' ? 1 : -1 }, power: 1, ignoreGuard: true, knockback: 0, stagger: 0, knockdown: false, byPlayer: false, critical: false, point: a.pos.clone(), attacker: null, combo: null, wall: false });
  }
  /** Removes an actor at once, without a body (taken away, drank, vanished). */
  function vanish(a) {
    if (!a || !a.alive) return;
    a.alive = false;
    a.removeMe = true;
  }
  function task(genFn) {
    const g = genFn();
    S.tasks.push({ gen: g, waiter: null });
  }
  function on(name, fn) {
    ev.on(name, fn);
    cleanups.push(() => ev.off && ev.off(name, fn));
  }
  /** The hero's gear as player.js makes it: nothing earned. */
  function resetGear() {
    const p = player();
    if (p && p.gear) Object.assign(p.gear, DEFAULT_GEAR);
  }
  function gear(patch) {
    const p = player();
    if (p && p.gear) Object.assign(p.gear, patch);
  }
  function loadout(l, quiet = false) {
    const p = player();
    if (p && typeof p.setLoadout === 'function') p.setLoadout({ ...l, ...persistentGear() }, quiet);
  }
  /** Gear earned in earlier chapters (saved in the run's progress). */
  function persistentGear() {
    return {};
  }
  /**
   * Puts back the gear the earlier chapters earned, from nothing: the totals are rebuilt on every
   * start, so a retry or a replay never adds a reward twice, and a chapter's own gear() buffs
   * (the bow's pierce) do not outlive it. Call before loadout(): setLoadout sets maxHp from it.
   */
  function applyEarnedGear() {
    const p = player();
    if (!p || !p.gear) return;
    resetGear();
    // only the hero's own rewards and the shared ones: Achilles' arms do not pass to Odysseus
    for (const r of earnedGear(S.index, heroOf(S.chapter))) {
      if (r.gear) {
        for (const [k, v] of Object.entries(r.gear)) {
          if (k === 'maxHpBonus') p.gear.maxHpBonus += v;
          else if (k === 'armor') p.gear.armor = Math.max(p.gear.armor, v);
          else p.gear[k] = v;
        }
      }
    }
  }
  function allies(slots = ALLY_SLOTS) {
    ai().ensureAllies(slots);
  }
  function music(name) {
    const a = ctx.audio;
    if (a && a.setMusic) a.setMusic(name);
  }
  function ambience(name) {
    const a = ctx.audio;
    if (a && a.setAmbience) a.setAmbience(name);
  }
  /** Optional audio calls (a build without them, or no audio, just skips them). */
  function sound(fn, ...args) {
    const a = ctx.audio;
    if (a && typeof a[fn] === 'function') a[fn](...args);
  }
  function hostilesAlive() {
    let n = 0;
    for (const a of ctx.actors) if (isHostile(a)) n++;
    return n;
  }

  /** Living actors of the foes' side, story characters included (the letterbox must not hide them). */
  function threatsAlive() {
    let n = 0;
    for (const a of ctx.actors) if (a && a.alive && a.team === 'persian' && a.role !== 'dummy') n++;
    return n;
  }

  /** Emits 'storyBeat' { on } through the hysteresis (stepBeat). */
  function updateBeat(dt) {
    const p = player();
    // Nobody to fight: not even a scripted threat (the blind Cyclops groping, Scylla's heads, Circe),
    // which hostilesAlive() does not count but which can still strike while a line is told.
    const telling = voiceBusy > 0 && !!saying && !sayingBark && threatsAlive() === 0;
    // Bound but aiming (the bow at the axes): the shot needs the screen, not a letterbox.
    const held = !!(p && p.moveLocked && p.weapon !== 'bow');
    if (stepBeat(beat, S.state === 'playing' && (held || telling), dt)) ev.emit('storyBeat', beat.on ? BEAT_ON : BEAT_OFF);
  }
  function endBeat() {
    beat.t = 0;
    if (!beat.on) return;
    beat.on = false;
    ev.emit('storyBeat', BEAT_OFF);
  }

  /**
   * Asks audio to decode, ahead of need, the recorded clips of every line a chapter's script names,
   * in script order and with their lengths: audio decodes a window of them at a time from the
   * first (a chapter's lines can outgrow its cache).
   */
  /** Asks audio to decode the lines `scripts` (a chapter script and its parts, in play order) say. */
  function prefetchLines(scripts) {
    const a = ctx.audio;
    if (!scripts.length || !a || typeof a.preloadVoice !== 'function') return;
    const files = [];
    for (const m of scripts.map(String).join('\n').matchAll(/'([A-Za-z0-9_]+)'/g)) {
      const clip = LINES[m[1]] && clipFor(m[1]);
      if (clip && !files.some((f) => f.file === clip.file)) files.push({ file: clip.file, dur: clip.dur });
    }
    if (files.length) a.preloadVoice(files);
  }

  // ---- chapter scripts ----
  /** The hero of the chapter being played (a HEROES key). */
  const hero = () => heroOf(S.chapter);
  /** The hero's own battle cry. */
  const CRIES = { achilles: 'atThemA', menelaus: 'atThemM' };
  const cry = () => CRIES[hero()] || 'atThem';
  /** Every living foe of the player's side turns and runs for `toZ` (a rout), then is gone. */
  function rout(toZ = -90, vanishAfter = 0) {
    const fled = [];
    for (const a of ctx.actors) {
      if (!a.alive || a.team !== 'persian') continue;
      a.role = 'npc';
      a.state = 'idle';
      a.gx = a.pos.x + (ctx.rng.next() - 0.5) * 4;
      a.gz = toZ;
      a.hasGoal = true;
      a.goalRun = true;
      a.goalR = 1;
      a.speedMul = 1.6 + ctx.rng.next() * 0.5;
      fled.push(a);
    }
    if (vanishAfter > 0) {
      task(function* gone() {
        yield vanishAfter;
        for (const a of fled) vanish(a);
      });
    }
    return fled;
  }
  /** Sends an actor running (or walking) to (x, z). */
  function runTo(a, x, z, run = true, speed = 1) {
    if (!a || !a.alive) return;
    a.follow = null; // a follower would be pulled back to whoever it follows
    a.gx = x;
    a.gz = z;
    a.hasGoal = true;
    a.goalRun = run;
    a.goalR = 0.6;
    a.speedMul = speed;
  }
  /** Waiter: the actor stands within r of (x, z), or is dead; gives up after maxT seconds. */
  function arrived(a, p, r = 1.2, maxT = 10) {
    const until = S.t + maxT;
    return () => !a.alive || S.t >= until || Math.hypot(a.pos.x - p[0], a.pos.z - p[2]) <= r;
  }
  /** Waiter: the player struck (a swing) within r of the actor. */
  function struck(a, r = 2.0) {
    return () => player().alive && a && distTo(a) <= r && S.stats.attacked;
  }
  /**
   * A champion's fight in phases (a generator: yield* it, or run it with task()). Marks the actor
   * a boss with its phase marks (actor.boss, actor.bossPhases: the HUD's boss bar) and calls
   * onPhase(i) as its health first falls below each fraction of `at` (descending). Ends when it
   * is dead or gone, when the last phase has passed, or after maxT s. Returns the phases passed.
   */
  function* championPhases(actor, { at = [0.66, 0.33], onPhase = null, maxT = Infinity } = {}) {
    if (!actor) return 0;
    actor.boss = true;
    actor.bossPhases = at;
    const until = S.t + maxT;
    let i = 0;
    while (i < at.length) {
      const f = at[i];
      yield () => !actor.alive || actor.hp < actor.maxHp * f || S.t > until;
      if (!actor.alive || S.t > until) break;
      if (onPhase) onPhase(i);
      i++;
    }
    return i;
  }
  /** A god takes a man out of the fight in a mist (Aeneas, Hector: Il. 20.318-329, 20.443-444). */
  function liftAway(a) {
    if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.3, 1.6);
    ctx.events.emit('storyFx', { kind: 'mist', at: [a.pos.x, 1.2, a.pos.z] });
    vanish(a);
  }
  /** Lays a man down asleep (or a body down) where he is. */
  function lieDown(a, clip = 'sleep') {
    if (!a) return;
    a.scripted = true;
    play(a, clip, clip === 'sleep' ? { loop: true } : { hold: true });
  }

  /**
   * A surge of the river (21.234-271): the water foams white over (x, z) for `warn` seconds, then a
   * column of water bursts up and falls. Within 1.8 m it knocks the hero back and hurts him; the
   * shield turns some of it.
   */
  function surge(x, z, warn = 1.3) {
    if (!ctx.scene) return;
    const gy = groundY(x, z);
    const ringMat = new THREE.MeshBasicMaterial({ color: 0xe8f4ff, transparent: true, opacity: 0.0, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide });
    const ring = new THREE.Mesh(new THREE.RingGeometry(0.3, 1.8, 28).rotateX(-PI / 2), ringMat);
    ring.position.set(x, gy + 0.62, z);
    const colMat = new THREE.MeshStandardMaterial({ color: 0x7c9a92, transparent: true, opacity: 0.0, roughness: 0.1, depthWrite: false });
    const col = new THREE.Mesh(new THREE.CylinderGeometry(0.9, 1.5, 4.2, 14, 1, true), colMat);
    col.position.set(x, gy + 0.4, z);
    col.scale.y = 0.01;
    ctx.scene.add(ring, col);
    task(function* burst() {
      for (let t = 0; t < warn && S.state === 'playing'; t += 0.03) {
        ringMat.opacity = 0.15 + 0.45 * (t / warn) * (0.6 + 0.4 * Math.sin(t * 30));
        ring.rotation.y += 0.05;
        yield 0.03;
      }
      if (S.state === 'playing') {
        sound('play', 'splash', { volume: 1, prio: 4 });
        const pl = player();
        const d = Math.hypot(pl.pos.x - x, pl.pos.z - z);
        if (d < 1.9 && pl.alive) {
          S.stats.surgeHits = (S.stats.surgeHits | 0) + 1;
          const blocked = pl.shieldRaise > 0.6;
          if (pl.damage) pl.damage(blocked ? 6 : 16, { from: null, kind: 'crush' });
          if (pl.push) pl.push(pl.pos.x - x || 0.01, pl.pos.z - z, 1.6);
          if (ctx.fx && ctx.fx.shake) ctx.fx.shake(0.5, 0.4);
        }
        if (ctx.fx && ctx.fx.dust) ctx.fx.dust(new THREE.Vector3(x, gy + 0.8, z), 1.2);
      }
      for (let t = 0; t < 0.9; t += 0.03) {
        const k = t / 0.9;
        col.scale.y = Math.sin(Math.min(1, k * 1.6) * PI * 0.5) * (1 - Math.max(0, k - 0.6) * 2.5) + 0.01;
        col.position.y = gy + 0.4 + 2.1 * col.scale.y;
        colMat.opacity = 0.75 * (1 - k);
        ringMat.opacity = 0.5 * (1 - k);
        yield 0.03;
      }
      ctx.scene.remove(ring, col);
      ring.geometry.dispose();
      ringMat.dispose();
      col.geometry.dispose();
      colMat.dispose();
    });
  }

  const scripts = {
    // ---- 1 The Quarrel (Book I): Agamemnon takes Briseis; Athena stops the sword; Thetis ----
    *quarrel() {
      const m = S.markers;
      const asm = mk(m, 'assembly', [-0.8, 0, -4.5]);
      const orator = mk(m, 'orator', [-4, 0, -5.1]);
      const shore = mk(m, 'shore', [7.9, 0, -1.3]);
      const sea = mk(m, 'sea', [9.6, 0, -1.3]);
      const p = player();
      p.pos.set(asm[0] + 3.2, 0, asm[2] + 1.0);
      p.yaw = Math.atan2(p.pos.x - orator[0], p.pos.z - orator[2]);
      music('title');
      ambience('coastCalm');
      // The army in assembly round the place of speaking.
      const crowd = [];
      for (let i = 0; i < 12; i++) {
        const a = Math.PI * 0.15 + (i / 11) * Math.PI * 1.15;
        const x = asm[0] - Math.cos(a) * 5.0;
        const z = asm[2] - Math.sin(a) * 4.0;
        if (Math.hypot(x - p.pos.x, z - p.pos.z) < 1.6) continue;
        const man = npc('achaean', x, z, { team: 'greek', facing: Math.atan2(asm[0] - x, asm[2] - z), seed: 500 + i, variant: i % 3 ? 'rower' : undefined });
        play(man, 'sit', { loop: true });
        crowd.push(man);
      }
      const aga = npc('agamemnon', orator[0], orator[2], { team: 'greek', name: 'Agamemnon' });
      facePlayer(aga);
      p.moveLocked = true;
      yield say('quarrelOpen', 'agamemnonDemand', 'achillesAnswer', 'agamemnonThreat');
      p.moveLocked = false;
      yield say('achillesWrath');
      objective('Draw your sword on Agamemnon', { marker: aga });
      yield () => distTo(aga) < 3.6 && S.stats.attacked;
      // Athena catches him by the hair (1.194-198): the moment stretches.
      clearObjective();
      if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.25, 2.4);
      const fwdX = -Math.sin(p.yaw);
      const fwdZ = -Math.cos(p.yaw);
      const ath = npc('athena', p.pos.x - fwdX * 1.3, p.pos.z - fwdZ * 1.3, { team: 'neutral', name: 'Athena' });
      facePlayer(ath);
      ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
      p.moveLocked = true;
      yield say('athenaHair');
      // he turns to her
      p.yaw = Math.atan2(p.pos.x - ath.pos.x, p.pos.z - ath.pos.z);
      yield say('athenaStay');
      p.moveLocked = false;
      objective('Obey the goddess: hold your hand', { sub: 'Stand still' });
      S.stats.stillBreaks = 0;
      yield* standStill(2.5, null, () => S.stats.stillBreaks++);
      clearObjective();
      yield say('achillesObey');
      ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
      vanish(ath);
      facePlayer(aga);
      p.yaw = Math.atan2(p.pos.x - aga.pos.x, p.pos.z - aga.pos.z);
      yield say('achillesOath', 'sceptreDown');
      for (const c of crowd) if (c.alive) play(c, 'cheer');
      yield say('briseisLed');
      objective('Go down to the shore', { marker: shore });
      yield reach(shore, 2.2);
      clearObjective();
      p.yaw = -Math.PI / 2;
      yield say('achillesShore');
      // Thetis rises out of the grey sea like a mist (1.359).
      const th = npc('thetis', sea[0], sea[2], { team: 'neutral', name: 'Thetis', facing: -Math.PI / 2 });
      ctx.events.emit('storyFx', { kind: 'mist', at: [sea[0], 1, sea[2]] });
      facePlayer(th);
      yield say('thetisRises', 'thetisPromise');
      ctx.events.emit('storyFx', { kind: 'mist', at: [sea[0], 1, sea[2]] });
      vanish(th);
      complete();
    },

    // ---- 6 Achilles Returns (Book XX): the Myrmidons, Aeneas and Poseidon, Hector and Apollo ----
    *returns(resume) {
      const m = S.markers;
      const start = mk(m, 'start', [0.5, 0, 14]);
      const tro = mk(m, 'trojans', [0.6, 0, -52]);
      const p = player();
      p.pos.set(start[0], 0, start[2] - 2);
      p.yaw = 0;
      music('battle');
      ambience('coastBattle');
      // The Myrmidons, fifty ships of them (16.168-170): a wedge at his back.
      const myr = [];
      for (const dx of [-2.6, -1.3, 1.3, 2.6]) {
        const a = ai().spawnAlly(start[0] + dx, { kind: 'myrmidon', name: '', walkIn: false });
        if (a) {
          a.pos.set(start[0] + dx, 0, start[2] + Math.abs(dx) * 0.6);
          a.homeZ = start[2] - 4;
          myr.push(a);
        }
      }
      const advance = (z) => {
        for (const a of myr) if (a && a.alive) a.homeZ = z;
      };
      // His wrath is full from the start: unleash it when you will.
      p.rage = 1;
      S.stats.drives = 0;
      on('combo', (e) => {
        if (e && e.id === 'drive') S.stats.drives++;
      });
      if (resume === 'hector') {
        p.pos.set(start[0], 0, -18);
        advance(-16);
        checkpoint('hector');
        yield* returnsHector();
        return;
      }
      yield say('returnsOpen');
      bark('myrmidonsForm');
      objective('Into the Trojan ranks', { sub: 'Your wrath is full: unleash it' });
      advance(2);
      let wave = [...band('trojan', 5, tro[0], tro[2] + 24, 3.2), enemy('trojanLord', tro[0] + 1.5, tro[2] + 20, { name: 'Iphition' })];
      const iph = wave[wave.length - 1];
      yield () => !iph.alive || hostilesAlive() === 0;
      if (!iph.alive) bark('iphition');
      yield allDead(wave);
      advance(-6);
      // a shield wall in front (trojanShield: an overhead cut, a bash or a hard thrust breaks it)
      wave = [...band('trojanShield', 2, tro[0] - 2, tro[2] + 14, 2), ...band('trojan', 2, tro[0] - 2, tro[2] + 11, 3), enemy('trojanArcher', tro[0] + 4, tro[2] + 6)];
      yield allDead(wave.filter((a) => a.role !== 'archer'));
      // Aeneas, son of Anchises and Aphrodite (20.200-258).
      const aen = enemy('trojanLord', tro[0], tro[2] + 16, { name: 'Aeneas' });
      aen.maxHp *= 1.8;
      aen.hp = aen.maxHp;
      objective('Fight Aeneas', { marker: aen });
      yield say('aeneasFaces');
      yield* championPhases(aen, { at: [0.45], maxT: 45 });
      S.stats.aeneasHurt = !aen.alive || aen.hp < aen.maxHp * 0.45 ? 1 : 0;
      // Poseidon lifts him away in a mist (20.318-329).
      liftAway(aen);
      clearObjective();
      yield say('aeneasSaved', 'achillesWonder');
      advance(-14);
      checkpoint('hector');
      yield* returnsHector();
    },
    // ---- 1 Thersites (Book II): turn the army back from the ships, silence Thersites ----
    *thersites() {
      const m = S.markers;
      const asm = mk(m, 'assembly', [-0.8, 0, -4.5]);
      const ships = mkList(m, 'ships', [[4.6, 0, 21], [4.8, 0, 6], [4.5, 0, -9]]);
      const thersPos = mk(m, 'thersites', [2.4, 0, -2.5]);
      const start = mk(m, 'start', [0.5, 0, 8]);
      player().pos.set(start[0] - 2.5, 0, start[2] - 6);
      player().yaw = -PI / 2;
      music('title');
      ambience('coastCalm');
      // The army at the assembly: men sitting on the stones.
      const crowd = [];
      for (let i = 0; i < 10; i++) {
        const a = Math.PI * 0.2 + (i / 9) * Math.PI * 1.0;
        const x = asm[0] - Math.cos(a) * 4.4;
        const z = asm[2] - Math.sin(a) * 3.5;
        const man = npc('achaean', x, z, { team: 'greek', facing: Math.atan2(asm[0] - x, asm[2] - z), seed: 300 + i, variant: i % 3 ? undefined : 'rower' });
        play(man, 'sit', { loop: true });
        crowd.push(man);
      }
      yield say('fleeShips');
      // They jump up and run for the ships, a few at a time.
      const runners = crowd.slice(0, 6);
      let turned = 0;
      let lost = 0;
      objective('Turn the men back from the ships', { progress: [0, runners.length] });
      S.stats.shipsLost = 0;
      yield say('athenaOdysseus');
      const backLines = ['turnBack', 'turnBack2', 'turnBack3'];
      const escaped = new Set();
      const back = new Set();
      runners.forEach((r, i) => {
        task(function* bolt() {
          yield 0.4 + i * 2.6;
          play(r, 'getup');
          yield 0.6;
          const s = ships[i % ships.length];
          runTo(r, s[0], s[2] + (ctx.rng.next() - 0.5) * 4, true, 1.15);
        });
      });
      while (turned + lost < runners.length) {
        // the next runner still running
        const live = runners.find((r) => r.hasGoal && !back.has(r) && !escaped.has(r));
        setMarker(live || null, 0);
        yield 0.05;
        for (const r of runners) {
          if (back.has(r) || escaped.has(r) || !r.hasGoal) continue;
          if (distTo(r) < 2.2) {
            back.add(r);
            turned++;
            bark(backLines[(turned - 1) % backLines.length]);
            runTo(r, asm[0] + (ctx.rng.next() - 0.5) * 6, asm[2] + (ctx.rng.next() - 0.5) * 4, false, 1);
            facePlayer(r);
            progress([turned, runners.length]);
            task(function* sitDown() {
              yield arrived(r, [r.gx, 0, r.gz], 1.0);
              yield 0.4;
              play(r, 'sit', { loop: true });
            });
          } else if (ships.some((s) => Math.hypot(r.pos.x - s[0], r.pos.z - s[2]) < 2.6 && Math.abs(r.pos.z - r.gz) < 2.5)) {
            escaped.add(r);
            lost++;
            S.stats.shipsLost = lost;
            r.hasGoal = false;
            play(r, 'cheer');
            if (lost >= 3) {
              fail('The army hauls down the ships and sails for home.');
              return;
            }
          }
        }
      }
      clearObjective();
      yield 1.0;
      // Thersites rails on (2.212-242).
      const th = npc('thersites', thersPos[0], thersPos[2], { team: 'neutral', name: 'Thersites' });
      facePlayer(th);
      yield say('thersitesWho', 'thersitesRail');
      objective('Silence Thersites', { marker: th });
      const t0 = S.t;
      yield reach(th, 3.2);
      const walked = S.t - t0;
      yield say('thersitesWarn');
      objective('Strike him with the sceptre', { marker: th });
      const t1 = S.t;
      yield struck(th, 2.2);
      S.stats.thersitesTime = walked + S.t - t1;
      clearObjective();
      play(th, 'hit');
      yield 0.5;
      play(th, 'weep', { loop: true });
      yield say('thersitesStruck');
      for (const c of crowd) if (c.alive && !escaped.has(c)) play(c, 'cheer');
      yield say('thersitesLaugh', 'thersitesEnd');
      complete();
    },

    // ---- The Duel (Books III-IV): Menelaus against Paris before both armies; Pandarus' arrow ----
    *duel(resume) {
      const m = S.markers;
      const mid = mk(m, 'ring', [0.6, 0, -16]);
      const p = player();
      if (resume === 'truce') {
        // Paris is gone; the armies still stand on either side.
        p.pos.set(mid[0], 0, mid[2] + 9);
        p.yaw = 0;
        checkpoint('truce');
        yield* duelTruce(duelRanks());
        return;
      }
      const spot = [mid[0], 0, mid[2] + 8.5];
      p.pos.set(mid[0], 0, mid[2] + 20);
      p.yaw = 0;
      music('title');
      ambience('coastCalm');
      const host = duelRanks();
      const hector = npc('hector', mid[0] - 2.6, mid[2] - 4, { team: 'neutral', name: 'Hector' });
      // One actor for Paris from the oath to the mist: an onlooker until the fight (stand, rouse).
      const paris = enemy('paris', mid[0], mid[2] - 2, { name: 'Paris', facing: 0 });
      stand(paris);
      paris.protected = true; // Aphrodite will not let him die
      hector.faceTo = paris.faceTo = 0;
      hector.hasFace = paris.hasFace = true;
      S.stats.spearCaught = 0;
      S.stats.parisSpeared = 0;
      say('hectorTerms', 'agamemnonOath');
      objective('Walk out between the armies', { marker: spot });
      yield reach(spot, 2.4);
      clearObjective();
      yield say('duelLots');
      runTo(hector, mid[0] - 3.4, mid[2] - 9, false);
      // Paris throws first (3.346-349), once the shield is up or after a wait.
      let landed = false;
      on('arrowHit', (e) => {
        if (landed || !e || (e.target !== 'shield' && e.target !== 'player')) return;
        landed = true;
        if (e.target === 'shield') S.stats.spearCaught = 1;
      });
      // Menelaus' own throw counts from the moment Paris is a foe, asked for yet or not. Before the
      // fight it wounds Paris but cannot end it (3.355-360).
      let thrown = false;
      let fighting = false;
      let hpThrown = paris.maxHp; // his health as the spear left the hand
      on('spearThrown', (e) => {
        if (!e || !e.projectile || !e.projectile.byPlayer) return;
        thrown = true;
        hpThrown = paris.hp;
      });
      on('spearImpact', (e) => {
        if (!e || e.target !== paris) return;
        S.stats.parisSpeared = 1;
        if (!fighting) paris.hp = Math.max(paris.hp, Math.min(hpThrown, paris.maxHp * 0.7));
      });
      music('battle');
      facePlayer(paris);
      paris.team = 'persian'; // a foe from here on, so the HUD stays up (updateBeat)
      objective('Raise your shield', { sub: 'Paris throws first', marker: paris });
      const t0 = S.t;
      yield () => p.shieldRaise > 0.6 || S.t - t0 > 7;
      play(paris, 'throw');
      yield 0.66;
      if (ctx.combat && ctx.combat.shootArrow) ctx.combat.shootArrow(paris, 'player', 'spear');
      yield 1.4;
      landed = true; // a later arrow on the shield is not Paris' spear
      clearObjective();
      if (S.stats.spearCaught) yield say('parisSpear');
      // Then Menelaus (3.351-360), unless he has struck Paris already.
      if (!S.stats.parisSpeared) {
        // his only spear may be thrown already, or the sword drawn: put a spear in his hand
        if (p.weapon !== 'spear' || !p.hasSpearInHand) loadout(S.chapter.loadout);
        thrown = false;
        say('menelausPrays');
        objective('Throw your spear', { sub: 'At Paris', marker: paris });
        const t1 = S.t;
        // or he runs in and strikes instead (a fresh blow: a bleed still ticking from an earlier
        // cut does not count), or waits too long and Paris comes on
        let struck = false;
        on('hit', (e) => {
          if (e && e.target === paris && e.byPlayer && e.kind !== 'bleed' && !e.stun && !e.guarded && e.damage > 0) struck = true;
        });
        yield () => thrown || S.stats.parisSpeared || struck || S.t - t1 > 25;
        if (thrown) yield 1.0;
      }
      if (S.stats.parisSpeared) {
        hush();
        say('parisSwerves');
      }
      fighting = true;
      rouse(paris);
      objective('Fight Paris', { marker: paris });
      yield* championPhases(paris, { at: [0.3] });
      // The blade breaks on his helmet (3.361-368); Paris reels, and only bare hands are left.
      stand(paris);
      paris.team = 'persian'; // still a threat to the HUD: no letterbox over the objective
      paris.scripted = true;
      if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.3, 1.0);
      const crown = new THREE.Vector3(paris.pos.x, paris.pos.y + 1.75, paris.pos.z);
      if (ctx.fx && ctx.fx.sparks) ctx.fx.sparks(crown, { x: 0, y: 1, z: 0 }, 2);
      sound('play', 'guardBreak', { volume: 1, prio: 5 });
      loadout({ sword: false, shield: false, spears: 0, fists: true, weapon: 'fists' });
      hush();
      say('menelausCurse');
      objective('Seize his crest!', { sub: 'Strike with your bare hands', marker: paris });
      let held = false;
      task(function* reel() {
        while (!held && S.state === 'playing') {
          play(paris, 'stagger');
          yield 1.3;
        }
      });
      S.stats.swingAt = -9; // the blow that broke the blade does not count
      yield 0.8;
      yield struck(paris, 2.4);
      held = true;
      clearObjective();
      yield* dragParis(paris, mid[2] + 12);
      // Aphrodite breaks the strap and takes him (3.373-382).
      liftAway(paris);
      p.moveLocked = false;
      music('title');
      yield say('helmetEmpty');
      for (const g of host.greeks) play(g, 'cheer');
      yield say('agamemnonWins');
      checkpoint('truce');
      host.hector = hector;
      yield* duelTruce(host);
    },

    // ---- Diomedes (Book V): Athena lifts the mist; Pandarus, Aeneas and Aphrodite; then Ares ----
    *diomedes(resume) {
      const mid = mk(S.markers, 'ring', [0.6, 0, -16]);
      const p = player();
      music('battle');
      ambience('coastBattle');
      if (resume === 'ares') {
        p.pos.set(mid[0], 0, mid[2] - 4);
        p.yaw = 0;
        checkpoint('ares');
        yield* diomedesAres(null);
        return;
      }
      p.pos.set(mid[0], 0, mid[2] + 15);
      p.yaw = 0;
      // A haze of dust and mist lies on the plain until Athena takes it from his eyes (5.127-128).
      const lift = battleMist();
      const men = diomedesMen(p.pos.z + 3);
      say('dioOpen');
      objective('Break the Trojan front');
      const front = band('trojan', 4, mid[0], mid[2] + 3, 3.2);
      men.advance(mid[2] + 9);
      yield allDead(front);
      clearObjective();
      // Pandarus' arrow (5.95-105): held in place while it flies; it wounds and never kills.
      const pan = npc('trojanArcher', clamp(p.pos.x + 2.5, -5, 6), Math.max(p.pos.z - 13, mid[2] - 24), { team: 'neutral', name: 'Pandarus' });
      facePlayer(pan);
      p.moveLocked = true;
      p.yaw = Math.atan2(p.pos.x - pan.pos.x, p.pos.z - pan.pos.z);
      p.pitch = 0;
      setMarker(pan);
      hush();
      say('pandarusShot');
      yield 0.6;
      facePlayer(pan);
      play(pan, 'shoot', { duration: 1.6 });
      yield 0.96;
      if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.25, 1.8);
      const shot = ctx.combat && ctx.combat.shootArrow ? ctx.combat.shootArrow(pan, 'player') : null;
      if (shot) shot.damage = 0; // arrowWound() does the harm
      const t0 = S.t;
      yield () => !shot || !shot.alive || S.t - t0 > 1.5;
      setMarker(null);
      arrowWound(pan);
      p.moveLocked = false;
      play(pan, 'cheer');
      yield say('pandarusBoast', 'dioPrays');
      // Athena hears him (5.121-132): she heals him, fills his fury, and lifts the mist.
      const fx0 = -Math.sin(p.yaw);
      const fz0 = -Math.cos(p.yaw);
      const ath = npc('athena', p.pos.x + fx0 * 2.6 - fz0 * 1.3, p.pos.z + fz0 * 2.6 + fx0 * 1.3, { team: 'neutral', name: 'Athena' }); // ahead and to the right
      facePlayer(ath);
      ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
      p.moveLocked = true;
      yield 0.5;
      if (p.heal) p.heal(p.maxHp);
      p.rage = 1;
      ctx.events.emit('storyFx', { kind: 'aegis' }); // the fire she sets on his helmet and shield (5.4-7)
      yield say('athenaMist');
      ctx.events.emit('storyFx', { kind: 'unveil' });
      lift();
      godMark(ath, GOD_LIGHT.athena);
      yield say('athenaWarn');
      ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
      vanish(ath);
      p.moveLocked = false;
      // Pandarus (5.275-296), with two men before him.
      const at = pan.pos.clone();
      vanish(pan);
      const archer = enemy('trojanArcher', at.x, at.z, { name: 'Pandarus' });
      const guards = band('trojan', 2, at.x - 1, at.z + 5, 2);
      say('dioLion');
      objective('Kill Pandarus', { sub: 'Your fury is full: unleash it', marker: archer });
      men.advance(p.pos.z - 1);
      yield allDead([archer]);
      hush();
      say('pandarusFalls');
      // Aeneas stands over the body (5.297-310). He cannot die: his mother and Apollo will have him.
      const aen = enemy('trojanLord', clamp(archer.pos.x + 1, -5, 6), archer.pos.z - 7, { name: 'Aeneas' });
      aen.maxHp *= 1.8;
      aen.hp = aen.maxHp;
      aen.protected = true;
      objective('Fight Aeneas', { marker: aen });
      say('aeneasStands');
      yield* championPhases(aen, { at: [0.5], maxT: 75 });
      // The stone no two men could lift (5.302-310): he goes down on his knee.
      clearObjective();
      stand(aen);
      aen.team = 'persian'; // still a threat to the HUD: no letterbox over the objective
      aen.scripted = true;
      aen.boss = false;
      if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.3, 1.2);
      if (ctx.fx && ctx.fx.shake) ctx.fx.shake(0.6, 0.4);
      if (ctx.fx && ctx.fx.dust) ctx.fx.dust(new THREE.Vector3(aen.pos.x, 0.5, aen.pos.z), 1.6);
      sound('play', 'bash', { volume: 1, prio: 5 });
      play(aen, 'knockdown', { hold: true });
      hush();
      say('dioStone');
      yield 2.4;
      // Aphrodite throws her arms about her son (5.311-317), between him and the spear.
      const ax = p.pos.x - aen.pos.x;
      const az = p.pos.z - aen.pos.z;
      const al = Math.hypot(ax, az) || 1;
      const aph = npc('aphrodite', aen.pos.x + (ax / al) * 0.9, aen.pos.z + (az / al) * 0.9, { team: 'neutral', name: 'Aphrodite' });
      facePlayer(aph);
      ctx.events.emit('storyFx', { kind: 'divine', at: [aph.pos.x, 1.6, aph.pos.z] });
      godMark(aph, GOD_LIGHT.aphrodite);
      say('aphroditeShields');
      S.stats.swingAt = -9; // the blow that felled Aeneas does not count
      objective('Strike the goddess', { sub: 'Aphrodite shields her son: wound her hand', marker: aph });
      // a blow beside her, or the spear thrown at her (5.335-340)
      let spearAt = Infinity;
      on('spearThrown', (e) => {
        if (!e || !e.projectile || !e.projectile.byPlayer || !aph.alive) return;
        const d = distTo(aph);
        const aim = Math.abs(angleDiff(p.yaw, Math.atan2(p.pos.x - aph.pos.x, p.pos.z - aph.pos.z)));
        if (d < 30 && aim < 0.3) spearAt = S.t + d / 26;
      });
      const hitHer = struck(aph, 2.6);
      yield () => hitHer() || S.t >= spearAt;
      clearObjective();
      hush();
      if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.25, 1.8);
      ctx.events.emit('storyFx', { kind: 'ichor', at: [aph.pos.x, 1.25, aph.pos.z] });
      sound('play', 'scream', { volume: 0.8, rate: 1.4, prio: 5 });
      play(aph, 'stagger');
      yield say('dioAphrodite');
      // She flees in a mist, and Apollo takes Aeneas up in a dark cloud (5.343-346).
      ctx.events.emit('storyFx', { kind: 'mist', at: [aph.pos.x, 1.2, aph.pos.z] });
      vanish(aph);
      yield 0.9;
      darkCloud(aen.pos.x, aen.pos.z);
      yield DARK_CLOUD;
      vanish(aen);
      say('aphroditeWound', 'apolloWarns');
      if (guards.some((a) => a.alive)) {
        objective('Drive off the rest');
        yield allDead(guards);
        clearObjective();
      }
      yield say();
      yield* respite();
      checkpoint('ares');
      yield* diomedesAres(men);
    },

    // ---- Farewell (Books VI-VII): Hector, Andromache and their son at the gate; the duel with Ajax ----
    *farewell(resume) {
      const m = S.markers;
      const p = player();
      if (resume === 'duelAjax') {
        checkpoint('duelAjax');
        yield* farewellAjax();
        return;
      }
      const start = mk(m, 'start', [2.4, 0, 22]);
      const gate = mk(m, 'gate', [-3.8, 0, -6]);
      const meet = [gate[0] + 5.0, 0, gate[2] - 0.6]; // on the open grass, clear of the oak
      p.pos.set(start[0], 0, start[2] - 9);
      p.yaw = Math.atan2(p.pos.x - meet[0], p.pos.z - meet[2]);
      music('title');
      ambience('coastCalm');
      sound('preload', 'babyCry');
      const wife = npc('andromache', gate[0] + 0.3, gate[2] + 0.3, { team: 'neutral', name: 'Andromache', facing: 0.4 });
      const nurse = npc('nurse', gate[0] + 0.1, gate[2] - 1.0, { team: 'neutral', name: 'The nurse', facing: 0.4 });
      const boy = carriedProp('astyanax', nurse);
      let helmet = null;
      objective('Go to Andromache at the Scaean gate', { marker: wife });
      yield () => distTo(wife) < 9;
      // she comes running to meet him, the nurse behind her (6.394-400)
      runTo(wife, meet[0], meet[2]);
      runTo(nurse, meet[0] + 1.2, meet[2] - 1.0, false, 1.5);
      armsOut(nurse, true); // her arms before her, round the boy
      say('andromacheMeets');
      yield reach(wife, 2.6);
      clearObjective();
      // From behind (Heroes) both stand on his right, where he hides neither; before his eyes, one on each side.
      const third = ctx.view === 'third';
      p.moveLocked = true;
      const at = (ahead, right) => [p.pos.x - Math.sin(p.yaw) * ahead + Math.cos(p.yaw) * right, 0, p.pos.z - Math.cos(p.yaw) * ahead - Math.sin(p.yaw) * right];
      const wAt = at(2.3, third ? 0.85 : 1.1);
      const nAt = third ? at(2.7, 2.35) : at(2.5, -1.5);
      runTo(wife, wAt[0], wAt[2], false, 1.3);
      runTo(nurse, nAt[0], nAt[2], false, 1.5);
      yield arrived(wife, wAt, 0.4, 4);
      wife.hasGoal = false;
      facePlayer(wife);
      yield arrived(nurse, nAt, 0.4, 4);
      nurse.hasGoal = false;
      facePlayer(nurse);
      yield say('andromachePleads', 'andromacheAll');
      facePlayer(wife);
      yield say('hectorAnswers', 'hectorFears');
      // The boy is frightened of the crest (6.466-470).
      facePlayer(nurse);
      const cry6 = say('astyanaxCries');
      yield 3.2;
      sound('play', 'babyCry', { at: boy.at, volume: 1, prio: 5 });
      faceTo(nurse, 2 * nurse.pos.x - p.pos.x, 2 * nurse.pos.z - p.pos.z);
      yield cry6;
      p.moveLocked = false;
      objective('Take off your helmet', { sub: 'Stand still, or change weapon', marker: nurse });
      let swapped = false;
      on('weaponSwitch', () => {
        swapped = true;
      });
      yield* standStill(2, () => swapped);
      clearObjective();
      p.moveLocked = true;
      loadout({ sword: false, shield: false, spears: 0, fists: true, weapon: 'fists' });
      S.bareHead = true;
      const hAt = at(2.5, third ? -0.9 : -0.4);
      helmet = storyProp('helmet', hAt[0], hAt[2], p.yaw + PI + 0.5);
      sound('play', 'shieldUp', { volume: 0.5 });
      // He may have walked off before he stood still: they come to him, so the boy goes from arms to arms.
      if (distTo(nurse) > 3.6) {
        const w = at(2.3, third ? 0.85 : 1.1);
        runTo(wife, w[0], w[2], true, 1.6);
        yield* comeUp(nurse, third ? at(2.7, 2.35) : at(2.5, -1.5));
        facePlayer(wife);
      }
      const laugh = say('helmetOff');
      yield 1.0;
      facePlayer(nurse);
      yield 3.6;
      S.holding = true;
      if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(true);
      boy.by = p;
      armsOut(nurse, false);
      yield laugh;
      p.moveLocked = false;
      objective('Pray for your son', { sub: 'Stand still' });
      yield* standStill(2.5);
      clearObjective();
      p.moveLocked = true;
      boy.lift = third ? 0.42 : 0.16; // he lifts him up to the gods
      yield say('hectorPrays');
      boy.lift = 0;
      // He gives him to his mother (6.482-484).
      const near = [p.pos.x - Math.sin(p.yaw) * 1.4, 0, p.pos.z - Math.cos(p.yaw) * 1.4];
      if (distTo(wife) > 2.2) yield* comeUp(wife, near, distTo(wife) > 4);
      facePlayer(wife);
      boy.by = wife;
      armsOut(wife, true);
      S.holding = false;
      p.moveLocked = false;
      yield say('andromacheTears', 'hectorFate');
      // She goes home, often turning back (6.495-496); he takes up his helmet and goes out to war.
      runTo(nurse, gate[0], gate[2] - 9, false);
      runTo(wife, gate[0] + 0.6, gate[2] - 8, false);
      yield 1.6;
      facePlayer(wife);
      curtain(1.0, 2.2, 1.6);
      yield 1.1;
      vanish(wife);
      vanish(nurse);
      boy.remove();
      helmet.remove();
      const field = S.chapter.checkpoints.duelAjax.scene;
      S.markers = (ctx.world && ctx.world.setScene ? ctx.world.setScene(field) : {}) || {};
      sound('setSurface', field);
      checkpoint('duelAjax');
      yield* farewellAjax();
    },

    // ---- 2 The Night Raid (Book X): ambush Dolon, the Thracian camp, the horses of Rhesus ----
    *dolon(resume) {
      const m = S.markers;
      const start = mk(m, 'start', [0.5, 0, 14]);
      const ambushAt = mk(m, 'ambush', [-2.2, 0, -6]);
      const dFrom = mk(m, 'dolonFrom', [1.2, 0, -64]);
      music('title');
      ambience('coastCalm');
      if (resume === 'camp') {
        // Dolon is dead behind them; the Thracians' camp ahead.
        const camp0 = mk(m, 'thracians', [0.6, 0, -38]);
        player().pos.set(camp0[0], 0, camp0[2] + 14);
        player().yaw = 0;
        const dio0 = npc('diomedes', camp0[0] + 1.4, camp0[2] + 15, { team: 'greek', name: 'Diomedes', facing: PI });
        dio0.follow = player();
        checkpoint('camp');
        yield* dolonCamp(dio0);
        return;
      }
      player().pos.set(start[0], 0, start[2]);
      player().yaw = 0;
      // Diomedes goes with him, step for step.
      const dio = npc('diomedes', start[0] + 1.4, start[2] + 1.0, { team: 'greek', name: 'Diomedes', facing: PI });
      dio.follow = player();
      yield say('nightOut', 'heron');
      objective('Lie in wait among the dead, off the path', { marker: ambushAt });
      yield reach(ambushAt, 2.4);
      clearObjective();
      dio.follow = null;
      runTo(dio, ambushAt[0] - 1.4, ambushAt[2] + 0.6, false);
      p0Lock(true);
      yield say('dolonComes');
      const dolon = npc('dolon', dFrom[0], dFrom[2], { team: 'neutral', name: 'Dolon', facing: 0 });
      runTo(dolon, dFrom[0] + 0.4, ambushAt[2] + 8, true, 1.5);
      yield say('dolonHide');
      yield () => !dolon.alive || dolon.pos.z > ambushAt[2] - 1;
      p0Lock(false);
      // He hears them and runs back for the Trojan lines.
      yield 0.4;
      runTo(dolon, dFrom[0] - 0.8, dFrom[2] - 4, true, 1.85);
      bark('dolonRun');
      objective('Run Dolon down before he reaches the Trojan lines', { marker: dolon });
      dio.follow = player();
      let caught = false;
      while (!caught) {
        yield 0.05;
        if (distTo(dolon) < 2.2) {
          caught = true;
          S.stats.dolonGap = Math.max(0, dolon.pos.z - (dFrom[2] + 3));
        } else if (dolon.pos.z < dFrom[2] + 3) {
          fail('Dolon reaches the Trojan watch and raises the alarm.');
          return;
        }
      }
      dolon.hasGoal = false;
      dolon.scripted = true;
      play(dolon, 'recoil');
      facePlayer(dolon);
      clearObjective();
      yield 0.6;
      play(dolon, 'weep', { loop: true });
      yield say('dolonCaught', 'dolonAsk', 'dolonTells');
      // Diomedes ends it (10.454-457).
      if (dio.alive) {
        runTo(dio, dolon.pos.x + 0.8, dolon.pos.z + 0.6, true);
        yield arrived(dio, [dolon.pos.x + 0.8, 0, dolon.pos.z + 0.6], 1.4);
        play(dio, 'slash');
        yield 0.45;
      }
      slay(dolon);
      yield say('dolonDeath');
      dio.follow = player();
      checkpoint('camp');
      yield* dolonCamp(dio);
    },

    // ---- 3 Odysseus Alone (Book XI): surrounded on the plain until Ajax comes ----
    *alone(resume) {
      const m = S.markers;
      const ring = mk(m, 'ring', [0.6, 0, -16]);
      player().pos.set(ring[0], 0, ring[2]);
      player().yaw = 0;
      music('battle');
      ambience('coastBattle');
      if (resume === 'ajax') {
        objective('Hold your ground');
        checkpoint('ajax');
        yield* aloneAjax();
        return;
      }
      yield say('aloneThink');
      bark(cry());
      objective('Hold your ground');
      yield say('aloneJackals');
      const wave = ringBand(4, 11);
      yield allDead(wave);
      yield* respite();
      checkpoint('ajax');
      yield* aloneAjax();
    },

    // ---- 4 The Trench (Book XVIII): Achilles shouts three times; Patroclus brought out ----
    *trench(resume) {
      const m = S.markers;
      const at = mk(m, 'trench', [1, 0, -24]);
      const tro = mk(m, 'trojans', [1, 0, -46]);
      const bodyAt = mk(m, 'body', [-3.6, 0, -22.6]);
      const bier = mk(m, 'bier', [-1.6, 0, 2.5]);
      const start = mk(m, 'start', [0.5, 0, 8]);
      player().pos.set(start[0], 0, start[2] - 10);
      player().yaw = 0;
      music('battle');
      ambience('coastBattle');
      // Patroclus lies by the ditch; the Achaeans stand over him, hard pressed.
      const body = npc('achaean', bodyAt[0], bodyAt[2], { team: 'greek', facing: 0.3, seed: 77, variant: 'rower' });
      lieDown(body, 'knockdown');
      const guards = [];
      for (let i = 0; i < 3; i++) {
        const g = npc('achaean', bodyAt[0] + (i - 1) * 1.3, bodyAt[2] + 1.6, { team: 'greek', facing: 0, seed: 120 + i });
        guards.push(g);
      }
      if (resume === 'carry') {
        // The host is gone from the ditch; Patroclus still lies by it.
        player().pos.set(at[0], 0, at[2] + 2);
        player().yaw = 0;
        checkpoint('carry');
        yield* trenchCarry(body, guards);
        return;
      }
      // The Trojans beyond the ditch, pressing to the palisade.
      const host = [];
      for (let i = 0; i < 16; i++) {
        const x = -7 + (i % 8) * 2.0 + (ctx.rng.next() - 0.5);
        const z = tro[2] + 12 - Math.floor(i / 8) * 4 + (ctx.rng.next() - 0.5) * 2;
        const t = npc(i === 3 ? 'hector' : 'trojan', x, z, { team: 'persian', facing: PI, seed: 600 + i, name: i === 3 ? 'Hector' : '' });
        t.scripted = true;
        host.push(t);
      }
      task(function* jeer() {
        while (S.state === 'playing') {
          for (const t of host) if (t.alive && t.scripted && ctx.rng.next() < 0.3) play(t, 'cheer');
          yield 2.2;
        }
      });
      yield say('irisCome');
      ctx.events.emit('storyFx', { kind: 'aegis' });
      yield say('aegisFlame');
      objective('Go to the trench', { marker: at });
      yield reach(at, 2.6);
      yield say('shoutObj');
      S.stats.shoutWait = 0;
      for (let n = 1; n <= 3; n++) {
        objective('Shout across the trench', { sub: 'Swing to shout', progress: [n - 1, 3] });
        const w0 = S.t;
        yield () => S.stats.attacked && distTo(at) < 5;
        S.stats.shoutWait += S.t - w0;
        S.stats.swingAt = -9;
        ctx.events.emit('storyFx', { kind: 'shout', at: [player().pos.x, 1.6, player().pos.z] });
        sound('play', 'warcry', { volume: 1, prio: 5 });
        // the host reels: horses shy, chariots turn; men fall among their own spears
        const gz = tro[2] - 6 * n;
        for (const t of host) {
          if (!t.alive) continue;
          t.scripted = false;
          runTo(t, t.pos.x + (ctx.rng.next() - 0.5) * 3, Math.min(t.pos.z, gz) - 4, true, 1.2 + 0.3 * n);
        }
        const falling = host.filter((t) => t.alive && t.name !== 'Hector');
        for (let k = 0; k < 4 && falling.length; k++) slay(falling.splice(Math.floor(ctx.rng.next() * falling.length), 1)[0], 'front');
        progress([n, 3]);
        yield say(n === 1 ? 'shout1' : n === 2 ? 'shout2' : 'shout3');
      }
      clearObjective();
      yield say('trojansCrush');
      for (const t of host) if (t.alive) runTo(t, t.pos.x, -120, true, 2);
      task(function* gone() {
        yield 8;
        for (const t of host) vanish(t);
      });
      checkpoint('carry');
      yield* trenchCarry(body, guards);
    },

    // ---- 5 The River (Book XXI): Achilles in Scamander, the flood, Hephaestus' fire ----
    *river(resume) {
      const m = S.markers;
      if (resume === 'flood') {
        const fb = mk(m, 'farBank', [-1, 0, -21]);
        player().pos.set(fb[0] + 1.5, 0, fb[2] + 9);
        player().yaw = 0;
        music('battle');
        ambience('coastBattle');
        checkpoint('flood');
        yield* riverFlood();
        return;
      }
      const riv = ctx.world.set && ctx.world.set('river');
      const start = mk(m, 'start', [0.6, 0, 12]);
      const bank = mk(m, 'nearBank', [0.6, 0, -8]);
      const spots = mkList(m, 'inRiver', [[-5, 0, -11], [-2.5, 0, -13], [0.5, 0, -14], [3.5, 0, -16], [6.5, 0, -17]]);
      const lyc = mk(m, 'lycaon', [-3, 0, -13]);
      const far = mk(m, 'farBank', [-1, 0, -21]);
      const high = mk(m, 'highGround', [-2, 0, -29]);
      const tFar = mk(m, 'trojansFar', [0.6, 0, -26]);
      player().pos.set(start[0], 0, start[2]);
      player().yaw = 0;
      music('battle');
      ambience('coastBattle');
      if (riv && riv.setFlood) riv.setFlood(0);
      yield say('riverDrive');
      bark('riverFight');
      objective('Drive the Trojans into the river', { marker: bank });
      let wave = spots.slice(0, 4).map((s, i) => enemy('trojan', s[0], s[2], { delay: i * 0.3 }));
      yield allDead(wave);
      // Lycaon, son of Priam, unarmed, clasps his knees (21.34-135).
      const ly = npc('lycaon', lyc[0], lyc[2], { team: 'neutral', name: 'Lycaon' });
      facePlayer(ly);
      yield say('lycaon');
      objective('Lycaon begs for his life', { marker: ly });
      play(ly, 'weep', { loop: true });
      yield say('achillesLycaon');
      yield () => !ly.alive || (distTo(ly) < 2.2 && S.stats.attacked) || S.t > 300;
      if (ly.alive) slay(ly, 'front');
      // Asteropaeus, grandson of the river Axius, with two spears (21.139-204).
      wave = [enemy('trojanLord', tFar[0], tFar[2] + 4, { name: 'Asteropaeus' }), ...band('trojan', 4, tFar[0], tFar[2] + 6, 3)];
      const ast = wave[0];
      S.stats.asteropaeusSpear = 0;
      on('kill', (e) => {
        if (e && e.target === ast && e.spear && e.byPlayer) S.stats.asteropaeusSpear = 1;
      });
      yield say('asteropaeus');
      objective('Fight in the river');
      yield allDead(wave);
      clearObjective();
      checkpoint('flood');
      yield* riverFlood();
    },

    // ---- 6 Hector (Book XXII): the chase round the walls, Deiphobus, the duel ----
    *hector(resume) {
      const m = S.markers;
      // The Death of Hector (combo 'answer', the execute) for the last blow.
      S.stats.hectorAnswer = 0;
      const answer = (foe) => on('hit', (e) => {
        if (e && e.target === foe && e.killed && e.combo === 'answer') S.stats.hectorAnswer = 1;
      });
      if (resume === 'duel') {
        const hp0 = mk(m, 'deiphobus', [-3.2, 0, -9]);
        player().pos.set(hp0[0] + 3, 0, hp0[2] + 9);
        player().yaw = 0.2;
        music('battle');
        ambience('coastBattle');
        checkpoint('duel');
        yield* respite();
        const foe0 = enemy('hector', hp0[0] + 1.6, hp0[2] + 1.5, { name: 'Hector' });
        answer(foe0);
        yield say('hectorTurns', 'achillesRefuse');
        objective('Kill Hector', { marker: foe0 });
        yield* championPhases(foe0, { at: [0.55] });
        if (foe0.alive) yield say('hectorAlone', 'hectorCharge');
        yield allDead([foe0]);
        clearObjective();
        yield say('hectorThroat', 'hectorDying', 'hectorEnd');
        complete();
        return;
      }
      const start = mk(m, 'start', [2.4, 0, 22]);
      const gate = mk(m, 'gate', [-3.8, 0, -6]);
      const hAt = mk(m, 'hector', [-3, 0, -5]);
      const lap = mkList(m, 'lap', [[-2.6, 0, -8], [-2.2, 0, -22], [-1.4, 0, -46], [1.6, 0, -44], [1.8, 0, -20], [0.8, 0, 2], [-1.8, 0, -2]]);
      const deiAt = mk(m, 'deiphobus', [-3.2, 0, -9]);
      player().pos.set(start[0], 0, start[2]);
      player().yaw = 0.25;
      music('battle');
      ambience('coastBattle');
      const h = npc('hector', hAt[0], hAt[2], { team: 'neutral', name: 'Hector' });
      facePlayer(h);
      yield say('hectorWaits');
      objective('Go to meet Hector at the Scaean gate', { marker: h });
      yield () => distTo(h) < 14;
      yield say('hectorThinks');
      yield say('hectorFlees');
      bark('atThemA');
      // The chase: down the wagon road to the springs, back up past the gate; three times.
      const LAPS = 3;
      objective('Run Hector down. Keep him from the gate', { progress: [0, LAPS], marker: h });
      let laps = 0;
      let wp = 0;
      S.stats.hectorGap = 0;
      const lines = ['chaseFalcon', 'chaseSprings', 'chaseLap', 'chaseDream'];
      let said = 0;
      h.speedMul = 1;
      const hardness = ctx.settings && ctx.settings.difficulty === 'story' ? 0.9 : ctx.settings && ctx.settings.difficulty === 'legend' ? 1.06 : 1;
      while (laps < LAPS) {
        const p = lap[wp];
        // he runs a little slower than the hero's sprint, faster than his jog
        runTo(h, p[0], p[2], true, 2.2 * hardness);
        h.goalR = 1.4;
        yield 0.05;
        const d = distTo(h);
        if (d > S.stats.hectorGap) S.stats.hectorGap = d;
        if (Math.hypot(h.pos.x - p[0], h.pos.z - p[2]) < 1.8) {
          wp = (wp + 1) % lap.length;
          if (wp === 0) {
            laps++;
            progress([laps, LAPS]);
            if (said < lines.length) bark(lines[said++]);
          } else if (wp === 3 && said < lines.length) bark(lines[said++]);
        }
        if (d > 22) {
          fail('Hector gains the gate, and the Trojans take him in.');
          return;
        }
        // caught up: he finds a burst of speed, as Apollo gives him strength (22.202-204)
        if (d < 1.8) {
          h.speedMul = 3.2;
          yield 0.6;
        }
      }
      clearObjective();
      // Athena as Deiphobus (22.226-247): Hector stops and turns.
      runTo(h, deiAt[0] + 1.6, deiAt[2] + 1.5, true, 1.6);
      yield arrived(h, [deiAt[0] + 1.6, 0, deiAt[2] + 1.5], 1.6);
      const dei = npc('trojan', deiAt[0], deiAt[2], { team: 'neutral', name: 'Deiphobus', facing: 0.5 });
      h.hasGoal = false;
      yield say('deiphobus');
      facePlayer(h);
      yield say('hectorTurns', 'achillesRefuse');
      // The duel.
      checkpoint('duel');
      yield* respite();
      const hp = h.pos.clone();
      vanish(h);
      const foe = enemy('hector', hp.x, hp.z, { name: 'Hector' });
      answer(foe);
      objective('Kill Hector', { marker: foe });
      yield* championPhases(foe, { at: [0.55] });
      if (foe.alive) {
        vanish(dei);
        yield say('hectorAlone', 'hectorCharge');
      }
      yield allDead([foe]);
      clearObjective();
      yield say('hectorThroat', 'hectorDying', 'hectorEnd');
      complete();
    },

    // ---- 7 The Games (Book XXIII): the footrace against Ajax and Antilochus ----
    *games() {
      const m = S.markers;
      const startAt = mk(m, 'raceStart', [2.2, 0, 12]);
      const post = mk(m, 'post', [2.2, 0, -19]);
      const dung = mk(m, 'dung', [1.9, 0, 2.5]);
      const crowdAt = mk(m, 'crowd', [-3, 0, 13]);
      music('title');
      ambience('games');
      const p = player();
      p.pos.set(startAt[0], 0, startAt[2]);
      p.yaw = 0;
      p.moveLocked = true;
      p.speedBoost = 1;
      // the crowd of the Achaeans by the course, Achilles among them
      const watchers = [];
      for (let i = 0; i < 7; i++) {
        const w = npc(i === 3 ? 'achilles' : 'achaean', crowdAt[0] + (i % 4) * 1.1, crowdAt[2] - Math.floor(i / 4) * 1.4 - 3, { team: 'greek', facing: Math.PI / 2, seed: 220 + i, name: i === 3 ? 'Achilles' : '' });
        watchers.push(w);
      }
      const ajax = npc('ajax', startAt[0] - 1.3, startAt[2], { team: 'greek', name: 'Ajax', facing: PI, variant: 'runner' });
      const anti = npc('antilochus', startAt[0] + 1.3, startAt[2], { team: 'greek', name: 'Antilochus', facing: PI, variant: 'runner' });
      yield say('gamesOpen', 'runners');
      objective('Ready');
      yield say('raceGo');
      p.moveLocked = false;
      clearObjective();
      const hard = ctx.settings && ctx.settings.difficulty === 'story' ? 0.88 : ctx.settings && ctx.settings.difficulty === 'legend' ? 1.04 : 0.97;
      // Each runner: to the post, round it, and back to the line.
      const course = (r, lane, speed) => task(function* run() {
        runTo(r, post[0] + lane, post[2] - 0.6, true, speed);
        r.goalR = 1.0;
        yield arrived(r, [post[0] + lane, 0, post[2] - 0.6], 1.3);
        runTo(r, startAt[0] + lane, startAt[2] + 1.5, true, speed);
        r.goalR = 1.0;
      });
      // speeds in m/s over each runner's own run pace: Ajax just faster than the hero's sprint (7 m/s),
      // Antilochus a little slower; Athena's help after the post (+12%) and Ajax's fall decide it.
      course(ajax, -0.7, (7.2 * hard) / ((ajax.stats && ajax.stats.run) || 3));
      course(anti, 0.7, (6.4 * hard) / ((anti.stats && anti.stats.run) || 3));
      objective('Run to the turning post', { marker: post });
      // Odysseus prays (23.768-772): Athena lightens his limbs, and trips Ajax in the dung.
      let rounded = false;
      let prayed = false;
      let slipped = false;
      const crossed = (a) => a.pos.z > startAt[2] - 0.2;
      // s a rival still has to run: to the post and back, or home from the post, at his pace
      const behind = (a, speed) => (a.rounded ? Math.max(0, startAt[2] - 0.2 - a.pos.z) : a.pos.z - post[2] + startAt[2] - post[2]) / speed;
      for (;;) {
        yield 0.05;
        if (!rounded && distTo(post) < 2.6) {
          rounded = true;
          bark('raceClose');
          objective('Back to the line!', { marker: startAt });
        }
        if (rounded && (distTo(startAt) < 2.2 || p.pos.z > startAt[2] - 0.2)) break;
        if (rounded && !prayed && p.pos.z > post[2] + 8) {
          prayed = true;
          bark('racePray');
          p.speedBoost = 1.12;
        }
        if (!slipped && prayed && ajax.pos.z > dung[2] - 1.2 && ajax.pos.z < dung[2] + 2) {
          slipped = true;
          ajax.hasGoal = false;
          ajax.scripted = true;
          play(ajax, 'knockdown', { hold: true });
          say('raceAthena', 'raceSlip');
        }
        // only a runner back from the post wins
        if (anti.pos.z < post[2] + 3) anti.rounded = true;
        if (ajax.pos.z < post[2] + 3) ajax.rounded = true;
        const antiHome = anti.rounded && crossed(anti);
        const ajaxHome = !slipped && ajax.rounded && crossed(ajax);
        if (antiHome || ajaxHome) {
          S.stats.raceLost = antiHome ? 'antilochus' : 'ajax';
          p.speedBoost = 1;
          bark('raceLost');
          fail(antiHome ? 'Antilochus wins the silver bowl.' : 'Ajax wins the silver bowl.');
          return;
        }
      }
      S.stats.raceMargin = Math.min(behind(anti, 6.4 * hard), slipped ? Infinity : behind(ajax, 7.2 * hard));
      S.stats.ajaxSlipped = slipped ? 1 : 0;
      p.speedBoost = 1;
      clearObjective();
      for (const w of watchers) play(w, 'cheer');
      if (slipped) {
        yield 1.0;
        play(ajax, 'getup');
        yield say('ajaxDung');
      }
      yield say('raceWin');
      complete();
    },

    // ---- 12 The Ransom (Book XXIV): Priam, led by Hermes past the watch to the hut of Achilles ----
    *priam(resume) {
      const m = S.markers;
      const p = player();
      // Unarmed, with no helmet: nothing of his in the view.
      S.bareHead = true;
      if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(true);
      cleanups.push(() => {
        p.front = 0;
        if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false);
      });
      p.front = PI; // toward the ships
      music('title');
      ambience('coastCalm');
      sound('preload', 'creak');
      if (resume === 'hut') {
        checkpoint('hut');
        yield* priamHut();
        return;
      }
      const at = mk(m, 'priam', [0.6, 0, -49]);
      const way = mkList(m, 'guide', [[2.2, 0, -38], [-1.4, 0, -29], [1.6, 0, -18], [1.4, 0, -9], [1.4, 0, 1], [0.8, 0, 16]]);
      const wagon = mk(m, 'wagon', [-3.6, 0, -47.5]);
      p.pos.set(at[0], 0, at[2]);
      p.yaw = PI;
      const ida = npc('herald', wagon[0] + 1.7, wagon[2] + 0.9, { team: 'neutral', name: 'Idaeus', facing: 0.3 });
      // The watch of the Achaeans, with torches: two walk their rounds, two more pass by the halt.
      const watch = [
        sentry(-4.5, -33, -4.5, -21),
        sentry(6.4, -3, 5.4, 9),
        sentry(-6.2, -15, -6.2, -15),
        sentry(-7.4, -13.8, -7.4, -13.8),
      ];
      const guide = npc('hermes', at[0] + 0.9, at[2] + 13, { team: 'neutral', name: 'Hermes', facing: PI });
      // A retry goes straight on: the meeting has been told.
      if (S.retries > 0) guide.pos.set(at[0] + 0.5, 0, at[2] + 3);
      else {
        runTo(guide, at[0] + 0.4, at[2] + 2.4, false, 1.5);
        yield say('priamNight');
        facePlayer(ida);
        yield say('idaeusFear');
        facePlayer(guide);
        yield say('hermesAsks');
      }
      S.stats.alarmPeak = 0;
      const W = { on: true, hush: false }; // hush: the watch goes by, and he must not stir
      task(() => priamWatch(watch, guide, W));
      objective('Follow Hermes', { sub: 'Stay close to him: the watch cannot see you there', marker: guide });
      bark('hermesLeads');
      task(function* ask() {
        yield () => voiceBusy <= 0;
        bark('priamSon');
      });
      yield* lead(guide, way.slice(0, 3));
      // The halt: two of the watch go by, close. What is being said ends first.
      yield () => distTo(guide) < 3.6 && voiceBusy <= 0 && !voiceQ.length;
      for (const [i, s] of watch.slice(2).entries()) {
        s.route = null;
        runTo(s.man, 9, -16.6 + i * 1.3, false, 1.25);
      }
      facePlayer(guide);
      bark('hermesStill');
      objective('Stand still', { sub: 'The watch is passing', marker: guide });
      yield 1.4; // time to let go of the stick
      W.hush = true;
      yield () => watch[2].man.pos.x > 6.2 && watch[3].man.pos.x > 5.6;
      W.hush = false;
      objective('Follow Hermes to the ships', { sub: 'Stay close to him', marker: guide });
      bark('hermesBody');
      yield* lead(guide, way.slice(3));
      yield () => distTo(guide) < 3.6 && voiceBusy <= 0;
      W.on = false;
      clearObjective();
      curtain(0.9, 1.4, 1.4);
      yield 1.0;
      for (const s of watch) s.douse();
      for (const a of [...watch.map((s) => s.man), guide, ida]) vanish(a);
      const camp = S.chapter.checkpoints.hut.scene;
      S.markers = (ctx.world && ctx.world.setScene ? ctx.world.setScene(camp) : {}) || {};
      sound('setSurface', camp);
      checkpoint('hut');
      yield* priamHut();
    },
  };

  /**
   * An Achaean of the watch who walks between two points with a torch (the Ransom). Its light on the
   * ground shows how far he sees (WATCH.sees). { man, route, douse() }: set route to null to send
   * him elsewhere; douse() puts the torch out.
   */
  function sentry(x0, z0, x1, z1) {
    const man = npc('achaean', x0, z0, { team: 'neutral', facing: 0, seed: 810 + Math.round(x0 * 3 - z0) });
    const s = { man, route: [[x0, z0], [x1, z1]], douse: null };
    if (!torch.glow) {
      const cv = typeof document === 'undefined' ? null : document.createElement('canvas');
      let map = null;
      if (cv) {
        cv.width = cv.height = 128;
        const g = cv.getContext('2d');
        const grad = g.createRadialGradient(64, 64, 0, 64, 64, 64);
        grad.addColorStop(0, 'rgba(255,214,140,1)');
        grad.addColorStop(0.25, 'rgba(255,160,70,0.55)');
        grad.addColorStop(0.92, 'rgba(255,120,40,0.28)');
        grad.addColorStop(1, 'rgba(255,110,30,0)');
        g.fillStyle = grad;
        g.fillRect(0, 0, 128, 128);
        map = new THREE.CanvasTexture(cv);
        map.colorSpace = THREE.SRGBColorSpace;
      }
      const o = { map, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, fog: false };
      torch.glow = new THREE.SpriteMaterial({ ...o, opacity: 0.95 });
      torch.pool = new THREE.MeshBasicMaterial({ ...o, opacity: 0.3 });
      torch.stick = new THREE.MeshStandardMaterial({ color: 0x4a3320, roughness: 0.9 });
      torch.disc = new THREE.PlaneGeometry(2 * WATCH.sees, 2 * WATCH.sees).rotateX(-PI / 2);
      torch.rod = new THREE.CylinderGeometry(0.02, 0.026, 0.8, 5);
    }
    const group = new THREE.Group();
    const flame = new THREE.Sprite(torch.glow);
    flame.position.y = 1.98;
    const rod = new THREE.Mesh(torch.rod, torch.stick);
    rod.position.y = 1.5;
    const pool = new THREE.Mesh(torch.disc, torch.pool);
    pool.position.y = 0.1;
    group.add(flame, rod, pool);
    if (ctx.scene) ctx.scene.add(group);
    s.douse = () => {
      if (group.parent) group.parent.remove(group); // the shared material and geometry stay
    };
    cleanups.push(s.douse);
    let leg = 1;
    let t = 0;
    const step = () => {
      if (!group.parent && ctx.scene) return true;
      const r = s.route;
      if (r && (r[0][0] !== r[1][0] || r[0][1] !== r[1][1])) {
        const to = r[leg];
        if (Math.hypot(man.pos.x - to[0], man.pos.z - to[1]) < 1) leg = 1 - leg;
        else if (!man.hasGoal || man.gx !== to[0] || man.gz !== to[1]) runTo(man, to[0], to[1], false, 0.8);
      }
      // the torch in his raised left hand, its flame unsteady
      const f = man.facing;
      const x = man.pos.x + Math.cos(f) * 0.42 + Math.sin(f) * 0.3;
      const z = man.pos.z - Math.sin(f) * 0.42 + Math.cos(f) * 0.3;
      group.position.set(x, groundY(x, z), z);
      t += 1;
      flame.scale.setScalar(0.62 + 0.08 * Math.sin(t * 0.37 + x0) + 0.05 * Math.sin(t * 0.83));
      return false;
    };
    step();
    task(function* rounds() {
      yield step;
    });
    return s;
  }

  /** Hermes (or another guide) goes on by `points`, and waits for the hero when he falls behind. */
  function* lead(a, points) {
    for (const q of points) {
      let waiting = false;
      runTo(a, q[0], q[2], false, 1.75);
      for (;;) {
        yield 0.1;
        if (Math.hypot(a.pos.x - q[0], a.pos.z - q[2]) < 1) break;
        const d = distTo(a);
        // he may also be passed: then the hero waits for him, and he goes on
        if (!waiting && d > 4.4 && Math.hypot(player().pos.x - q[0], player().pos.z - q[2]) > Math.hypot(a.pos.x - q[0], a.pos.z - q[2])) {
          waiting = true;
          a.hasGoal = false;
          facePlayer(a);
        } else if (waiting && d < 3.2) {
          waiting = false;
          a.hasFace = false;
          runTo(a, q[0], q[2], false, 1.75);
        } else if (waiting) facePlayer(a);
      }
    }
    a.hasGoal = false;
    facePlayer(a);
  }

  /**
   * The watch sees Priam in its torchlight when Hermes is not by him, or when he stirs while it goes
   * by (W.hush). The alarm fills in WATCH.fill s and dies away in WATCH.fade s; full, he is taken.
   */
  function* priamWatch(watch, guide, W) {
    const p = player();
    let alarm = 0;
    let shown = 0;
    let warned = false;
    let x = p.pos.x;
    let z = p.pos.z;
    while (W.on && S.state === 'playing') {
      yield 0.1;
      const stirred = Math.hypot(p.pos.x - x, p.pos.z - z) > 0.08;
      x = p.pos.x;
      z = p.pos.z;
      let near = Infinity;
      for (const s of watch) near = Math.min(near, distTo(s.man));
      const seen = near < WATCH.sees && (distTo(guide) > WATCH.veil || (W.hush && stirred));
      alarm = clamp(alarm + (seen ? 0.1 / WATCH.fill : -0.1 / WATCH.fade), 0, 1);
      if (alarm > S.stats.alarmPeak) S.stats.alarmPeak = alarm;
      if (seen && !warned && alarm > 0.3) {
        warned = true;
        if (!W.hush) bark('hermesNear');
      }
      if (alarm <= 0) warned = false;
      const n = Math.ceil(alarm * 20);
      if (n !== shown && S.objective) {
        shown = n;
        progress(n ? [n, 20] : null, n ? (W.hush ? 'They hear you. Do not move!' : 'The watch sees you! Get back to Hermes') : W.hush ? 'The watch is passing' : 'Stay close to him');
      }
      if (alarm >= 1) {
        hush();
        voiceBusy = 0; // he cuts in on whoever is speaking
        bark('sentryCall');
        for (const s of watch) {
          s.route = null;
          s.man.hasGoal = false;
          facePlayer(s.man);
        }
        p.moveLocked = true;
        fail('The Achaeans have seized the king');
        return;
      }
    }
  }

  /**
   * The Ransom II: Hermes puts the guards to sleep and opens the gate; Priam kneels to Achilles
   * (24.443-551), and goes home with his son (24.580-691).
   */
  function* priamHut() {
    const m = S.markers;
    const p = player();
    const out = mk(m, 'outside', [1, 0, -34]);
    const gate = mk(m, 'gate', [1, 0, -25.2]);
    const seat = mk(m, 'achilles', [-3.0, 0, 8.3]);
    const wagon = mk(m, 'wagon', [3.6, 0, 5.5]);
    const bed = mk(m, 'wagonBed', [3.6, 0.86, 5.5]);
    const camp = ctx.world && ctx.world.set ? ctx.world.set('camp') : null;
    if (camp) camp.setGateOpen(false);
    p.pos.set(out[0], 0, out[2]);
    p.yaw = PI;
    p.pitch = 0;
    const guards = [npc('achaean', gate[0] - 1.9, gate[2] - 1.7, { team: 'neutral', facing: PI + 0.2, seed: 901 }), npc('achaean', gate[0] + 1.9, gate[2] - 1.7, { team: 'neutral', facing: PI - 0.2, seed: 904 })];
    const guide = npc('hermes', out[0] + 1.0, out[2] + 2.6, { team: 'neutral', name: 'Hermes', facing: 0 });
    // the camp asleep; Achilles by his fire, and the two who wait on him (24.472-476)
    for (const [i, q] of [[2.6, -14.2], [-1.6, -16.2], [4.2, -3.4], [4.6, 13.6]].entries()) lieDown(npc('achaean', q[0], q[1], { team: 'neutral', facing: i * 1.7, seed: 920 + i, variant: 'rower' }));
    const ach = npc('achilles', seat[0], seat[2], { team: 'neutral', name: 'Achilles', facing: PI / 2, variant: 'runner' });
    play(ach, 'sit', { loop: true });
    const friends = [npc('achaean', seat[0] + 0.2, seat[2] + 3.0, { team: 'neutral', name: 'Automedon', facing: PI * 0.7, seed: 931, variant: 'rower' }), npc('achaean', seat[0] - 0.1, seat[2] - 2.2, { team: 'neutral', name: 'Alcimus', facing: 0.9, seed: 936, variant: 'rower' })];
    yield 1.6;
    runTo(guide, gate[0], gate[2] - 3.4, false, 1.3);
    const asleep = say('guardsSleep');
    yield arrived(guide, [gate[0], 0, gate[2] - 3.4], 1.0, 5);
    ctx.events.emit('storyFx', { kind: 'divine', at: [guide.pos.x, 1.9, guide.pos.z] });
    for (const g of guards) lieDown(g);
    yield 1.4;
    if (camp) camp.setGateOpen(true);
    sound('play', 'creak', { volume: 1, prio: 5 });
    yield asleep;
    objective('Follow Hermes to the hut of Achilles', { marker: guide });
    yield* lead(guide, [[gate[0], 0, gate[2] + 2.6], [2.3, 0, -11], [1.6, 0, 2.4]]);
    yield () => distTo(guide) < 3.4;
    clearObjective();
    yield say('hermesGod');
    ctx.events.emit('storyFx', { kind: 'divine', at: [guide.pos.x, 1.6, guide.pos.z] });
    vanish(guide);
    objective('Go to Achilles', { marker: ach });
    yield reach(ach, 1.9);
    objective('Kneel and clasp his knees', { sub: 'Stand still', marker: ach });
    S.stats.stillBreaks = 0;
    yield* standStill(2, null, () => S.stats.stillBreaks++);
    clearObjective();
    p.moveLocked = true;
    p.kneeling = true;
    turnTo(ach, 0.9, 1.05);
    facePlayer(ach);
    for (const f of friends) facePlayer(f);
    yield say('priamKneels', 'priamKiss');
    play(ach, 'weep', { loop: true });
    yield say('bothWeep');
    // He takes him by the hand and raises him (24.515-516).
    play(ach, 'getup');
    p.kneeling = false;
    yield 1.2;
    facePlayer(ach);
    yield say('achillesPity', 'achillesJars');
    // Hector is washed, and laid on the wagon.
    curtain(1.0, 2.0, 1.6);
    yield 1.1;
    if (camp) camp.setWagon(true);
    const body = npc('hector', wagon[0], wagon[2] + 0.35, { team: 'neutral', name: 'Hector', facing: 0, variant: 'runner', fly: true, y: bed[1] });
    lieDown(body, 'die_back');
    const ida = npc('herald', wagon[0] - 1.5, wagon[2] + 2.9, { team: 'neutral', name: 'Idaeus' });
    ach.pos.set(wagon[0] - 1.5, 0, wagon[2] + 0.6);
    friends[0].pos.set(wagon[0] + 1.7, 0, wagon[2] + 0.9);
    friends[1].pos.set(wagon[0] + 1.7, 0, wagon[2] - 0.5);
    for (const a of [ach, ida, ...friends]) faceTo(a, wagon[0], wagon[2]);
    p.pos.set(wagon[0] - 3.9, 0, wagon[2] - 1.6);
    turnTo(body, 1);
    yield 1.5;
    yield say('hectorLifted', 'achillesPatroclus');
    p.moveLocked = false;
    objective('Go to your son', { marker: body, markerY: 0 });
    yield () => p.alive && distTo(body) <= 2.0;
    clearObjective();
    facePlayer(ach);
    yield say('priamDays', 'achillesTruce');
    complete();
  }

  /** Turns the hero's view to an actor over `s` seconds, and brings him to `near` m from him (if given). */
  function turnTo(a, s, near = 0) {
    const p = player();
    const end = S.t + s;
    let last = S.t;
    task(function* turn() {
      yield () => {
        const want = Math.atan2(p.pos.x - a.pos.x, p.pos.z - a.pos.z);
        const k = S.t >= end ? 1 : Math.min(1, (S.t - last) / Math.max(1e-3, end - last));
        last = S.t;
        p.yaw += angleDiff(p.yaw, want) * k;
        p.front = want; // a lock with no foe keeps it there
        const d = near ? distTo(a) : 0;
        if (d > near) {
          p.pos.x += ((a.pos.x - p.pos.x) / d) * (d - near) * k;
          p.pos.z += ((a.pos.z - p.pos.z) / d) * (d - near) * k;
        }
        return S.t >= end;
      };
    });
  }

  /** Freezes the hero (lying in wait). */
  function p0Lock(on) {
    const p = player();
    if (p) p.moveLocked = !!on;
  }

  /**
   * Waits until the hero has stood still, without a blow, for `s` seconds, or `or` returns true.
   * onBreak is called when he stirs after he had begun.
   */
  function* standStill(s, or = null, onBreak = null) {
    const p = player();
    let still = 0;
    let x = p.pos.x;
    let z = p.pos.z;
    while (still < s && !(or && or())) {
      yield 0.1;
      const stirred = Math.hypot(p.pos.x - x, p.pos.z - z) > 0.15 || S.stats.attacked;
      x = p.pos.x;
      z = p.pos.z;
      if (stirred && still > 0 && onBreak) onBreak();
      still = stirred ? 0 : still + 0.1;
    }
  }

  /** A plain prop (characters.js createProp) on the ground at (x, z) until remove() or the chapter's end. */
  function storyProp(name, x, z, yaw = 0) {
    const mesh = ctx.characters && ctx.characters.createProp ? ctx.characters.createProp(name) : null;
    if (mesh) {
      mesh.position.set(x, groundY(x, z), z);
      mesh.rotation.y = yaw;
      if (ctx.scene) ctx.scene.add(mesh);
    }
    const remove = () => {
      if (mesh && mesh.parent) mesh.parent.remove(mesh); // geometry and materials are shared
    };
    cleanups.push(remove);
    return { mesh, remove };
  }

  /**
   * Someone comes up to `to` beside the hero, inside the scene's bounds, and turns to him.
   * One held up on the way (a tree, a wall) is put there.
   */
  function* comeUp(a, to, run = true) {
    const b = ctx.world && ctx.world.bounds;
    if (b) {
      to[0] = clamp(to[0], b.minX, b.maxX);
      to[2] = clamp(to[2], b.minZ, b.maxZ);
    }
    runTo(a, to[0], to[2], run, run ? 1.6 : 1);
    yield arrived(a, to, 0.9, 3 + Math.hypot(a.pos.x - to[0], a.pos.z - to[2]) / 2);
    a.hasGoal = false;
    if (Math.hypot(a.pos.x - to[0], a.pos.z - to[2]) > 0.9) a.pos.set(to[0], groundY(to[0], to[2]), to[2]);
    facePlayer(a);
  }

  /** Holds someone's arms out before him, round what he carries (or lets them fall). */
  function armsOut(a, on) {
    if (a && a.visual && a.visual.anim) a.visual.anim.setGuard(on);
  }

  /**
   * A prop carried before someone's chest: `by` (an actor, or the player) holds it, and a change of
   * `by` hands it over. lift: metres it is raised. at: where it is (reused). remove() ends it.
   */
  function carriedProp(name, by) {
    const at = new THREE.Vector3();
    const prop = storyProp(name, by.pos.x, by.pos.z);
    const c = { by, lift: 0, at, remove: null };
    let gone = false;
    let t = S.t;
    let k = 1; // the first frame puts it in place
    let yaw = 0;
    const third = ctx.view === 'third';
    c.remove = () => {
      gone = true;
      prop.remove();
    };
    const step = () => {
      if (gone) return true;
      const me = c.by === player();
      const f = me ? c.by.yaw + PI : c.by.facing;
      // his own son he holds facing him: at arm's length before the eye in first person
      const out = me && !third ? 0.62 : 0.34;
      const up = (me ? (third ? 1.4 : 1.34) : 1.22) + c.lift;
      const x = c.by.pos.x + Math.sin(f) * out;
      const z = c.by.pos.z + Math.cos(f) * out;
      if (S.t > t) k = 1 - Math.exp(-7 * (S.t - t));
      t = S.t;
      const want = me ? f + PI : f;
      at.x += (x - at.x) * k;
      at.y += (groundY(x, z) + up - at.y) * k;
      at.z += (z - at.z) * k;
      yaw += angleDiff(yaw, want) * k;
      if (prop.mesh) {
        prop.mesh.position.copy(at);
        prop.mesh.rotation.y = yaw;
      }
      return false;
    };
    step();
    task(function* carry() {
      yield step;
    });
    return c;
  }

  /**
   * Farewell II (Book VII): on the plain at dusk Hector calls out the best of the Achaeans, and the lot
   * falls to Ajax. Six blows past the great shield, or nightfall, and the heralds part them; the gifts.
   */
  function* farewellAjax() {
    const mid = mk(S.markers, 'ring', [0.6, 0, -16]);
    const p = player();
    const BLOWS = 6;
    const DAYLIGHT = 90; // s of the duel before night falls
    S.bareHead = false;
    S.holding = false;
    if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false);
    loadout(S.chapter.loadout);
    // His back to Troy, his face to the ships.
    p.pos.set(mid[0], 0, mid[2] - 5);
    p.yaw = PI;
    p.front = PI;
    cleanups.push(() => {
      p.front = 0;
    });
    music('title');
    ambience('coastCalm');
    // Both armies sit down to watch (7.54-61).
    const ranks = [];
    const seat = (kind, x, z, facing) => {
      const a = npc(kind, x, z, { team: 'neutral', facing, seed: 700 + ranks.length });
      play(a, 'sit', { loop: true });
      ranks.push(a);
    };
    for (let i = 0; i < 6; i++) seat('achaean', mid[0] - 6.2 + i * 2.4, mid[2] + 15 + (i % 2) * 1.3, PI);
    for (let i = 0; i < 5; i++) seat('trojan', mid[0] - 5 + i * 2.5, mid[2] - 13 - (i % 2) * 1.3, 0);
    S.stats.ajaxHits = 0;
    yield 1.4;
    yield* respite();
    const ajax = enemy('ajax', mid[0], mid[2] + 12, { name: 'Ajax', stats: 'ajaxBoss', facing: PI });
    stand(ajax);
    ajax.protected = true; // neither dies this day
    setMarker(ajax);
    yield say('hectorChallenge');
    runTo(ajax, mid[0], mid[2] + 2, false, 1.1);
    yield say('ajaxLot');
    ajax.hasGoal = false;
    facePlayer(ajax);
    ambience('coastBattle');
    music('battle');
    rouse(ajax);
    ajax.nextAttackAt = ajax.chargeAt = (ctx.time.gnow || 0) + 3; // time to read what to do
    say('ajaxDares', 'hectorKnows');
    // A telling blow: a cut, a thrust or a spear that gets past the shield. The bash only opens the way.
    const night = S.t + DAYLIGHT;
    let over = false;
    let hitAt = -9;
    let shoveAt = Infinity;
    on('hit', (e) => {
      if (!e || e.target !== ajax || !e.byPlayer || e.guarded || !(e.damage > 0)) return;
      if (e.kind === 'bash' || e.kind === 'bleed' || e.stun) return; // a wound that bleeds on is no new blow
      if (S.t - hitAt < 0.7 || S.stats.ajaxHits >= BLOWS || S.t >= night) return; // one blow of a sweep
      hitAt = S.t;
      S.stats.ajaxHits++;
      ajax.hp = ajax.maxHp * (1 - S.stats.ajaxHits / (BLOWS + 1)); // the boss bar counts the blows
      progress([S.stats.ajaxHits, BLOWS]);
      shoveAt = S.t + 0.4;
    });
    // After each blow he shoves Hector off with the great shield and comes on at a run behind his spear
    // (stats.charge): block it or meet it, and win past the shield again.
    task(function* shoves() {
      while (!over) {
        yield () => over || S.t >= shoveAt;
        shoveAt = Infinity;
        if (over || distTo(ajax) > 3.4) continue;
        p.push(p.pos.x - ajax.pos.x, p.pos.z - ajax.pos.z, Math.max(2, 5.6 - distTo(ajax)));
        ajax.chargeAt = 0;
        ajax.nextAttackAt = 0;
        sound('play', 'bash', { volume: 0.9 });
      }
    });
    const how = 'Bash his shield aside, or cut from overhead';
    objective(`Land ${BLOWS} blows on Ajax`, { sub: how, progress: [0, BLOWS], marker: ajax });
    yield () => S.stats.ajaxHits >= BLOWS || S.t >= night - 25;
    if (S.stats.ajaxHits < BLOWS) {
      progress([S.stats.ajaxHits, BLOWS], `Night is falling. ${how}`);
      yield () => S.stats.ajaxHits >= BLOWS || S.t >= night;
    }
    // Night falls, and the heralds hold their staffs between the two (7.273-282).
    over = true;
    stand(ajax);
    hush();
    clearObjective();
    if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.35, 0.8);
    p.moveLocked = true;
    curtain(0.8, 1.4, 1.4);
    yield 1.0;
    if (ctx.world && ctx.world.setTimeOfDay) ctx.world.setTimeOfDay('moonlit');
    music('title');
    ambience('coastCalm');
    p.pos.set(mid[0], 0, mid[2] - 2.6);
    p.yaw = PI;
    p.pitch = 0;
    ajax.pos.set(mid[0], 0, mid[2] + 2.4);
    facePlayer(ajax);
    const ida = npc('herald', mid[0] + 1.5, mid[2] - 0.1, { team: 'neutral', name: 'Idaeus' });
    const tal = npc('herald', mid[0] - 1.5, mid[2] + 0.5, { team: 'neutral', name: 'Talthybius', variant: 'achaean' });
    facePlayer(ida);
    faceTo(tal, mid[0], mid[2] + 2.4);
    yield 1.6;
    yield say('idaeusNight', 'ajaxYields', 'hectorGifts');
    p.moveLocked = false;
    objective('Give Ajax your sword', { sub: 'Go to him', marker: ajax });
    yield reach(ajax, 2.1);
    clearObjective();
    loadout({ sword: false, shield: true, spears: 1, bow: false, arrows: 0, weapon: 'spear' });
    sound('play', 'draw', { volume: 0.7 });
    for (const a of ranks) play(a, 'cheer');
    yield say('giftsGiven');
    complete();
  }

  /** A foe made an onlooker: nobody fights him, and he stands until rouse(). */
  function stand(a) {
    a.role = 'npc';
    a.team = 'neutral';
    a.state = 'idle';
    a.hasGoal = false;
  }

  /** An onlooker (stand) joins the fight. A man still reeling from a blow comes out of it first. */
  function rouse(a) {
    if (!a || !a.alive) return;
    a.role = 'melee';
    a.team = 'persian';
    a.hasGoal = false;
    a.hasFace = false;
    a.speedMul = 1;
    if (a.state !== 'stagger' && a.state !== 'knockdown') a.state = 'advance';
  }

  /** The two armies on either side of the ground (3.76-120): { greeks, aga, trojans }. */
  function duelRanks() {
    const mid = mk(S.markers, 'ring', [0.6, 0, -16]);
    const lineZ = mid[2] + 14.5;
    const greeks = [];
    const ally = (x, z, kind, name = '') => {
      const a = ai().spawnAlly(x, { kind, name, walkIn: false });
      if (!a) return null;
      a.pos.set(x, 0, z);
      a.homeX = x;
      a.homeZ = z;
      greeks.push(a);
      return a;
    };
    for (const x of [-6, -4.3, 3.9, 5.5, 7.1]) ally(x, lineZ + Math.abs(x % 1), 'achaean');
    // Agamemnon by the lane; he outlives the day (Athena's arrow finds only his brother)
    const aga = ally(-1.9, lineZ - 0.8, 'agamemnon', 'Agamemnon');
    if (aga) aga.protected = true;
    const trojans = [];
    for (let i = 0; i < 7; i++) {
      const t = enemy('trojan', mid[0] - 5.4 + i * 1.8, mid[2] - 10 - (i % 2) * 1.5, { facing: 0 });
      stand(t);
      trojans.push(t);
    }
    return { greeks, aga, trojans, hector: null };
  }

  /**
   * Menelaus drags Paris by the crest toward the Achaeans (3.369-372): the player goes backward to
   * toZ with the man held before him, and is held in place until the line ends.
   */
  function* dragParis(paris, toZ) {
    const p = player();
    p.moveLocked = true;
    stand(paris);
    play(paris, 'weep', { loop: true });
    hush();
    const line = say('crestDrag');
    const t0 = S.t;
    const from = { x: p.pos.x, z: p.pos.z, yaw: p.yaw, pitch: p.pitch || 0, px: paris.pos.x, pz: paris.pos.z };
    const turn = angleDiff(p.yaw, 0);
    const goZ = clamp(toZ, from.z + 1, from.z + 5);
    yield () => {
      const t = S.t - t0;
      // half a second to swing him round in front, then four heaves back
      const k = clamp(t / 0.5, 0, 1);
      const h = clamp((t - 0.5) / 6.5, 0, 1);
      const heave = h - Math.sin(h * 8 * PI) / (8 * PI);
      p.yaw = from.yaw + turn * k;
      p.pitch = from.pitch + (-0.3 - from.pitch) * k; // he is on his knees
      p.pos.z = from.z + (goZ - from.z) * heave;
      // a little to the right, clear of the hero's own body in third person
      paris.pos.x = from.px + (p.pos.x + 0.5 - from.px) * k;
      paris.pos.z = from.pz + (from.z - 1.5 - from.pz) * k + (p.pos.z - from.z);
      paris.facing = 0;
      return h >= 1;
    };
    yield line;
  }

  /** The light Diomedes sees on a god once the mist is off his eyes (5.127-128). */
  const GOD_LIGHT = Object.freeze({ athena: 0xffe2a0, aphrodite: 0xffb4cc, ares: 0xff4a2c });
  const marks = [];
  /**
   * Marks an actor as a god: a halo over the head and a shaft of light about the body, in `color`.
   * It follows him until he is gone, or the chapter ends.
   */
  function godMark(a, color) {
    if (!a || !ctx.scene) return;
    const group = new THREE.Group();
    group.name = 'godMark';
    const mat = new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.85, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false });
    // the light rises from the ground and thins to nothing at the shoulders (vertex colours: bright below, black above)
    const glow = new THREE.MeshBasicMaterial({ color, vertexColors: true, transparent: true, opacity: 0.3, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false });
    const h = a.height || 1.8;
    const halo = new THREE.Mesh(new THREE.TorusGeometry(0.21, 0.015, 6, 28).rotateX(PI / 2), mat);
    halo.position.y = h + 0.22;
    const geo = new THREE.CylinderGeometry(0.46, 0.6, h * 0.8, 16, 1, true);
    const pos = geo.attributes.position;
    const col = new Float32Array(pos.count * 3);
    for (let i = 0; i < pos.count; i++) col.fill(pos.getY(i) < 0 ? 1 : 0, i * 3, i * 3 + 3);
    geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
    const shaft = new THREE.Mesh(geo, glow);
    shaft.position.y = h * 0.4;
    const ring = new THREE.Mesh(new THREE.RingGeometry(0.62, 0.74, 32).rotateX(-PI / 2), mat);
    ring.position.y = 0.05;
    group.add(halo, shaft, ring);
    ctx.scene.add(group);
    marks.push({ a, group, halo, glow });
  }
  function dropMark(i) {
    const m = marks[i];
    marks.splice(i, 1);
    if (m.group.parent) m.group.parent.remove(m.group);
    m.group.traverse((o) => {
      if (o.geometry) o.geometry.dispose();
    });
    m.halo.material.dispose();
    m.glow.dispose();
  }
  function updateMarks() {
    for (let i = marks.length - 1; i >= 0; i--) {
      const m = marks[i];
      if (!m.a.alive || S.state === 'idle') {
        dropMark(i);
        continue;
      }
      const t = ctx.time.now || 0;
      m.group.position.set(m.a.pos.x, m.a.pos.y || 0, m.a.pos.z);
      m.halo.rotation.y = t * 0.8;
      m.glow.opacity = 0.26 + 0.08 * Math.sin(t * 2.6);
    }
  }

  /**
   * A dark cloud gathers about (x, z), hides whoever stands there, and goes up into the sky
   * (Apollo with Aeneas, 5.344-345; Ares, 5.864-867). Opaque after DARK_CLOUD s.
   */
  const DARK_CLOUD = 0.7;
  function darkCloud(x, z, r = 1.15) {
    ctx.events.emit('storyFx', { kind: 'cloud', at: [x, 1.2, z] });
    if (!ctx.scene) return;
    const gy = groundY(x, z);
    const mat = new THREE.MeshBasicMaterial({ color: 0x241f2b, transparent: true, opacity: 0, depthWrite: false, fog: false });
    const geo = new THREE.SphereGeometry(1, 12, 9);
    const cloud = new THREE.Group();
    cloud.name = 'darkCloud';
    for (let i = 0; i < 6; i++) {
      const puff = new THREE.Mesh(geo, mat);
      const a = i * 2.4;
      puff.position.set(Math.sin(a) * r * 0.32, 0.55 + i * 0.5, Math.cos(a) * r * 0.32);
      puff.scale.set(r * (1 - 0.06 * i), r * 0.7, r * (1 - 0.06 * i));
      cloud.add(puff);
    }
    cloud.position.set(x, gy, z);
    ctx.scene.add(cloud);
    let gone = false;
    const drop = () => {
      if (gone) return;
      gone = true;
      if (cloud.parent) cloud.parent.remove(cloud);
      geo.dispose();
      mat.dispose();
    };
    cleanups.push(drop);
    task(function* rise() {
      for (let t = 0; t < DARK_CLOUD && !gone; t += 0.03) {
        mat.opacity = 0.62 * (t / DARK_CLOUD);
        yield 0.03;
      }
      yield 0.5;
      for (let t = 0; t < 2.6 && !gone; t += 0.03) {
        const k = t / 2.6;
        cloud.position.y = gy + 15 * k * k;
        cloud.scale.setScalar(1 + 0.7 * k);
        mat.opacity = 0.62 * (1 - k);
        yield 0.03;
      }
      drop();
    });
  }

  /**
   * The haze on the plain before Athena takes the mist from his eyes: the scene's fog thickened.
   * Returns lift(): it clears over a second and a half. The scene's own fog comes back when the
   * chapter is left.
   */
  function battleMist() {
    const fog = ctx.scene && ctx.scene.fog;
    if (!fog || !(fog.density > 0)) return () => {};
    const clear = fog.density;
    const thick = Math.max(clear * 12, 0.012);
    let on = true;
    fog.density = thick;
    cleanups.push(() => {
      if (on) fog.density = clear;
      on = false;
    });
    task(function* hold() {
      // the time of day is set as the scene comes up: keep the haze over it
      for (let t = 0; t < 2 && on && S.state === 'playing'; t += 0.25) {
        fog.density = thick;
        yield 0.25;
      }
    });
    return () => {
      if (!on) return;
      task(function* clearing() {
        for (let t = 0; t < 1.5 && on; t += 0.05) {
          fog.density = thick + (clear - thick) * (t / 1.5);
          yield 0.05;
        }
        if (on) fog.density = clear;
        on = false;
      });
    };
  }

  /** The Achaeans at Diomedes' back: { men, advance(z) }, a line that follows him up the plain or gives ground. */
  function diomedesMen(z) {
    const men = [];
    for (const x of [-4.6, -2.4, 3.2, 5.4]) {
      const a = ai().spawnAlly(x, { kind: 'achaean', name: '', walkIn: false });
      if (!a) continue;
      a.pos.set(x, 0, z + Math.abs(x) * 0.3);
      a.homeX = x;
      a.homeZ = z;
      men.push(a);
    }
    return {
      men,
      advance(toZ) {
        for (const a of men) if (a.alive) a.homeZ = toZ;
      },
    };
  }

  /**
   * His wounds (5.855-861) and the blows through an opening to each; s between two blows of a flurry;
   * s he is on his guard after a blow that passed it unaided (the overhead cut, the hard thrust, a
   * thrown spear: only one while he reels wounds him then); s he roars after a wound; m Diomedes gives ground.
   */
  const ARES = Object.freeze({ wounds: 3, blows: 4, gap: 0.5, guard: 1.6, reel: 2.4, back: 20 });
  /** How to open Ares, with the overhead cut named for the control in use. */
  function aresHow() {
    const pad = typeof document !== 'undefined' && document.documentElement.classList.contains('pad-active');
    const c = ctx.settings && ctx.settings.control;
    const how = pad ? 'right stick down and X' : c === 'motion' ? 'swing down' : c === 'buttons' ? 'the chop button' : 'swipe down';
    return `Block late or bash him: he reels, then strike. Or cut from overhead (${how})`;
  }
  // He fights harder after each wound: quicker blows, and more of them that no shield stops.
  const ARES_FURY = [null, { interval: [2.0, 2.8] }, { interval: [1.6, 2.3], unblockableEvery: 3 }];

  /**
   * Diomedes II: Ares beside Hector (5.590-606) and the retreat with his face to the foe; Athena at
   * his side, then unseen under the cap of Hades (5.825-845); the god wounded three times, and gone up in a dark cloud (5.846-867).
   * Ares is wounded only through an opening (actor.woundGate, ai.js woundOpens), ARES.blows of them
   * to a wound: any blow while he reels from a perfect block or a bash, or one that passes a guard
   * unaided, after which he is on his guard against the like for ARES.guard s. men: the Achaean line (diomedesMen), or null on a resume.
   */
  function* diomedesAres(men0) {
    const mid = mk(S.markers, 'ring', [0.6, 0, -16]);
    const p = player();
    const gnow = () => ctx.time.gnow || 0;
    loadout(S.chapter.loadout); // his spears again
    const b = ctx.world && ctx.world.bounds;
    const backZ = Math.min(p.pos.z + ARES.back, b ? b.maxZ - 3 : mid[2] + 34);
    const back = [mid[0], 0, backZ]; // down the middle of the plain, where the ground is clear
    const men = men0 || diomedesMen(backZ + 2);
    men.advance(backZ + 2);
    const z0 = Math.max(p.pos.z - 16, (b ? b.minZ : -60) + 6); // inside the plain, even from its far end
    const ares = enemy('ares', p.pos.x, z0, { name: 'Ares' });
    ares.protected = true;
    ares.woundGate = 2; // no man wounds him without a god's help
    ares.speedMul = 0.5;
    godMark(ares, GOD_LIGHT.ares);
    const hec = npc('hector', p.pos.x - 3, z0 - 3, { team: 'neutral', name: 'Hector' });
    const trojans = band('trojan', 4, p.pos.x + 1, z0 + 3, 3.5);
    S.stats.backTurned = 0;
    S.stats.aresParries = 0;
    hush();
    say('aresComes', 'dioGiveGround');
    const FACE = 'Back away to your own line. Keep your face to the foe';
    objective('Give ground, facing them', { sub: FACE, marker: back });
    // He who shows a god his back is run down: the facing is watched while he moves.
    let fallen = false;
    task(function* facing() {
      let turned = 0;
      let warned = false;
      let x = p.pos.x;
      let z = p.pos.z;
      while (!fallen && S.state === 'playing') {
        yield 0.1;
        const moved = Math.hypot(p.pos.x - x, p.pos.z - z) > 0.08;
        x = p.pos.x;
        z = p.pos.z;
        const dx = ares.pos.x - x;
        const dz = ares.pos.z - z;
        const d = Math.hypot(dx, dz) || 1;
        const toward = (-Math.sin(p.yaw) * dx - Math.cos(p.yaw) * dz) / d; // 1 facing him, -1 his back to him
        turned = moved && toward < -0.2 ? turned + 0.1 : Math.max(0, turned - 0.1);
        const warn = turned > 0.6;
        if (warn) S.stats.backTurned = 1;
        if (warn !== warned && !fallen) {
          warned = warn;
          ares.speedMul = warn ? 1.5 : 0.5;
          progress(null, warn ? 'Do not turn your back on a god!' : FACE);
        }
      }
    });
    // His own line is a line, not a spot: anywhere across the plain at that depth will do (a thumb
    // pulling the stick back seldom pulls it straight).
    yield () => p.pos.z >= backZ - 1.5;
    fallen = true;
    // The Achaeans rally about him, and the Trojans hang back (5.784-792); Athena comes to his side.
    clearObjective();
    hush();
    stand(ares);
    ares.team = 'persian'; // still a threat to the HUD while she speaks
    ares.speedMul = 1;
    facePlayer(ares);
    for (const t of trojans) {
      if (!t.alive) continue;
      stand(t);
      runTo(t, t.pos.x, -90, true, 1.5);
    }
    runTo(hec, hec.pos.x, -90, true, 1.4);
    task(function* gone() {
      yield 6;
      for (const t of trojans) vanish(t);
      vanish(hec);
    });
    for (const a of men.men) if (a.alive) play(a, 'cheer');
    const ath = npc('athena', p.pos.x - 1.4, p.pos.z - 0.8, { team: 'neutral', name: 'Athena' });
    facePlayer(ath);
    godMark(ath, GOD_LIGHT.athena);
    ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
    if (p.heal) p.heal(p.maxHp); // she puts strength in his knees again (5.122)
    yield say('athenaReins');
    // She puts on the cap of Hades, so that Ares shall not see her (5.844-845): nor does he.
    ctx.events.emit('storyFx', { kind: 'divine', at: [ath.pos.x, 1.6, ath.pos.z] });
    vanish(ath);
    // The fight. A blow that finds an opening counts (one of a flurry each ARES.gap s); the boss
    // bar is the count, ARES.blows to a wound.
    const total = ARES.wounds * ARES.blows;
    let blows = 0;
    let wounds = 0;
    let over = false;
    let hitAt = -9;
    let turnedAt = -9;
    let parryAt = -9;
    let cued = false;
    let reels = false; // as of the last frame: a blow's own stagger does not make it a blow on a reeling god
    let guardUntil = 0;
    const hpNow = () => Math.max(1, ares.maxHp * (1 - blows / total));
    on('block', (e) => {
      if (e && e.by === 'player' && e.perfect && e.attacker === ares) parryAt = S.t;
    });
    on('hit', (e) => {
      if (over || !e || e.target !== ares) return;
      const blow = e.byPlayer && e.kind !== 'bleed' && e.kind !== 'bash' && e.kind !== 'parry' && !e.stun;
      if (blow && (e.guarded || !(e.damage > 0))) turnedAt = ares.woundGate !== 2 ? S.t : turnedAt;
      else if (blow && S.t - hitAt >= ARES.gap && blows < (wounds + 1) * ARES.blows) {
        hitAt = S.t;
        blows++;
        if (S.t - parryAt < 1.8) S.stats.aresParries++; // while he still reels from it
        if (!reels && ares.woundGate === 1) {
          // it passed his guard unaided: he will not be caught so twice running
          ares.woundGate = 3;
          guardUntil = S.t + ARES.guard;
        }
      }
      ares.hp = hpNow();
    });
    rouse(ares);
    ares.boss = true;
    ares.bossPhases = [2 / 3, 1 / 3]; // the boss bar's marks: the wounds
    ares.woundGate = 1;
    ares.nextAttackAt = ares.chargeAt = gnow() + 2.5; // time to read what to do
    say('athenaCap');
    const ARES_HOW = aresHow();
    objective('Wound Ares', { sub: ARES_HOW, progress: [0, ARES.wounds], marker: ares });
    let sub = ARES_HOW;
    let waryUntil = -1; // the 'he guards against that' line stays up this long, so the two hints do not alternate
    const tell = (text) => {
      if (text === sub) return;
      sub = text;
      progress([wounds, ARES.wounds], text);
    };
    while (wounds < ARES.wounds) {
      const need = (wounds + 1) * ARES.blows;
      yield () => {
        reels = ares.state === 'stagger' || ares.state === 'knockdown';
        if (ares.woundGate === 3 && S.t >= guardUntil) ares.woundGate = 1;
        if (ares.woundGate === 3) waryUntil = S.t + 2.5;
        tell(reels ? 'He reels: strike now!' : S.t < waryUntil ? 'He guards against that now. Block late or bash him' : S.t - turnedAt < 2.5 ? 'Turned aside! Block late or bash him first' : ARES_HOW);
        // Athena's word at his first opening, once nothing else is being said (a bark behind a line goes stale)
        if (reels && !cued && blows < need - 1 && voiceBusy <= VOICE_GAP && !voiceQ.length) {
          cued = true;
          bark('athenaStrike');
        }
        return blows >= need;
      };
      wounds++;
      progress([wounds, ARES.wounds]);
      ctx.events.emit('storyFx', { kind: 'bellow', at: [ares.pos.x, 1.4, ares.pos.z] });
      if (wounds >= ARES.wounds) break;
      // He roars, and the blast of it throws the hero back; then he comes on harder.
      ares.woundGate = 2;
      ares.nextAttackAt = gnow() + ARES.reel + 0.4;
      ares.chargeAt = gnow() + ARES.reel;
      const d = distTo(ares);
      if (d < 6 && p.push) p.push(p.pos.x - ares.pos.x || 0.01, p.pos.z - ares.pos.z, clamp(6.5 - d, 2, 4.5));
      tell('He roars like ten thousand men. Stand fast');
      yield ARES.reel;
      ares.woundGate = 1;
      ares.stats = { ...ares.stats, ...ARES_FURY[wounds] };
      ares.speedMul = 1 + 0.12 * wounds;
    }
    // The third wound (5.855-863): he goes up into the sky in a dark cloud (5.864-867).
    over = true;
    hush();
    clearObjective();
    stand(ares);
    ares.scripted = true;
    if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.3, 1.6);
    const told = say('aresWound');
    play(ares, 'stagger');
    yield 1.6;
    darkCloud(ares.pos.x, ares.pos.z, 1.5);
    yield DARK_CLOUD;
    vanish(ares);
    yield 2.4; // the cloud goes up
    for (const a of men.men) if (a.alive) play(a, 'cheer');
    yield told;
    yield say('aresRises');
    complete();
  }

  /** The Duel II: Pandarus' arrow breaks the truce (4.86-140); the battle after it. */
  function* duelTruce(host) {
    const mid = mk(S.markers, 'ring', [0.6, 0, -16]);
    const p = player();
    // his men hand him his arms again
    loadout({ sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' });
    music('title');
    const pan = npc('trojanArcher', mid[0] - 0.6, mid[2] - 4.5, { team: 'neutral', name: 'Pandarus', facing: 0 });
    facePlayer(pan);
    setMarker(pan);
    yield say('pandarusTempted');
    // The arrow: held in place while it flies, he is hurt but never killed by it.
    p.moveLocked = true;
    facePlayer(pan);
    play(pan, 'shoot', { duration: 1.6 });
    yield 0.96;
    if (ctx.fx && ctx.fx.slowMo) ctx.fx.slowMo(0.25, 1.8);
    const shot = ctx.combat && ctx.combat.shootArrow ? ctx.combat.shootArrow(pan, 'player') : null;
    if (shot) shot.damage = 0; // arrowWound() does the harm
    const t0 = S.t;
    yield () => !shot || !shot.alive || S.t - t0 > 1.5;
    setMarker(null);
    arrowWound(pan);
    p.moveLocked = false;
    runTo(pan, pan.pos.x + 2, -80, true, 1.6);
    if (host.hector) runTo(host.hector, host.hector.pos.x, -80, true, 1.4);
    ambience('coastBattle');
    // the second rank draws off to come on again
    const first = host.trojans.slice(0, 4);
    const second = host.trojans.slice(4);
    second.forEach((t, i) => runTo(t, mid[0] - 3 + i * 3, mid[2] - 30, true));
    yield say('athenaFly');
    vanish(pan);
    vanish(host.hector);
    yield* respite();
    music('battle');
    // Agamemnon and the men beside him come up to fight at his side.
    host.greeks.forEach((g, i) => {
      if (Math.abs(g.homeX) < 4.5) g.homeZ = mid[2] + 6 + (i % 2);
    });
    say('menelausCourage', 'agamemnonLiars');
    for (const t of first) rouse(t);
    objective('Drive back the oath-breakers');
    yield allDead(first);
    bark(cry());
    // Scamandrius the hunter, whom Menelaus killed (5.49-58), with the second rank and two archers
    const lord = enemy('trojanLord', mid[0], mid[2] - 22, { name: 'Scamandrius' });
    const bows = [enemy('trojanArcher', mid[0] - 3, mid[2] - 30), enemy('trojanArcher', mid[0] + 3, mid[2] - 30)];
    for (const t of second) rouse(t);
    objective('Kill Scamandrius, who leads them on', { marker: lord });
    yield allDead([lord]);
    objective('Drive back the oath-breakers');
    setMarker(null);
    yield allDead(second);
    for (const b of bows) {
      if (!b.alive) continue;
      objective('Kill their archers', { marker: b });
      yield allDead([b]);
    }
    clearObjective();
    yield say('duelEnd');
    complete();
  }

  /**
   * Pandarus' arrow (4.134-140): three tenths of his health (half that on Story, no more on Legend),
   * never the last of it. It cannot be turned, so it does not count as health lost (the Untouched medal).
   */
  function arrowWound(from) {
    const p = player();
    if (!p.alive || !p.damage) return;
    const lost = S.hpLost;
    const mul = Math.max(1, difficultyTakenMul(ctx.settings && ctx.settings.difficulty)); // damage() applies it again
    p.damage(Math.min(p.maxHp * 0.3, p.hp * 0.6) / mul, { from, kind: 'arrow' });
    S.hpLost = lost;
  }

  /** The Night Raid II: the Thracian camp, the sleepers, Rhesus and his horses (10.469-514). */
  function* dolonCamp(dio) {
    const m = S.markers;
    const camp = mk(m, 'thracians', [0.6, 0, -38]);
    const beds = mkList(m, 'sleepers', [[-2.4, 0, -43], [0, 0, -43], [2.4, 0, -43], [-2.4, 0, -47], [0, 0, -47], [2.4, 0, -47]]);
    const rhesusAt = mk(m, 'rhesus', [0.6, 0, -56]);
    const horsesAt = mk(m, 'horses', [2.8, 0, -55.9]);
    // To the Thracian camp at the end of the line.
    objective('Find the Thracians\' camp', { marker: camp });
    const sleepers = beds.map((b, i) => {
      const a = npc('thracian', b[0], b[2], { team: 'neutral', facing: ctx.rng.next() * 2 * PI, seed: 900 + i });
      lieDown(a);
      return a;
    });
    const rhesus = npc('rhesus', rhesusAt[0], rhesusAt[2], { team: 'neutral', name: 'Rhesus', facing: 0.4 });
    lieDown(rhesus);
    sleepers.push(rhesus);
    S.stats.rhesusAsleep = 0;
    yield reach(camp, 4);
    clearObjective();
    yield say('thraciansAsleep', 'strikeSleepers');
    let killed = 0;
    const total = sleepers.length;
    objective('Kill the sleeping Thracians', { progress: [0, total] });
    // Diomedes kills too, "like a lion among unshepherded flocks" (10.485-488).
    task(function* dioKills() {
      while (S.state === 'playing' && killed < total) {
        yield 4.5;
        const near = sleepers.find((s) => s.alive && s.scripted && Math.hypot(s.pos.x - dio.pos.x, s.pos.z - dio.pos.z) < 7 && distTo(s) > 2.5);
        if (!near || !dio.alive) continue;
        runTo(dio, near.pos.x + 0.6, near.pos.z + 0.6, true);
        yield arrived(dio, [near.pos.x + 0.6, 0, near.pos.z + 0.6], 1.2);
        if (!near.alive || !near.scripted) continue;
        play(dio, 'thrust');
        yield 0.5;
        if (near === rhesus) S.stats.rhesusAsleep = 1;
        slay(near);
        killed++;
        progress([killed, total]);
        dio.follow = player();
      }
    });
    let woke = false;
    while (killed < total) {
      const next = sleepers.find((s) => s.alive && s.scripted);
      if (!next) break;
      setMarker(next, 0);
      yield 0.05;
      for (const s of sleepers) {
        if (!s.alive || !s.scripted) continue;
        if (distTo(s) < 2.0 && S.stats.attacked) {
          slay(s);
          killed++;
          progress([killed, total]);
          if (s === rhesus) {
            S.stats.rhesusAsleep = 1;
            yield say('rhesus');
          }
        }
      }
      // Apollo rouses Hippocoon (10.515-522): the rest wake and take up their arms.
      if (!woke && killed >= 4) {
        woke = true;
        yield say('thraciansWake');
        const left = sleepers.filter((s) => s.alive && s.scripted);
        for (const s of left) {
          const foe = enemy(s === rhesus ? 'rhesus' : 'thracian', s.pos.x, s.pos.z, { name: s === rhesus ? 'Rhesus' : '' });
          foe.facing = s.facing;
          vanish(s);
        }
        const extra = band('thracian', 2, camp[0], camp[2] - 14, 2.5);
        setMarker(null);
        objective('The Thracians wake: fight!');
        yield () => hostilesAlive() === 0;
        killed = total;
        yield* respite();
      }
    }
    clearObjective();
    yield say('horses');
    objective('Take the white horses of Rhesus', { marker: horsesAt });
    yield reach(horsesAt, 2.4);
    clearObjective();
    yield say('horsesTaken');
    complete();
  }

  /** They close round Odysseus like hounds round a boar: n foes on a circle of radius r, from every side. */
  function ringBand(n, r, kind = 'trojan') {
    const ring = mk(S.markers, 'ring', [0.6, 0, -16]);
    const out = [];
    for (let i = 0; i < n; i++) {
      const a = (i / n) * 2 * PI + ctx.rng.next() * 0.4;
      out.push(enemy(kind, ring[0] + Math.sin(a) * r, ring[2] - Math.cos(a) * r, { delay: i * 0.3 }));
    }
    return out;
  }

  /** Odysseus Alone II: the second band, Socus, the three calls, Ajax and Menelaus (11.426-488). */
  function* aloneAjax() {
    const m = S.markers;
    const ring = mk(m, 'ring', [0.6, 0, -16]);
    const allyAt = mk(m, 'allies', [0.6, 0, 18]);
    bark('endure');
    // a javelin man throws from 8-12 m (trojanSkirmisher, role 'archer'): the ring need not wait on him
    let wave = [...ringBand(5, 12), enemy('trojanSkirmisher', ring[0] - 4, ring[2] - 16)];
    yield allDead(wave.filter((a) => a.role !== 'archer'));
    // Socus, son of Hippasus (11.426-458).
    const socusA = enemy('trojanLord', ring[0] + 1, ring[2] - 12, { name: 'Socus' });
    const charops = enemy('trojan', ring[0] - 2, ring[2] - 11, { name: 'Charops' });
    yield say('socus');
    yield 3.5;
    if (socusA.alive && player().alive) {
      // The spear through the round shield: Athena turns it from the vitals.
      const p = player();
      if (p.damage) p.damage(14, { from: socusA, kind: 'thrust' });
      yield say('socusWound');
    }
    yield allDead([socusA, charops]);
    yield say('socusDead');
    yield* respite(); // skipped while the archer of the second band still shoots
    // Wounded, he calls three times (11.461-463), and gives ground while they swarm.
    bark('aloneCall');
    objective('Hold until help comes');
    wave = ringBand(6, 13);
    const helpAt = S.t + 26;
    task(function* more() {
      while (S.state === 'playing' && S.t < helpAt) {
        yield 7;
        if (hostilesAlive() < 4 && S.t < helpAt - 4) ringBand(2, 12);
      }
    });
    yield say('menelausHears');
    yield () => S.t >= helpAt;
    // Ajax with his tower shield, and Menelaus.
    const ajax = ai().spawnAlly(allyAt[0] - 1.2, { kind: 'ajax', name: 'Ajax', walkIn: true });
    const men = ai().spawnAlly(allyAt[0] + 1.2, { kind: 'menelaus', name: 'Menelaus', walkIn: true });
    for (const a of [ajax, men]) {
      if (!a) continue;
      a.pos.set(a.pos.x, 0, ring[2] + 9);
      a.homeZ = ring[2] + 2;
    }
    yield say('ajaxCome');
    yield 2.5;
    rout(-100, 6);
    clearObjective();
    yield say('aloneEnd');
    complete();
  }

  /** The Trench II: Patroclus brought out of the arrows and carried to the huts (18.231-238). */
  function* trenchCarry(body, guards) {
    const m = S.markers;
    const bodyAt = mk(m, 'body', [-3.6, 0, -22.6]);
    const bier = mk(m, 'bier', [-1.6, 0, 2.5]);
    yield say('carryPatroclus');
    objective('Bring Patroclus out of the arrows', { marker: body });
    yield reach(bodyAt, 2.2);
    clearObjective();
    // The men lift him onto the bier and carry him to the huts.
    curtain(0.8, 1.2, 1.2);
    yield 0.9;
    body.pos.set(bier[0], 0, bier[2]);
    for (let i = 0; i < guards.length; i++) {
      guards[i].pos.set(bier[0] + (i - 1) * 1.2, 0, bier[2] + 1.4);
      facePlayer(guards[i]);
      play(guards[i], 'weep', { loop: true });
    }
    player().pos.set(bier[0] + 2.2, 0, bier[2] - 0.4);
    player().yaw = Math.atan2(player().pos.x - bier[0], player().pos.z - bier[2]);
    yield 1.4;
    yield say('achillesWeeps');
    complete();
  }

  /** The River II: the god rises, the surges, the high ground, Hephaestus' fire (21.211-384). */
  function* riverFlood() {
    const m = S.markers;
    const riv = ctx.world.set && ctx.world.set('river');
    const far = mk(m, 'farBank', [-1, 0, -21]);
    const high = mk(m, 'highGround', [-2, 0, -29]);
    // The river rises against him, and his wrath with it.
    S.stats.surgeHits = 0;
    escalate();
    yield* respite();
    yield say('scamanderSpeaks', 'achillesDefies');
    yield say('riverRises');
    // the water heaps up
    for (let f = 0; f <= 1; f += 0.05) {
      if (riv && riv.setFlood) riv.setFlood(f);
      yield 0.06;
    }
    objective('Win the high ground beyond the river', { marker: far });
    const d = ctx.settings && ctx.settings.difficulty;
    const gap = d === 'story' ? 2.1 : d === 'legend' ? 1.0 : 1.4;
    let stage = 0;
    task(function* surges() {
      while (S.state === 'playing' && stage < 2) {
        const p = player();
        // most come where he is going to be, some round about
        const lead = 1.6;
        const tx = p.pos.x + (ctx.rng.next() - 0.5) * 3.4;
        const tz = p.pos.z - lead * (ctx.rng.next() * 0.8) + (ctx.rng.next() - 0.5) * 2.4;
        surge(tx, tz, 1.15 + ctx.rng.next() * 0.4);
        yield gap * (0.7 + ctx.rng.next() * 0.6);
      }
    });
    yield reach(far, 3);
    objective('Climb away from the river', { marker: high });
    yield reach(high, 3);
    stage = 2;
    clearObjective();
    yield say('riverPray', 'hephaestus');
    // Hephaestus' fire: the banks burn, the river boils and falls back.
    for (let f = 0; f <= 1; f += 0.04) {
      if (riv && riv.setBurning) riv.setBurning(f);
      if (riv && riv.setFlood) riv.setFlood(1 - f);
      yield 0.08;
    }
    ctx.events.emit('storyFx', { kind: 'fire', at: [0, 1, -14] });
    yield say('riverYield');
    complete();
  }

  /** Achilles Returns II: Polydorus, then Hector, snatched away by Apollo (20.407-454); the rout. */
  function* returnsHector() {
    const m = S.markers;
    const tro = mk(m, 'trojans', [0.6, 0, -52]);
    // His wrath grows for Hector; a lull before Priam's sons come on.
    escalate();
    yield* respite();
    // Polydorus runs out through the front ranks to show his speed
    const pol = enemy('trojan', tro[0] + 2, tro[2] + 10, { name: 'Polydorus' });
    pol.speedMul = 1.5;
    bark('polydorus');
    objective('Polydorus, son of Priam', { marker: pol });
    yield allDead([pol]);
    // Hector comes on, with his spear, like a flame (20.419-423)
    const h = enemy('hector', tro[0], tro[2] + 12, { name: 'Hector' });
    objective('Hector!', { marker: h });
    yield say('achillesHector', 'hectorComes');
    yield* championPhases(h, { at: [0.8], maxT: 30 });
    // Apollo snatches him away in a thick mist (20.443-444).
    liftAway(h);
    clearObjective();
    yield say('apolloHector', 'dogEscaped');
    // the rout: they break for the river
    objective('Drive them to the river');
    const last = band('trojan', 6, tro[0], tro[2] + 8, 3.5);
    yield 2.5;
    yield say('fireRage');
    yield () => hostilesAlive() === 0 || S.t > 0 && last.every((a) => !a.alive);
    clearObjective();
    complete();
  }

  /** Parts of a chapter "Fight again" can pick up from (the chapter's checkpoint() parts). */
  const SCRIPT_PARTS = {
    river: { flood: riverFlood },
    returns: { hector: returnsHector },
    duel: { truce: duelTruce },
    diomedes: { ares: diomedesAres },
    farewell: { duelAjax: farewellAjax },
    dolon: { camp: dolonCamp },
    alone: { ajax: aloneAjax },
    trench: { carry: trenchCarry },
    priam: { hut: priamHut },
  };

  /** Kept for the API: the Odyssey's contest of the axes (unused in the Iliad). */
  function passesRings() {
    return false;
  }

  // ---- runner ----
  function normalize(w) {
    if (w === undefined || w === null) return null;
    if (typeof w === 'number') return wait(w);
    if (typeof w === 'function') return w;
    if (w && typeof w.done === 'function') return () => w.done();
    return null;
  }

  function stepGen(holder) {
    // Advance a generator while its waiter is satisfied (bounded per frame).
    for (let guard = 0; guard < 32; guard++) {
      if (holder.waiter && !holder.waiter()) return false;
      const r = holder.gen.next();
      if (r.done) return true;
      holder.waiter = normalize(r.value);
    }
    return false;
  }

  function complete() {
    if (S.state !== 'playing') return;
    S.state = 'complete';
    S.completeAt = S.t;
    clearObjective();
    const endCard = END_CARDS[S.chapter.id];
    if (endCard) ev.emit('storyCard', { kicker: S.chapter.title, title: endCard.quote, sub: endCard.cite, seconds: END_CARD_SECONDS - 1, quote: true });
    const reward = REWARDS[S.chapter.id];
    if (reward) ev.emit('storyItem', { name: reward.name, desc: reward.desc });
    saveProgress(S.index + 2);
  }

  /** Marks where "Fight again" (start(n, { retry })) picks this chapter up, if the player falls. */
  function checkpoint(part) {
    // The chapter's own stats so far (trials.js reads them at the end) come back with a resume.
    S.checkpoint = { index: S.index, part, stats: { ...S.stats } };
  }

  /**
   * A lull in a combat chapter (chapters.js `combat`): the gods offer a gift ('respite', player.js)
   * and the script waits for the pick; after RESPITE.wait (padWait in Heroes) the gods choose the first. At most
   * RESPITE.max a chapter, and never with a hostile alive.
   */
  function* respite() {
    const p = player();
    if (!S.chapter || !S.chapter.combat || S.respites >= RESPITE.max || !p || !p.alive || hostilesAlive() > 0) return;
    S.respites++;
    ev.emit('respite', { story: true });
    if (!p.boonOffer) return;
    const until = S.t + (ctx.view === 'third' ? RESPITE.padWait : RESPITE.wait);
    yield () => !p.boonOffer || !p.alive || S.t >= until;
    if (p.boonOffer && p.alive && p.pickBoon) p.pickBoon(0);
  }

  /** A scripted escalation: the rage rises one tier past the chapter's (player.js raiseTier). */
  function escalate() {
    ev.emit('phase', { day: S.chapter.tier + 1, phase: 2, story: true });
  }

  function fail(reason) {
    if (S.state !== 'playing') return;
    S.state = 'failing';
    S.failReason = reason;
    S.overAt = S.t + 1.5;
    clearObjective();
    if (reason) ev.emit('storyCard', { kicker: S.chapter.title, title: reason, seconds: 3 });
  }

  function saveProgress(n) {
    const pf = ctx.platform;
    if (!pf || !pf.storage) return;
    const cur = pf.storage.load('iliad.progress', null);
    const rec = progressRecord(n);
    // Further than the save, or the voyage's end (done), unless the save has it: one finished when
    // an earlier chapter was the last ({ id: 'games', done: true }) moves on to this one.
    if (!cur || rec.chapter > progressChapter(cur) || (rec.done && !(cur.done && cur.id === rec.id))) pf.storage.save('iliad.progress', rec);
  }

  function start(n = 1, opts = {}) {
    stop();
    S.index = clampChapter(n) - 1;
    S.chapter = CHAPTERS[S.index];
    // "Fight again" after a fall past a checkpoint of this chapter picks it up there.
    const cp = S.checkpoint;
    const resume = opts && opts.retry && cp && cp.index === S.index && S.chapter.checkpoints && S.chapter.checkpoints[cp.part] ? cp.part : null;
    if (!resume) S.checkpoint = null;
    const from = resume ? S.chapter.checkpoints[resume] : null;
    // "Fight again" on the same chapter counts a retry (chapterComplete reports it).
    S.retries = opts && opts.retry && S.retryIndex === S.index ? S.retries + 1 : 0;
    S.retryIndex = S.index;
    S.resume = resume;
    S.hpLost = 0;
    S.state = 'playing';
    S.t = 0;
    S.tasks = [];
    S.objective = null;
    S.overAt = -1;
    S.completeAt = -1;
    S.stats = { ...(resume && cp.stats), attacked: false, perfects: 0, maxChain: 0 };
    S.results = null;
    S.crowd = [];
    S.respites = 0;
    S.bareHead = false;
    S.holding = false;
    voiceQ.length = 0;
    voiceBusy = 0;
    saying = null;
    clearWatch.reset();
    endBeat();
    const c = S.chapter;
    const scene = from ? from.scene : c.scene;
    S.markers = (ctx.world && ctx.world.setScene ? ctx.world.setScene(scene) : {}) || {};
    sound('setSurface', scene); // the ground underfoot (sand, grass, stone, the deck): audio derives it
    const p = player();
    if (p) {
      p.moveLocked = false;
      p.aimAssistOff = false;
      p.speedBoost = 1;
      applyEarnedGear();
      loadout(c.loadout);
    }
    if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false);
    card(c.title, from ? from.kicker : c.kicker, `${c.book} · ${HERO_NAMES[heroOf(c)] || ''}`, 4.5);
    // A resumed chapter opens in its checkpoint's place (the storm: the sea), not the chapter's first.
    const place = (from && from.place) || PLACES[c.id] || null;
    ev.emit('chapterStart', { chapter: S.index + 1, id: c.id, title: c.title, tier: c.tier, place, resume, hero: heroOf(c) });
    // A combat chapter's rage starts at its tier (player.reset() put it back to the first).
    if (c.combat) ev.emit('dayStart', { day: c.tier, story: true });
    S.gen = scripts[c.id] ? scripts[c.id](resume) : (function* none() {})();
    const parts = SCRIPT_PARTS[c.id] || {};
    prefetchLines(resume && parts[resume] ? [parts[resume]] : [scripts[c.id], ...Object.values(parts)].filter(Boolean));
    S.main = { gen: S.gen, waiter: wait(1.2) };
    on('playerDeath', onDeath);
    on('playerHurt', (e) => {
      if (e && e.damage > 0) S.hpLost += e.damage;
    });
    on('swing', () => {
      S.stats.attacked = true;
      S.stats.swingAt = S.t;
    });
    // For the chapter's trials and results card (game/trials.js).
    on('block', (e) => {
      if (e && e.by === 'player' && e.perfect && S.state === 'playing') S.stats.perfects++;
    });
    on('scoreChanged', (e) => {
      if (e && e.chain > S.stats.maxChain && S.state === 'playing') S.stats.maxChain = e.chain;
    });
  }

  function onDeath() {
    if (S.state !== 'playing' && S.state !== 'failing') return;
    S.state = 'failing';
    S.overAt = S.t + GAME_OVER_DELAY;
    clearObjective();
  }

  function stop() {
    // Left from the results card (Quit or Restart from the pause menu): the clear still counts.
    // `left` tells main.js not to sail on to the chart on that chapterComplete.
    if (S.state === 'results') finish(true);
    for (const fn of cleanups.splice(0)) fn();
    while (marks.length) dropMark(0);
    S.state = 'idle';
    if (S.holding && ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false); // left mid-scene
    S.bareHead = false;
    S.holding = false;
    S.gen = null;
    S.main = null;
    S.tasks = [];
    voiceQ.length = 0;
    voiceBusy = 0;
    saying = null;
    clearWatch.reset();
    endBeat();
    clearObjective();
    const p = player();
    if (p) {
      p.moveLocked = false;
      p.kneeling = false;
      p.aimAssistOff = false;
      if (p.setDeck) p.setDeck(null);
    }
    // Every mode change stops the story before player.reset() (main.js resetAll), so clearing the
    // gear here keeps it out of the Palaestra and the title, and start() rebuilds it for a chapter.
    // So too the loadout (reset() keeps it): bare fists, or Priam's noAttack, end with their chapter.
    resetGear();
    loadout({}, true);
  }

  function update(gdt) {
    const dt = gdt > 0 ? gdt : 0;
    updateMarker(dt);
    if (marks.length) updateMarks();
    if (S.state === 'idle') return;
    S.t += dt;
    stepVoice(dt);
    if (S.state === 'playing' && dt > 0) {
      // A player attack anywhere marks "attacked" for proximity objectives (stab the eye, cut the rope).
      // "attacked": a swing in the last 0.8 s (stab the eye, cut the rope).
      S.stats.attacked = S.t - (S.stats.swingAt ?? -9) < 0.8;
      // The last blow: in the frame combat killed the last foe (fx checks it was the player's).
      // Before the scripts step: the one waiting on that death may complete() the chapter now.
      if (clearWatch.step(S.t, ctx.actors)) ev.emit('fightCleared', { t: S.t });
      if (S.main && stepGen(S.main)) S.main = null;
      for (let i = S.tasks.length - 1; i >= 0; i--) {
        if (S.state !== 'playing') break;
        if (stepGen(S.tasks[i])) S.tasks.splice(i, 1);
      }
    }
    updateBeat(dt);
    if (S.state === 'failing' && S.t >= S.overAt) {
      S.state = 'over';
      const p = player();
      ev.emit('gameOver', { day: S.index + 1, wave: 0, kills: p ? p.kills : 0, score: p ? p.score : 0, title: S.chapter.title, reason: S.failReason || null });
    }
    if (S.state === 'complete' && S.t >= S.completeAt + END_CARD_SECONDS) {
      const p = player();
      const last = S.index + 1 >= CHAPTERS.length;
      S.results = { id: S.chapter.id, number: S.index + 1, next: last ? null : S.index + 2, kills: p ? p.kills : 0, score: p ? p.score : 0, stats: { ...S.stats, maxHp: (p && p.maxHp) || 100 },
        time: S.completeAt, hpLost: S.hpLost, retries: S.retries, resume: S.resume, difficulty: (ctx.settings && ctx.settings.difficulty) || 'hero' };
      S.state = 'results';
      ev.emit('chapterResults', resultsOf(S.results));
      if (!(ctx.storyHud && ctx.storyHud.holdsResults)) finish();
    }
  }

  /** The results card's payload: the chapterComplete payload with the trials and what they earned. */
  function resultsOf(out) {
    const run = { ...out, won: true, perfects: out.stats.perfects };
    const { stars, medals } = evalRun(out.id, run);
    const meta = ctx.ledger && ctx.ledger.meta;
    const prev = meta && meta.chapters ? meta.chapters[out.id] : null;
    return {
      ...out,
      trials: TRIALS[out.id] || [],
      stars,
      medals,
      prevStars: prev && Array.isArray(prev.stars) ? prev.stars.slice() : [false, false, false],
      kleosGained: kleosFor(run),
      newBest: out.score > 0 && (!prev || out.score > prev.best),
    };
  }

  /**
   * Leaves the results card (Continue): chapterComplete goes out. False if no card is up. `left`:
   * the chapter is being stopped (stop()), so the payload carries left: true and main.js stays.
   */
  function finish(left) {
    if (S.state !== 'results' || !S.results) return false;
    const out = left === true ? { ...S.results, left: true } : S.results;
    S.results = null;
    S.state = 'done';
    ev.emit('chapterComplete', out);
    return true;
  }

  return {
    start,
    stop,
    update,
    ready() {},
    complete,
    fail,
    finish,
    /** The chapter number (1-based): menus restart from it. */
    get day() {
      return S.index + 1;
    },
    /** Difficulty tier for the AI director (1–3). */
    get tier() {
      return S.chapter ? S.chapter.tier : 1;
    },
    get entryIndex() {
      return 0;
    },
    get wave() {
      return 0;
    },
    get dayWave() {
      return 0;
    },
    get phase() {
      return '';
    },
    get title() {
      return S.chapter ? S.chapter.title : '';
    },
    get phaseTitle() {
      return S.chapter ? S.chapter.book : '';
    },
    get inRespite() {
      return false;
    },
    get state() {
      return S.state;
    },
    get objective() {
      return S.objective;
    },
    get chapter() {
      return S.chapter;
    },
    get stats() {
      return S.stats;
    },
    get t() {
      return S.t;
    },
    get markers() {
      return S.markers;
    },
    /** Hector without his helmet, and with his son in his arms (the Farewell): thirdperson.js, hud.js. */
    get bareHead() {
      return S.bareHead;
    },
    get holding() {
      return S.holding;
    },
    /** Metres from the player to the objective marker, or null. */
    markerDistance() {
      if (!markerTarget || !player()) return null;
      markerPos(tmpV);
      const p = player().pos;
      return Math.hypot(p.x - tmpV.x, p.z - tmpV.z);
    },
    /** Test hook: where the objective marker stands, or null. */
    markerPoint() {
      if (!markerTarget) return null;
      markerPos(tmpV);
      return { x: tmpV.x, y: tmpV.y, z: tmpV.z };
    },
    /** Test hook: the runner's internals. */
    _S: S,
    passesRings,
    chapterNumber,
  };
}
