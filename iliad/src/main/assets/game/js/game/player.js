/**
 * PlayerController (DESIGN.md §7, §11 game/player.js). Drains actions, runs the attack timeline on
 * pdt, raises the shield, aims (motion: rotated attacks; touch: a short camera pull), lunges,
 * throws spears, keeps score, and places the first-person camera.
 *
 * Motion mode: in the window grip the camera only ever turns with the player's own body (gyro
 * look) or a recenter: no auto-face toward attackers and no pitch easing toward targets (a steady,
 * slightly lowered pitch). Aim help rotates the attack instead (up to MOTION_YAW_CLAMP). A detected
 * swing starts its attack at once: it may cut the current one short as soon as that one's strike
 * has resolved (resolving it first if need be), and a motion slash strikes after
 * MOTION_STRIKE_SCALE of the usual delay, since the physical swing is already under way.
 *
 * The hilt grip (docs-hilt-grip.md §C, ctx.input.grip === 'hilt'): the player can't turn his body
 * to look, so a lock-on camera faces one foe (lockTarget) through lockon.js's rate-limited,
 * critically damped yaw spring, the only yaw writer there besides the guard-break nudge. Gyro look,
 * the touch aim pull and the recenter ease never turn the view in that grip. A thumb swipe
 * (switchTarget) moves the lock, an attacker the shield can't cover may take it (lockAuto), and
 * strikes and throws aim at it. The buttons control (ctx.input.lockOn) runs the same lock-on, its
 * target buttons sending switchTarget. Touch and the window grip keep lockMode 'off'.
 *
 * The Odyssey's weapons and gear (see setLoadout below): the sword, the spear, Odysseus' horn bow
 * ('bow': a tap is a quick shot, a held THROW draws and looses on release), bare fists ('fists',
 * the boxing match with Irus) and the stone discus ('discus', the Phaeacian games). The aspis is
 * on the arm only with the sword or the spear. player.gear scales damage (swordMul, bowMul),
 * lets a hard arrow pierce (bowPierce), turns blows (armor) and adds health (maxHpBonus);
 * player.moveLocked holds him in place (bound to the mast) while he still looks and fights.
 *
 * Actions besides the attacks: 'draw' (THROW pressed, R held, a motion wind-up) starts the bow's
 * draw or the discus' wind-up, the next throw / slash / thrust looses it, and 'drawCancel'
 * lets it down. A 'throw' with no draw running draws and looses by itself.
 */
import * as THREE from 'three';
import { TIMING, WEAPONS, pickTarget, ballisticPitch, dirToken } from './rules.js';
import { ComboTracker, COMBO_WINDOWS } from './combos.js';
import { clamp, lerp, smoothstep, angleDiff, wrapAngle, yawTo, TAU } from '../core/math.js';
import { LOCK, YawSpring, isLockable, inActors, acquire, nextInDirection } from './lockon.js';
import { RAGE, RAGE_TIERS, rageTier, gainRage, canUnleash } from './rage.js';
import { applyBoons, offerBoons, boonById, HERO_BOON_WEIGHTS } from './boons.js';
import { heroOf } from './chapters.js';
import { pushOutOfBoxes } from './ai.js';
import { motionScale, floored } from '../core/comfort.js';

const G = 9.81;
/** The order the swap button cycles through (skipping what the loadout lacks). */
const WEAPON_ORDER = ['sword', 'spear', 'bow', 'fists', 'discus'];
const WEAPON_IDS = new Set(WEAPON_ORDER);

const EYE = 1.66;
const KNEEL_DROP = 0.62; // m the eye sinks on his knees
const BUFFER_LIFE = 0.4;
const FOCUS_ANGLE = 0.70;
const FOCUS_EXTRA = 1.5;
const MOTION_YAW_CLAMP = 0.52; // ±30°: the attack turns toward a foe the player is not quite facing
const TOUCH_PULL = 0.21;
const TOUCH_PULL_TIME = 0.1;
const LUNGE_MAX = 0.8;
const LUNGE_EXTRA = 1.0;
const LUNGE_MIN_GAP = 0.95; // never step closer than this (centre to centre)
const DRIFT_DELAY = 1.5;
const DRIFT_SPEED = 1.0;
const BLOCK_HALF_ANGLE = 1.31;
// The lock-on controls (the hilt grip, buttons) can't turn the body to meet a blow: the aspis covers
// a wider arc there (≈110° either side). Straight behind still lands.
const LOCK_BLOCK_HALF_ANGLE = 1.92;
const GUARD_BREAK_LOCK = 0.8;
const GUARD_BREAK_YAW = 0.1;
const GUARD_BREAK_STAGGER = 0.35;
const THROW_ANGLE = 0.262;
const THROW_RANGE = 45;
const MOTION_PITCH_RATE = 4;
const MOTION_PITCH = -0.07; // steady, slightly lowered: chest height of a foe in reach
const MOTION_STRIKE_SCALE = 0.5;
const LOOK_PITCH_LIMIT = 1.15;
const PLAYER_RADIUS = 0.32;
const SWITCH_TIME = 0.3;
const MAX_SPARES = 6;
const START_SPARES = 4;
const MOTION_AIM_MAX = 2.5; // s: a motion wind-up's draw is let down if no swing looses it
const MIN_LOOSE_POWER = 0.2;
const CHAIN_MAX = 3.0;
const CHAIN_STEP = 0.1;
const CHAIN_IDLE = 4.0; // s of game time without a player hit before the chain drops back to 1
const LOCK_SIDES_EVERY = 0.1; // s (pdt): lockSides is recomputed at most this often
const FREE_HOLD = 1.2; // s after a look drag lifts before the buttons layout's lock may return (to a foe in view)
const THREAT_MEMORY = 4; // foes remembered as having lost the lock to a threat switch (≥ threatReturn / threatGap)

const SPEED_FWD = 3.8; // m/s at a part push: a quick jog
const SPEED_SPRINT = 7.0; // m/s with the stick (or W) pushed fully forward: a sprint
const SPRINT_FROM = 0.7; // the stick past this ramps from the jog to the sprint
const SPEED_BACK = 2.2;
const SPEED_STRAFE = 3.0;

// Gait (applyCamera). One bob cycle (TAU of bobPhase) is two steps; a footfall lands at every
// multiple of PI. The jog covers BOB_STRIDE metres a cycle. A sprint lengthens the stride by less
// than it adds speed, so the cadence still climbs (2.5 → 3.9 cycles/s) and the feet drum faster
// without the 10 steps/s a fixed stride would give at 7 m/s.
const BOB_STRIDE = 1.5;
const BOB_STRIDE_SPRINT = 1.8;
const BOB_MAX = SPEED_SPRINT / SPEED_FWD; // the bob keeps growing past the jog, up to the sprint
const EXERT_RISE = 2.5; // s of flat-out sprinting to be fully winded
const EXERT_FALL = 4; // s to get the breath back from fully winded
/** Field-of-view push (degrees) while sprinting at Full camera motion; none at LOW. */
export const FOV_SPRINT = 4;
/** The summed FOV kick channels are clamped to this range (degrees). */
export const FOV_KICK_MIN = -2;
export const FOV_KICK_MAX = 6;

/** Sums named FOV kick channels (degrees) and clamps the total to [FOV_KICK_MIN, FOV_KICK_MAX]. */
export function sumFovKick(channels, scale = 1) {
  let sum = 0;
  for (const k in channels) {
    const v = channels[k];
    if (Number.isFinite(v)) sum += v;
  }
  const v = sum * scale;
  return v === 0 ? 0 : clamp(v, FOV_KICK_MIN, FOV_KICK_MAX); // (never -0: a 0° kick at Off)
}

const ATTACK_TIMING = { slash: TIMING.slash, thrust: TIMING.thrust, spearThrust: TIMING.spearThrust, bash: TIMING.bash };
const DIPPING_KINDS = { slash: true, thrust: true, spearThrust: true };
const ATTACK_ACTIONS = { slash: true, thrust: true, bash: true, throw: true };
const FIST_TIMING = { slash: TIMING.hook, thrust: TIMING.jab };
const RANGED = { bow: true, discus: true };

const isHostile = (a) => a.team === 'persian';

