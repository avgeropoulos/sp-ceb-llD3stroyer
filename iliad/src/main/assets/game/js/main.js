// Odyssey: bootstrap, shared ctx, game loop and mode state machine (DESIGN.md §4, §10, §14, §15).
import * as THREE from 'three';
import { EventBus } from './core/events.js';
import { createRng, clamp } from './core/math.js';
import { GRIP_IDS, DEFAULT_GRIP, effectiveGrip, appOrientation, sensitivityKey, flipKeys, migrateSettings } from './core/grip.js';
import { MotionWatchdog } from './core/motionctl.js';
import { createPlatform } from './platform.js';
import { MotionFrames } from './motion/frames.js';
import { GestureRecognizer } from './motion/gestures.js';
import { synthesize } from './motion/synth.js';
import { createTextures } from './gfx/textures.js';
import { createWorld } from './gfx/world.js';
import { createCharacters } from './gfx/characters.js';
import { createFx } from './gfx/fx.js';
import { cameraFov } from './gfx/framing.js';
import { createViewmodel } from './gfx/viewmodel.js';
import { createAudio } from './audio/audio.js';
import { createCombat } from './game/combat.js';
import { createAI } from './game/ai.js';
import { createPlayer } from './game/player.js';
import { createStory } from './game/story.js';
import { createLedger } from './game/ledger.js';
import { CHAPTERS } from './game/chapters.js';
import { VALIDATORS, LOG_KEY, LOG_MAX, logEntry, appendLog } from './game/saves.js';
import { createStoryHud } from './ui/story-hud.js';
import { createVoyage } from './ui/voyage.js';
import { createHud, Dissolve } from './ui/hud.js';
import { createMenus } from './ui/menus.js';
import { createInput } from './ui/input.js';
import { createTraining } from './ui/training.js';
import { createUpdates } from './ui/updates.js';
import { createThirdPerson, VIEW } from './gfx/thirdperson.js';
import { createGamepad } from './ui/gamepad.js';

const params = new URLSearchParams(location.search);
const MANUAL = params.get('manual') === '1';
// Tests (?debug, ?manual) see a fight's exceptions; players get the battle guard in frame().
const RETHROW = params.has('debug') || params.has('manual');

const DEFAULT_SETTINGS = {
  control: 'touch',
  difficulty: 'hero', // 'story' | 'hero' | 'legend': damage the player takes (game/player.js)
  sensitivity: 1.0,
  gyroLook: true,
  aimAssist: true,
  leftHanded: false,
  haptics: true,
  cameraMotion: 'full', // 'full' | 'reduced' | 'off': head bob, sway and jolts (core/comfort.js)
  voice: true,
  blood: true,
  helmetView: true,
  quality: 'auto',
  master: 0.9,
  music: 0.55,
  sfx: 1.0,
  sensorDebug: false,
  safetyAccepted: false,
  motionFlipX: false, // a mirrored sensor setup: swing directions left↔right (dir → π − dir)
  motionFlipY: false, // ... and up↔down (dir → −dir)
  // The grips (docs-hilt-grip.md §A.1). Every reader goes through core/grip.js.
  grip: DEFAULT_GRIP, // 'hilt' | 'window'. Motion only; touch ignores it
  gripChosen: false, // the grip chooser has been answered
  sensitivityHilt: 1.0, // the hilt grip's own sensitivity; `sensitivity` stays the window grip's
  motionFlipXHilt: false, // the hilt grip's own mirrored-setup flips (flipKeys); motionFlipX/Y stay the window grip's
  motionFlipYHilt: false,
  dragLook: true, // buttons layout: drag the middle of the screen to look around
  lockAuto: true, // hilt: the lock turns to an attacker the shield can't cover
  hiltFingerStrip: 44, // px (44–120): the finger-side reject strip, widened by the Palaestra grip check
  hiltAgogeDone: false, // the hilt Palaestra has been finished once
  hiltSafetyAccepted: false, // the hilt safety screen has been accepted
};

const PIXEL_RATIO_CAP = { low: 1.0, medium: 1.25, high: 1.5 };
const PROBE_KINDS = [
  'spartan', 'levy', 'archer', 'captain', 'dummy', 'helot', 'cicone', 'chieftain', 'lord', 'athena',
  'achilles', 'odysseus', 'ajax', 'menelaus', 'diomedes', 'antilochus', 'hector', 'paris',
  'thracian', 'rhesus', 'dolon', 'lycaon', 'thersites',
  'achaean', 'myrmidon', 'trojan', 'trojanLord', 'trojanArcher', 'agamemnon', 'thetis',
  'patroclus', 'priam', 'andromache', 'nurse', 'herald', 'ares', 'aphrodite',
  'trojanShield', 'trojanSkirmisher',
];
const PROBE_PROPS = ['dory', 'arrow', 'persianSpear', 'sagaris'];

const hook = { ready: false, errors: [] };
window.__game = hook;
// The local crash log (game/saves.js, Settings › Display › Copy diagnostic report). boot() sets
// logError once the platform exists; errors before that wait in earlyErrors.
let logError = null;
const earlyErrors = [];
function noteError(err) {
  if (logError) logError(err);
  else if (earlyErrors.length < LOG_MAX) earlyErrors.push(err);
}
window.addEventListener('error', (e) => {
  hook.errors.push(`error: ${e.message} @ ${e.filename}:${e.lineno}`);
  noteError(e.error || `${e.message} @ ${e.filename}:${e.lineno}`);
});
window.addEventListener('unhandledrejection', (e) => {
  hook.errors.push(`rejection: ${e.reason && (e.reason.stack || e.reason)}`);
  noteError(e.reason);
});

