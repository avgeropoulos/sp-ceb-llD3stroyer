/**
 * The story director (STORY.md): plays the chapters of the Odyssey in Homer's order. It replaces
 * the Thermopylae wave campaign as ctx.waves (the HUD, menus and AI read the same getters).
 *
 * Each chapter is a generator script. It yields waiters that the runner polls each frame on game
 * time: a number (seconds), a function (until it returns true), or an object with done().
 * Background behaviours (boulders falling, the Sirens' pull) run as tasks beside the script.
 *
 * Events out: 'voice' (lines), 'objective' { text, sub, progress } (ui/story-hud.js), 'storyCard'
 * { kicker, title, sub, seconds, quote, cite }, 'curtain' { in, hold, out }, 'gameOver',
 * 'chapterComplete' { id, number, next }, 'victory'.
 */
import * as THREE from 'three';
import { CHAPTERS, LINES, END_CARDS, REWARDS, chapterNumber, progressChapter, progressRecord } from './chapters.js';
import { clipFor } from './voiceclips.js';
import { ALLY_SLOTS } from './campaign.js';
import { clamp, yawTo, angleDiff } from '../core/math.js';
import { motionScale } from '../core/comfort.js';

const GAME_OVER_DELAY = 3.2;
const VOICE_GAP = 0.35;
const BARK_STALE = 4; // s: a bark still waiting behind a line this long is dropped
const END_CARD_SECONDS = 7;
const PI = Math.PI;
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
  ismarus: 'coastBattle', lotus: 'coastCalm', cyclops: 'cave', laestrygonians: 'coastBattle', circe: 'coastCalm',
  hades: 'underworld', sirens: 'seaCalm', scylla: 'sea', thrinacia: 'pasture', scheria: 'games', irus: 'courtyard', bow: 'hall', laertes: 'orchard',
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
    state: 'idle', // 'playing' | 'complete' | 'over' | 'idle'
    t: 0, // game seconds into the chapter
    gen: null,
    waiter: null,
    sent: undefined,
    tasks: [],
    markers: {},
    objective: null,
    overAt: -1,
    completeAt: -1,
    kills: 0,
    stats: {},
    checkpoint: null, // { index, part }: where "Fight again" picks a chapter up (see checkpoint())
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
  function loadout(l) {
    const p = player();
    if (p && typeof p.setLoadout === 'function') p.setLoadout({ ...l, ...persistentGear() });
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
    for (let i = 0; i < S.index; i++) {
      const r = REWARDS[CHAPTERS[i].id];
      if (r && r.gear) {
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
  /**
   * Thrinacia III, Zeus' storm (12.403-425), from the ship putting out to the last thunderbolt. `crew`:
   * the men at the fire, gone aboard behind the curtain; `resumed`: a retry from the checkpoint, where
   * start() has already shown the ship (the chapter's checkpoints.storm scene).
   */
  function* thrinStorm(crew, resumed) {
    const p = player();
    const d = ctx.settings && ctx.settings.difficulty;
    const pace = d === 'story' ? 1.4 : d === 'legend' ? 0.78 : 1;
    const seaScene = (S.chapter.checkpoints && S.chapter.checkpoints.storm.scene) || { base: 'sea', sets: ['ship'], time: 'afternoon' };
    clearObjective();
    p.moveLocked = true;
    if (!resumed) {
      curtain(1.2, 1.8, 1.8);
      yield 1.3;
      for (const a of crew) vanish(a);
      S.markers = (ctx.world.setScene ? ctx.world.setScene(seaScene) : {}) || {};
      sound('setSurface', seaScene);
    } else music('title');
    ambience('seaCalm');
    const ship = ctx.world.set ? ctx.world.set('ship') : null;
    const decals = [];
    cleanups.push(() => {
      const pl = player();
      if (pl && pl.setDeck) pl.setDeck(null);
      if (ship) {
        for (const g of decals.splice(0)) ship.detach(g);
        if (ship.reset) ship.reset();
      }
    });
    if (ship) {
      if (ship.reset) ship.reset();
      ship.setSail && ship.setSail(1);
      ship.setRowing && ship.setRowing(1);
    }
    const rowers = seatRowers();
    const helm = mk(S.markers, 'helm', [0.85, 0, 7.6]);
    const helmsman = npc('spartan', helm[0], helm[2], { team: 'greek', facing: PI, scripted: true, variant: 'rower' });
    const st = mk(S.markers, 'start', [0, 0, 3.2]);
    p.pos.set(st[0], 0, st[2] - 1.5);
    p.yaw = 0;
    if (ship && p.setDeck) p.setDeck(() => ship.tilt);
    yield 1.6;
    p.moveLocked = false;
    yield say('thrinCloud');

    const strikeAt = (pt, strength) => {
      if (ctx.world.bolt) ctx.world.bolt(pt, { branches: strength > 0.8 ? 3 : 2 });
      if (ctx.world.lightning) ctx.world.lightning(strength);
      const pl = player().pos;
      ev.emit('storyFx', { kind: 'lightning', strength, dist: Math.hypot(pl.x - pt[0], pl.z - pt[2]) });
    };
    const seaStrike = () => {
      const a = ctx.rng.next() * 2 * PI;
      const r = 28 + ctx.rng.next() * 60;
      strikeAt([Math.cos(a) * r, -1.2, Math.sin(a) * r], 0.3 + 0.35 * ctx.rng.next());
    };
    // The cloud comes down on the ship: the first stroke, the dark, the rain.
    seaStrike();
    if (ctx.world.setTimeOfDay) ctx.world.setTimeOfDay('storm');
    if (ctx.world.setRain) ctx.world.setRain(true);
    ambience('storm');
    music('lastStand');
    if (ship && ship.setStorm) ship.setStorm(motionScale(ctx.settings));
    const ringGeo = new THREE.RingGeometry(1.3, 1.55, 36).rotateX(-PI / 2);
    const discGeo = new THREE.CircleGeometry(1.3, 36).rotateX(-PI / 2);
    cleanups.push(() => {
      ringGeo.dispose();
      discGeo.dispose();
    });
    const glow = (color) => new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0, blending: THREE.AdditiveBlending, depthWrite: false });
    const STRIKE = 16;
    const warn = d === 'story' ? 1.7 : d === 'legend' ? 1.05 : 1.3;
    let gathering = 0; // strokes glowing on the deck, not yet fallen
    /** A bolt aimed at the deck: a glow gathers on the planks for `warn` s, then it strikes there. */
    const deckStrike = (x, z) => task(function* strike() {
      if (!ship) return;
      gathering++;
      const g = new THREE.Group();
      const ringM = glow(0xffd6a0);
      const discM = glow(0xffe8c8);
      g.add(new THREE.Mesh(ringGeo, ringM), new THREE.Mesh(discGeo, discM));
      g.position.set(x, 0.05, z);
      ship.attach(g);
      decals.push(g);
      // Where it gathers, for a player looking elsewhere: a gold arc at the screen's edge (hud.js)
      // and the air crackling there, louder as it builds.
      const w0 = ship.deckToWorld(new THREE.Vector3(x, 0.1, z));
      const at = [w0.x, w0.y, w0.z];
      ev.emit('threatWarn', { at, seconds: warn });
      let crack = 0;
      for (let t = 0; t < warn && S.state === 'playing'; t += 0.03) {
        const k = t / warn;
        ringM.opacity = (0.3 + 0.6 * k) * (0.8 + 0.2 * Math.sin(t * 38));
        discM.opacity = 0.06 + 0.22 * k * k;
        if (k >= crack) {
          sound('play', 'crackle', { at, volume: 0.35 + 0.65 * k, rate: 1.5 + 0.6 * k, prio: 3 });
          crack += 0.22;
        }
        yield 0.03;
      }
      gathering--;
      if (S.state === 'playing') {
        const w = ship.deckToWorld(new THREE.Vector3(x, 0.1, z));
        strikeAt([w.x, w.y, w.z], 1);
        const pl = player();
        if (pl.alive && Math.hypot(pl.pos.x - x, pl.pos.z - z) < 1.5) pl.damage(STRIKE, { kind: 'lightning', relYaw: 0 });
        ev.emit('storyFx', { kind: 'mark', at: [w.x, 0.2, w.z] });
        // A scorch that fades.
        ringM.color.set(0x402010);
        for (let t = 0; t < 1 && S.state === 'playing'; t += 0.05) {
          ringM.opacity = 0.5 * (1 - t);
          discM.opacity = 0.25 * (1 - t);
          yield 0.05;
        }
      }
      ship.detach(g);
      const i = decals.indexOf(g);
      if (i >= 0) decals.splice(i, 1);
      ringM.dispose();
      discM.dispose();
    });
    const DUR = 40;
    const tS = S.t;
    let nextDeck = S.t + 2.5;
    let nextSea = S.t + 2;
    let hinted = false;
    objective('Live through Zeus\' storm', { progress: [0, DUR], sub: 'Stay clear of the glow on the deck' });
    while (S.t - tS < DUR) {
      const e = S.t - tS;
      if (S.t >= nextSea) {
        seaStrike();
        nextSea = S.t + 2.2 + ctx.rng.next() * 3.5;
      }
      if (S.t >= nextDeck) {
        // Near Odysseus more often than not: the god's aim is the ship and its master.
        const pl = player().pos;
        const near = ctx.rng.next() < 0.65;
        const x = near ? clamp(pl.x + (ctx.rng.next() - 0.5) * 1.2, -0.7, 0.7) : (ctx.rng.next() - 0.5) * 1.4;
        const z = near ? clamp(pl.z + (ctx.rng.next() - 0.5) * 2.5, -6.4, 6.4) : -6.4 + ctx.rng.next() * 12.8;
        deckStrike(x, z);
        nextDeck = S.t + (3.3 - 1.5 * (e / DUR)) * pace * (0.8 + 0.4 * ctx.rng.next());
        if (!hinted) {
          hinted = true;
          bark('stormStrike');
        } else if (ctx.rng.next() < 0.15) bark('stormHold');
      }
      progress([Math.round(e), DUR]);
      yield 0.05;
    }
    clearObjective();
    // The last strokes fall before the tale goes on (a line told would letterbox the view on them).
    while (gathering > 0 && S.state === 'playing') yield 0.05;
    // The West Wind's squall snaps the forestays; the mast falls aft onto the helmsman (12.407-414).
    yield say('thrinWest');
    sound('play', 'creak', { volume: 1, rate: 0.7, prio: 4 });
    const stripM = glow(0xff5a30);
    const strip = new THREE.Mesh(new THREE.PlaneGeometry(2.4, 8.2).rotateX(-PI / 2), stripM);
    strip.position.set(0, 0.06, 3.6);
    if (ship) {
      ship.attach(strip);
      decals.push(strip);
    }
    bark('mastWarn');
    for (let t = 0; t < 2.8 && S.state === 'playing'; t += 0.05) {
      stripM.opacity = 0.16 + 0.2 * (0.5 + 0.5 * Math.sin(t * 11));
      yield 0.05;
    }
    if (ship) {
      ship.setSail && ship.setSail(0.06);
      sound('play', 'wood', { volume: 1, rate: 0.6, prio: 5 });
      for (let t = 0; t <= 1.05; t += 0.035) {
        ship.setMastFall && ship.setMastFall((t / 1.05) * (t / 1.05));
        yield 0.035;
      }
      ship.setMastFall && ship.setMastFall(1);
      ship.detach(strip);
      decals.splice(decals.indexOf(strip), 1);
    }
    strip.geometry.dispose();
    stripM.dispose();
    ev.emit('storyFx', { kind: 'crash', at: [0.4, 1.2, 7.2] });
    sound('play', 'wood', { volume: 1, rate: 0.5, prio: 5 });
    if (p.alive && p.pos.z > -0.2) p.damage(30, { kind: 'crush', relYaw: PI });
    slay(helmsman, 'front');
    yield say('thrinHelmsman');
    yield 0.8;
    // The god's own bolt: the ship spins, full of sulphur; the men are thrown into the sea.
    const c = ship ? ship.deckToWorld(new THREE.Vector3(0, 0.6, 0.5)) : new THREE.Vector3(0, 0.6, 0.5);
    if (ctx.world.bolt) ctx.world.bolt([c.x, c.y, c.z], { branches: 4, spread: 5 });
    if (ctx.world.lightning) ctx.world.lightning(1);
    ev.emit('storyFx', { kind: 'thunderbolt', at: [c.x, c.y, c.z] });
    for (const r of rowers) {
      if (!r.alive) continue;
      ev.emit('storyFx', { kind: 'mark', at: [r.pos.x * 2.2, -1, r.pos.z] });
      vanish(r);
    }
    if (helmsman.alive) vanish(helmsman);
    sound('play', 'splash', { volume: 1, prio: 4 });
    sound('play', 'scream', { volume: 0.7, rate: 0.9, delay: 0.2, prio: 3 });
    if (ship && ship.setRowing) ship.setRowing(0);
    p.moveLocked = true;
    yield say('zeusBoltShip', 'thrinAlone');
    complete();
  }

  /**
   * Parts of chapter scripts kept outside them (`yield*`), by the checkpoint each starts at: their
   * lines are fetched after the chapter's own, or alone and first on a retry from the checkpoint.
   */
  const SCRIPT_PARTS = { thrinacia: { storm: thrinStorm } };

  const scripts = {
    *ismarus() {
      const m = S.markers;
      const town = mk(m, 'town', [0, 0, -34]);
      const ships = mk(m, 'ships', [5, 0, 16]);
      const foes = mk(m, 'cicones', [0, 0, -30]);
      allies();
      music('battle');
      ambience('coastBattle');
      yield say('ismarusSack');
      objective('Sack the town of the Cicones', { marker: town });
      let wave = band('cicone', 4, foes[0], foes[2] + 8, 3);
      yield allDead(wave);
      // The town is taken: its roofs catch (9.40).
      const sacked = ctx.world.set('ismarus');
      if (sacked && sacked.ignite) sacked.ignite();
      bark('atThem');
      wave = band('cicone', 5, foes[0], foes[2], 3.5);
      yield allDead(wave);
      clearObjective();
      yield say('ismarusFlee');
      yield 1.5;
      // Dusk: the Cicones of the inland come, "as many as the leaves and flowers in spring".
      curtain(0.8, 1.0, 1.4);
      yield 0.9;
      ctx.world.setTimeOfDay('dusk');
      yield say('ismarusReturn');
      objective('Hold the shore against the Cicones');
      wave = [...band('cicone', 4, foes[0] - 1, foes[2] + 6, 3), enemy('archer', foes[0] + 3, foes[2] - 4), enemy('archer', foes[0] - 3, foes[2] - 5)];
      task(function* volleys() {
        for (let i = 0; i < 3 && S.state === 'playing'; i++) {
          yield 14;
          if (ai().archersShooting > 0) ctx.combat.volley({ count: 200, duration: 1.0, warn: 2.5 });
        }
      });
      yield allDead(wave.filter((a) => a.role !== 'archer'));
      bark('holdFast');
      wave = [...band('cicone', 5, foes[0], foes[2] + 4, 3.5), enemy('chieftain', foes[0], foes[2] - 2, { name: 'Chieftain of the Cicones' })];
      yield allDead(wave);
      yield say('ismarusShips');
      objective('Back to the ships!', { marker: ships });
      // They pursue.
      band('cicone', 3, foes[0], foes[2] + 10, 3, { delay: 2 });
      yield reach(ships, 3.2);
      complete();
    },

    *lotus() {
      const m = S.markers;
      const ships = mk(m, 'ships', [4, 0, 14]);
      const spots = ['men1', 'men2', 'men3'].map((k, i) => mk(m, k, [[-4, 0, -18], [4, 0, -28], [-2, 0, -38]][i]));
      const natives = mk(m, 'natives', [1, 0, -24]);
      music('title');
      ambience('coastCalm');
      // The gentle Lotus-Eaters, and our three men among them, dazed.
      for (let i = 0; i < 4; i++) {
        const a = npc('lotophage', natives[0] + (i - 1.5) * 1.6, natives[2] + (i % 2) * 1.2, { team: 'neutral', facing: ctx.rng.next() * 2 * PI });
        play(a, 'sit', { loop: true });
      }
      const men = spots.map((s) => {
        const a = npc('spartan', s[0], s[2], { team: 'greek', facing: ctx.rng.next() * 2 * PI });
        play(a, 'sit', { loop: true });
        return a;
      });
      yield say('lotusArrive', 'lotusEaten');
      let found = 0;
      objective('Find the three men who ate the lotus', { progress: [0, 3], marker: men[0] });
      while (found < 3) {
        const next = men.find((a) => !a.follow);
        setMarker(next, 0);
        yield () => men.some((a) => !a.follow && distTo(a) < 1.8);
        const a = men.find((x) => !x.follow && distTo(x) < 1.8);
        play(a, 'getup');
        yield 0.6;
        a.follow = player();
        found++;
        bark(found === 1 ? 'lotusFound' : 'lotusWeep');
        progress([found, 3]);
      }
      yield say('lotusAll');
      objective('Bring them to the ships', { marker: ships });
      yield () => distTo(ships) < 3.5 && men.every((a) => distTo(a) < 7);
      complete();
    },

    *cyclops() {
      const m = S.markers;
      const cave = ctx.world.set && ctx.world.set('cave');
      const door = mk(m, 'door', [0, 0, -13]);
      const seat = mk(m, 'seat', [0, 0, -4]);
      const stake = mk(m, 'stake', [3.5, 0, 2]);
      const start = mk(m, 'playerStart', [0, 0, 9]);
      player().pos.set(start[0], 0, start[2]);
      player().yaw = 0;
      music('title');
      ambience('cave');
      if (cave && cave.openDoor) cave.openDoor(1);
      // Twelve went up to the cave; six stand with Odysseus at the back.
      const men = [];
      for (let i = 0; i < 6; i++) {
        const a = npc('spartan', start[0] + (i - 2.5) * 1.1, start[2] + 1.2 + (i % 2) * 0.8, { team: 'greek', facing: PI });
        men.push(a);
      }
      yield say('cyclopsCave');
      // Polyphemus comes in from the door and shuts it.
      // He cannot die here (Homer blinds him, he does not kill him): the script waits on him walking
      // to his seat and to the door, so a dead Polyphemus would leave the chapter with no way on.
      // Like Circe, every blow is healed at once; the large pool covers any single blow.
      const cyc = npc('cyclops', door[0], door[2] - 2, { team: 'persian', hp: 1e5, facing: 0, name: 'Polyphemus' });
      // No health bar: one that never moves would say blows count here, and they don't.
      cyc.hpHidden = true;
      on('hit', (e) => {
        if (e && e.target === cyc && cyc.alive) cyc.hp = cyc.maxHp;
      });
      cyc.gx = seat[0];
      cyc.gz = seat[2];
      cyc.hasGoal = true;
      cyc.goalRun = false;
      cyc.goalR = 0.4;
      yield 1.2;
      if (cave && cave.openDoor) {
        task(function* shut() {
          for (let f = 1; f >= 0; f -= 0.02) {
            cave.openDoor(f);
            yield 0.03;
          }
          cave.openDoor(0);
        });
      }
      yield say('cyclopsEnters');
      yield () => distTo(cyc) < 99 && Math.hypot(cyc.pos.x - seat[0], cyc.pos.z - seat[2]) < 1.2;
      facePlayer(cyc);
      yield say('cyclopsAsks', 'cyclopsSuppliant', 'cyclopsScorn');
      // He takes two of the men.
      yield say('cyclopsEats');
      vanish(men.pop());
      vanish(men.pop());
      ctx.events.emit('playerHurt', { damage: 0, hp: player().hp, kind: 'none', relYaw: 0 });
      yield 1.5;
      objective('Give him the wine of Maron', { marker: cyc, markerY: 0 });
      yield () => distTo(cyc) < 3.2;
      clearObjective();
      facePlayer(cyc);
      yield say('cyclopsWine');
      play(cyc, 'drink');
      yield say('cyclopsMore', 'nobody', 'nobodyLast');
      play(cyc, 'drink');
      yield 1.2;
      yield say('cyclopsSleeps');
      cyc.hasFace = false;
      play(cyc, 'sleep', { loop: true });
      cyc.state = 'sleep';
      sound('setSleeper', cyc.pos);
      yield 1;
      objective('Take the olive stake from the fire', { marker: stake });
      yield reach(stake, 2.2);
      const p = player();
      if (p.setLoadout) p.setLoadout({ sword: false, shield: false, spears: 1, bow: false, arrows: 0, weapon: 'spear', stake: true });
      yield say('cyclopsStake');
      // His head lies toward the hearth: the eye is up near the head end of his body.
      const headAt = () => [cyc.pos.x + Math.sin(cyc.facing) * 1.9, 0, cyc.pos.z + Math.cos(cyc.facing) * 1.9];
      objective('Drive it into his eye', { marker: headAt() });
      let blinded = false;
      on('hit', (e) => {
        if (!blinded && e && e.target === cyc && e.byPlayer) blinded = true;
      });
      on('spearImpact', (e) => {
        if (!blinded && e && e.target === cyc) blinded = true;
      });
      yield () => blinded || (distTo(headAt()) < 1.4 && S.stats.attacked);
      blinded = true;
      sound('setSleeper', null);
      clearObjective();
      ctx.events.emit('storyFx', { kind: 'blind', at: headAt() });
      cyc.hp = cyc.maxHp;
      yield say('cyclopsBlind', 'cyclopsScream');
      play(cyc, 'getup');
      yield 1.6;
      // Blind and raging: he gropes after any sound. Keep out of his reach until dawn.
      cyc.state = 'idle';
      if (p.setLoadout) p.setLoadout({ sword: true, shield: true, spears: 0, bow: false, arrows: 0, weapon: 'sword' });
      objective('Keep out of his reach until dawn', { progress: [0, 45] });
      const blindUntil = S.t + 45;
      task(function* grope() {
        let swing = 0;
        while (S.t < blindUntil && S.state === 'playing') {
          const pl = player();
          // He hears the player: aim at where he was a moment ago, with an error.
          const err = 1.6;
          cyc.gx = pl.pos.x + (ctx.rng.next() - 0.5) * err;
          cyc.gz = pl.pos.z + (ctx.rng.next() - 0.5) * err;
          cyc.hasGoal = true;
          cyc.goalRun = false;
          cyc.goalR = 1.6;
          swing -= 0.25;
          if (distTo(cyc) < 3.4 && swing <= 0) {
            facePlayer(cyc);
            play(cyc, 'overhead', { duration: 1.4 });
            yield 0.75;
            if (ctx.combat && ctx.combat.actorStrike) ctx.combat.actorStrike(cyc, { target: 'player', kind: 'axe', damage: 26, reach: 3.4, halfAngle: 0.6, heavy: true });
            swing = 2.4;
          }
          yield 0.25;
        }
      });
      task(function* neighbours() {
        yield 10;
        yield say('cyclopsNeighbours', 'nobodyKills', 'cyclopsLaugh');
      });
      while (S.t < blindUntil) {
        progress([Math.round(45 - (blindUntil - S.t)), 45]);
        yield 0.5;
      }
      // Dawn: he rolls the stone away and sits in the doorway, feeling the sheep.
      cyc.hasGoal = true;
      cyc.gx = door[0] - 1.4; // to one side of the mouth: the flock (and Odysseus) pass beside him
      cyc.gz = door[2] + 2.5;
      cyc.goalRun = false;
      cyc.goalR = 0.4;
      yield say('cyclopsDawn');
      if (cave && cave.openDoor) {
        task(function* open() {
          for (let f = 0; f <= 1; f += 0.02) {
            cave.openDoor(f);
            yield 0.03;
          }
        });
      }
      yield () => Math.hypot(cyc.pos.x - cyc.gx, cyc.pos.z - cyc.gz) < 1;
      cyc.hasGoal = false;
      faceTo(cyc, door[0], door[2] + 10);
      yield say('cyclopsRam');
      // The cave mouth: the walk-able ground ends just inside the rolled-back stone.
      const mouth = [door[0], 0, door[2] + 0.7];
      objective('Slip out past him when his hands sweep away', { marker: mouth });
      // He sweeps the doorway every few seconds; the player must pass in the gap.
      let sweeping = false;
      task(function* sweep() {
        while (S.state === 'playing') {
          yield 1.6 + ctx.rng.next() * 1.2;
          sweeping = true;
          play(cyc, 'slash', { duration: 1.1 });
          yield 0.5;
          if (distTo(cyc) < 3.2) {
            bark('cyclopsCaught');
            if (ctx.combat && ctx.combat.actorStrike) ctx.combat.actorStrike(cyc, { target: 'player', kind: 'axe', damage: 22, reach: 3.4, halfAngle: 1.2, heavy: true });
            player().push && player().push(0, 1, 2.2);
          }
          yield 0.6;
          sweeping = false;
        }
      });
      yield () => distTo(mouth) < 1.3 || player().pos.z < door[2] + 0.4;
      void sweeping;
      clearObjective();
      yield say('cyclopsTaunt');
      complete();
    },

    *laestrygonians() {
      const m = S.markers;
      const hawser = mk(m, 'hawser', [7.5, 1.1, -42]);
      const giants = mk(m, 'giants', [0, 0, -40]);
      music('battle');
      ambience('coastBattle');
      yield say('harbourArrive', 'giantsCome');
      objective('Run to your ship outside the harbour', { marker: hawser });
      bark('runShip');
      // Boulders from the cliffs, and giants coming down to the shore.
      task(function* rocks() {
        while (S.state === 'playing') {
          ctx.combat.volley({ count: 24, duration: 1.4, warn: 1.8, projectile: 'rock' });
          yield 6.5 + ctx.rng.next() * 2;
        }
      });
      task(function* giantsDown() {
        yield 4;
        band('giant', 2, giants[0], giants[2], 3);
        yield 16;
        band('giant', 1, giants[0] - 2, giants[2] + 4, 1);
      });
      yield reach(hawser, 2.6);
      objective('Cut the cable with your sword', { marker: hawser });
      let cut = false;
      on('swing', () => {
        if (distTo(hawser) < 2.4) cut = true;
      });
      yield () => cut || (S.stats.attacked && distTo(hawser) < 2.4);
      clearObjective();
      ctx.events.emit('storyFx', { kind: 'cable', at: hawser });
      yield say('cutCable');
      complete();
    },

    *circe() {
      const m = S.markers;
      const hermesAt = mk(m, 'hermes', [-2, 0, -14]);
      const circeAt = mk(m, 'circe', [0, 0, -30]);
      const ships = mk(m, 'ships', [3, 0, 8]);
      music('title');
      ambience('coastCalm');
      const eury = npc('spartan', ships[0] - 1.5, ships[2] - 2, { team: 'greek', facing: PI, name: 'Eurylochus' });
      play(eury, 'weep', { loop: true });
      yield say('circeSwine', 'circeGo');
      const hermes = npc('hermes', hermesAt[0], hermesAt[2], { team: 'neutral', facing: 0 });
      objective('Go up through the woods to Circe\'s house', { marker: hermes });
      yield reach(hermes, 2.6);
      facePlayer(hermes);
      yield say('hermesMeet', 'moly');
      ev.emit('storyItem', { name: 'Moly', desc: 'Black at the root, white in flower. Her drugs cannot touch you.' });
      vanish(hermes);
      objective('Go to Circe\'s house', { marker: circeAt });
      // A goddess: no blade can kill her. She yields after three blows (10.321-324).
      const circe = npc('circe', circeAt[0], circeAt[2] - 1.5, { team: 'persian', hp: 100000, facing: 0, name: 'Circe' });
      yield reach(circeAt, 6);
      facePlayer(circe);
      yield say('circeCup');
      play(circe, 'cast');
      yield say('circeWand');
      yield say('circeRush');
      objective('Rush at her with your sword. Shield her spells.', { marker: circe });
      // She backs away casting; every bolt the shield doesn't meet still can't change you (moly),
      // but it stings. Three blows and she yields.
      let blows = 0;
      on('hit', (e) => {
        if (e && e.target === circe && e.byPlayer) {
          blows++;
          // Her bar shows the three blows that make her yield (the large pool keeps any one blow
          // from killing her).
          circe.hp = circe.maxHp * Math.max(0.04, 1 - blows / 3);
        }
      });
      task(function* spells() {
        while (S.state === 'playing' && blows < 3) {
          facePlayer(circe);
          play(circe, 'cast');
          yield 0.7;
          spellBolt(circe);
          yield 1.7 + ctx.rng.next() * 0.8;
          // Keep a little distance.
          const p = player().pos;
          const dx = circe.pos.x - p.x, dz = circe.pos.z - p.z;
          const d = Math.hypot(dx, dz) || 1;
          if (d < 4) {
            circe.gx = circe.pos.x + (dx / d) * 2.5;
            circe.gz = clamp(circe.pos.z + (dz / d) * 2.5, -40, -10);
            circe.hasGoal = true;
            circe.goalRun = true;
            circe.goalR = 0.3;
          }
        }
      });
      yield () => blows >= 3;
      circe.hasGoal = false;
      circe.hpHidden = true;
      clearObjective();
      play(circe, 'knockdown');
      yield 1.2;
      yield say('circeYields');
      yield say('circeEnd');
      complete();
    },

    *hades() {
      const m = S.markers;
      const trench = mk(m, 'trench', [0, 0, -4]);
      const spawnAt = mk(m, 'shades', [0, 0, -28]);
      const tir = mk(m, 'tiresias', [0, 0, -12]);
      music('lastStand');
      ambience('underworld');
      yield say('hadesTrench', 'hadesHold');
      const LIMIT = 8;
      let drank = 0;
      const holdFor = 70;
      const end = S.t + holdFor;
      objective('Keep the shades from the blood until Tiresias comes', { progress: [0, holdFor], sub: `Drunk: 0 of ${LIMIT}`, marker: trench });
      const shades = [];
      task(function* swarm() {
        let gap = 2.6;
        while (S.t < end && S.state === 'playing') {
          const x = spawnAt[0] + (ctx.rng.next() - 0.5) * 12;
          const a = npc('shade', x, spawnAt[2] - ctx.rng.next() * 6, { team: 'persian', hp: 40, facing: 0 });
          a.gx = trench[0] + (ctx.rng.next() - 0.5) * 1.2;
          a.gz = trench[2] + (ctx.rng.next() - 0.5) * 1.2;
          a.hasGoal = true;
          a.goalRun = false;
          a.goalR = 0.5;
          a.speedMul = 0.8 + ctx.rng.next() * 0.4;
          shades.push(a);
          yield gap;
          gap = Math.max(0.9, gap * 0.95);
        }
      });
      task(function* tales() {
        yield 12;
        yield say('hadesElpenor');
        yield 14;
        yield say('hadesMother');
      });
      while (S.t < end) {
        for (const a of shades) {
          if (!a.alive) continue;
          if (Math.hypot(a.pos.x - trench[0], a.pos.z - trench[2]) < 1.1) {
            vanish(a);
            drank++;
            progress([Math.round(holdFor - (end - S.t)), holdFor], `Drunk: ${drank} of ${LIMIT}`);
            if (drank >= LIMIT) {
              fail('The dead drank the blood. Tiresias could not come.');
              return;
            }
          }
        }
        progress([Math.round(holdFor - (end - S.t)), holdFor]);
        yield 0.2;
      }
      clearObjective();
      for (const a of shades) if (a.alive) vanish(a);
      const t = npc('tiresias', tir[0], tir[2] - 6, { team: 'neutral', facing: 0 });
      t.gx = tir[0];
      t.gz = tir[2];
      t.hasGoal = true;
      t.goalR = 0.4;
      yield say('tiresias');
      yield () => Math.hypot(t.pos.x - tir[0], t.pos.z - tir[2]) < 0.8;
      facePlayer(t);
      yield say('prophecy');
      yield 1;
      vanish(t);
      const ach = npc('shade', tir[0] + 1, tir[2], { team: 'neutral', facing: PI, name: 'Achilles' });
      facePlayer(ach);
      yield say('achilles');
      complete();
    },

    *sirens() {
      const m = S.markers;
      const mast = mk(m, 'mast', [0, 0, 0.8]);
      const sirensAt = mk(m, 'sirens', [60, 2, -10]);
      const p = player();
      p.pos.set(mast[0], 0, mast[2]);
      p.yaw = 0;
      p.moveLocked = true;
      seatRowers();
      music('title');
      ambience('seaCalm');
      // The song renders behind the opening lines (two voices at 16 kHz at LOW).
      sound('preload', 'sirens');
      if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(true);
      yield say('sirensWax', 'sirensCalm');
      // The island slides past on the right while the song pulls the gaze toward it.
      const set = ctx.world.set && ctx.world.set('sirens');
      // The wind dropped; the crew furled the sail and took to the oars (12.168-172).
      const ship = ctx.world.set && ctx.world.set('ship');
      if (ship) { ship.setSail && ship.setSail(0.05); ship.setRowing && ship.setRowing(1); }
      const g = set && set.group;
      const DUR = 60;
      const end = S.t + DUR;
      let resolve = 100;
      let broke = 0;
      objective('Keep your eyes on the sea. Do not look at the Sirens.', { progress: [100, 100], sub: 'Resolve' });
      task(function* song() {
        yield say('sirensSong');
        yield 9;
        yield say('sirensSong2');
        yield 10;
        yield say('sirensSong');
      });
      while (S.t < end) {
        const f = 1 - (end - S.t) / DUR; // 0 → 1 as the ship passes
        const sz = sirensAt[2] - 70 + 140 * f;
        if (g) g.position.z = sz - sirensAt[2];
        const sx = sirensAt[0];
        const pl = player();
        // Bearing to the Sirens (yaw convention: forward = (−sin, −cos)).
        const want = yawTo(sx - pl.pos.x, sz - pl.pos.z);
        const off = angleDiff(want, pl.yaw);
        // The song drags the eyes toward them, harder as the ship comes abreast.
        const pull = (0.22 + 0.5 * Math.sin(Math.PI * f)) * 0.2;
        pl.yaw += clamp(off, -1, 1) * pull * 0.2;
        const looking = Math.abs(off) < 0.6;
        resolve += (looking ? -22 : 6) * 0.2;
        resolve = clamp(resolve, 0, 100);
        if (resolve <= 0) {
          broke++;
          yield say('sirensStrain', 'sirensTighter');
          resolve = 45;
        }
        progress([Math.round(resolve), 100], broke ? `Resolve · bound tighter ×${broke}` : 'Resolve');
        S.stats.resolve = resolve;
        // The song from the island: strongest abreast, and louder in his ears as his resolve fails.
        sound('setLure', clamp(Math.sin(Math.PI * f) * 0.75 + (1 - resolve / 100) * 0.25 + (looking ? 0.1 : 0), 0, 1), [sx, 2, sz]);
        yield 0.2;
      }
      sound('setLure', 0);
      clearObjective();
      p.moveLocked = false;
      S.stats.broke = broke;
      if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false);
      yield say('sirensPast');
      complete();
    },

    *scylla() {
      const m = S.markers;
      const cave = mk(m, 'scyllaCave', [-14, 12, -4]);
      const p = player();
      const start = mk(m, 'bow', [0, 0, -5]);
      p.pos.set(start[0], 0, start[2] + 1.5);
      p.yaw = 0;
      const rowers = seatRowers();
      const shipS = ctx.world.set && ctx.world.set('ship');
      if (shipS) { shipS.setSail && shipS.setSail(0.05); shipS.setRowing && shipS.setRowing(1); }
      music('lastStand');
      ambience('sea');
      yield say('scyllaArm', 'scyllaWarn', 'charybdis');
      const DUR = 70;
      const end = S.t + DUR;
      let taken = 0;
      let repelled = 0;
      objective('Strike Scylla\'s heads before they snatch your men', { progress: [0, DUR], sub: 'Lost 0 · Driven back 0' });
      // Six heads, each on its own cycle: hover at the cave, dart at a rower (or at Odysseus), snap.
      const heads = [];
      for (let i = 0; i < 6; i++) {
        const h = npc('scyllaHead', cave[0] + 2, cave[2] + (i - 2.5) * 1.4, { team: 'persian', hp: 1e6, scripted: true, fly: true, y: cave[1] + (i % 3) });
        h.hpHidden = true; // Scylla is no mortal thing (12.118): a blow drives a head off, never kills it
        if (h.visual && h.visual.setAnchor) h.visual.setAnchor(cave[0], cave[1], cave[2]);
        h.home = new THREE.Vector3(cave[0] + 3 + (i % 2) * 1.5, cave[1] - 1 + (i % 3) * 1.2, cave[2] + (i - 2.5) * 1.6);
        h.pos.copy(h.home);
        h.cycle = 3 + i * 1.7;
        h.phase = 'hover';
        h.prey = null;
        heads.push(h);
      }
      let struckHead = null;
      on('hit', (e) => {
        if (e && e.byPlayer && e.target && e.target.kind === 'scyllaHead') struckHead = e.target;
      });
      on('spearImpact', (e) => {
        if (e && e.target && e.target.kind === 'scyllaHead') struckHead = e.target;
      });
      const pick = () => {
        const live = rowers.filter((r) => r.alive && !r.marked);
        if (!live.length || ctx.rng.next() < 0.25) return 'player';
        return live[Math.floor(ctx.rng.next() * live.length)];
      };
      const tmp = new THREE.Vector3();
      while (S.t < end) {
        const dt = 0.05;
        for (const h of heads) {
          if (struckHead === h && h.phase !== 'recoil') {
            h.phase = 'recoil';
            h.t = 0;
            if (h.prey && h.prey !== 'player') h.prey.marked = false;
            h.prey = null;
            repelled++;
            play(h, 'recoil');
          }
          if (h.phase === 'hover') {
            h.cycle -= dt;
            tmp.copy(h.home);
            tmp.y += Math.sin(S.t * 1.3 + h.id) * 0.4;
            h.pos.lerp(tmp, 0.08);
            if (h.cycle <= 0) {
              h.prey = pick();
              if (h.prey !== 'player') h.prey.marked = true;
              h.phase = 'dart';
              h.t = 0;
              play(h, 'attack');
            }
          } else if (h.phase === 'dart') {
            h.t += dt;
            const tgt = h.prey === 'player' ? player() : h.prey;
            if (!tgt || tgt.alive === false) {
              h.phase = 'recoil';
              h.t = 0;
              continue;
            }
            tmp.set(tgt.pos.x, 1.4, tgt.pos.z);
            // Slower over the last stretch: the moment to strike.
            h.pos.lerp(tmp, h.t < 1.2 ? 0.035 : 0.05);
            h.facing = Math.atan2(tmp.x - h.pos.x, tmp.z - h.pos.z);
            if (h.pos.distanceTo(tmp) < 0.7 || h.t > 3.2) {
              if (h.prey === 'player') {
                if (ctx.combat && ctx.combat.actorStrike) ctx.combat.actorStrike(h, { target: 'player', kind: 'melee', damage: 18, reach: 2.2, halfAngle: 1.4, heavy: false });
              } else {
                const r = h.prey;
                taken++;
                ev.emit('storyFx', { kind: 'snatch', at: [r.pos.x, 1.2, r.pos.z] });
                vanish(r);
                if (taken === 1) bark('scyllaCry');
              }
              play(h, 'snatch');
              h.phase = 'recoil';
              h.t = 0;
              h.prey = null;
            }
          } else if (h.phase === 'recoil') {
            h.t += dt;
            h.pos.lerp(h.home, 0.06);
            if (h.t > 1.4) {
              h.phase = 'hover';
              h.cycle = 2.2 + ctx.rng.next() * 3.5 - Math.min(1.2, (S.t / DUR) * 1.2);
            }
          }
          if (struckHead === h) struckHead = null;
        }
        progress([Math.round(DUR - (end - S.t)), DUR], `Lost ${taken} · Driven back ${repelled}`);
        yield dt;
      }
      for (const h of heads) vanish(h);
      S.stats.taken = taken;
      S.stats.repelled = repelled;
      clearObjective();
      yield say(taken >= 6 ? 'scyllaStrikes' : 'scyllaSaved');
      complete();
    },

    *thrinacia(from) {
      // A retry after a death at sea starts aboard (checkpoint('storm') below).
      if (from === 'storm') {
        yield* thrinStorm([], true);
        return;
      }
      // ---- I. The hungry month (Od. 12.260-332): keep the men from the god's cattle ----
      const m = S.markers;
      const isle = ctx.world && ctx.world.set ? ctx.world.set('thrinacia') : null;
      if (isle && isle.reset) isle.reset();
      const fire = mk(m, 'fire', [0.4, 0, 7.6]);
      const seats = mkList(m, 'seats', null) || Array.from({ length: 7 }, (_, i) => [fire[0] + 2 * Math.cos(i * 0.8 + 2), 0, fire[2] + 2 * Math.sin(i * 0.8 + 2)]);
      const edge = mkList(m, 'edge', null) || [[0.6, 0, -24]];
      const altar = mk(m, 'altar', [-2.4, 0, -64.9]);
      const boat = mk(m, 'ship', [2.2, 0, 12.2]);
      const start = mk(m, 'start', [1.6, 0, 10.8]);
      const spits = (isle && isle.spits) || [fire[0], 0.9, fire[2]];
      const p = player();
      p.pos.set(start[0], 0, start[2]);
      p.yaw = 0;
      music('title');
      ambience('pasture');
      const crew = seats.map((s, i) => {
        const a = npc('spartan', s[0], s[2], { team: 'greek', facing: Math.atan2(fire[0] - s[0], fire[2] - s[2]), name: i === 2 ? 'Eurylochus' : '' });
        a.seat = s;
        a.mode = 'sit';
        play(a, 'sit', { loop: true });
        return a;
      });
      const sitDown = (a) => {
        a.mode = 'sit';
        a.hasGoal = false;
        a.pos.x = a.seat[0];
        a.pos.z = a.seat[2];
        faceTo(a, fire[0], fire[2]);
        play(a, 'sit', { loop: true });
      };
      const sendBack = (a) => {
        a.mode = 'back';
        a.gx = a.seat[0];
        a.gz = a.seat[2];
        a.hasGoal = true;
        a.goalRun = false;
        a.goalR = 0.35;
        a.speedMul = 1;
      };
      /** The men's comings and goings; returns the man who reached the herd, if one did. */
      const stepCrew = (now, hunger, pace) => {
        for (const a of crew) {
          if (!a.alive) continue;
          if (a.mode === 'rising' && now >= a.modeAt) {
            a.mode = 'stray';
            a.gx = a.goalPt[0];
            a.gz = a.goalPt[2];
            a.hasGoal = true;
            a.goalRun = false;
            a.goalR = 0.3;
            // 1.0 m/s when they first weaken, 1.5 m/s at the month's end (Legend: faster still).
            a.speedMul = (0.72 + 0.36 * (hunger / 100)) / Math.sqrt(pace);
          } else if (a.mode === 'stray') {
            if (Math.hypot(a.pos.x - a.gx, a.pos.z - a.gz) < 0.9) return a;
          } else if (a.mode === 'back' && Math.hypot(a.pos.x - a.seat[0], a.pos.z - a.seat[2]) < 0.5) sitDown(a);
        }
        return null;
      };
      yield say('thrinLand', 'thrinOath', 'thrinMonth');

      const d = ctx.settings && ctx.settings.difficulty;
      const pace = d === 'story' ? 1.4 : d === 'legend' ? 0.78 : 1;
      const maxOut = d === 'story' ? 1 : d === 'legend' ? 3 : 2;
      const MONTH = 100;
      const t0 = S.t;
      let hunger = 10;
      let nextAt = S.t + 5;
      let turned = 0;
      let gulls = 0;
      let lastT = S.t;
      let shown = '';
      let told = false;
      const arrows = [];
      on('playerArrow', (e) => {
        if (e && e.phase === 'loosed' && e.projectile && e.projectile.pos) arrows.push({ pr: e.projectile, last: e.projectile.pos.clone(), at: S.t });
      });
      const hunt = isle && isle.hunt;
      const dir = new THREE.Vector3();
      objective('Keep your men from the cattle of the Sun', { progress: [1, 30], sub: 'Bring down gulls with the bow to feed them' });
      while (S.t - t0 < MONTH) {
        const now = S.t;
        const dt = Math.min(0.1, now - lastT);
        lastT = now;
        const day = Math.min(30, 1 + Math.floor(((now - t0) / MONTH) * 30));
        hunger = Math.min(100, hunger + dt * 0.85);
        // A hungry man gets up from the fire and makes for the herd.
        const out = crew.filter((a) => a.alive && (a.mode === 'stray' || a.mode === 'rising')).length;
        if (now >= nextAt && out < maxOut) {
          const sitting = crew.filter((a) => a.alive && a.mode === 'sit');
          if (sitting.length) {
            const a = sitting[Math.floor(ctx.rng.next() * sitting.length)];
            a.mode = 'rising';
            a.modeAt = now + 0.9;
            a.goalPt = edge[Math.floor(ctx.rng.next() * edge.length)];
            play(a, 'getup');
            if (turned < 2 || ctx.rng.next() < 0.25) bark(ctx.rng.next() < 0.5 ? 'thrinStray' : 'thrinStray2');
          }
          nextAt = now + (15 - 9.5 * (hunger / 100)) * pace * (0.8 + 0.4 * ctx.rng.next());
        }
        // Odysseus stops a man on his way: he turns back to the fire.
        for (const a of crew) {
          if (!a.alive || (a.mode !== 'stray' && a.mode !== 'rising') || distTo(a) > 2.4) continue;
          sendBack(a);
          turned++;
          bark(['thrinBack', 'thrinBack2', 'thrinBack3'][(turned - 1) % 3]);
          if (turned === 1) {
            task(function* sorry() {
              yield 3.2;
              bark('thrinSorry');
            });
          }
        }
        if (stepCrew(now, hunger, pace)) {
          // One reached the herd: the oath is broken (12.300).
          fail('Your men laid hands on the cattle of the Sun.');
          return;
        }
        // The bow: every gull brought down is food for the men.
        if (hunt) {
          for (let i = arrows.length - 1; i >= 0; i--) {
            const ar = arrows[i];
            const hit = hunt.hitTest(ar.last, ar.pr.pos, 0.85);
            if (hit >= 0) {
              hunt.shoot(hit, ar.pr.vel ? dir.copy(ar.pr.vel).normalize() : null);
              gulls++;
              hunger = Math.max(0, hunger - 24);
              if (!told) {
                told = true;
                say('thrinBird');
              } else bark('thrinFed');
              arrows.splice(i, 1);
              continue;
            }
            ar.last.copy(ar.pr.pos);
            if (!ar.pr.alive || now - ar.at > 4) arrows.splice(i, 1);
          }
        }
        // The beam stands over the man nearest the herd.
        let lead = null;
        for (const a of crew) if (a.alive && (a.mode === 'stray' || a.mode === 'rising') && (!lead || a.pos.z < lead.pos.z)) lead = a;
        if (markerTarget !== lead) setMarker(lead, 0);
        const sub = `Hunger ${Math.round(hunger)}% · Turned back ${turned} · Gulls ${gulls}`;
        if (sub + day !== shown) {
          shown = sub + day;
          progress([day, 30], sub);
        }
        yield 0;
      }
      S.stats.turned = turned;
      S.stats.gulls = gulls;

      // ---- II. The sleep and the slaughter (12.333-396) ----
      for (const a of crew) if (a.alive && a.mode !== 'sit') sendBack(a);
      clearObjective();
      task(function* settle() {
        while (S.state === 'playing' && crew.some((a) => a.alive && a.mode === 'back')) {
          stepCrew(S.t, 0, 1);
          yield 0.1;
        }
      });
      yield say('thrinPray');
      objective('Go up into the island to pray', { marker: altar });
      yield reach(altar, 2.4);
      clearObjective();
      p.moveLocked = true;
      yield say('thrinSleep');
      // The gods pour sleep on his eyes: the screen goes dark, and he hears the men at the fire.
      const night = ['eurylochusHunger', 'eurylochusCattle', 'thrinSlaughter'];
      const hold = night.reduce((s, k) => s + lineSeconds(line(k) || {}, clipsPlay()), 0) + 1.2;
      curtain(2.2, hold, 2.4);
      yield 2.4;
      // In the dark the night passes: dawn, the best of the near herd gone, meat on the spits.
      if (ctx.world.setTimeOfDay) ctx.world.setTimeOfDay('dawn');
      if (isle && isle.setFeast) isle.setFeast(true);
      crew.forEach((a, i) => {
        if (!a.alive) return;
        const ang = (i / crew.length) * PI * 2 + 0.3;
        const r = i % 2 ? 1.6 : 2.3;
        a.hasGoal = false;
        a.mode = 'feast';
        a.pos.x = fire[0] + Math.cos(ang) * r;
        a.pos.z = fire[2] + Math.sin(ang) * r;
        faceTo(a, fire[0], fire[2]);
        play(a, i % 3 === 0 ? 'drink' : i % 3 === 1 ? 'sit' : 'cheer', { loop: i % 3 !== 2 });
      });
      p.pos.set(altar[0] - 0.4, 0, altar[2] + 1.4);
      p.yaw = PI;
      yield say(...night);
      yield 2.2;
      p.moveLocked = false;
      yield say('thrinWake', 'thrinGroan');
      objective('Go down to the ship', { marker: fire });
      // What the gods said meanwhile (Odysseus had it from Calypso, who had it from Hermes: 12.389-390).
      say('lampetie', 'heliosAnger', 'zeusPromise');
      yield reach(fire, 4.6);
      clearObjective();
      yield say('thrinRebuke');
      // The omen: the hides crawl, and the meat lows on the spits (12.394-396).
      task(function* omen() {
        for (let f = 0; f <= 1.001 && S.state === 'playing'; f += 0.04) {
          if (isle && isle.setOmen) isle.setOmen(f);
          yield 0.1;
        }
      });
      task(function* lowing() {
        for (let k = 0; k < 6 && S.state === 'playing'; k++) {
          sound('play', 'low', { at: { x: spits[0], y: spits[1], z: spits[2] }, variant: 1, volume: 0.95, rate: 0.78 + ctx.rng.next() * 0.14, send: 0.4, prio: 3 });
          yield 1.7 + ctx.rng.next() * 1.3;
        }
      });
      crew.forEach((a, i) => {
        // The men start up from the feast and stare.
        if (a.alive) play(a, i % 3 === 1 ? 'getup' : 'weep');
      });
      yield say('thrinOmen');
      yield 1.2;
      yield say('thrinSail');
      if (isle && isle.setOmen) isle.setOmen(0);
      objective('Board the ship', { marker: boat });
      yield reach(boat, 2.8);

      checkpoint('storm');
      yield* thrinStorm(crew, false);
    },

    *scheria() {
      const m = S.markers;
      const line0 = mk(m, 'throwLine', [0, 0, 0]);
      const marks = mkList(m, 'marks', [[-1, 0, -22], [1, 0, -25], [0, 0, -28]]);
      const best = Math.max(...marks.map((k) => Math.hypot(k[0] - line0[0], k[2] - line0[2])));
      player().pos.set(line0[0], 0, line0[2]);
      player().yaw = 0;
      music('title');
      ambience('games');
      for (let i = 0; i < 5; i++) {
        const a = npc('phaeacian', -6 + (i % 2) * 0.8, 2 - i * 1.5, { team: 'neutral', facing: PI / 2 });
        play(a, 'cheer');
      }
      sound('crowdSwell', 0.7);
      yield say('scheriaGames', 'euryalusTaunt', 'scheriaStone');
      objective('Hurl the discus past every Phaeacian mark', { sub: `Their best: ${best.toFixed(1)} m`, marker: marks[marks.length - 1] });
      let tries = 0;
      let bestThrow = 0;
      let landed = null;
      on('discus', (e) => {
        if (e && e.phase === 'landed') landed = e;
      });
      while (true) {
        landed = null;
        yield () => landed !== null;
        tries++;
        bestThrow = Math.max(bestThrow, landed.distance || 0);
        ev.emit('storyFx', { kind: 'mark', at: landed.point ? [landed.point.x, 0, landed.point.z] : null, distance: landed.distance });
        if (landed.distance > best) break;
        progress(null, `${landed.distance.toFixed(1)} m · their best ${best.toFixed(1)} m · aim higher, throw harder`);
        bark('scheriaShort');
        yield 1.2;
      }
      S.stats.discus = bestThrow;
      clearObjective();
      yield say('scheriaFar');
      yield say('euryalusSword');
      complete();
    },

    *irus() {
      const m = S.markers;
      const ring = mk(m, 'ring', [0, 0, -6]);
      const irusAt = mk(m, 'irus', [0, 0, -9]);
      player().pos.set(ring[0], 0, ring[2] + 3);
      player().yaw = 0;
      music('battle');
      ambience('courtyard');
      // The suitors stand round in a ring.
      for (let i = 0; i < 7; i++) {
        const ang = (i / 7) * 2 * PI;
        const a = npc('suitor', ring[0] + Math.sin(ang) * 5.2, ring[2] + Math.cos(ang) * 5.2, { team: 'neutral', facing: ang + PI });
        play(a, 'cheer');
        S.crowd = S.crowd || [];
        S.crowd.push(a);
      }
      sound('crowdSwell', 0.8);
      yield say('irusChallenge', 'antinousPrize', 'irusGird');
      const irus = enemy('irus', irusAt[0], irusAt[2], { name: 'Irus' });
      objective('Box the beggar Irus', { marker: irus });
      task(function* cheers() {
        while (S.state === 'playing') {
          yield 3 + ctx.rng.next() * 3;
          const c = S.crowd[Math.floor(ctx.rng.next() * S.crowd.length)];
          if (c && c.alive) {
            play(c, 'cheer');
            sound('crowdSwell', 0.4 + ctx.rng.next() * 0.4);
          }
        }
      });
      bark('irusBox');
      yield allDead([irus]);
      clearObjective();
      yield say('irusDown', 'irusEnd');
      complete();
    },

    *bow() {
      const m = S.markers;
      const threshold = mk(m, 'threshold', [0, 0, 9]);
      const rings = mkList(m, 'axeRings', Array.from({ length: 12 }, (_, i) => [0, 1.2, 3.5 - i * 1.0]));
      const antAt = mk(m, 'antinous', [-3, 0, -6]);
      const suitorsAt = mk(m, 'suitors', [0, 0, -5]);
      const store = mk(m, 'storeroom', [-5.5, 0, -2]);
      const p = player();
      p.pos.set(threshold[0], 0, threshold[2]);
      p.yaw = 0;
      p.aimAssistOff = true;
      gear({ bowMul: 1.5, bowPierce: true });
      music('title');
      ambience('hall');
      // The suitors feast at their tables.
      const suitors = [];
      for (let i = 0; i < 8; i++) {
        const side = i % 2 ? 1 : -1;
        const a = npc('suitor', suitorsAt[0] + side * (2.5 + (i % 3) * 0.8), suitorsAt[2] - Math.floor(i / 2) * 2, { team: 'neutral', facing: -side * PI / 2 });
        play(a, i % 3 ? 'sit' : 'cheer', i % 3 ? { loop: true } : {});
        suitors.push(a);
      }
      const antinous = npc('lord', antAt[0], antAt[2], { team: 'persian', hp: 60, facing: PI, name: 'Antinous' });
      play(antinous, 'sit', { loop: true });
      yield say('bowFail', 'bowAsk', 'bowString', 'bowThunder');
      // The contest: one arrow straight down the line of the twelve rings.
      // He shot from where he sat, on his stool at the threshold (21.420).
      p.moveLocked = true;
      objective('Shoot through the twelve axes', { sub: 'Aim down the line of rings. Draw fully, then loose.', marker: rings[rings.length - 1] });
      let through = false;
      let loosed = null;
      on('playerArrow', (e) => {
        if (e && e.phase === 'loosed') loosed = e;
      });
      let tries = 0;
      while (!through) {
        loosed = null;
        if (p.setLoadout) p.setLoadout({ sword: false, shield: false, spears: 0, bow: true, arrows: 1, weapon: 'bow' });
        yield () => loosed !== null;
        tries++;
        through = passesRings(loosed, rings);
        if (!through) {
          bark('bowMiss');
          progress(null, `Missed (try ${tries}). Line the arrow up with the first ring and the last.`);
          yield 1.5;
        }
      }
      S.stats.axeTries = tries;
      p.moveLocked = false;
      ev.emit('storyFx', { kind: 'axes' });
      yield say('bowThrough');
      clearObjective();
      // The slaying of the suitors.
      music('lastStand');
      // The feast's talk dies: only the hearth, and the fight.
      ambience('hallSilent');
      yield say('stripped', 'anotherMark');
      if (p.setLoadout) p.setLoadout({ sword: true, shield: false, spears: 0, bow: true, arrows: 16, weapon: 'bow' });
      p.aimAssistOff = false;
      antinous.scripted = false;
      play(antinous, 'drink');
      yield say('antinousCup');
      objective('Antinous', { marker: antinous });
      yield allDead([antinous]);
      clearObjective();
      // The suitors spring up: they become foes.
      for (const a of suitors) vanish(a);
      ai().spawnAlly && ['telemachus', 'herdsman', 'herdsman'].forEach((k, i) => ai().spawnAlly([-1.4, 1.4, 2.6][i], { kind: k, name: ['Telemachus', 'Eumaeus', 'Philoetius'][i], variant: ['armed', 'eumaeus', 'philoetius'][i] }));
      yield say('dogs', 'eurymachus');
      objective('Slay the suitors');
      let wave = [...band('suitor', 5, suitorsAt[0], suitorsAt[2], 3), enemy('lord', suitorsAt[0], suitorsAt[2] - 3, { name: 'Eurymachus' })];
      yield () => allDead(wave)() || (p.arrows === 0 && hostilesAlive() < 3);
      yield () => p.arrows === 0 || allDead(wave)();
      yield say('arrowsOut', 'telemachusArms');
      if (p.setLoadout) p.setLoadout({ sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' });
      gear({ armor: 0.2 });
      wave = wave.filter((a) => a.alive).concat(band('suitor', 4, suitorsAt[0], suitorsAt[2] - 2, 3));
      yield allDead(wave);
      yield say('melanthius');
      wave = [...band('lord', 3, store[0] + 1.5, store[2], 1.5), ...band('suitor', 3, suitorsAt[0], suitorsAt[2] - 4, 3)];
      task(function* aegisTask() {
        yield 12;
        yield say('aegis');
        ev.emit('storyFx', { kind: 'aegis' });
        // The suitors' wits are scattered: they falter.
        for (const a of ctx.actors) if (a.alive && a.team === 'persian') a.speedMul = 0.55;
        const pl = player();
        if (Number.isFinite(pl.rage)) {
          pl.rage = 100;
          ctx.actions.push({ type: 'rage', src: 'story' });
        }
      });
      yield allDead(wave);
      yield () => hostilesAlive() === 0;
      clearObjective();
      yield say('hallEnd');
      complete();
    },

    *laertes() {
      const m = S.markers;
      const foes = mk(m, 'kinsmen', [0, 0, -30]);
      const lae = mk(m, 'laertes', [-2.6, 0, 0]);
      music('lastStand');
      ambience('orchard');
      const kin = [['telemachus', 'Telemachus'], ['laertes', 'Laertes'], ['herdsman', 'Eumaeus'], ['herdsman', 'Philoetius']];
      const xs = [-2.6, -1.4, 1.4, 2.6];
      let laertes = null;
      kin.forEach(([k, n], i) => {
        const a = ai().spawnAlly(xs[i], { kind: k, name: n });
        if (k === 'laertes') laertes = a;
      });
      void lae;
      yield say('laertesMeet', 'kinsmenCome');
      objective('Stand with your father and your son');
      const eup = enemy('eupeithes', foes[0], foes[2] - 4, { name: 'Eupeithes' });
      let wave = band('kinsman', 5, foes[0], foes[2] + 6, 3.5);
      yield allDead(wave);
      yield say('laertesJoy');
      // Laertes' spear: Athena breathes strength into the old man.
      if (laertes && laertes.alive) play(laertes, 'throw');
      yield 0.6;
      if (eup.alive) {
        const tgt = eup.pos.clone();
        ev.emit('storyFx', { kind: 'laertesSpear', at: [tgt.x, 1.6, tgt.z], from: laertes ? [laertes.pos.x, 1.6, laertes.pos.z] : null });
        slay(eup);
      }
      yield say('laertesSpear');
      wave = band('kinsman', 4, foes[0], foes[2] + 4, 3);
      yield 6;
      yield say('athena');
      // Athena's cry: the kinsmen drop their arms and flee.
      for (const a of ctx.actors) {
        if (!a.alive || a.team !== 'persian') continue;
        a.role = 'npc';
        a.state = 'idle';
        a.gx = a.pos.x;
        a.gz = a.pos.z - 40;
        a.hasGoal = true;
        a.goalRun = true;
        a.goalR = 1;
      }
      ev.emit('storyFx', { kind: 'thunderbolt', at: [0, 0, -12] });
      yield say('zeusBolt', 'athenaPeace');
      for (const a of ctx.actors) if (a.alive && a.team === 'persian') vanish(a);
      yield say('peace');
      complete();
    },
  };

  /** Seats the crew at the oars (the ship set's rower spots). */
  function seatRowers() {
    const spots = mkList(S.markers, 'rowers', null) || Array.from({ length: 8 }, (_, i) => [i % 2 ? 0.9 : -0.9, 0, -5 + Math.floor(i / 2) * 2.4]);
    return spots.map((s) => {
      const a = npc('spartan', s[0], s[2], { team: 'greek', facing: PI, scripted: true, variant: 'rower' });
      a.pos.y = Number.isFinite(s[1]) ? s[1] : 0;
      play(a, 'row', { loop: true });
      return a;
    });
  }

  /** A glowing bolt from Circe's wand toward the player: the shield turns it, else it stings. */
  function spellBolt(caster) {
    if (!ctx.scene) return;
    const mesh = new THREE.Mesh(new THREE.SphereGeometry(0.16, 12, 8), new THREE.MeshBasicMaterial({ color: 0xc9a0ff, transparent: true, opacity: 0.9, blending: THREE.AdditiveBlending, depthWrite: false }));
    mesh.position.set(caster.pos.x, 1.5, caster.pos.z);
    ctx.scene.add(mesh);
    task(function* fly() {
      const v = new THREE.Vector3();
      for (let t = 0; t < 4 && S.state === 'playing'; t += 0.03) {
        const pl = player();
        v.set(pl.pos.x - mesh.position.x, 1.45 - mesh.position.y, pl.pos.z - mesh.position.z);
        const d = v.length();
        if (d < 0.5) {
          const blocked = pl.shieldRaise > 0.6 && Math.abs(angleDiff(yawTo(caster.pos.x - pl.pos.x, caster.pos.z - pl.pos.z), pl.yaw)) < 1.1;
          if (blocked) ev.emit('block', { by: 'player', attacker: caster, point: mesh.position.clone(), perfect: false, kind: 'spell' });
          else if (pl.damage) pl.damage(9, { from: caster, kind: 'spell' });
          break;
        }
        mesh.position.addScaledVector(v, Math.min(1, (9 * 0.03) / d));
        yield 0.03;
      }
      ctx.scene.remove(mesh);
      mesh.geometry.dispose();
      mesh.material.dispose();
    });
  }

  /** Whether a loosed arrow's straight line passes through every ring (the contest of the axes). */
  /**
   * Whether a loosed arrow runs down the line of axe rings: its direction lies within ~1.8° of the
   * line from the bow to the middle of the row, and it was drawn with some strength. (Exact ring by
   * ring geometry leaves a window under a degree, too fine for a phone; Homer's archer never missed.)
   */
  function passesRings(e, rings) {
    if (!e || !e.origin || !e.dir || !rings.length) return false;
    if ((e.power ?? 1) < 0.45) return false;
    const o = e.origin;
    const d = e.dir;
    const a = rings[0];
    const b = rings[rings.length - 1];
    const mx = (a[0] + b[0]) / 2 - o.x, my = (a[1] + b[1]) / 2 - o.y, mz = (a[2] + b[2]) / 2 - o.z;
    const ml = Math.hypot(mx, my, mz) || 1;
    const dl = Math.hypot(d.x, d.y, d.z) || 1;
    const cos = (mx * d.x + my * d.y + mz * d.z) / (ml * dl);
    return cos > Math.cos((1.8 * Math.PI) / 180);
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
    S.checkpoint = { index: S.index, part };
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
    const cur = pf.storage.load('odyssey.progress', null);
    const rec = progressRecord(n);
    // Further than the save, or the voyage's end (done) on a save at the last chapter.
    if (!cur || rec.chapter > progressChapter(cur) || (rec.done && !cur.done)) pf.storage.save('odyssey.progress', rec);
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
    S.state = 'playing';
    S.t = 0;
    S.tasks = [];
    S.objective = null;
    S.overAt = -1;
    S.completeAt = -1;
    S.stats = { attacked: false };
    S.crowd = [];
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
      applyEarnedGear();
      loadout(c.loadout);
    }
    if (ctx.viewmodel && ctx.viewmodel.setHidden) ctx.viewmodel.setHidden(false);
    card(c.title, from ? from.kicker : c.kicker, c.book, 4.5);
    // A resumed chapter opens in its checkpoint's place (the storm: the sea), not the chapter's first.
    const place = (from && from.place) || PLACES[c.id] || null;
    ev.emit('chapterStart', { chapter: S.index + 1, id: c.id, title: c.title, tier: c.tier, place, resume });
    S.gen = scripts[c.id] ? scripts[c.id](resume) : (function* none() {})();
    const parts = SCRIPT_PARTS[c.id] || {};
    prefetchLines(resume && parts[resume] ? [parts[resume]] : [scripts[c.id], ...Object.values(parts)].filter(Boolean));
    S.main = { gen: S.gen, waiter: wait(1.2) };
    on('playerDeath', onDeath);
    on('swing', () => {
      S.stats.attacked = true;
      S.stats.swingAt = S.t;
    });
  }

  function onDeath() {
    if (S.state !== 'playing' && S.state !== 'failing') return;
    S.state = 'failing';
    S.overAt = S.t + GAME_OVER_DELAY;
    clearObjective();
  }

  function stop() {
    for (const fn of cleanups.splice(0)) fn();
    S.state = 'idle';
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
      p.aimAssistOff = false;
      if (p.setDeck) p.setDeck(null);
    }
    // Every mode change stops the story before player.reset() (main.js resetAll), so clearing the
    // gear here keeps it out of the Palaestra and the title, and start() rebuilds it for a chapter.
    resetGear();
  }

  function update(gdt) {
    const dt = gdt > 0 ? gdt : 0;
    updateMarker(dt);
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
      S.state = 'done';
      const p = player();
      const last = S.index + 1 >= CHAPTERS.length;
      ev.emit('chapterComplete', { id: S.chapter.id, number: S.index + 1, next: last ? null : S.index + 2, kills: p ? p.kills : 0, score: p ? p.score : 0, stats: { ...S.stats } });
    }
  }

  return {
    start,
    stop,
    update,
    ready() {},
    complete,
    fail,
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