/** @param {object} ctx shared context (§4) */
export function createPlayer(ctx) {
  const ev = ctx.events;
  const v1 = new THREE.Vector3();

  // Internal timeline (sum of pdt) and state.
  let mode = 'battle';
  let ptime = 0;
  let stateT = 0;
  let redrawAt = Infinity;
  let lastBashStart = -Infinity;
  let lastAttackAt = -Infinity;
  let dipUntil = -Infinity;
  let shieldLockUntil = -Infinity;
  let critUntil = -Infinity;
  let shieldUpFlag = false;
  let deathT = 0;
  let lastHitAt = -Infinity; // gnow of the player's last hit (chain decay)

  // The loadout (setLoadout; reset() keeps it) and the bow and discus timelines (ptime).
  const loadout = { sword: true, shield: true, spears: START_SPARES, bow: false, arrows: 0, fists: false, discus: false, noAttack: false, weapon: 'sword' };
  let drawT = 0; // s into the current draw / wind-up
  let drawGoal = Infinity; // an un-held draw looses when drawT reaches this; Infinity while held
  let drawPower = 1; // that draw's power
  let drawSrc = 'test';
  let drawQueued = false; // THROW went down while nocking: the draw starts once the arrow is on
  let nockUntil = -Infinity;
  let dryAt = Infinity; // the quiver is empty: back to a melee weapon then
  let discusOut = false; // the discus is away (in flight or lying) and no fresh one in hand yet
  let discusReadyAt = Infinity;
  const aimOrigin = new THREE.Vector3();
  const aimDir = new THREE.Vector3();
  const aimPt = new THREE.Vector3();
  const aimBest = new THREE.Vector3();

  // Shield hold tracking for perfect blocks (gnow based, like input.shieldPressedAt).
  let prevHeld = false;
  let prevPressedAt = NaN;
  let holdStart = -Infinity;
  let holdQualifies = false;
  let downSince = -Infinity;

  // Movement and camera.
  let velX = 0;
  let velZ = 0;
  let speedSmooth = 0;
  let bobPhase = 0;
  let bobAmp = 0;
  let kneelK = 0; // 0 standing .. 1 on his knees (player.kneeling)
  let sprintK = 0; // 0 at the jog .. 1 at full sprint speed (smoothed)
  let exert = 0; // 0..1: winded after a sprint; the breath quickens and deepens
  let breathPh = 0; // cycles: integrated so a changing rate never jumps the phase
  // FOV kick channels (degrees, summed in player.fovKick): 'sprint' is eased here; 'push' is for
  // the story's epic beats (setFovKick). Both are scaled by Camera motion.
  const fovCh = { sprint: 0, push: 0 };
  const gait = { phase: 0, amp: 0, sprint: 0, exert: 0 }; // read-only view for the viewmodel
  let pushX = 0;
  let pushZ = 0;
  let pushLeft = 0;
  let yawImpulse = 0;
  let recenterLeft = 0;
  let kickAt = -Infinity;
  let kickPitch = 0;
  let kickYaw = 0;
  let kickRoll = 0;
  let idleT = 0;
  let idleFrame = false;

  // Lock-on (the hilt grip, §C). lockMode: 'off' (touch, window, dead) | 'target' | 'front' | 'hold'
  // | 'free' (the player drags the view in the buttons layout: no spring, no acquisition until FREE_HOLD after the lift;
  // once a drag has taken the view, a lost lock with no foe to acquire also leaves it free until a recenter or a phase).
  const spring = new YawSpring(LOCK);
  const lockSides = { left: null, right: null }; // what a swipe would pick now (mutated in place)
  const threatLost = new Array(THREAT_MEMORY).fill(null); // foes that lost the lock to a threat switch …
  const threatLostAt = new Array(THREAT_MEMORY).fill(-Infinity); // … and when (ptime)
  let threatSlot = 0;
  let lockTarget = null;
  let rageLeft = 0; // s of rage left (player time); > 0 while raging
  let spearsBroken = false; // dropSpears (Day 3): no gift brings spears back until a refill
  let rageDur = RAGE.duration; // s this rage was unleashed for (the meter drains over it)
  let tierRow = RAGE_TIERS[0];
  const boons = [];
  let boonOffer = null;
  let perks = applyBoons(tierRow, boons);
  let lockMode = 'off';
  let freeLeft = 0; // 'free' (a look drag in the buttons layout): s after the finger lifts before a lock may return
  let viewTaken = false; // a look drag took the view since the last recenter / phase: a lost lock leaves it free, not 'front'
  let lockDesired = 0; // the spring's goal
  let lockBearing = 0; // the target's low-passed bearing
  let lockKeep = LOCK.keepRange; // the current lock is kept within this
  let lockFar = 0; // s (pdt) the current lock has been beyond lockKeep
  let lockHold = 0; // s left facing the last bearing ('hold', after a death) or the front (after a recenter)
  let lockFast = false; // a threat switch: the spring's fast limits until it comes to rest
  let lastThreatAt = -Infinity;
  let sidesLeft = 0;

  // The current attack (reused) and the one-slot buffer.
  const atk = {
    active: false, kind: 'slash', weapon: 'sword', dir: 0, power: 0, src: 'test', motion: false,
    t: 0, strike: 0, total: 0, cancelAfter: 0, cancellable: true, struck: false, released: false, releaseAt: 0,
    combo: null, target: null, reach: 0,
    lungeX: 0, lungeZ: 0, lungeLen: 0, lungeLeft: 0, lungeTime: 0,
    pull: 0, pullLeft: 0, pullTime: 0,
  };
  const buffer = { has: false, action: null, age: 0 };
  const strikeAttack = { kind: 'slash', dir: 0, power: 0, yaw: 0, origin: null, combo: null, crit: false, weapon: 'sword', focus: null, src: 'test' };
  const strikeOrigin = new THREE.Vector3(); // where the strike lands from: the lunge's end point
  const throwTrack = { target: null, x: 0, z: 0, t: 0 };

  const throwOrigin = new THREE.Vector3();
  const throwVel = new THREE.Vector3();

  const player = {
    pos: new THREE.Vector3(),
    yaw: 0,
    pitch: 0,
    hp: 100,
    maxHp: 100,
    weapon: 'sword',
    spares: START_SPARES,
    hasSpearInHand: false,
    get spearsLeft() {
      return (player.hasSpearInHand ? 1 : 0) + player.spares;
    },
    /** Arrows in the quiver (the bow) and how many it holds. */
    arrows: 0,
    maxArrows: 0,
    /**
     * Gear earned on the way (STORY.md): sword damage ×swordMul, arrow damage ×bowMul, bowPierce
     * (a full draw passes through the first body into a second), armor (the fraction of damage
     * turned), maxHpBonus (added to maxHp at reset and setLoadout). Replace or edit it freely.
     */
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    /** Bound to the mast (Od. 12.178-179): no walking, lunging or shoving; he still looks and fights. */
    moveLocked: false,
    /** On his knees (Priam before Achilles, Il. 24.478): the eye sinks to KNEEL_DROP under its height. */
    kneeling: false,
    /** The yaw a lock with no foe, and a recenter, turn the view to: the way the chapter goes (0 = -Z).
     *  Foes come on from that side (ai.js engage slots). */
    front: 0,
    /** Turns the bow's aim assist off (as settings.aimAssist = false does). */
    aimAssistOff: false,
    /** What this chapter's loadout holds (read-only; change it with setLoadout). */
    get loadout() {
      return loadout;
    },
    /** 0..1: how far the bow is drawn now (0 unless drawing). */
    get bowDraw() {
      return player.weapon === 'bow' && player.state === 'aim' ? drawFrac() : 0;
    },
    /** 0..1: how far the discus is wound up (0 unless winding up). */
    get discusWindup() {
      return player.weapon === 'discus' && player.state === 'aim' ? drawFrac() : 0;
    },
    /** A discus is in the hand (the discus weapon, and not away in the field). */
    get hasDiscus() {
      return player.weapon === 'discus' && !discusOut;
    },
    /** What SHIELD raises now: 'aspis' (sword, spear), 'fists' (a boxer's guard) or 'none'. */
    get guardKind() {
      return guardKind();
    },
    shieldRaise: 0,
    /** 'idle'|'attack'|'throw'|'postThrow'|'draw'|'stagger'|'dead' */
    state: 'idle',
    alive: true,
    kills: 0,
    score: 0,
    chain: 1,
    combos: new ComboTracker(),
    /** Spartan rage (game/rage.js): the meter 0..1, which drains while it burns. */
    rage: 0,
    get raging() {
      return rageLeft > 0;
    },
    /** The rage's perks in effect: the campaign tier (game/rage.js) with the gifts taken (game/boons.js). */
    get ragePerks() {
      return perks;
    },
    /** The gifts of the gods taken this battle (ids, in order). */
    get boons() {
      return boons;
    },
    /** The gifts on offer this respite (ids), or null. */
    get boonOffer() {
      return boonOffer;
    },
    /** True while gifts are on offer (the story's respite waits on it). */
    get boonPending() {
      return !!boonOffer;
    },
    focusTarget: null,
    attackYaw: 0,
    /** The hilt grip's lock (§C.2), read-only: the foe the view faces and the strikes aim at. */
    get lockTarget() {
      return lockTarget;
    },
    /** 'off' (touch, the window grip, dead) | 'target' | 'front' (easing to yaw 0) | 'hold' (a dead lock's last bearing) */
    get lockMode() {
      return lockMode;
    },
    /** { left, right }: the foe a swipe that way would pick now (HUD arrows). Recomputed at most every 0.1 s. */
    lockSides,
    /** The view's YawSpring (read-only; tests and the e2e read `moving`). */
    get lockSpring() {
      return spring;
    },

    /** Gait for the viewmodel's hands: bob phase (footfall at each multiple of PI), amp, sprint 0..1, exert 0..1. */
    gait,
    /** Degrees added to the camera's field of view: the channels summed, scaled by Camera motion, clamped. */
    get fovKick() {
      return sumFovKick(fovCh, motionScale(ctx.settings));
    },
    /** The deck the player stands on, as a function → { roll, pitch, heave } (ship.tilt), or null. */
    setDeck(fn) {
      deckTilt = typeof fn === 'function' ? fn : null;
    },
    /** Sets a named FOV kick channel in degrees ('push' for the epic beats; 'sprint' is the player's own). */
    setFovKick(name, deg) {
      if (name !== 'sprint') fovCh[name] = Number.isFinite(deg) ? deg : 0;
    },
    reset,
    update,
    applyCamera,
    idleCamera,
    tryBlock,
    damage,
    guardBreak,
    push,
    heal,
    refillSpears,
    dropSpears,
    recenter,
    switchTarget,
    setLock,
    tapLock,
    unleashRage,
    pickBoon,
    setLoadout,
    refillArrows,
    switchWeapon,
  };
  strikeAttack.origin = player.pos;

  // ---- helpers ---------------------------------------------------------------------------

  const groundY = (x, z) => (ctx.world && ctx.world.groundHeight ? ctx.world.groundHeight(x, z) : 0);
  const gnow = () => ctx.time.gnow;
  const motionMode = () => !!(ctx.input && ctx.input.motion);
  const cameraOverridden = () => !!(ctx.fx && ctx.fx.cameraOverridden);
  const shieldLocked = () => ptime < shieldLockUntil;
  // The lock-on runs in the hilt grip and the buttons control (ctx.input.lockOn; contexts that
  // only set the grip, like the unit tests, get it from the hilt grip).
  const lockControl = () => !!(ctx.input && (ctx.input.lockOn === true || ctx.input.grip === 'hilt'));
  const lockOn = () => lockMode !== 'off';

  function emitScore() {
    ev.emit('scoreChanged', { score: player.score, chain: player.chain, kills: player.kills });
  }

  function addScore(n) {
    if (!n) return;
    player.score += n;
    emitScore();
  }

  function resetChain() {
    if (player.chain === 1) return;
    player.chain = 1;
    emitScore();
  }

  // The chain lapses after CHAIN_IDLE s of game time without a player hit.
  function decayChain() {
    if (player.chain !== 1 && gnow() - lastHitAt > CHAIN_IDLE + 1e-9) resetChain();
  }

  function weaponReach() {
    if (player.weapon === 'fists') return WEAPONS.fists.reach;
    return player.weapon === 'spear' && player.hasSpearInHand ? WEAPONS.spear.reach : WEAPONS.sword.reach;
  }

  function guardKind() {
    const w = player.weapon;
    if (loadout.noAttack) return 'none'; // no boxer's guard from an old man come to beg
    if (w === 'fists') return 'fists';
    if (w === 'bow' || w === 'discus') return 'none';
    return loadout.shield ? 'aspis' : 'none';
  }

  // Signed yaw angle from the view to an actor (positive = on the left), XZ.
  function angleTo(actor, fromYaw = player.yaw) {
    return angleDiff(fromYaw, yawTo(actor.pos.x - player.pos.x, actor.pos.z - player.pos.z));
  }

  function chestPointOf(actor, out) {
    if (actor.chestPoint) return actor.chestPoint(out);
    return out.set(actor.pos.x, actor.pos.y + (actor.height || 1.75) * 0.74, actor.pos.z);
  }

  function syncViewmodel() {
    const vm = ctx.viewmodel;
    if (!vm) return;
    vm.setWeapon(player.weapon);
    vm.setHasSpear(player.hasSpearInHand);
    vm.setShield(player.shieldRaise);
  }

  // ---- shield hold tracking --------------------------------------------------------------

  // Detects the start of a new hold and decides whether it can perfect-block: the shield must
  // have been down (raise < 0.2) for at least perfectNeedsDown before the press.
  function trackShieldHold() {
    const inp = ctx.input;
    const held = !!(inp && inp.shieldHeld);
    const pressedAt = inp ? inp.shieldPressedAt : NaN;
    if (held && (!prevHeld || pressedAt !== prevPressedAt)) {
      const at = Number.isFinite(pressedAt) ? pressedAt : gnow();
      holdStart = at;
      holdQualifies = player.shieldRaise < 0.2 && at - downSince >= TIMING.perfectNeedsDown - 1e-6;
    }
    prevHeld = held;
    prevPressedAt = pressedAt;
  }

  // ---- focus ------------------------------------------------------------------------------

  // The lock is the focus while it is alive, in reach (+ FOCUS_EXTRA) and in front; otherwise a
  // closer foe in front still gets hit while the lock is on a far one (§C.5).
  function updateFocus() {
    const t = lockTarget;
    if (t && t.alive && distTo(t) <= weaponReach() + FOCUS_EXTRA && Math.abs(angleTo(t)) <= FOCUS_ANGLE) {
      player.focusTarget = t;
      return;
    }
    player.focusTarget = pickTarget(ctx.actors, player.pos, player.yaw, FOCUS_ANGLE, weaponReach() + FOCUS_EXTRA, isHostile);
  }

  // ---- lock-on (the hilt grip, docs-hilt-grip.md §C) -------------------------------------

  function distTo(actor) {
    return Math.hypot(actor.pos.x - player.pos.x, actor.pos.z - player.pos.z);
  }

  function bearingOf(actor) {
    return yawTo(actor.pos.x - player.pos.x, actor.pos.z - player.pos.z);
  }

  function swipeRange() {
    return player.weapon === 'spear' && player.hasSpearInHand ? LOCK.spearRange : LOCK.switchRange;
  }

  // The grip became the hilt: the spring starts at rest where the view is (no jump), facing the
  // front until stepLock acquires. The recenter ease never runs in this grip.
  function enterLock() {
    spring.reset(player.yaw);
    recenterLeft = 0;
    lockMode = 'front';
    viewTaken = false;
    lockDesired = player.front;
    lockHold = 0;
    lockFar = 0;
    lockFast = false;
    sidesLeft = 0;
  }

  // Locks `t` (every new lockTarget comes through here). picked: a swipe, a threat or setLock,
  // which keep the lock out to max(keepRange, its distance + keepSlack) (≤ spearRange); an
  // auto-acquired one is kept to keepRange.
  function lockTo(t, reason, picked) {
    const prev = lockTarget;
    lockTarget = t;
    lockMode = 'target';
    lockKeep = picked ? Math.min(LOCK.spearRange, Math.max(LOCK.keepRange, distTo(t) + LOCK.keepSlack)) : LOCK.keepRange;
    lockFar = 0;
    lockHold = 0;
    lockBearing = bearingOf(t);
    lockDesired = lockBearing;
    sidesLeft = 0;
    if (t !== prev) ev.emit('lockOn', { target: t, prev, reason });
  }

  // Drops the lock: mode 'hold' (keep facing the last bearing), 'front' or 'off'; `hold` s before
  // the next acquisition. A transition under way keeps its spring limits until it rests.
  function dropLock(reason, mode, hold) {
    const prev = lockTarget;
    lockTarget = null;
    lockMode = mode;
    lockHold = hold;
    lockFar = 0;
    sidesLeft = 0;
    if (mode === 'off') {
      lockSides.left = null;
      lockSides.right = null;
      lockFast = false;
    }
    if (prev) ev.emit('lockOn', { target: null, prev, reason });
  }

  // Starts and stops with the grip, checks the lock (death, no longer lockable or listed, beyond
  // its keep range for loseTime) and acquires when there is none and no hold is running. Runs
  // before the focus, so strikes this frame aim at the lock it leaves.
  function stepLock(dt) {
    if (!lockControl()) {
      if (lockOn()) dropLock('clear', 'off', 0);
      return;
    }
    if (!lockOn()) enterLock();
    if (lockMode === 'free') {
      // The view stays where the player left it; a foe in front of it is locked once the finger
      // has been off the glass for FREE_HOLD.
      if (ctx.input && ctx.input.dragging) freeLeft = FREE_HOLD;
      else freeLeft -= dt;
      if (freeLeft > 1e-9) return;
      freeLeft = 0;
      const a = acquire(ctx.actors, player.pos, player.yaw, LOCK);
      if (a) lockTo(a, 'acquire', false);
      return;
    }
    const t = lockTarget;
    if (t) {
      if (!t.alive || t.state === 'dead') dropLock('death', 'hold', LOCK.deathHold);
      else if (!isLockable(t) || !inActors(t, ctx.actors)) dropLock('lost', 'front', 0);
      else if (distTo(t) > lockKeep) {
        lockFar += dt;
        if (lockFar >= LOCK.loseTime - 1e-9) dropLock('lost', 'front', 0);
      } else lockFar = 0;
    }
    if (lockTarget) return;
    if (lockHold > 0) lockHold -= dt;
    if (lockHold > 1e-9) return;
    lockHold = 0;
    const a = acquire(ctx.actors, player.pos, player.yaw, LOCK);
    if (a) lockTo(a, 'acquire', false);
    else if (viewTaken) {
      // The player has been looking around (a drag): no foe to face, so the view stays where the
      // last lock left it instead of swinging back to the front.
      lockMode = 'free';
      freeLeft = 0;
    } else lockMode = 'front';
  }

  // What a swipe would pick now, for the HUD's side arrows (at most every LOCK_SIDES_EVERY s).
  function updateLockSides(dt) {
    if (!lockOn()) return;
    sidesLeft -= dt;
    if (sidesLeft > 0) return;
    sidesLeft = LOCK_SIDES_EVERY;
    const cur = lockTarget;
    const from = cur ? bearingOf(cur) : player.yaw;
    const range = swipeRange();
    lockSides.left = nextInDirection(ctx.actors, player.pos, from, cur, -1, range, LOCK);
    lockSides.right = nextInDirection(ctx.actors, player.pos, from, cur, 1, range, LOCK);
  }

  // The view's yaw in the hilt grip: the spring toward the lock's low-passed bearing (feet, not
  // the animated chest), the front, or the held bearing. Frozen (and yaw not written) while the
  // spear cam owns the camera, so the eye pose it eases back to holds still.
  function stepLockYaw(dt, overridden) {
    if (lockMode === 'free') {
      spring.reset(player.yaw);
      return;
    }
    const t = lockTarget;
    if (t) {
      const k = dt > 0 ? 1 - Math.exp(-dt / LOCK.bearingTau) : 0;
      lockBearing = wrapAngle(lockBearing + angleDiff(lockBearing, bearingOf(t)) * k);
      lockDesired = lockBearing;
    } else if (lockMode === 'front') lockDesired = player.front;
    if (overridden) {
      spring.reset(player.yaw);
      return;
    }
    // A close lock fills the view: a wider resting band, so the view does not chase his every step.
    const dz = t && !lockFast && distTo(t) < LOCK.nearRange ? LOCK.deadZoneNear : LOCK.deadZone;
    player.yaw = spring.step(player.yaw, lockDesired, dt, lockFast, dz);
    if (lockFast && !spring.moving) lockFast = false;
  }

  /**
   * Moves the lock to the next foe to the left (dir −1) or right (+1) of the current one (§C.3):
   * with the spear in hand out to spearRange, else switchRange. Emits lockOn 'switch', or 'none'
   * (target unchanged, the view doesn't move) when nothing lies that way. Only in the hilt grip,
   * alive and with the camera not overridden.
   */
  function switchTarget(dir) {
    if (!lockControl() || !player.alive || cameraOverridden()) return false;
    const d = dir > 0 ? 1 : dir < 0 ? -1 : 0;
    if (d === 0) return false;
    if (!lockOn()) enterLock();
    const cur = lockTarget;
    const next = nextInDirection(ctx.actors, player.pos, cur ? bearingOf(cur) : player.yaw, cur, d, swipeRange(), LOCK);
    if (!next) {
      ev.emit('lockOn', { target: cur, prev: cur, reason: 'none' });
      return false;
    }
    lockTo(next, 'switch', true);
    return true;
  }

  /**
   * The buttons control's tap on a foe (lockActor): the lock moves to him as a switch would
   * (lockOn 'switch', kept like a swiped lock). Only with the lock-on running, alive, the camera
   * not overridden and the foe lockable, listed and within reach of a spear.
   */
  function tapLock(actor) {
    if (!lockControl() || !player.alive || cameraOverridden()) return false;
    if (!isLockable(actor) || !inActors(actor, ctx.actors) || distTo(actor) > LOCK.spearRange) return false;
    if (!lockOn()) enterLock();
    if (actor !== lockTarget) lockTo(actor, 'switch', true);
    return true;
  }

  // ---- Spartan rage (game/rage.js) -------------------------------------------------------

  /** Unleashes a full meter (the 'rage' action): emits rage { on: true }. */
  function unleashRage() {
    if (!player.alive || cameraOverridden() || !canUnleash(player.rage, rageLeft > 0)) return false;
    rageLeft = rageDur = perks.duration;
    player.rage = 1;
    if (perks.unleashHeal > 0) heal(perks.unleashHeal);
    ev.emit('rage', { on: true, duration: rageDur, tier: perks.tier, name: perks.name, shockwave: perks.shockwave, gaze: perks.gaze });
    return true;
  }

  function endRage() {
    rageLeft = 0;
    player.rage = 0;
    ev.emit('rage', { on: false });
  }

  function stepRage(dt) {
    if (rageLeft <= 0) return;
    rageLeft -= dt;
    if (rageLeft <= 1e-9) endRage();
    else player.rage = rageLeft / rageDur;
  }

  /**
   * Takes a gift on offer (its id, or its index in the offer): it joins the perks for the rest of
   * the battle (boon { id, name, desc }). Anything not on offer is ignored.
   */
  function pickBoon(which) {
    if (!boonOffer) return false;
    const id = typeof which === 'number' ? boonOffer[which] : which;
    if (!id || !boonOffer.includes(id)) return false;
    boonOffer = null;
    boons.push(id);
    perks = applyBoons(tierRow, boons);
    const b = boonById(id);
    ev.emit('boon', { id, name: b.name, desc: b.desc });
    return true;
  }

  function fillRage(kind) {
    if (rageLeft > 0 || !player.alive) return;
    const was = player.rage;
    player.rage = gainRage(was, kind, perks.gainMul * (kind === 'hurt' ? perks.hurtGainMul : 1));
    if (was < 1 && player.rage >= 1) ev.emit('rageReady', {});
  }

  /**
   * The Palaestra and tests: forces the lock onto `actor` (lockOn 'acquire', kept like a swiped lock),
   * or with null (or an actor that can't be locked) drops it to 'front' (lockOn 'clear').
   * Only in the hilt grip and alive. Returns whether `actor` is now the lock.
   */
  function setLock(actor) {
    if (!lockControl() || !player.alive) return false;
    if (!lockOn()) enterLock();
    if (actor && isLockable(actor)) lockTo(actor, 'acquire', true);
    else {
      viewTaken = false;
      dropLock('clear', 'front', 0);
    }
    return !!actor && lockTarget === actor;
  }

  // ---- attacks ---------------------------------------------------------------------------

  function canStartNow() {
    return player.state === 'idle';
  }

  // A motion slash or thrust (the phone already swung) may cut the current attack short as soon as
  // its strike has resolved; anything else waits for cancelAfter.
  const isMotionStrike = (a) => !!a && a.src === 'motion' && (a.type === 'slash' || a.type === 'thrust');

  function canCancelInto(a) {
    if (!atk.active || !atk.cancellable) return false;
    if (isMotionStrike(a) && atk.struck) return true;
    return atk.t >= atk.cancelAfter - 1e-9;
  }

  // The attack an action would start now (null if it would be dropped).
  function attackKind(a) {
    const inp = ctx.input || {};
    const aspis = guardKind() === 'aspis';
    let kind;
    if (a.type === 'slash') kind = 'slash';
    else if (a.type === 'bash') {
      if (!aspis) return null;
      kind = 'bash';
    } else if (a.type === 'thrust') {
      if (aspis && inp.shieldHeld && !shieldLocked()) kind = 'bash';
      else kind = player.weapon === 'spear' && player.hasSpearInHand ? 'spearThrust' : 'thrust';
    } else if (a.type === 'throw') {
      if (player.weapon !== 'spear' || !player.hasSpearInHand) return null;
      kind = 'throw';
    } else return null;
    if (kind === 'bash' && ptime - lastBashStart < TIMING.bash.cooldown - 1e-9) return null;
    return kind;
  }

  // A motion swing mid-attack starts now: the current attack's strike lands first if still pending.
  function interruptForMotion(a) {
    if (!isMotionStrike(a) || player.state !== 'attack' || !atk.active || !atk.cancellable || RANGED[player.weapon] || !attackKind(a)) return false;
    if (!atk.struck) {
      // land the rest of its lunge first, or a foe just out of reach is missed (and the combo lost)
      if (atk.lungeLeft > 0) {
        player.pos.x += atk.lungeX * atk.lungeLeft;
        player.pos.z += atk.lungeZ * atk.lungeLeft;
        atk.lungeLeft = 0;
      }
      clampToBounds();
      resolveStrike();
    }
    endAttack();
    return startAttack(a);
  }

  // Starts an attack from an action. Returns false if the action is dropped.
  function startAttack(a) {
    if (player.weapon === 'bow') return bowShot(a);
    if (player.weapon === 'discus') return discusThrow(a);
    const inp = ctx.input || {};
    const kind = attackKind(a);
    if (!kind) return false;
    const fists = player.weapon === 'fists';

    const power = Number.isFinite(a.power) ? clamp(a.power, 0, 1) : 0.6;
    const dir = kind === 'slash' && Number.isFinite(a.dir) ? a.dir : 0;
    const src = a.src || 'test';
    let weapon;
    if (kind === 'bash') weapon = 'shield';
    else if (fists) weapon = 'fists';
    else if (kind === 'spearThrust' || kind === 'throw') weapon = 'spear';
    else if (kind === 'slash') weapon = player.weapon === 'spear' && player.hasSpearInHand ? 'spear' : 'sword';
    else weapon = 'sword';

    atk.active = true;
    atk.kind = kind;
    atk.weapon = weapon;
    atk.dir = dir;
    atk.power = power;
    atk.src = src;
    atk.motion = motionMode();
    atk.t = 0;
    atk.struck = false;
    atk.released = false;
    atk.target = player.focusTarget;
    atk.lungeLeft = 0;
    atk.pullLeft = 0;
    atk.pull = 0;

    if (kind === 'throw') {
      atk.total = TIMING.throw.total;
      atk.strike = Infinity;
      atk.cancelAfter = Infinity;
      atk.cancellable = false;
      atk.releaseAt = src === 'motion' ? 0.03 : TIMING.throw.windup;
      atk.reach = 0;
      player.state = 'throw';
      const t = findThrowTarget();
      throwTrack.target = t;
      if (t) {
        throwTrack.x = t.pos.x;
        throwTrack.z = t.pos.z;
        throwTrack.t = gnow();
      }
    } else {
      const tm = (fists && FIST_TIMING[kind]) || ATTACK_TIMING[kind];
      atk.total = tm.total;
      // the physical swing is already under way: a motion slash strikes sooner
      atk.strike = kind === 'slash' && src === 'motion' ? tm.strike * MOTION_STRIKE_SCALE : tm.strike;
      atk.cancelAfter = tm.cancelAfter;
      atk.cancellable = true;
      atk.reach = kind === 'bash' ? WEAPONS.shield.reach : kind === 'spearThrust' ? WEAPONS.spear.reach : WEAPONS[weapon].reach;
      player.state = 'attack';
      planLunge();
      planPull();
    }

    // Striking from behind the shield dips it for the whole attack; a bash uses the shield.
    if (DIPPING_KINDS[kind] && inp.shieldHeld && !shieldLocked()) dipUntil = ptime + atk.total;
    else if (kind === 'bash') dipUntil = -Infinity;
    if (kind === 'bash') lastBashStart = ptime;
    lastAttackAt = ptime;

    const token = kind === 'slash' ? dirToken(dir) : kind === 'bash' ? 'B' : kind === 'throw' ? 'J' : 'T';
    // A motion strike returns to guard before the next one (~1.5 s apart), and the Cleave's chop
    // comes ~2.5 s after its uppercut: wider windows (COMBO_WINDOWS.motion).
    player.combos.setWindows(atk.motion ? COMBO_WINDOWS.motion : COMBO_WINDOWS.touch);
    atk.combo = player.combos.push(token, gnow());
    player.attackYaw = player.yaw;
    if (atk.motion && atk.target) player.attackYaw = wrapAngle(player.yaw + clamp(angleTo(atk.target), -MOTION_YAW_CLAMP, MOTION_YAW_CLAMP));
    // strikeIn: seconds until the strike resolves (a throw: until the spear leaves the hand)
    ev.emit('swing', { kind, dir, power, weapon, src, strikeIn: kind === 'throw' ? atk.releaseAt : atk.strike });
    return true;
  }

  // Lunge toward a focus target that is just out of reach (centre distance in (reach, reach + 1]).
  function planLunge() {
    const t = atk.target;
    if (!t || player.moveLocked) return;
    const dx = t.pos.x - player.pos.x;
    const dz = t.pos.z - player.pos.z;
    const d = Math.hypot(dx, dz);
    if (d <= atk.reach || d > atk.reach + LUNGE_EXTRA) return;
    const len = Math.min(LUNGE_MAX, d - atk.reach + 0.3, d - LUNGE_MIN_GAP);
    if (len <= 0.01) return;
    atk.lungeX = dx / d;
    atk.lungeZ = dz / d;
    atk.lungeLen = len;
    atk.lungeLeft = len;
    // over the unscaled strike time: a motion slash strikes sooner, but its step is no faster
    const tm = (atk.weapon === 'fists' && FIST_TIMING[atk.kind]) || ATTACK_TIMING[atk.kind];
    atk.lungeTime = Math.max(tm ? tm.strike : atk.strike, 0.05);
  }

  // Touch/keyboard aim assist: pull the view up to 0.21 rad toward the focus over the first 0.1 s.
  // Never with the lock-on, whose spring is the hilt grip's only yaw writer.
  function planPull() {
    if (atk.motion || lockOn() || !atk.target || (ctx.settings && ctx.settings.aimAssist === false)) return;
    atk.pull = clamp(angleTo(atk.target), -TOUCH_PULL, TOUCH_PULL);
    atk.pullLeft = atk.pull;
    atk.pullTime = Math.min(TOUCH_PULL_TIME, atk.strike);
  }

  function computeAttackYaw() {
    if (!atk.motion) return player.yaw;
    const t = atk.target && atk.target.alive ? atk.target : player.focusTarget;
    if (!t) return player.yaw;
    return wrapAngle(player.yaw + clamp(angleTo(t), -MOTION_YAW_CLAMP, MOTION_YAW_CLAMP));
  }

  function resolveStrike() {
    atk.struck = true;
    player.attackYaw = computeAttackYaw();
    const crit = ptime < critUntil;
    const s = strikeAttack;
    s.kind = atk.kind;
    s.dir = atk.dir;
    s.power = atk.power;
    s.yaw = player.attackYaw;
    // A motion slash strikes before its lunge has finished (the step runs over the unscaled strike
    // time, so the camera doesn't jump): the blow reaches from where the lunge is carrying the player.
    strikeOrigin.copy(player.pos);
    if (atk.lungeLeft > 0) {
      strikeOrigin.x += atk.lungeX * atk.lungeLeft;
      strikeOrigin.z += atk.lungeZ * atk.lungeLeft;
    }
    s.origin = strikeOrigin;
    s.combo = atk.combo;
    s.crit = crit;
    s.weapon = atk.weapon;
    s.focus = atk.target && atk.target.alive ? atk.target : player.focusTarget;
    s.src = atk.src;
    const hits = ctx.combat ? ctx.combat.playerStrike(s) : null;
    const n = hits ? hits.length : 0;
    if (n > 0) {
      if (crit) critUntil = -Infinity;
      if (atk.combo) {
        ev.emit('combo', Object.assign({}, atk.combo, { bonus: atk.combo.bonus }));
        addScore(atk.combo.bonus);
      }
    } else {
      player.combos.reset();
    }
  }

  // The living hostile with the smallest view angle within 0.262 rad and 45 m. Actors flagged
  // noThrowLock (the Palaestra's near dummy while the far target is the aim) are never locked.
  // The hilt grip throws at the lock instead while it is lockable, listed, not noThrowLock and
  // within 45 m (§C.5).
  function findThrowTarget() {
    const lt = lockTarget;
    if (lt && isLockable(lt) && !lt.noThrowLock && inActors(lt, ctx.actors)) {
      const d = distTo(lt);
      if (d <= THROW_RANGE && d >= 0.3) return lt;
    }
    const actors = ctx.actors || [];
    let best = null;
    let bestA = THROW_ANGLE;
    for (let i = 0; i < actors.length; i++) {
      const a = actors[i];
      if (!a || !a.alive || a.team !== 'persian' || a.noThrowLock) continue;
      const d = Math.hypot(a.pos.x - player.pos.x, a.pos.z - player.pos.z);
      if (d > THROW_RANGE || d < 0.3) continue;
      const ang = Math.abs(angleTo(a));
      if (ang <= bestA) {
        bestA = ang;
        best = a;
      }
    }
    return best;
  }

  function releaseThrow() {
    atk.released = true;
    const yaw = player.yaw;
    const sy = Math.sin(yaw);
    const cy = Math.cos(yaw);
    const eyeY = groundY(player.pos.x, player.pos.z) + EYE;
    // origin = eye + right·0.22 + up·0.10 + forward·0.35
    throwOrigin.set(player.pos.x + cy * 0.22 - sy * 0.35, eyeY + 0.10, player.pos.z - sy * 0.22 - cy * 0.35);
    const ws = WEAPONS.spear.throwSpeed;
    const speed = lerp(ws[0], ws[1], atk.power);
    let yawL = yaw;
    let pitchL = player.pitch + 0.06;
    const target = findThrowTarget();
    if (target) {
      chestPointOf(target, v1);
      // Lead a moving target with its velocity measured since the throw started.
      let vx = 0;
      let vz = 0;
      const dtT = gnow() - throwTrack.t;
      if (throwTrack.target === target && dtT > 0.02) {
        vx = (target.pos.x - throwTrack.x) / dtT;
        vz = (target.pos.z - throwTrack.z) / dtT;
        const vl = Math.hypot(vx, vz);
        if (vl > 5) {
          vx *= 5 / vl;
          vz *= 5 / vl;
        }
      }
      let tf = 0;
      for (let k = 0; k < 3; k++) {
        const ax = v1.x + vx * tf - throwOrigin.x;
        const az = v1.z + vz * tf - throwOrigin.z;
        const dxz = Math.hypot(ax, az);
        const p = ballisticPitch(speed, dxz, v1.y - throwOrigin.y);
        pitchL = p === null ? Math.PI / 4 : p;
        yawL = yawTo(ax, az);
        tf = dxz / Math.max(1e-3, speed * Math.cos(pitchL));
        if (vx === 0 && vz === 0) break;
      }
    }
    const cp = Math.cos(pitchL);
    throwVel.set(-Math.sin(yawL) * cp * speed, Math.sin(pitchL) * speed, -Math.cos(yawL) * cp * speed);
    player.hasSpearInHand = false;
    redrawAt = ptime - atk.t + atk.releaseAt + TIMING.throw.redraw;
    throwTrack.target = null;
    if (ctx.combat) ctx.combat.throwSpear({ origin: throwOrigin.clone(), velocity: throwVel.clone(), power: atk.power, byPlayer: true, src: atk.src });
  }

  // ---- the bow and the discus ------------------------------------------------------------

  const hasArrow = () => mode === 'training' || player.arrows > 0;

  // 0..1: a held draw grows to 1 over TIMING.bow.fullDraw; an un-held one reaches its power.
  function drawFrac() {
    if (drawGoal === Infinity) return clamp(drawT / TIMING.bow.fullDraw, 0, 1);
    return clamp(drawT / Math.max(drawGoal, 1e-3), 0, 1) * drawPower;
  }

  // The draw (bow) or wind-up (discus) begins: state 'aim'. goal Infinity: held until a release.
  function beginAim(goal, power, src) {
    player.state = 'aim';
    drawT = 0;
    drawGoal = goal;
    drawPower = power;
    drawSrc = src || 'test';
    drawQueued = false;
    lastAttackAt = ptime;
    if (player.weapon === 'bow') ev.emit('bowDraw', { phase: 'start', src: drawSrc, held: goal === Infinity });
    else ev.emit('discus', { phase: 'windup', src: drawSrc, held: goal === Infinity });
  }

  function endAim(phase) {
    if (player.state !== 'aim') return;
    player.state = 'idle';
    drawT = 0;
    drawGoal = Infinity;
    if (phase && player.weapon === 'bow') ev.emit('bowDraw', { phase });
  }

  // An empty quiver clicks (bowDry) and brings the melee weapon back after a beat.
  function dryClick() {
    ev.emit('bowDry', {});
    if (dryAt === Infinity) dryAt = ptime + TIMING.bow.dryDelay;
  }

  /** The 'draw' action (THROW down, R down, a motion wind-up): starts a held draw or wind-up. */
  function startDraw(src) {
    if (!player.alive || cameraOverridden()) return false;
    const w = player.weapon;
    if (w === 'bow') {
      if (player.state === 'nock') {
        drawQueued = true;
        return true;
      }
      if (player.state !== 'idle') return false;
      if (!hasArrow()) {
        dryClick();
        return false;
      }
      beginAim(Infinity, 1, src);
      return true;
    }
    if (w === 'discus') {
      if (player.state !== 'idle' || discusOut) return false;
      beginAim(Infinity, 1, src);
      return true;
    }
    return false;
  }

  /** 'drawCancel' (THROW dragged off): lets a held draw down without loosing. */
  function cancelDraw() {
    drawQueued = false;
    if (player.state === 'aim' && drawGoal === Infinity) endAim('cancel');
  }

  // An attack action with the bow in hand and no draw running: a tap / thrust / slash is a quick
  // shot (power quickPower over quickDraw); a throw draws to its power by itself and looses.
  function bowShot(a) {
    if (a.type === 'bash') return false;
    if (!hasArrow()) {
      dryClick();
      return false;
    }
    const B = TIMING.bow;
    if (a.type === 'throw') {
      const power = Number.isFinite(a.power) ? clamp(a.power, 0, 1) : 1;
      const goal = a.src === 'motion' ? B.minDraw : B.minDraw + (B.fullDraw - B.minDraw) * 0.5 * power;
      beginAim(goal, Math.max(MIN_LOOSE_POWER, power), a.src);
    } else {
      beginAim(B.quickDraw, WEAPONS.bow.quickPower, a.src);
    }
    return true;
  }

  // The discus with none thrown yet: a throw winds up and hurls at its power, a tap at tapPower.
  function discusThrow(a) {
    if (a.type === 'bash' || discusOut) return false;
    const D = TIMING.discus;
    const power = a.type === 'throw' && Number.isFinite(a.power) ? clamp(a.power, 0, 1) : WEAPONS.discus.tapPower;
    beginAim(a.src === 'motion' ? D.motionWindup : D.windup, Math.max(MIN_LOOSE_POWER, power), a.src);
    return true;
  }

  // An action while drawing: a throw (THROW / R released) or any swing looses the draw.
  function looseAction(a) {
    if (a.type === 'bash') return;
    let power;
    if (drawGoal !== Infinity) power = drawPower; // an auto draw keeps its power
    else if (a.src === 'motion') power = Math.max(drawFrac(), Number.isFinite(a.power) ? a.power : 0);
    else if (a.type === 'throw' && Number.isFinite(a.power)) power = clamp(a.power, 0, 1);
    else power = drawFrac();
    loose(Math.max(MIN_LOOSE_POWER, power), a.src || drawSrc);
  }

  function loose(power, src) {
    drawT = 0;
    drawGoal = Infinity;
    player.state = 'idle';
    if (player.weapon === 'bow') fireArrow(power, src);
    else if (player.weapon === 'discus') hurlDiscus(power, src);
  }

  // Eye, forward and right on the view (yaw, pitch).
  function viewBasis() {
    const cp = Math.cos(player.pitch);
    aimDir.set(-Math.sin(player.yaw) * cp, Math.sin(player.pitch), -Math.cos(player.yaw) * cp);
    return groundY(player.pos.x, player.pos.z) + EYE;
  }

  function fireArrow(power, src) {
    if (!hasArrow()) {
      dryClick();
      return;
    }
    const eyeY = viewBasis();
    const sy = Math.sin(player.yaw);
    const cy = Math.cos(player.yaw);
    // From just below the eye, a little right (the arrow lies under the drawing eye).
    aimOrigin.set(player.pos.x + aimDir.x * 0.3 + cy * 0.03, eyeY - 0.06 + aimDir.y * 0.3, player.pos.z + aimDir.z * 0.3 - sy * 0.03);
    const B = WEAPONS.bow;
    const k = (power - B.quickPower) / (1 - B.quickPower);
    const speed = Math.max(B.minSpeed, B.speed[0] + (B.speed[1] - B.speed[0]) * k);
    assistAim(speed);
    if (mode !== 'training') player.arrows = Math.max(0, player.arrows - 1);
    player.state = 'nock';
    nockUntil = ptime + TIMING.bow.nock;
    lastAttackAt = ptime;
    if (ctx.combat && ctx.combat.shootPlayerArrow) ctx.combat.shootPlayerArrow({ origin: aimOrigin, dir: aimDir, power, speed, src });
    if (!hasArrow() && dryAt === Infinity) dryAt = nockUntil + TIMING.bow.dryDelay;
  }

  // Mild aim assist: the hostile chest or head nearest the crosshair (within aimCone, aimRange)
  // pulls the flight by at most aimAssist toward where the arrow will strike it (its drop
  // allowed for). The lock (hilt grip, buttons) counts as nearer.
  function assistAim(speed) {
    if (player.aimAssistOff || (ctx.settings && ctx.settings.aimAssist === false)) return;
    const B = WEAPONS.bow;
    const actors = ctx.actors || [];
    let bestA = B.aimCone;
    let found = false;
    for (let i = 0; i < actors.length; i++) {
      const a = actors[i];
      if (!a || !a.alive || !a.pos || a.team !== 'persian') continue;
      const dx = a.pos.x - aimOrigin.x;
      const dz = a.pos.z - aimOrigin.z;
      const d = Math.hypot(dx, dz);
      if (d > B.aimRange || d < 0.5) continue;
      for (let k = 0; k < 2; k++) {
        if (k === 0) chestPointOf(a, aimPt);
        else aimPt.set(a.pos.x, a.pos.y + (a.height || 1.75) - 0.14, a.pos.z);
        aimPt.sub(aimOrigin);
        const l = aimPt.length();
        if (l < 1e-6) continue;
        let ang = Math.acos(clamp(aimPt.dot(aimDir) / l, -1, 1));
        if (a === lockTarget) ang *= 0.5;
        if (ang < bestA) {
          bestA = ang;
          aimBest.copy(aimPt).add(aimOrigin);
          found = true;
        }
      }
    }
    if (!found) return;
    const dx = aimBest.x - aimOrigin.x;
    const dz = aimBest.z - aimOrigin.z;
    const dxz = Math.hypot(dx, dz);
    const pt = ballisticPitch(speed, dxz, aimBest.y - aimOrigin.y, G * B.gravity);
    if (pt === null) return;
    const yaw = yawTo(dx, dz);
    const cp = Math.cos(pt);
    aimPt.set(-Math.sin(yaw) * cp, Math.sin(pt), -Math.cos(yaw) * cp);
    const ang = Math.acos(clamp(aimPt.dot(aimDir), -1, 1));
    if (ang <= B.aimAssist) aimDir.copy(aimPt);
    else aimDir.lerp(aimPt, B.aimAssist / ang).normalize();
  }

  // The discus leaves the hand along the view: the arm lifts it over the view pitch (in the motion
  // grips and under a lock, which hold a steady pitch, at a fixed motionPitch; a view the player
  // has dragged free keeps the pitch they dragged it to).
  function hurlDiscus(power, src) {
    const D = WEAPONS.discus;
    const eyeY = viewBasis();
    const sy = Math.sin(player.yaw);
    const cy = Math.cos(player.yaw);
    const fixed = motionMode() || (lockOn() && lockMode !== 'free');
    const el = clamp(fixed ? D.motionPitch : player.pitch + D.lift, -0.5, 1.3);
    const speed = lerp(D.speed[0], D.speed[1], power);
    aimOrigin.set(player.pos.x - sy * 0.3 + cy * 0.25, eyeY - 0.35, player.pos.z - cy * 0.3 - sy * 0.25);
    const ce = Math.cos(el) * speed;
    throwVel.set(-sy * ce, Math.sin(el) * speed, -cy * ce);
    discusOut = true;
    discusReadyAt = Infinity;
    lastAttackAt = ptime;
    if (ctx.combat && ctx.combat.throwDiscus) ctx.combat.throwDiscus({ origin: aimOrigin, velocity: throwVel, power, src });
    else discusReadyAt = ptime + TIMING.discus.reload;
  }

  function stepAim(dt) {
    if (player.state !== 'aim') return;
    drawT += dt;
    if (drawGoal !== Infinity && drawT >= drawGoal - 1e-9) loose(drawPower, drawSrc);
    else if (drawGoal === Infinity && drawSrc === 'motion' && drawT > MOTION_AIM_MAX) endAim('cancel');
  }

  /** Fills the quiver to `total` (default: the loadout's maxArrows). */
  function refillArrows(total) {
    const n = Number.isFinite(total) ? Math.max(0, Math.round(total)) : player.maxArrows;
    player.arrows = n;
    if (n > player.maxArrows) player.maxArrows = n;
    if (n > 0) dryAt = Infinity;
  }

  /** Whether the loadout lets him take `w` in hand now. */
  function canHold(w) {
    switch (w) {
      case 'sword': return loadout.sword;
      case 'spear': return player.spearsLeft > 0;
      case 'bow': return loadout.bow && hasArrow();
      case 'fists': return loadout.fists || !loadout.sword; // bare hands when there is no sword
      case 'discus': return loadout.discus;
      default: return false;
    }
  }

  /** The melee weapon to fall back on (spears gone, quiver empty): the sword, else bare fists. */
  const meleeFallback = () => (loadout.sword ? 'sword' : 'fists');

  /**
   * What this chapter's hero has (story code calls it between chapters): sword, shield, spears
   * (in the bundle), the bow and its arrows, bare fists (with no sword: a boxing match), the
   * discus (the Phaeacian games), and `weapon`, the one in hand (default: the sword, else fists,
   * bow, discus, spear). noAttack: he strikes no one (old Priam, Il. 24): every blow, throw, draw
   * and rage is ignored, and he raises no guard. It applies at once (cancelling any attack or draw), sets maxHp to
   * 100 + gear.maxHpBonus, and reset() keeps it for every later battle until it is set again.
   */
  function setLoadout({ sword = true, shield = true, spears = 2, bow = false, arrows = 0, fists = false, discus = false, noAttack = false, weapon } = {}, quiet = false) {
    loadout.sword = !!sword;
    loadout.shield = !!shield;
    loadout.spears = clamp(Math.round(Number(spears) || 0), 0, MAX_SPARES + 1);
    loadout.bow = !!bow;
    loadout.arrows = Math.max(0, Math.round(Number(arrows) || 0));
    loadout.fists = !!fists;
    loadout.discus = !!discus;
    loadout.noAttack = !!noAttack;
    loadout.weapon = WEAPON_IDS.has(weapon) ? weapon : null;
    applyLoadout(false, quiet);
    return loadout;
  }

  // Puts the loadout in hand: counts, the weapon (no draw animation beyond the viewmodel's own),
  // maxHp. fromReset: reset() already cleared the timelines and set hp.
  function applyLoadout(fromReset, quiet = false) {
    if (!fromReset) {
      atk.active = false;
      atk.target = null;
      buffer.has = false;
      buffer.action = null;
      if (player.alive) player.state = 'idle';
      redrawAt = Infinity;
      const oldMax = player.maxHp;
      player.maxHp = 100 + maxHpBonus();
      if (player.alive) player.hp = player.hp >= oldMax ? player.maxHp : Math.min(player.hp, player.maxHp);
    }
    drawT = 0;
    drawGoal = Infinity;
    drawQueued = false;
    nockUntil = -Infinity;
    dryAt = Infinity;
    discusOut = false;
    discusReadyAt = Infinity;
    spearsBroken = false;
    player.spares = mode === 'training' ? MAX_SPARES : loadout.spears;
    player.hasSpearInHand = false;
    player.arrows = player.maxArrows = loadout.arrows;
    let w = loadout.weapon;
    if (!w) w = loadout.sword ? 'sword' : loadout.fists ? 'fists' : loadout.bow ? 'bow' : loadout.discus ? 'discus' : player.spares > 0 ? 'spear' : 'fists';
    if (!canHold(w)) w = WEAPON_ORDER.find(canHold) || 'fists';
    if (w === 'spear') {
      if (mode !== 'training') player.spares--;
      player.hasSpearInHand = true;
    }
    const prev = player.weapon;
    player.weapon = w;
    // quiet: leaving a chapter (story.js stop): no draw sound over the map or the end card
    if (!fromReset && !quiet && prev !== w) ev.emit('weaponSwitch', { weapon: w, loadout: true });
  }

  function maxHpBonus() {
    const b = player.gear && Number(player.gear.maxHpBonus);
    return Number.isFinite(b) ? Math.max(-90, b) : 0;
  }

  function endAttack() {
    atk.active = false;
    atk.target = null;
    if (player.state === 'attack' || player.state === 'throw') {
      player.state = atk.kind === 'throw' ? 'postThrow' : 'idle';
    }
  }

  function stepAttack(dt) {
    if (!atk.active) return;
    atk.t += dt;
    // Lunge over the strike time.
    if (atk.lungeLeft > 0) {
      const step = Math.min(atk.lungeLeft, (atk.lungeLen * dt) / atk.lungeTime);
      atk.lungeLeft -= step;
      player.pos.x += atk.lungeX * step;
      player.pos.z += atk.lungeZ * step;
    }
    // Touch aim pull.
    if (atk.pullLeft !== 0) {
      const rate = (Math.abs(atk.pull) * dt) / atk.pullTime;
      const step = Math.sign(atk.pullLeft) * Math.min(Math.abs(atk.pullLeft), rate);
      atk.pullLeft -= step;
      if (Math.abs(atk.pullLeft) < 1e-9) atk.pullLeft = 0;
      player.yaw = wrapAngle(player.yaw + step);
    }
    if (atk.kind === 'throw') {
      if (!atk.released && atk.t >= atk.releaseAt - 1e-9) releaseThrow();
    } else if (!atk.struck && atk.t >= atk.strike - 1e-9) {
      clampToBounds();
      resolveStrike();
    }
    if (atk.active && atk.t >= atk.total - 1e-9) endAttack();
  }

  function stepStates(dt) {
    if (player.state === 'draw' || player.state === 'stagger') {
      stateT -= dt;
      if (stateT <= 0) player.state = 'idle';
    }
    if (player.state === 'postThrow' && ptime >= redrawAt - 1e-9) redraw();
    if (player.state === 'nock' && ptime >= nockUntil - 1e-9) {
      player.state = 'idle';
      if (drawQueued && player.weapon === 'bow' && hasArrow()) beginAim(Infinity, 1, drawSrc);
      drawQueued = false;
    }
    if (discusOut && ptime >= discusReadyAt - 1e-9) {
      discusOut = false;
      discusReadyAt = Infinity;
      ev.emit('discus', { phase: 'ready' });
    }
    if (ptime >= dryAt - 1e-9) {
      dryAt = Infinity;
      if (player.weapon === 'bow' && !hasArrow() && (player.state === 'idle' || player.state === 'nock')) {
        player.state = 'idle';
        switchWeapon(meleeFallback());
      }
    }
  }

  function redraw() {
    redrawAt = Infinity;
    if (mode === 'training' || player.spares > 0) {
      if (mode !== 'training') player.spares--;
      player.hasSpearInHand = true;
      player.state = 'idle';
    } else {
      const w = meleeFallback();
      player.weapon = w;
      player.state = 'draw';
      stateT = SWITCH_TIME;
      ev.emit('weaponSwitch', { weapon: w });
    }
  }

  // The next weapon the loadout holds after the one in hand (WEAPON_ORDER, wrapping).
  function nextWeapon() {
    const i = WEAPON_ORDER.indexOf(player.weapon);
    for (let k = 1; k < WEAPON_ORDER.length; k++) {
      const w = WEAPON_ORDER[(i + k) % WEAPON_ORDER.length];
      if (canHold(w)) return w;
    }
    return player.weapon;
  }

  /**
   * Takes `target` in hand ('sword' | 'spear' | 'bow' | 'fists' | 'discus'), or with none the next
   * one the loadout holds (sword → spear → bow → fists → discus → sword …). Refused mid-throw,
   * staggered, dead, before a strike lands, or when the loadout lacks it. A held draw is let down.
   */
  function switchWeapon(target) {
    const want = WEAPON_IDS.has(target) ? target : nextWeapon();
    if (want === player.weapon || !canHold(want)) return false;
    const st = player.state;
    if (st === 'throw' || st === 'stagger' || st === 'dead') return false;
    if (st === 'attack') {
      if (!atk.struck) return false;
      endAttack();
    }
    if (st === 'aim') endAim('cancel');
    drawQueued = false;
    let drawTime = SWITCH_TIME;
    if (want === 'spear') {
      if (player.spearsLeft <= 0) return false;
      if (!player.hasSpearInHand) {
        if (mode !== 'training') player.spares--;
        player.hasSpearInHand = true;
        drawTime = TIMING.throw.redraw;
      }
    }
    redrawAt = Infinity;
    player.weapon = want;
    player.state = 'draw';
    stateT = drawTime;
    ev.emit('weaponSwitch', { weapon: want });
    return true;
  }

  function drainActions() {
    const list = ctx.actions ? ctx.actions.drain() : null;
    if (!list || list.length === 0) return;
    const overridden = cameraOverridden();
    for (let i = 0; i < list.length; i++) {
      const a = list[i];
      if (!a || !a.type) continue;
      if (a.type === 'pause') {
        if (ctx.mode === 'battle' || ctx.mode === 'training') {
          ctx.setMode('paused');
          return;
        }
        continue;
      }
      if (a.type === 'recenter') {
        recenter();
        continue;
      }
      if (loadout.noAttack && (ATTACK_ACTIONS[a.type] || a.type === 'draw' || a.type === 'rage')) continue;
      if (a.type === 'switchWeapon') {
        if (player.alive) switchWeapon(a.weapon);
        continue;
      }
      if (a.type === 'draw') {
        startDraw(a.src);
        continue;
      }
      if (a.type === 'drawCancel') {
        cancelDraw();
        continue;
      }
      if (a.type === 'switchTarget') {
        switchTarget(a.dir);
        continue;
      }
      if (a.type === 'lockActor') {
        tapLock(a.actor);
        continue;
      }
      if (a.type === 'rage') {
        unleashRage();
        continue;
      }
      if (a.type === 'boon') {
        pickBoon(a.id !== undefined ? a.id : a.index);
        continue;
      }
      if (!ATTACK_ACTIONS[a.type] || !player.alive || overridden) continue;
      if (player.state === 'aim') {
        looseAction(a);
        continue;
      }
      if (canStartNow() && startAttack(a)) continue;
      if (canStartNow()) continue; // dropped (no spear, bash cooldown)
      if (interruptForMotion(a)) continue;
      buffer.has = true;
      buffer.action = a;
      buffer.age = 0;
    }
  }

  function stepBuffer(dt) {
    if (!buffer.has) return;
    buffer.age += dt;
    if (buffer.age > BUFFER_LIFE + 1e-9 || !player.alive || cameraOverridden()) {
      buffer.has = false;
      buffer.action = null;
      return;
    }
    if (canStartNow() || canCancelInto(buffer.action)) {
      const a = buffer.action;
      buffer.has = false;
      buffer.action = null;
      if (atk.active) endAttack(); // cancels the rest of the current attack
      startAttack(a);
    }
  }

  // ---- shield ----------------------------------------------------------------------------

  function updateShield(dt) {
    const inp = ctx.input || {};
    const held = !!inp.shieldHeld && player.alive && !shieldLocked() && guardKind() !== 'none';
    const dipping = ptime < dipUntil;
    const target = held ? (dipping ? TIMING.shieldDip : 1) : 0;
    let r = player.shieldRaise;
    if (r < target) r = Math.min(target, r + dt / TIMING.shieldRaise);
    else if (r > target) r = Math.max(target, r - dt / TIMING.shieldLower);
    player.shieldRaise = r;

    if (r < 0.2) {
      if (downSince === Infinity) downSince = gnow();
    } else downSince = Infinity;

    if (!shieldUpFlag && r >= 0.7) {
      shieldUpFlag = true;
      ev.emit('shield', { up: true });
    } else if (shieldUpFlag && r < 0.5 && !(dipping && held)) {
      shieldUpFlag = false;
      ev.emit('shield', { up: false });
    }
  }

  // ---- look and movement -----------------------------------------------------------------

  function updateLook(dt) {
    const inp = ctx.input || {};
    const lock = lockOn();
    const motion = motionMode() || lock;
    const overridden = cameraOverridden();
    let dy = Number.isFinite(inp.lookYaw) ? inp.lookYaw : 0;
    let dp = Number.isFinite(inp.lookPitch) ? inp.lookPitch : 0;
    // A finger dragging the view (the buttons layout's look zone): its own channel, so the gyro's
    // look (lookYaw) still never turns a locked view.
    let gy = Number.isFinite(inp.dragYaw) ? inp.dragYaw : 0;
    let gp = Number.isFinite(inp.dragPitch) ? inp.dragPitch : 0;
    // Iliad Heroes (ctx.input.freeTurn): its lock-on camera never holds the view against the
    // player. The touch layout's look drag arrives as lookYaw, so there it counts as a drag too
    // (the gyro look is off in that view); without this a finger could not turn the hero at all.
    if (lock && inp.freeTurn === true) {
      gy += dy;
      gp += dp;
      dy = 0;
      dp = 0;
    }
    inp.lookYaw = 0;
    inp.lookPitch = 0;
    inp.dragYaw = 0;
    inp.dragPitch = 0;
    if (!player.alive) return;
    if (lock && !overridden && (gy !== 0 || gp !== 0 || inp.dragging)) freeLook();
    const free = lock && lockMode === 'free';
    if (free && !overridden) {
      player.yaw = wrapAngle(player.yaw + gy);
      player.pitch = clamp(player.pitch + gp, -LOOK_PITCH_LIMIT, LOOK_PITCH_LIMIT);
      spring.reset(player.yaw);
    } else if (lock) stepLockYaw(dt, overridden); // the hilt grip ignores look input
    else if (!overridden) {
      dy += gy;
      dp += gp;
      player.yaw = wrapAngle(player.yaw + dy);
      if (!motion) player.pitch = clamp(player.pitch + dp, -LOOK_PITCH_LIMIT, LOOK_PITCH_LIMIT);
    }

    if (recenterLeft > 0) {
      const k = Math.min(1, dt / recenterLeft);
      recenterLeft -= dt;
      player.yaw = wrapAngle(player.yaw - angleDiff(player.front, player.yaw) * k);
      player.pitch -= player.pitch * k;
      if (recenterLeft <= 0) {
        recenterLeft = 0;
        player.yaw = player.front;
        player.pitch = 0;
      }
    }

    if (yawImpulse !== 0) {
      const step = Math.sign(yawImpulse) * Math.min(Math.abs(yawImpulse), dt * 1.2);
      yawImpulse -= step;
      player.yaw = wrapAngle(player.yaw + step);
    }

    if (motion && !(lock && lockMode === 'free')) {
      // A steady, slightly lowered pitch (eased back after a recenter or a mode change). Gyro never
      // looks in pitch, and no foe pulls it: the attack turns instead (the hilt lock turns only yaw).
      const step = MOTION_PITCH_RATE * dt;
      player.pitch += clamp(MOTION_PITCH - player.pitch, -step, step);
    }
  }

  function clampToBounds() {
    const b = ctx.world && ctx.world.bounds;
    if (!b) return;
    player.pos.x = clamp(player.pos.x, b.minX, b.maxX);
    player.pos.z = clamp(player.pos.z, b.minZ, b.maxZ);
    const cols = ctx.world.colliders;
    if (cols) pushOutOfBoxes(player.pos, PLAYER_RADIUS, groundY(player.pos.x, player.pos.z), cols);
  }

  function updateMove(dt) {
    if (dt <= 0) return;
    const inp = ctx.input || {};
    const x0 = player.pos.x;
    const z0 = player.pos.z;
    let mx = 0;
    let mz = 0;
    if (player.alive && !cameraOverridden() && !player.moveLocked) {
      mx = clamp(Number(inp.moveX) || 0, -1, 1);
      mz = clamp(Number(inp.moveZ) || 0, -1, 1);
      const l = Math.hypot(mx, mz);
      if (l > 1) {
        mx /= l;
        mz /= l;
      }
    }
    let mul = 1;
    if (player.state === 'attack' || player.state === 'throw') mul = 0.45;
    else if (player.state === 'stagger') mul = 0.3;
    else if (player.state === 'aim') mul = 0.5; // a drawn bow, a wound-up discus
    if (player.shieldRaise >= 0.7) mul *= 0.7;
    if (rageLeft > 0) mul *= perks.moveMul;
    const sy = Math.sin(player.yaw);
    const cy = Math.cos(player.yaw);
    let fwdSpeed = mz > 0 ? SPEED_FWD : SPEED_BACK;
    if (mz > SPRINT_FROM && mul >= 1) fwdSpeed += ((mz - SPRINT_FROM) / (1 - SPRINT_FROM)) * (SPEED_SPRINT - SPEED_FWD) / mz;
    // A god's help (the footrace: Athena lightens his limbs, Il. 23.772) speeds every step.
    const boost = Number.isFinite(player.speedBoost) && player.speedBoost > 0 ? player.speedBoost : 1;
    const fwd = mz * fwdSpeed * mul * boost;
    const str = mx * SPEED_STRAFE * mul * boost;
    // forward = (-sin, -cos), right = (cos, -sin)
    const tvx = -sy * fwd + cy * str;
    const tvz = -cy * fwd - sy * str;
    const k = 1 - Math.exp(-14 * dt);
    velX += (tvx - velX) * k;
    velZ += (tvz - velZ) * k;
    player.pos.x += velX * dt;
    player.pos.z += velZ * dt;

    if (pushLeft > 0 && player.moveLocked) pushLeft = pushX = pushZ = 0;
    if (pushLeft > 0) {
      const f = Math.min(1, dt / pushLeft);
      player.pos.x += pushX * f;
      player.pos.z += pushZ * f;
      pushX -= pushX * f;
      pushZ -= pushZ * f;
      pushLeft -= dt;
    }

    // Motion mode: drift back to the line slot after a pause in the fighting.
    if (!ctx.story && motionMode() && player.alive && !player.moveLocked && mx === 0 && mz === 0 && player.state === 'idle' && ptime - lastAttackAt > DRIFT_DELAY) {
      const d = Math.hypot(player.pos.x, player.pos.z);
      if (d > 1e-4) {
        const s = Math.min(d, DRIFT_SPEED * dt) / d;
        player.pos.x -= player.pos.x * s;
        player.pos.z -= player.pos.z * s;
      }
    }

    kneelK = clamp(kneelK + (player.kneeling ? dt : -dt) / 1.1, 0, 1);
    separateFromActors();
    clampToBounds();

    const moved = Math.hypot(player.pos.x - x0, player.pos.z - z0);
    speedSmooth += (moved / dt - speedSmooth) * (1 - Math.exp(-10 * dt));
    stepGait(dt, moved);
  }

  /**
   * The body under the camera: bob phase and amplitude, the sprint, the breath. Emits 'footfall'
   * { foot, speed } as bobPhase crosses each multiple of PI (audio plays the step from it, so the
   * sound lands on the camera's foot-plant dip). A few flops a frame.
   */
  function stepGait(dt, moved) {
    sprintK += (clamp((speedSmooth - SPEED_FWD) / (SPEED_SPRINT - SPEED_FWD), 0, 1) - sprintK) * (1 - Math.exp(-6 * dt));
    let plant = 0; // 0, or the foot that planted this frame (±1)
    if (moved < 1.5) {
      // (a larger jump is a teleport or a reset, not a stride)
      const prev = bobPhase;
      bobPhase += moved * (TAU / lerp(BOB_STRIDE, BOB_STRIDE_SPRINT, sprintK));
      const k = Math.floor(bobPhase / Math.PI);
      if (k !== Math.floor(prev / Math.PI)) plant = k & 1 ? 1 : -1;
      if (bobPhase >= TAU * 64) bobPhase -= TAU * 64; // a whole number of cycles: no footfall lost or doubled
    }
    bobAmp += (clamp(speedSmooth / SPEED_FWD, 0, BOB_MAX) - bobAmp) * (1 - Math.exp(-8 * dt));
    if (sprintK > 0.5) exert = Math.min(1, exert + (dt * sprintK) / EXERT_RISE);
    else exert = Math.max(0, exert - dt / EXERT_FALL);
    breathPh = (breathPh + dt * lerp(0.24, 0.55, exert)) % 64;
    // The sprint's FOV push eases in and out (~0.25 s); none at LOW, where every pixel counts and a
    // projection change each frame is avoidable work.
    const fovGoal = ctx.quality === 'low' ? 0 : FOV_SPRINT * smoothstep(0.15, 0.9, sprintK);
    fovCh.sprint += (fovGoal - fovCh.sprint) * (1 - Math.exp(-4 * dt));
    if (Math.abs(fovCh.sprint) < 1e-3 && fovGoal === 0) fovCh.sprint = 0;
    gait.phase = bobPhase;
    gait.amp = bobAmp;
    gait.sprint = sprintK;
    gait.exert = exert;
    if (plant) ev.emit('footfall', { foot: plant, speed: speedSmooth }); // after gait is current
  }

  function separateFromActors() {
    const actors = ctx.actors;
    if (!actors) return;
    for (let i = 0; i < actors.length; i++) {
      const a = actors[i];
      if (!a.alive || a.role === 'helot') continue;
      const min = PLAYER_RADIUS + (a.radius || 0.32);
      const dx = player.pos.x - a.pos.x;
      const dz = player.pos.z - a.pos.z;
      const d2 = dx * dx + dz * dz;
      if (d2 >= min * min) continue;
      const d = Math.sqrt(d2);
      if (d < 1e-4) {
        player.pos.z += min;
        continue;
      }
      const s = (min - d) / d;
      player.pos.x += dx * s;
      player.pos.z += dz * s;
    }
  }

  // ---- public API ------------------------------------------------------------------------

  /** Resets everything for a new battle, training session or the title screen. */
  function reset({ mode: m = 'battle' } = {}) {
    mode = m;
    ptime = 0;
    player.pos.set(0, 0, 0);
    player.front = 0;
    player.kneeling = false;
    kneelK = 0;
    player.yaw = 0;
    player.pitch = 0;
    player.hp = player.maxHp = 100 + maxHpBonus();
    player.alive = true;
    player.state = 'idle';
    player.shieldRaise = 0;
    player.kills = 0;
    player.score = 0;
    player.chain = 1;
    player.rage = 0;
    rageLeft = 0;
    tierRow = RAGE_TIERS[0];
    boons.length = 0;
    boonOffer = null;
    perks = applyBoons(tierRow, boons);
    lastHitAt = -Infinity;
    player.combos.reset();
    player.focusTarget = null;
    player.attackYaw = 0;
    atk.active = false;
    atk.target = null;
    buffer.has = false;
    buffer.action = null;
    stateT = 0;
    redrawAt = Infinity;
    lastBashStart = -Infinity;
    lastAttackAt = 0;
    dipUntil = -Infinity;
    shieldLockUntil = -Infinity;
    critUntil = -Infinity;
    shieldUpFlag = false;
    deathT = 0;
    prevHeld = false;
    prevPressedAt = NaN;
    holdStart = -Infinity;
    holdQualifies = false;
    downSince = -Infinity;
    velX = velZ = 0;
    speedSmooth = 0;
    bobPhase = 0;
    bobAmp = 0;
    sprintK = 0;
    exert = 0;
    breathPh = 0;
    fovCh.sprint = fovCh.push = 0;
    gait.phase = gait.amp = gait.sprint = gait.exert = 0;
    pushX = pushZ = pushLeft = 0;
    yawImpulse = 0;
    recenterLeft = 0;
    kickAt = -Infinity;
    throwTrack.target = null;
    // the lock restarts with the next hilt update (enterLock, then acquire)
    dropLock('clear', 'off', 0);
    spring.reset(0);
    lastThreatAt = -Infinity;
    for (let i = 0; i < THREAT_MEMORY; i++) {
      threatLost[i] = null;
      threatLostAt[i] = -Infinity;
    }
    applyLoadout(true); // the weapons this chapter's loadout gives (setLoadout), in hand
    emitScore();
    syncViewmodel();
  }

  /** One player frame on the player's own timeline (pdt). */
  function update(pdt) {
    const dt = Number.isFinite(pdt) && pdt > 0 ? pdt : 0;
    ptime += dt;
    if (!player.alive) {
      deathT += dt;
      // A sprint cut short by death: ease its FOV push out (no update reaches stepGait now, and
      // gameover keeps the player as it fell).
      fovCh.sprint *= Math.exp(-4 * dt);
      if (Math.abs(fovCh.sprint) < 1e-3) fovCh.sprint = 0;
      drainActions();
      updateShield(dt);
      updateLook(dt);
      syncViewmodel();
      return;
    }
    decayChain();
    stepRage(dt);
    trackShieldHold();
    stepLock(dt);
    updateFocus();
    stepStates(dt);
    stepAttack(dt);
    stepAim(dt);
    drainActions();
    stepBuffer(dt);
    updateLockSides(dt);
    updateShield(dt);
    updateLook(dt);
    updateMove(dt);
    syncViewmodel();
  }

  /** Absolute first-person camera: eye over the feet with breathing, walk bob and hurt flinch. */
  function applyCamera(camera) {
    const now = ctx.time.now;
    if (idleFrame) {
      idleFrame = false;
      const y = groundY(0, 1.5) + EYE;
      camera.position.set(0, y + 0.006 * Math.sin(now * TAU * 0.21), 1.5);
      camera.rotation.set(0.03 + 0.012 * Math.sin(idleT * 0.11), 0.25 * Math.sin(idleT * (TAU / 46)), 0, 'YXZ');
      return;
    }
    const gy = groundY(player.pos.x, player.pos.z);
    // Settings › Camera motion scales everything below that the player did not ask for.
    const ms = motionScale(ctx.settings);
    // Winded after a sprint: quicker (breathPh's rate) and up to 3x deeper breaths.
    const breath = ms * (1 + 2 * exert) * Math.sin(breathPh * TAU);
    // The head drops sharply as each foot plants (the cusp at every multiple of PI, where the
    // footfall sounds) and rises smoothly through the stride.
    const amp = ms * bobAmp;
    const plant = 1 - Math.abs(Math.sin(bobPhase));
    const walkY = -amp * 0.045 * plant * Math.sqrt(plant);
    const walkX = amp * 0.022 * Math.sin(bobPhase);
    const crouch = 0.05 * player.shieldRaise + KNEEL_DROP * smoothstep(0, 1, kneelK);
    let eyeY = gy + EYE + 0.006 * breath + walkY - crouch;
    let pitch = player.pitch + 0.0025 * breath;
    let roll = amp * 0.006 * Math.sin(bobPhase);

    // Hurt flinch: a quick kick that peaks after ~60 ms and settles. Even at Off it keeps 30%: the
    // player must feel that a blow landed.
    const kt = now - kickAt;
    const kick = kt >= 0 && kt < 0.6 ? floored(ms, 0.3) * (kt / 0.06) * Math.exp(1 - kt / 0.06) : 0;
    pitch += kickPitch * kick;
    roll += kickRoll * kick;
    const yaw = player.yaw + kickYaw * kick;

    if (!player.alive) {
      const s = smoothstep(0, 1.1, deathT);
      eyeY = lerp(eyeY, gy + 0.32, s);
      roll = lerp(roll, 0.5, s);
      pitch = lerp(pitch, 0.25, s);
    }
    const sy = Math.sin(player.yaw);
    const cy = Math.cos(player.yaw);
    camera.position.set(player.pos.x + cy * walkX, eyeY, player.pos.z - sy * walkX);
    camera.rotation.set(pitch, yaw, roll, 'YXZ');
    // On a rolling deck (Thrinacia's storm) the head rides the hull: the eye turns about the deck
    // line with it, so the deck holds still in view and the sea and sky heave.
    const d = deckTilt ? deckTilt() : null;
    if (d) {
      deckE.set(d.pitch || 0, 0, d.roll || 0);
      deckQ.setFromEuler(deckE);
      camera.position.applyQuaternion(deckQ);
      camera.position.y += d.heave || 0;
      camera.quaternion.premultiply(deckQ);
    }
  }
  // The deck's motion the camera follows (setDeck), or null on firm ground.
  let deckTilt = null;
  const deckE = new THREE.Euler();
  const deckQ = new THREE.Quaternion();

  /** Title and game over: a slow pan from behind the line. applyCamera places it. */
  function idleCamera(dt) {
    idleT += Number.isFinite(dt) ? dt : 0;
    idleFrame = true;
  }

  /**
   * Query only: would the shield stop a melee strike from `attacker` right now?
   * Perfect needs a hold that began ≤ perfectBlockWindow ago after the shield had been down
   * (raise < 0.2) for ≥ perfectNeedsDown; it works even before the shield is fully up.
   */
  function tryBlock(attacker /* , kind */) {
    if (!player.alive || mode === 'title') return 'none';
    trackShieldHold();
    const gk = guardKind();
    if (gk === 'none' || shieldLocked() || ptime < dipUntil) return 'none';
    // A boxer's raised forearms cover a narrower arc than the aspis.
    const arc = gk === 'fists' ? WEAPONS.fists.guardHalfAngle : lockOn() ? LOCK_BLOCK_HALF_ANGLE : BLOCK_HALF_ANGLE;
    if (attacker && attacker.pos && Math.abs(angleTo(attacker)) > arc) return 'none';
    const inp = ctx.input || {};
    if (inp.shieldHeld && holdQualifies && gnow() - holdStart <= TIMING.perfectBlockWindow + 1e-6) return 'perfect';
    if (player.shieldRaise >= 0.7) return 'block';
    return 'none';
  }

  /** Applies damage (no-op in training, on the title screen or when dead). */
  function damage(amount, info = {}) {
    if (!player.alive || mode === 'training' || mode === 'title' || !(amount > 0)) return;
    if (rageLeft > 0) {
      if (perks.arrowProof && info.kind === 'arrow') return; // the last stand: arrows cannot touch him
      amount *= perks.takenMul;
    }
    // Settings › Difficulty: Story halves what the player takes, Legend adds two fifths.
    amount *= difficultyTakenMul(ctx.settings && ctx.settings.difficulty);
    // Armour from the storeroom (Od. 22.101-125): gear.armor turns that fraction of the blow.
    const armor = player.gear ? Number(player.gear.armor) : 0;
    if (armor > 0) amount *= 1 - clamp(armor, 0, 0.9);
    player.hp = Math.max(0, player.hp - amount);
    const from = info.from || null;
    let relYaw = info.relYaw;
    if (!Number.isFinite(relYaw)) relYaw = from && from.pos ? angleTo(from) : 0;
    resetChain();
    const s = clamp(amount / 16, 0.4, 1.5);
    kickAt = ctx.time.now;
    kickPitch = 0.05 * s;
    kickYaw = -Math.sign(relYaw || 0) * 0.04 * s;
    kickRoll = (relYaw >= 0 ? -1 : 1) * 0.035 * s; // the head rolls away from the blow
    ev.emit('playerHurt', { damage: amount, hp: player.hp, from, kind: info.kind || 'melee', relYaw });
    if (player.hp <= 0) die();
  }

  function die() {
    if (rageLeft > 0) endRage();
    player.alive = false;
    player.state = 'dead';
    atk.active = false;
    atk.target = null;
    buffer.has = false;
    buffer.action = null;
    deathT = 0;
    drawT = 0;
    drawGoal = Infinity;
    drawQueued = false;
    dropLock('clear', 'off', 0);
    ev.emit('playerDeath', {});
  }

  /** A heavy blow on the shield: forced down and locked for 0.8 s, view pushed, brief stagger. */
  function guardBreak(attacker) {
    if (!player.alive) return;
    shieldLockUntil = ptime + GUARD_BREAK_LOCK;
    dipUntil = -Infinity;
    player.shieldRaise = 0;
    downSince = gnow();
    if (shieldUpFlag) {
      shieldUpFlag = false;
      ev.emit('shield', { up: false });
    }
    let side = ctx.rng && ctx.rng.chance ? (ctx.rng.chance(0.5) ? 1 : -1) : 1;
    if (attacker && attacker.pos) {
      const a = angleTo(attacker);
      side = a >= 0 ? -1 : 1; // pushed away from the blow
      const dx = player.pos.x - attacker.pos.x;
      const dz = player.pos.z - attacker.pos.z;
      const d = Math.hypot(dx, dz);
      if (d > 1e-3) push(dx / d, dz / d, 0.25);
    }
    yawImpulse += side * GUARD_BREAK_YAW;
    if (player.state === 'aim') endAim('cancel');
    if (player.state !== 'throw' && player.state !== 'postThrow') {
      if (atk.active) {
        atk.active = false;
        atk.target = null;
      }
      player.state = 'stagger';
      stateT = GUARD_BREAK_STAGGER;
    }
  }

  /** Shoves the player `metres` along (dirX, dirZ) over ~0.18 s, clamped to the bounds. */
  function push(dirX, dirZ, metres) {
    const l = Math.hypot(dirX, dirZ);
    if (!(l > 1e-6) || !(metres > 0)) return;
    pushX += (dirX / l) * metres;
    pushZ += (dirZ / l) * metres;
    pushLeft = 0.18;
  }

  function heal(amount) {
    if (!player.alive || !(amount > 0)) return;
    player.hp = Math.min(player.maxHp, player.hp + amount);
  }

  /**
   * Tops the bundle up to `total` spears, one of them in hand (default: the full 1 + MAX_SPARES).
   * A refill never takes spears away: with more than `total` left it only puts one in hand.
   */
  function refillSpears(total = MAX_SPARES + 1) {
    spearsBroken = false;
    const want = Number.isFinite(total) ? clamp(Math.round(total), 0, MAX_SPARES + 1) : MAX_SPARES + 1;
    const n = Math.max(want, player.spearsLeft);
    if (n <= 0) return;
    player.spares = n - 1;
    player.hasSpearInHand = true;
    if (player.state === 'postThrow') {
      redrawAt = Infinity;
      player.state = 'idle';
    }
  }

  /**
   * The spears are broken (Day 3): spares = 0. keepInHand false also empties the hand and goes
   * back to the sword (weaponSwitch), cancelling a spear attack or throw in progress.
   */
  function dropSpears({ keepInHand = false } = {}) {
    player.spares = 0;
    spearsBroken = true;
    if (keepInHand) return;
    player.hasSpearInHand = false;
    redrawAt = Infinity;
    // A throw (even one already loosed) ends now: no redraw follows, so 'postThrow' would stick.
    if (atk.active && (atk.kind === 'throw' || atk.weapon === 'spear')) endAttack();
    if (player.state === 'postThrow' || player.state === 'throw') player.state = 'idle';
    if (player.weapon === 'spear') {
      const w = meleeFallback();
      player.weapon = w;
      ev.emit('weaponSwitch', { weapon: w });
    }
  }

  /**
   * Eases the view back to the line (yaw 0, level) and re-anchors the gyro heading. In the hilt
   * grip it drops the lock instead (lockOn 'clear') and faces the front for recenterHold before
   * acquiring again; the spring stays the only yaw writer there.
   */
  /** A look drag takes the view from the lock (buttons layout): mode 'free' until FREE_HOLD after the lift. */
  function freeLook() {
    freeLeft = FREE_HOLD;
    viewTaken = true;
    if (lockMode === 'free') return;
    recenterLeft = 0;
    lockFast = false;
    dropLock('free', 'free', 0);
  }

  function recenter() {
    if (!lockControl()) recenterLeft = 0.25;
    else if (player.alive) {
      if (!lockOn()) enterLock();
      viewTaken = false;
      dropLock('clear', 'front', LOCK.recenterHold);
    }
    try {
      if (ctx.gestures && ctx.gestures.recenter) ctx.gestures.recenter();
    } catch (err) {
      console.warn('recenter failed', err);
    }
  }

  // ---- events ----------------------------------------------------------------------------

  ev.on('hit', (e) => {
    if (!e || !e.byPlayer || e.kind === 'bleed' || e.stun) return;
    fillRage('hit');
    lastHitAt = gnow();
    player.chain = Math.min(CHAIN_MAX, Math.round((player.chain + CHAIN_STEP) * 10) / 10);
    emitScore();
  });

  ev.on('waveCleared', resetChain);
  // A motion wind-up (the phone raised to throw) draws the bow / winds up the discus; the swing
  // that follows looses it.
  ev.on('gesture', (g) => {
    if (!g || g.type !== 'windup' || !RANGED[player.weapon] || player.state !== 'idle') return;
    if (ctx.mode !== 'battle' && ctx.mode !== 'training') return;
    startDraw('motion');
  });
  // A fresh discus is in hand TIMING.discus.reload after the last one lands.
  ev.on('discus', (e) => {
    if (e && e.phase === 'landed' && discusOut) discusReadyAt = ptime + TIMING.discus.reload;
  });
  ev.on('combo', () => {
    if (rageLeft > 0 && perks.comboExtend > 0) rageLeft = Math.min(rageDur, rageLeft + perks.comboExtend);
    fillRage('combo');
  });
  // A wave never starts with gifts still on offer: the gods choose the first.
  ev.on('waveStart', () => {
    if (boonOffer) pickBoon(0);
  });
  // Every respite offers gifts of the gods (game/boons.js); the respite waits for the pick (waves.js,
  // story.js). In a story chapter the chapter's hero weights the draw (HERO_BOON_WEIGHTS).
  ev.on('respite', () => {
    if (mode !== 'battle' || !player.alive) return;
    const ch = ctx.waves && ctx.waves.chapter;
    const weights = ch ? HERO_BOON_WEIGHTS[heroOf(ch)] || null : null;
    const ids = offerBoons(boons, perks, ctx.rng && ctx.rng.next ? ctx.rng.next : Math.random, 3, weights);
    boonOffer = ids.length > 0 ? ids : null;
    if (boonOffer) ev.emit('boonOffer', { ids: boonOffer.slice() });
  });
  // The rage grows with the war: a chapter's start ('dayStart' { day: tier }) or a scripted
  // escalation ('phase' { day, phase }) may raise its tier (rageTier). It never falls until reset.
  const raiseTier = (e) => {
    if (!e || !Number.isFinite(e.day)) return;
    const next = rageTier(e.day, e.phase);
    if (next.tier <= tierRow.tier) return;
    tierRow = next;
    perks = applyBoons(tierRow, boons);
    ev.emit('rageTier', { tier: next.tier, name: next.name, perk: next.perk });
  };
  ev.on('dayStart', raiseTier);
  ev.on('phase', raiseTier);
  ev.on('playerHurt', () => fillRage('hurt'));

  ev.on('kill', (e) => {
    if (!e || !e.byPlayer) return;
    if (rageLeft > 0) {
      heal(perks.healPerKill);
      if (perks.killExtend > 0) rageLeft = Math.min(rageDur, rageLeft + perks.killExtend);
      // The 'dory' gift: a spear back into the bundle (the redraw puts it in hand), never past a
      // full bundle and never once dropSpears has broken the spears.
      if (perks.spearOnKill && !spearsBroken && player.spares < MAX_SPARES) player.spares++;
    }
    fillRage('kill');
    player.kills++;
    player.score += Math.round(100 * player.chain) + (e.spear ? 250 : 0) + (e.cause === 'sea' ? 150 : 0);
    emitScore();
  });

  // Phase changes and a new day clear the lock behind the fade (§C.7). The story's escalations
  // (story: true) come with no fade, mid-fight: they keep the lock.
  const clearLockForPhase = (e) => {
    if (e && e.story && e.phase) return;
    viewTaken = false;
    if (lockOn()) dropLock('clear', 'front', 0);
  };
  ev.on('phase', clearLockForPhase);
  ev.on('dayStart', clearLockForPhase);

  // Threat switch (§C.6, settings.lockAuto): a player-targeted wind-up the shield can't cover
  // (beyond threatAngle of the view) takes the lock at the fast rate, unless the lock itself is
  // winding up at the player, a threat switch happened within threatGap, or that foe lost the lock
  // to a threat within threatReturn (no ping-pong between front and rear).
  ev.on('enemyWindup', (e) => {
    if (!e || !e.targetIsPlayer || !lockOn() || !lockControl() || !player.alive) return;
    if (ctx.settings && ctx.settings.lockAuto === false) return;
    if (lockMode === 'free' && ctx.input && ctx.input.dragging) return; // never yank a view under the finger
    const x = e.actor;
    if (!x || x === lockTarget || !isLockable(x)) return;
    if (Math.abs(angleTo(x)) <= LOCK.threatAngle) return;
    if (distTo(x) > LOCK.threatRange) return; // too far to strike yet: no turn
    const cur = lockTarget;
    if (cur && cur.state === 'windup' && cur.targetIsPlayer) return;
    if (ptime - lastThreatAt < LOCK.threatGap - 1e-9) return;
    for (let i = 0; i < THREAT_MEMORY; i++) {
      if (threatLost[i] === x && ptime - threatLostAt[i] < LOCK.threatReturn - 1e-9) return;
    }
    if (cur) {
      threatLost[threatSlot] = cur;
      threatLostAt[threatSlot] = ptime;
      threatSlot = (threatSlot + 1) % THREAT_MEMORY;
    }
    lastThreatAt = ptime;
    lockFast = true;
    lockTo(x, 'threat', true);
  });

  ev.on('block', (e) => {
    if (!e || e.by !== 'player') return;
    if (e.kind !== 'guardBreak') fillRage(e.perfect ? 'perfect' : 'block');
    if (!e.perfect) return;
    critUntil = ptime + TIMING.critWindow;
    if (player.shieldRaise < 0.7) player.shieldRaise = 0.7;
    addScore(50);
  });

  return player;
}

/** Damage taken by the player at a difficulty: story 0.5, hero 1, legend 1.4. */
export function difficultyTakenMul(d) {
  return d === 'story' ? 0.5 : d === 'legend' ? 1.4 : 1;
}