function bootProgress(text, fraction) {
  window.__bootProgressAt = Date.now();
  const msg = document.getElementById('boot-msg');
  if (msg && text) msg.textContent = text;
  const fill = document.getElementById('boot-fill');
  if (fill && fraction != null) fill.style.width = `${Math.round(clamp(fraction, 0, 1) * 100)}%`;
}

const nextFrame = () => new Promise((resolve) => requestAnimationFrame(() => resolve()));

/** Resolves settings.quality 'auto' (DESIGN.md §15). */
function resolveQuality(setting) {
  if (setting === 'low' || setting === 'medium' || setting === 'high') return setting;
  const cores = navigator.hardwareConcurrency || 8;
  const memory = navigator.deviceMemory || 4;
  return cores <= 4 || memory <= 3 ? 'low' : 'medium';
}

async function boot() {
  bootProgress('Forging bronze…', 0.02);
  const platform = createPlatform();
  // A stored value that fails its validator falls back to its '.bak' copy (platform.storage.load).
  for (const key of Object.keys(VALIDATORS)) platform.storage.validator(key, VALIDATORS[key]);
  let logCtx = null; // ctx, once it exists
  // Each logged error costs a load and a double write of the log, and the loop goes on after an
  // uncaught exception, so an error thrown every frame would write every frame. An error with the
  // same message as the last one, seen again within 1 s, is skipped (and keeps the 1 s window open),
  // and at most LOG_PER_SEC entries are written in any one second.
  const LOG_PER_SEC = 4;
  let logLastMsg = '';
  let logLastAt = -Infinity;
  let logWinAt = -Infinity;
  let logWinCount = 0;
  logError = (err) => {
    try {
      const now = Date.now();
      const msg = err && typeof err === 'object' ? String(err.message || err) : String(err);
      if (msg === logLastMsg && now - logLastAt < 1000) {
        logLastAt = now;
        return;
      }
      if (now - logWinAt >= 1000) {
        logWinAt = now;
        logWinCount = 0;
      }
      if (logWinCount >= LOG_PER_SEC) return;
      logWinCount++;
      logLastMsg = msg;
      logLastAt = now;
      let chapter = null;
      try {
        chapter = logCtx && logCtx.waves ? logCtx.waves.day : null;
      } catch (e) {
        chapter = null;
      }
      const st = platform.updates.state();
      const entry = logEntry(err, {
        t: now,
        version: (st && st.installedName) || '',
        mode: logCtx ? logCtx.mode : 'boot',
        chapter,
        quality: logCtx ? logCtx.quality : '',
        view: VIEW,
      });
      platform.storage.save(LOG_KEY, appendLog(platform.storage.load(LOG_KEY, []), entry));
    } catch (e) {
      /* the log never throws */
    }
  };
  for (const err of earlyErrors.splice(0)) logError(err);
  // A motion player from before the grips keeps the window grip; a new player gets DEFAULT_GRIP.
  const loaded = migrateSettings(platform.storage.load('iliad.settings', {}));
  const stored = loaded && typeof loaded === 'object' && !Array.isArray(loaded) ? loaded : {};
  // Iliad Heroes (third person, a controller): touch underneath, no helmet edge, no gyro look.
  const viewDefaults = VIEW === 'third' ? { control: 'touch', helmetView: false, gyroLook: false } : {};
  const settings = Object.assign({}, DEFAULT_SETTINGS, viewDefaults, stored);
  if (VIEW === 'third' && settings.control === 'motion') settings.control = 'touch';
  if (params.get('control')) settings.control = params.get('control');
  if (params.get('quality')) settings.quality = params.get('quality');
  // ?grip=hilt|window (tests) skips the grip chooser too.
  if (GRIP_IDS.includes(params.get('grip'))) {
    settings.grip = params.get('grip');
    settings.gripChosen = true;
  }
  platform.bindSettings(settings);
  const quality = resolveQuality(settings.quality);

  const canvas = document.getElementById('scene');
  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({
      canvas,
      antialias: quality !== 'low',
      powerPreference: 'high-performance',
      precision: 'highp',
      alpha: false,
      stencil: false,
      depth: true,
      preserveDrawingBuffer: MANUAL,
    });
  } catch (err) {
    window.__engineFail?.('This device has no WebGL 2, which the game needs.');
    throw err;
  }
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.0;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.autoClear = false;
  renderer.info.autoReset = false;

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(70, 16 / 9, 0.1, 2000);
  camera.rotation.order = 'YXZ';
  camera.position.set(0, 1.66, 0);
  const vm = { scene: new THREE.Scene(), camera: new THREE.PerspectiveCamera(60, 16 / 9, 0.01, 10) };

  const actionQueue = [];
  const ctx = {
    THREE,
    renderer,
    scene,
    camera,
    vm,
    events: new EventBus(),
    settings,
    saveSettings() {
      platform.storage.save('iliad.settings', settings);
    },
    platform,
    time: { now: 0, gnow: 0, dt: 0, gdt: 0, pdt: 0, scale: 1, hitStop: 0, playerRealtime: false },
    rng: createRng(Number(params.get('seed')) || (Date.now() % 100000) + 1),
    quality,
    input: {
      moveX: 0,
      moveZ: 0,
      lookYaw: 0,
      lookPitch: 0,
      dragYaw: 0, // buttons layout: a finger dragging the view (rad, consumed by the player each frame)
      dragPitch: 0,
      dragging: 0, // look drags held
      shieldHeld: false,
      shieldPressedAt: -10,
      phoneSettled: true,
      motion: false,
      grip: null, // effectiveGrip(settings): 'hilt' | 'window' | null (touch), kept by ctx.applyControls()
    },
    actions: {
      push: (a) => actionQueue.push(a),
      drain: () => actionQueue.splice(0, actionQueue.length),
      clear: () => {
        actionQueue.length = 0;
      },
    },
    mode: 'boot',
    debug: params.get('debug') === '1',
    motionDemo: false,
    actors: [],
    overlay: document.getElementById('overlay'),
  };
  logCtx = ctx;

  // Motion pipeline (DESIGN.md §5); main.js owns the glue.
  ctx.motionFrames = new MotionFrames({ platformKind: platform.kind });
  // A browser's sensor quirks (axis order, gravity sign, screen angle) are learned once and remembered.
  const CALIB_KEY = 'iliad.calib';
  ctx.motionFrames.importCalibration?.(platform.storage.load(CALIB_KEY, null));
  const saveCalibration = () => {
    const calib = ctx.motionFrames.exportCalibration?.();
    if (calib && calib.confirmed) platform.storage.save(CALIB_KEY, calib);
  };
  ctx.gestures = new GestureRecognizer({
    sensitivity: settings[sensitivityKey(settings)],
    weapon: 'sword',
    gyroRange: platform.motion.info().gyroRange,
  });

  /**
   * Brings everything that depends on the control and the grip in line with the settings
   * (docs-hilt-grip.md §A.6). Call it after any change to `control` or `grip`; setMode calls it
   * on every mode change, so the recognizer, ctx.input.grip and the orientation never disagree.
   *  - the recognizer's grip profile (each setGrip is a no-op if unchanged; a change resets it),
   *  - ctx.input.grip, in every mode (the viewmodel keeps its hilt pose under the pause menu),
   *  - ctx.input.lockOn: the lock-on camera (the hilt grip, the buttons control, Iliad Heroes),
   *  - the effective grip's flips, <html data-grip="hilt|window|none">,
   *  - the app orientation: portrait for the hilt grip in every mode, locked while fighting.
   */
  let gripAttr = '';
  ctx.applyControls = () => {
    const grip = effectiveGrip(settings);
    const g = grip || 'window';
    ctx.motionFrames.setGrip?.(g);
    ctx.gestures.setGrip?.(g);
    ctx.input.grip = grip;
    // The lock-on camera runs where the player can't turn to look (the hilt grip and the buttons)
    // and in the third-person view, whose controller's R3 moves the lock. There the right stick
    // turns the body freely (ctx.input.freeTurn), so the aids for a body that turns only through
    // the lock (volley arrows blocked from any side, ai.js hiltRearGrace) stay off.
    const cantTurn = grip === 'hilt' || settings.control === 'buttons';
    ctx.input.lockOn = cantTurn || VIEW === 'third';
    ctx.input.freeTurn = !cantTurn && VIEW === 'third';
    const flip = !ctx.motionDemo;
    const keys = flipKeys(settings);
    ctx.gestures.setFlip?.(flip && !!settings[keys.x], flip && !!settings[keys.y]);
    const attr = grip || 'none';
    if (attr !== gripAttr) {
      gripAttr = attr;
      document.documentElement.dataset.grip = attr;
    }
    const active = ctx.mode === 'battle' || ctx.mode === 'training';
    platform.lockOrientation(active && settings.control === 'motion', appOrientation(settings));
  };
  ctx.applyControls();

  bootProgress('Weaving cloaks…', 0.06);
  ctx.textures = createTextures(ctx);
  if (ctx.textures.generateAll) {
    await ctx.textures.generateAll((f) => bootProgress('Weaving cloaks…', 0.06 + 0.44 * f));
  }
  bootProgress('Drawing the black ships down to the sea…', 0.52);
  await nextFrame();
  ctx.world = createWorld(ctx);
  bootProgress('Mustering the companions…', 0.62);
  await nextFrame();
  ctx.characters = createCharacters(ctx);
  ctx.fx = createFx(ctx);
  ctx.audio = createAudio(ctx);
  ctx.viewmodel = createViewmodel(ctx);
  ctx.combat = createCombat(ctx);
  ctx.ai = createAI(ctx);
  ctx.player = createPlayer(ctx);
  // The story director stands where the wave director stood (ctx.waves keeps its getters).
  ctx.waves = createStory(ctx);
  ctx.story = ctx.waves;
  ctx.ledger = createLedger(ctx);
  ctx.hud = createHud(ctx);
  ctx.storyHud = createStoryHud(ctx);
  ctx.voyageTotals = { kills: 0, score: 0 };
  ctx.voyage = createVoyage(ctx);
  // The story hides Odysseus' own arms while he is bound to the mast (the Sirens).
  let vmHidden = false;
  ctx.viewmodel.setHidden = (h) => {
    vmHidden = !!h;
  };
  ctx.menus = createMenus(ctx);
  ctx.inputCtl = createInput(ctx);
  ctx.training = createTraining(ctx);
  ctx.updates = createUpdates(ctx);
  ctx.thirdPerson = createThirdPerson(ctx);
  ctx.gamepad = createGamepad(ctx);
  ctx.view = VIEW;
  document.documentElement.dataset.view = VIEW;
  if (VIEW === 'third') {
    const sub = document.querySelector('#menus .mn-subtitle');
    if (sub) sub.textContent = 'Heroes · third person, for a controller';
  }

  // ---- Mode state machine (DESIGN.md §10) ----
  let pausedFrom = 'battle';
  const motionWanted = () => settings.control === 'motion';

  function resetAll(mode) {
    ctx.training.stop();
    ctx.voyage.hide();
    ctx.storyHud.hideAll();
    ctx.waves.stop();
    ctx.ai.clear();
    ctx.combat.reset();
    ctx.world.reset();
    ctx.fx.reset();
    ctx.viewmodel.reset();
    ctx.hud.reset();
    ctx.actions.clear();
    platform.motion.clearInjected();
    ctx.motionFrames.reset();
    ctx.gestures.reset();
    platform.voice.stop();
    ctx.player.reset({ mode });
  }

  function titleScene() {
    // The title: the camp of the Achaeans at dusk, the black ships drawn up, men by the fires.
    try {
      ctx.world.setScene({ base: 'coast', sets: ['camp'], time: 'dusk' });
      const seats = [[-0.4, 8.6, 2.2], [-2.6, 9.9, 1.2], [-1.0, 10.8, 3.6], [1.0, -13.6, -0.6], [-0.6, -15.4, 1.0]];
      seats.forEach(([x, z, f], i) => {
        const a = ctx.ai.spawnNpc('achaean', x, z, { team: 'greek', facing: f, scripted: true, seed: 40 + i, variant: i % 2 ? 'rower' : undefined });
        if (a) ctx.ai.playClip(a, 'sit', { loop: true });
      });
    } catch (err) {
      hook.errors.push(`title scene: ${err && (err.stack || err)}`);
      ctx.world.setTimeOfDay('afternoon');
    }
  }

  ctx.setMode = (mode, opts = {}) => {
    const prev = ctx.mode;
    if (mode === 'paused') {
      if (prev !== 'battle' && prev !== 'training') return;
      pausedFrom = prev;
    }
    if (prev === 'battle' || prev === 'training') saveCalibration();
    ctx.mode = mode;
    ctx.actions.clear();
    ctx.gestures.reset();

    if ((mode === 'battle' || mode === 'training') && !opts.resume) {
      resetAll(mode);
      if (mode === 'battle') {
        // retry: "Fight again" from the fallen screen (a chapter's checkpoint picks it up).
        ctx.waves.start(opts.day ?? 1, { entry: opts.entry ?? 0, retry: !!opts.retry });
        ctx.audio.setAmbience('battle');
      } else {
        ctx.training.start();
      }
    } else if (mode === 'voyage') {
      if ((opts.to ?? 1) <= 1 || opts.fresh) ctx.voyageTotals = { kills: 0, score: 0 };
      resetAll('title');
      ctx.audio.setAmbience('calm');
      ctx.audio.setMusic?.('title');
      ctx.voyage.show({ to: opts.to ?? 1 });
      prewarmChapter(opts.to ?? 1);
    } else if (mode === 'title') {
      resetAll('title');
      // The title: on the deck of the black ship at evening, the crew at the oars, the wine-dark sea.
      titleScene();
      ctx.audio.setAmbience('calm');
      ctx.audio.setMusic('title');
    }

    // Sensors run only while fighting. Stopping them in the pause menu also means nothing the
    // phone did meanwhile can replay as attacks on Resume (starting again clears the native ring).
    const active = mode === 'battle' || mode === 'training';
    ctx.input.motion = active && motionWanted();
    if (active && motionWanted()) {
      platform.motion.start();
      if (opts.resume) {
        platform.motion.poll();
        ctx.motionFrames.reset();
      }
    } else {
      platform.motion.stop();
    }
    // The grip profile, ctx.input.grip and the orientation lock follow the settings.
    ctx.applyControls();
    quietUntil = ctx.time.now + 2;
    ctx.events.emit('modeChanged', { mode, prev });
  };
  // ---- The dissolve through black (hud.js Dissolve): the voyage chart and the chapters ----
  // One full-screen black layer above everything, its opacity written per frame while it runs.
  // Tests that step frames by hand (?manual=1) change modes at once.
  const dissolveEl = document.createElement('div');
  dissolveEl.id = 'dissolve';
  document.body.appendChild(dissolveEl);
  const dissolve = new Dissolve((op, blocking) => {
    dissolveEl.style.opacity = String(op);
    dissolveEl.classList.toggle('is-blocking', blocking);
  }, { manual: MANUAL });
  /**
   * Runs fn (a mode change) behind a dissolve: out over opts.out, fn at full black, one frame
   * rendered behind it, then hold and in (DISSOLVE). opts.instant runs fn now. Returns true if
   * fn will run later.
   */
  ctx.transition = (fn, opts = {}) => dissolve.start(fn, opts);
  Object.defineProperty(ctx, 'transitioning', { get: () => dissolve.active });

  ctx.resume = () => {
    if (ctx.mode === 'paused') ctx.setMode(pausedFrom, { resume: true });
  };

  // The Iliad can be won: the end of the last chapter shows the same end screen, as a victory (ui/menus.js).
  ctx.events.on('victory', () => {
    if (ctx.mode === 'battle') ctx.setMode('gameover');
  });
  ctx.events.on('gameOver', () => {
    if (ctx.mode === 'battle') ctx.setMode('gameover');
  });
  // A chapter won: sail the next leg of the voyage (the last leg leads home, to the victory).
  ctx.events.on('chapterComplete', (e) => {
    // `left`: the results card was left by Quit or Restart (story.js stop()); the clear is recorded only.
    if (ctx.mode !== 'battle' || (e && e.left)) return;
    const n = (e && e.number) || ctx.waves.day || 1;
    // The voyage's tally, for the victory screen at the end.
    ctx.voyageTotals.kills += (e && e.kills) || 0;
    ctx.voyageTotals.score += (e && e.score) || 0;
    // Through black to the chart (unless the player paused and quit meanwhile).
    ctx.transition(() => {
      if (ctx.mode === 'battle' || ctx.mode === 'paused') ctx.setMode('voyage', { to: n + 1 });
    });
  });

  let wasOverridden = false;
  ctx.events.on('spearCam', (e) => {
    if (e.phase === 'start') ctx.gestures.holdLook();
  });

  platform.onPause(() => {
    if (ctx.mode === 'battle' || ctx.mode === 'training') ctx.setMode('paused');
    ctx.audio.suspend();
    ctx.saveSettings();
    saveCalibration();
  });
  // The notification shade or another system window took focus: stop the fight until the player is back.
  platform.onBlur(() => {
    if (ctx.mode === 'battle' || ctx.mode === 'training') ctx.setMode('paused');
  });
  platform.onResume(() => {
    ctx.audio.resume();
    ctx.motionFrames.reset();
    ctx.gestures.reset();
    quietUntil = ctx.time.now + 2;
  });
  platform.onBack(() => {
    if (ctx.menus.back()) return true;
    if (ctx.mode === 'battle' || ctx.mode === 'training') {
      ctx.setMode('paused');
      return true;
    }
    if (ctx.mode === 'paused') {
      ctx.resume();
      return true;
    }
    if (ctx.mode === 'gameover') {
      ctx.setMode('title');
      return true;
    }
    return false;
  });

  // ---- WebGL context loss ----
  let contextLost = false;
  canvas.addEventListener('webglcontextlost', (e) => {
    e.preventDefault();
    contextLost = true;
  });
  canvas.addEventListener('webglcontextrestored', () => {
    contextLost = false;
    ctx.world.rebuildEnvironment();
    quietUntil = ctx.time.now + 2;
  });

  // ---- Resize and dynamic resolution (DESIGN.md §15) ----
  let renderScale = 1;
  let quietUntil = 0;
  let windowTime = 0;
  let windowFrames = 0;
  let windowCpu = 0;
  let goodWindows = 0;
  let lastDecrease = -100;
  let lastChange = -100;
  // The player's FOV kick (the sprint push, the epic beats' 'push'; degrees, Camera motion scaled)
  // rides on the framing's field of view. The projection is rebuilt only when it moved enough to
  // see (0.05°), so a steady jog or a standing player costs nothing.
  let baseFov = ctx.thirdPerson ? ctx.thirdPerson.fov(camera.aspect, cameraFov(camera.aspect)) : cameraFov(camera.aspect);
  function fovKickNow() {
    const k = ctx.player && ctx.player.fovKick;
    return Number.isFinite(k) ? k : 0;
  }
  function applyFovKick() {
    const fov = baseFov + fovKickNow();
    if (Math.abs(fov - camera.fov) > 0.05 || (fov === baseFov && camera.fov !== baseFov)) {
      camera.fov = fov;
      camera.updateProjectionMatrix();
    }
  }
  function applySize() {
    const w = window.innerWidth;
    const h = window.innerHeight;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, PIXEL_RATIO_CAP[quality]) * renderScale);
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    // A fixed horizontal field of view: ~100° across in landscape (55–70° vertical), ~46° across
    // in portrait (72–84° vertical), gfx/framing.js.
    camera.fov = ctx.thirdPerson ? ctx.thirdPerson.fov(camera.aspect, cameraFov(camera.aspect)) : cameraFov(camera.aspect);
    baseFov = camera.fov;
    camera.fov += fovKickNow(); // the sprint and epic-beat push ride on it (applyFovKick)
    camera.updateProjectionMatrix();
    vm.camera.aspect = w / h;
    vm.camera.updateProjectionMatrix();
  }
  window.addEventListener('resize', () => {
    applySize();
    // A rotation re-lays out the page over a few slow frames: they must not lower the resolution.
    quietUntil = ctx.time.now + 2;
  });
  applySize();

  // Only the GPU's share of a slow frame is helped by fewer pixels. When the main thread itself
  // takes most of the frame (CPU-bound fights on mid-range phones), keep the image sharp.
  function adaptResolution(intervalMs, cpuMs) {
    const now = ctx.time.now;
    if (now < quietUntil) {
      windowTime = 0;
      windowCpu = 0;
      windowFrames = 0;
      return;
    }
    windowTime += intervalMs;
    windowCpu += cpuMs;
    windowFrames++;
    if (windowTime < 1000) return;
    const mean = windowTime / windowFrames;
    const cpuMean = windowCpu / windowFrames;
    windowTime = 0;
    windowCpu = 0;
    windowFrames = 0;
    if (now - lastChange < 1) return;
    const gpuBound = cpuMean < 0.75 * mean;
    if (!gpuBound && renderScale < 0.85) {
      renderScale = 0.85;
      lastChange = now;
      goodWindows = 0;
      applySize();
    } else if (mean > 20 && gpuBound && renderScale > 0.6) {
      renderScale = Math.max(0.6, renderScale - 0.1);
      lastDecrease = lastChange = now;
      goodWindows = 0;
      applySize();
    } else if (mean < 17.5) {
      goodWindows++;
      if (goodWindows >= 5 && renderScale < 1 && now - lastDecrease > 10) {
        renderScale = Math.min(1, renderScale + 0.05);
        lastChange = now;
        goodWindows = 0;
        applySize();
      }
    } else {
      goodWindows = 0;
    }
  }

  // ---- Motion glue (DESIGN.md §10 step 1) ----
  // A gyroscope that is reported but sends nothing would leave a view that never turns: after
  // STARVE_S of a battle without one sample the fight pauses and goes on by touch (menus
  // motionLost). Scripts that step frames by hand feed motion in bursts, so there it runs only
  // when asked for (?watchdog=1).
  const watchdog = new MotionWatchdog();
  const WATCHDOG = params.has('watchdog') ? params.get('watchdog') === '1' : !MANUAL;
  function pumpMotion(dt) {
    const active = ctx.mode === 'battle' || ctx.mode === 'training';
    const fed = active && (motionWanted() || ctx.motionDemo);
    if (!fed) {
      ctx.input.phoneSettled = true;
      watchdog.reset();
      return;
    }
    const player = ctx.player;
    const gestures = ctx.gestures;
    const overridden = ctx.fx.cameraOverridden;
    // Each grip keeps its own sensitivity and flips (core/grip.js; constant keys, no allocation).
    gestures.setSensitivity(settings[sensitivityKey(settings)]);
    // The bow and the discus loose on the throw gesture, like a spear.
    const throwing = (player.weapon === 'spear' && player.hasSpearInHand) || player.weapon === 'bow' || (player.weapon === 'discus' && player.hasDiscus);
    gestures.setWeapon(throwing ? 'spear' : 'sword');
    // A mirrored setup is corrected on the rates themselves, so every directional decision
    // (uppercut, chop, throw, recoil) and gyro look agree: flipX gives dir → π − dir, flipY dir → −dir.
    // The Palaestra's demos are synthesized for an unmirrored phone: they are never flipped.
    const flip = !ctx.motionDemo;
    const keys = flipKeys(settings);
    gestures.setFlip?.(flip && !!settings[keys.x], flip && !!settings[keys.y]);
    const raw = platform.motion.poll();
    if (!WATCHDOG || ctx.mode !== 'battle' || ctx.motionDemo || !motionWanted()) watchdog.reset();
    else if (watchdog.step(dt, raw.length)) {
      watchdog.reset();
      ctx.setMode('paused');
      if (ctx.menus.motionLost) ctx.menus.motionLost();
      return;
    }
    for (let i = 0; i < raw.length; i++) {
      const sample = ctx.motionFrames.process(raw[i]);
      const events = gestures.push(sample);
      for (let j = 0; j < events.length; j++) {
        const g = events[j];
        ctx.events.emit('gesture', g);
        if (g.type === 'windup') {
          if (player.weapon === 'spear' && player.hasSpearInHand && !overridden) ctx.viewmodel.play('throwWindup');
          continue;
        }
        if (overridden) continue;
        if (g.type === 'slash') ctx.actions.push({ type: 'slash', dir: g.dir, power: g.power, src: 'motion' });
        else if (g.type === 'thrust') ctx.actions.push({ type: 'thrust', power: g.power, src: 'motion' });
        else if (g.type === 'throw') ctx.actions.push({ type: 'throw', power: g.power, src: 'motion' });
      }
    }
    // any swing-like excursion, slash or not: the Palaestra calibrates from these
    const cands = gestures.consumeCandidates ? gestures.consumeCandidates() : null;
    if (cands) for (let i = 0; i < cands.length; i++) ctx.events.emit('swingCandidate', cands[i]);
    if (wasOverridden && !overridden) gestures.resumeLook();
    wasOverridden = overridden;
    const look = gestures.consumeLook(dt);
    if (settings.gyroLook && motionWanted() && !overridden) ctx.input.lookYaw += look.yaw;
    ctx.input.phoneSettled = gestures.settled;
  }

  // ---- The battle guard ----
  // An exception in the fight's update is logged and the frame goes on. Three within 2 s pause the
  // fight under a notice offering a retry from the checkpoint or the title (ui/menus.js fault()).
  // The times sit in a fixed ring; nothing is allocated unless something throws.
  const faultAt = new Float64Array(3);
  let faultCount = 0;
  function battleFault(err) {
    if (RETHROW) throw err;
    hook.errors.push(`battle: ${err && (err.stack || err)}`);
    if (logError) logError(err);
    const now = performance.now() / 1000;
    faultAt[faultCount % 3] = now;
    faultCount++;
    if (faultCount >= 3 && now - faultAt[faultCount % 3] <= 2) {
      faultCount = 0;
      ctx.setMode('paused');
      if (ctx.menus.fault) ctx.menus.fault();
    }
  }
  ctx.events.on('modeChanged', ({ mode }) => {
    if (mode !== 'paused') faultCount = 0;
  });

  // ---- Frame (DESIGN.md §10) ----
  let fps = 60;
  function frame(realDt, draw = true) {
    const t = ctx.time;
    const dt = Math.min(realDt, 0.05);
    const frozen = ctx.mode === 'paused' || ctx.mode === 'gameover';
    t.dt = dt;
    t.now += dt;
    if (!frozen && t.hitStop > 0) t.hitStop = Math.max(0, t.hitStop - dt);
    const stopped = frozen || t.hitStop > 0;
    t.gdt = stopped ? 0 : dt * t.scale;
    t.pdt = stopped ? 0 : t.playerRealtime ? dt : t.gdt;
    t.gnow += t.gdt;

    pumpMotion(dt);
    ctx.gamepad.update(dt);
    ctx.inputCtl.update(dt);

    if (ctx.mode === 'battle') {
      try {
        ctx.player.update(t.pdt);
        ctx.ai.update(t.gdt);
        ctx.combat.update(t.gdt);
        ctx.waves.update(t.gdt);
      } catch (err) {
        battleFault(err);
      }
    } else if (ctx.mode === 'training') {
      ctx.player.update(t.pdt);
      ctx.ai.update(t.gdt);
      ctx.combat.update(t.gdt);
      ctx.training.update(dt);
    } else if (ctx.mode === 'title' || ctx.mode === 'gameover') {
      ctx.ai.update(t.gdt);
      // The title pans slowly behind the line; game over keeps the fallen hoplite's view of the sky.
      if (ctx.mode === 'title') ctx.player.idleCamera(dt);
    }

    ctx.viewmodel.update(dt, t.gdt);
    ctx.thirdPerson.update(dt, t.gdt);
    ctx.fx.update(ctx.mode === 'paused' ? 0 : dt, t.gdt);

    ctx.player.applyCamera(camera);
    if (ctx.thirdPerson.on) ctx.thirdPerson.applyCamera(camera, dt);
    ctx.fx.applyCamera(camera);
    applyFovKick();
    camera.updateMatrixWorld();

    ctx.world.update(dt, t.gdt);
    ctx.audio.update(dt);
    ctx.hud.update(dt);
    ctx.storyHud.update(ctx.mode === 'paused' ? 0 : dt);
    ctx.menus.update(dt);
    dissolve.update(dt);
    if (ctx.mode === 'voyage') {
      ctx.voyage.update(dt);
      return; // the chart covers the screen: no 3D draw
    }
    if (draw) render();
  }

  function render() {
    renderer.info.reset();
    renderer.clear();
    renderer.render(scene, camera);
    const fpMode = ctx.mode === 'battle' || ctx.mode === 'training' || ctx.mode === 'paused';
    if (fpMode && !ctx.fx.cameraOverridden && !vmHidden && !ctx.thirdPerson.on) {
      renderer.clearDepth();
      renderer.render(vm.scene, vm.camera);
    }
  }

  // ---- Pre-warm shaders behind the boot screen (DESIGN.md §10 boot) ----
  bootProgress('Polishing the arms of Hephaestus…', 0.75);
  await nextFrame();
  const probes = [];
  const probeMeshes = [];
  for (let i = 0; i < PROBE_KINDS.length; i++) {
    try {
      const v = ctx.characters.create(PROBE_KINDS[i], {});
      v.root.position.set((i - 4) * 1.2, 0, -6);
      scene.add(v.root);
      if (v.mesh) probeMeshes.push(v.mesh);
      probes.push(() => v.dispose());
    } catch (err) {
      hook.errors.push(`probe ${PROBE_KINDS[i]}: ${err && (err.stack || err)}`);
    }
  }
  for (const v of ctx.thirdPerson.prebuild()) {
    v.root.position.set(0, 0, -7);
    scene.add(v.root);
    if (v.mesh) probeMeshes.push(v.mesh);
    probes.push(() => v.dispose());
  }
  for (const name of PROBE_PROPS) {
    try {
      const prop = ctx.characters.createProp(name);
      prop.position.set(0, 1, -5);
      scene.add(prop);
      probes.push(() => scene.remove(prop));
    } catch (err) {
      hook.errors.push(`probe prop ${name}: ${err && (err.stack || err)}`);
    }
  }
  try {
    ctx.player.applyCamera(camera);
    camera.updateMatrixWorld();
    if (renderer.compileAsync) {
      // Parallel shader compiles can take a while on a phone GPU; keep the boot watchdog fed.
      const alive = setInterval(() => bootProgress(null, null), 1000);
      try {
        await renderer.compileAsync(scene, camera);
        await renderer.compileAsync(vm.scene, vm.camera);
      } finally {
        clearInterval(alive);
      }
    } else {
      renderer.compile(scene, camera);
    }
    // compileAsync skips the shadow pass's depth materials (the skinned one most of all), so draw
    // one frame with the probes casting shadows while the boot screen still covers the canvas.
    for (const obj of probeMeshes) obj.castShadow = true;
    renderer.render(scene, camera);
  } catch (err) {
    hook.errors.push(`prewarm: ${err && (err.stack || err)}`);
  }
  for (const dispose of probes) dispose();
  bootProgress('Sing, Muse!', 1);

  // ---- Pre-warm the next chapter behind the voyage chart ----
  // Sets are built lazily and hidden, after the boot pre-warm, so each chapter's set materials
  // used to compile on its first battle frame (0.5-0.8 s). While the chart is up (no 3D draw)
  // build the chapter's sets, show its scene and lighting (program keys depend on them),
  // compile in parallel, then draw one hidden frame with everything in the sets shown, so the
  // shadow pass's depth programs and anything a chapter reveals mid-fight (the Sirens, Scylla)
  // compile too. The battle's own setScene then finds it all built and compiled.
  let prewarmJob = Promise.resolve();
  let prewarmToken = 0;
  let scyllaProbe = null;
  function prewarmChapter(n) {
    const ch = CHAPTERS[n - 1];
    if (!ch || !ch.scene) return;
    const token = ++prewarmToken;
    const stale = () => token !== prewarmToken || ctx.mode !== 'voyage';
    prewarmJob = (async () => {
      const cleanup = [];
      try {
        // One step per frame, after the chart has painted, so its opening is not held up.
        await nextFrame();
        // The scene's sets, and any the chapter moves to later (Thrinacia ends at sea, on the ship).
        for (const name of [...(ch.scene.sets || []), ...(ch.prewarm || [])]) {
          if (stale()) return;
          ctx.world.prebuildSet(name);
          await nextFrame();
        }
        if (stale()) return;
        ctx.world.setScene(ch.scene);
        // Hidden parts of the sets (revealed mid-chapter) are shown only for the draw below, so a
        // battle that starts while the compile is still running never sees them.
        const reveal = () => {
          const undo = [];
          for (const name of ch.scene.sets || []) {
            const s = ctx.world.set(name);
            if (!s) continue;
            s.group.traverse((o) => {
              if (!o.visible && !o.isLight) {
                o.visible = true;
                undo.push(o);
              }
            });
          }
          return () => {
            for (const o of undo) o.visible = false;
          };
        };
        // Scylla is spawned mid-chapter: a hidden probe (compile() takes invisible objects too).
        // Each head clones its skin material and disposes it with the head, which releases the
        // program, so the probe is kept (out of the scene, never disposed) to hold it for her.
        let probe = null;
        if (ch.id === 'scylla') {
          if (!scyllaProbe) scyllaProbe = ctx.characters.create('scyllaHead', {});
          probe = scyllaProbe;
          probe.root.position.set(0, 0, -8);
          probe.root.visible = false;
          scene.add(probe.root);
          cleanup.push(() => scene.remove(probe.root));
        }
        ctx.player.applyCamera(camera);
        camera.updateMatrixWorld();
        if (renderer.compileAsync) await renderer.compileAsync(scene, camera);
        if (stale()) return;
        // The draw below uploads only what it sees; the rest of the sets' textures would upload on
        // the battle's first frames (tens of ms each on a phone).
        if (renderer.initTexture) {
          const seen = new Set();
          scene.traverse((o) => {
            const mats = Array.isArray(o.material) ? o.material : o.material ? [o.material] : [];
            for (const m of mats) {
              for (const k in m) {
                const t = m[k];
                if (t && t.isTexture && !t.isRenderTargetTexture && !seen.has(t)) {
                  seen.add(t);
                  renderer.initTexture(t);
                }
              }
            }
          });
        }
        const hide = reveal();
        if (probe) probe.root.visible = true;
        try {
          renderer.render(scene, camera);
        } finally {
          hide();
          if (probe) probe.root.visible = false;
        }
      } catch (err) {
        hook.errors.push(`prewarm chapter ${n}: ${err && (err.stack || err)}`);
      } finally {
        for (const undo of cleanup) undo();
      }
    })();
  }

  // ---- Test hooks (DESIGN.md §14) ----
  Object.assign(hook, {
    ctx,
    /** Advances n frames; only the last one is drawn (software GL in tests is slow). */
    step(n = 1, dt = 1 / 60) {
      for (let i = 0; i < n; i++) frame(dt, i === n - 1);
    },
    render,
    action: (a) => ctx.actions.push(Object.assign({ src: 'test' }, a)),
    injectMotion: (samples) => platform.motion.inject(samples),
    synth: (script, opts) => synthesize(script, opts),
    startBattle: (day = 1, entry = 0) => ctx.setMode('battle', { day, entry }),
    startTraining: () => ctx.setMode('training'),
    /** Resolves when the voyage chart's pre-warm of the next chapter has finished. */
    prewarmDone: () => prewarmJob,
    spawn: (kind, x, z, opts = {}) => ctx.ai.spawnEnemy(kind, x, z, opts),
    /** Shows a scene (STORY.md): { base, sets, time }; returns its markers. */
    scene: (cfg) => ctx.world.setScene(cfg),
    /** Puts the player (and so the camera) at (x, z) looking along yaw/pitch. */
    look: (x, z, yaw = 0, pitch = 0) => {
      ctx.player.pos.set(x, 0, z);
      ctx.player.yaw = yaw;
      ctx.player.pitch = pitch;
    },
    stats: () => ({
      fps,
      calls: renderer.info.render.calls,
      triangles: renderer.info.render.triangles,
      programs: renderer.info.programs ? renderer.info.programs.length : 0,
      actors: ctx.actors.length,
      particles: ctx.fx.particleCount,
      renderScale,
    }),
  });

  // ---- Start ----
  ctx.setMode('title');
  const startMode = params.get('mode');
  if (startMode === 'battle') ctx.setMode('battle', { day: Number(params.get('day') || 1) });
  else if (startMode === 'training') ctx.setMode('training');
  if (params.get('nohud') === '1') ctx.overlay.style.display = 'none';

  const bootEl = document.getElementById('boot');
  if (bootEl) {
    bootEl.classList.add('hidden');
    setTimeout(() => bootEl.remove(), 800);
  }
  hook.ready = true;

  const markBooted = () => {
    window.__booted = true;
    document.getElementById('engine-fail')?.remove();
  };
  if (MANUAL) {
    frame(1 / 60);
    markBooted();
    return;
  }
  // 60 fps on any panel: an accumulator over vsync intervals renders 2 of 3 frames at 90 Hz,
  // 1 of 2 at 120 Hz, 5 of 12 at 144 Hz, and every frame at 60 Hz (with jitter headroom).
  let lastVsync = performance.now();
  let lastRendered = lastVsync;
  let pace = 0;
  const loop = (now) => {
    requestAnimationFrame(loop);
    pace += now - lastVsync;
    lastVsync = now;
    if (pace < 14) return;
    pace = Math.min(pace - 1000 / 60, 1000 / 60);
    const interval = now - lastRendered;
    lastRendered = now;
    if (contextLost) return;
    fps = fps * 0.95 + (1000 / Math.max(1, interval)) * 0.05;
    const t0 = performance.now();
    frame(interval / 1000);
    adaptResolution(interval, performance.now() - t0);
    if (!window.__booted) markBooted();
  };
  requestAnimationFrame(loop);
}

boot().catch((err) => {
  console.error(err);
  hook.errors.push(`boot: ${err && (err.stack || err)}`);
  noteError(err);
  window.__engineFail?.(`The game failed to start: ${err && err.message}`);
});
