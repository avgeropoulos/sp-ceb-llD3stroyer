/**
 * Game controllers (Iliad Heroes; works in Iliad too). Two sources, read the same way:
 *  - Android: MainActivity forwards the controller's keys and sticks to the page
 *    (window.__padButton(index, down), window.__padAxes(lx, ly, rx, ry, lt, rt, hatX, hatY)),
 *    because WebView does not always hand them to the Gamepad API;
 *  - a browser: navigator.getGamepads() (the "standard" mapping).
 * Button indices follow the standard mapping: 0 A, 1 B, 2 X, 3 Y, 4 LB, 5 RB, 6 LT, 7 RT,
 * 8 Back/Select, 9 Start, 10 L3, 11 R3, 12 up, 13 down, 14 left, 15 right, 16 Home.
 *
 * In battle (and the Palaestra): left stick moves, right stick looks; X or RT cuts (alternating
 * forehand and backhand; with the right stick pushed, along the stick: stickSlashDir), Y thrusts,
 * B bashes with the shield, LB holds the shield up, LT aims and throws the spear (or draws the bow
 * and looses), RB or d-pad left/right changes weapon, A or d-pad up unleashes the rage, R3 switches
 * the locked foe, d-pad down recentres, Start pauses. While the gods offer gifts (player.boonOffer)
 * d-pad left, up and right choose the first, second and third instead.
 * After an aimed cut the right stick looks again only once it has been centred; while the lock-on
 * runs it starts looking only after PAD.lockLookDelay pushed (a look drag drops the lock).
 * Anywhere else the controller moves a highlight through the menu's buttons: d-pad or left
 * stick to move, A to press, B to go back, Start to press the first button.
 */
import { clamp } from '../core/math.js';

export const PAD = Object.freeze({
  dead: 0.18, // stick dead zone (radial)
  lookYaw: 2.9, // rad/s at full right stick
  lookPitch: 1.7,
  trigger: 0.45, // an analog trigger past this is pressed
  repeatFirst: 0.38, // s before a held direction repeats in menus
  repeatNext: 0.16,
  throwFullS: 0.7, // LT held this long throws at full power
  nativeStale: 5000, // ms: a native controller silent this long is assumed gone
  aimStick: 0.5, // the right stick past this when X/RT is pressed aims the cut
  lockLookDelay: 0.2, // s the right stick must be pushed before it looks while a foe is locked
  frontLookDelay: 0.08, // …and with the lock-on running but nobody locked: just long enough for X to come
});

const SLASH_DIRS = [0, Math.PI]; // forehand (to the right) and backhand
const SECTOR = Math.PI / 4;

/**
 * The right stick (x right, y down, as the pad reports it) → an aimed cut's screen-space dir
 * (game/rules.js dirToken: 0 = rightward, PI/2 = up, -PI/2 = down), quantised to 8 directions,
 * or null when the stick is within PAD.aimStick. The cut goes the way the stick points, as on the
 * buttons layout's sword pad: right the forehand (R), left the backhand (L), down the overhead
 * chop (D), up the uppercut (U), the diagonals between (down-right DR, down-left DL, ...).
 */
export function stickSlashDir(x, y) {
  if (!(Math.hypot(x, y) > PAD.aimStick)) return null;
  const i = Math.round(Math.atan2(-y, x) / SECTOR);
  return i === 4 || i === -4 ? Math.PI : i * SECTOR;
}

const BOON_PADS = [14, 12, 15]; // d-pad left, up, right → gift 0, 1, 2

export function createGamepad(ctx) {
  const native = { axes: new Float32Array(8), buttons: new Uint8Array(17), at: 0 };
  window.__padButton = (i, down) => {
    if (i >= 0 && i < 17) native.buttons[i] = down ? 1 : 0;
    native.at = performance.now();
  };
  window.__padAxes = (lx, ly, rx, ry, lt, rt, hx, hy) => {
    const a = native.axes;
    a[0] = +lx || 0;
    a[1] = +ly || 0;
    a[2] = +rx || 0;
    a[3] = +ry || 0;
    a[4] = +lt || 0;
    a[5] = +rt || 0;
    a[6] = +hx || 0;
    a[7] = +hy || 0;
    native.at = performance.now();
  };

  const cur = new Uint8Array(17);
  const prev = new Uint8Array(17);
  const pad = { lx: 0, ly: 0, rx: 0, ry: 0, lt: 0, rt: 0, connected: false, source: '' };
  let seenAt = -1e9;
  let slashI = 0;
  let lookAt = -1; // ctx.time.now from which the pushed right stick looks (-1: the stick is centred)
  let lookOff = false; // an aimed cut: the right stick does not look until it is centred again
  let aimHeld = false;
  let aimT0 = 0;
  let aimKind = '';
  let focus = null;
  let navDir = '';
  let navNext = 0;
  let announced = false;

  function readBrowser() {
    let list = null;
    try {
      list = navigator.getGamepads ? navigator.getGamepads() : null;
    } catch {
      list = null;
    }
    if (!list) return false;
    for (const gp of list) {
      if (!gp || !gp.connected) continue;
      const ax = gp.axes || [];
      pad.lx = ax[0] || 0;
      pad.ly = ax[1] || 0;
      pad.rx = ax[2] || 0;
      pad.ry = ax[3] || 0;
      const bt = gp.buttons || [];
      for (let i = 0; i < 17; i++) {
        const b = bt[i];
        cur[i] = b && (b.pressed || b.value > PAD.trigger) ? 1 : 0;
      }
      pad.lt = bt[6] ? bt[6].value || (bt[6].pressed ? 1 : 0) : 0;
      pad.rt = bt[7] ? bt[7].value || (bt[7].pressed ? 1 : 0) : 0;
      return true;
    }
    return false;
  }

  function readNative() {
    if (!native.at || performance.now() - native.at > PAD.nativeStale) {
      // still connected while any input is held
      let any = false;
      for (let i = 0; i < 17; i++) if (native.buttons[i]) any = true;
      if (!any && !native.at) return false;
    }
    const a = native.axes;
    pad.lx = a[0];
    pad.ly = a[1];
    pad.rx = a[2];
    pad.ry = a[3];
    pad.lt = Math.max(a[4], native.buttons[6]);
    pad.rt = Math.max(a[5], native.buttons[7]);
    for (let i = 0; i < 17; i++) cur[i] = native.buttons[i];
    cur[6] = pad.lt > PAD.trigger ? 1 : cur[6];
    cur[7] = pad.rt > PAD.trigger ? 1 : cur[7];
    // the d-pad as a hat
    if (a[7] < -0.5) cur[12] = 1;
    if (a[7] > 0.5) cur[13] = 1;
    if (a[6] < -0.5) cur[14] = 1;
    if (a[6] > 0.5) cur[15] = 1;
    return true;
  }

  const pressed = (i) => cur[i] && !prev[i];
  const released = (i) => !cur[i] && prev[i];

  /** Radial dead zone, rescaled so the stick still reaches 1. */
  function stick(x, y) {
    const l = Math.hypot(x, y);
    if (l < PAD.dead) return [0, 0];
    const k = Math.min(1, (l - PAD.dead) / (1 - PAD.dead)) / l;
    return [x * k, y * k];
  }

  function push(a) {
    ctx.actions.push(Object.assign({ src: 'pad', power: 0.85 }, a));
  }

  function rangedOf() {
    const p = ctx.player;
    if (!p) return '';
    if (p.weapon === 'bow' || p.weapon === 'discus') return p.weapon;
    return '';
  }

  // ---- battle ----
  function battle(dt) {
    const inp = ctx.input;
    const [mx, my] = stick(pad.lx, pad.ly);
    inp.padMoveX = mx;
    inp.padMoveZ = -my;
    const cut = pressed(2) || pressed(7);
    const aimed = cut ? stickSlashDir(pad.rx, pad.ry) : null;
    if (aimed !== null) lookOff = true;
    const [lx, ly] = stick(pad.rx, pad.ry);
    if (!lx && !ly) {
      lookAt = -1;
      lookOff = false;
    } else if (lookAt < 0) {
      // Any look drag takes the view from the lock (player.js freeLook), so while the lock-on runs
      // the stick waits lockLookDelay before looking: a stick pushed to aim a cut does not move the
      // view or drop the lock before X comes.
      // The full wait only while a foe is held: with nobody locked there is no lock to protect,
      // and a long wait on every push makes the stick feel dead.
      lookAt = ctx.time.now + (inp.lockOn !== true ? 0 : ctx.player && ctx.player.lockTarget ? PAD.lockLookDelay : PAD.frontLookDelay);
    }
    if ((lx || ly) && !lookOff && ctx.time.now >= lookAt) {
      // a gentle curve: fine aim near the centre, a quick turn at the edge
      inp.dragYaw = (inp.dragYaw || 0) - Math.sign(lx) * lx * lx * PAD.lookYaw * dt;
      inp.dragPitch = (inp.dragPitch || 0) - Math.sign(ly) * ly * ly * PAD.lookPitch * dt;
    }
    inp.padShield = !!cur[4];
    if (cut) {
      if (aimed !== null) push({ type: 'slash', dir: aimed });
      else push({ type: 'slash', dir: SLASH_DIRS[slashI++ % 2] });
    }
    if (pressed(3)) push({ type: 'thrust' });
    if (pressed(1)) push({ type: 'bash' });
    // LT: aim and throw (spear), draw and loose (bow, discus)
    if (pressed(6)) {
      aimHeld = true;
      aimT0 = ctx.time.now;
      aimKind = rangedOf();
      if (aimKind) push({ type: 'draw' });
    }
    if (released(6) && aimHeld) {
      aimHeld = false;
      const power = clamp((ctx.time.now - aimT0) / PAD.throwFullS, 0.25, 1);
      const p = ctx.player;
      if (aimKind || (p && p.weapon === 'spear')) push({ type: 'throw', power });
      else if (p && p.spearsLeft > 0) {
        // a quick pull with the sword out: draw a spear (the next press throws it)
        push({ type: 'switchWeapon', weapon: 'spear' });
      }
    }
    // a gift of the gods on offer: the d-pad chooses it (and does nothing else meanwhile)
    const offer = !!(ctx.player && ctx.player.boonOffer);
    if (offer) {
      for (let i = 0; i < 3; i++) if (pressed(BOON_PADS[i])) push({ type: 'boon', index: i });
    }
    if (pressed(5) || (!offer && pressed(15))) push({ type: 'switchWeapon' });
    if (!offer && pressed(14)) push({ type: 'switchWeapon' });
    if (pressed(0) || (!offer && pressed(12))) push({ type: 'rage' });
    if (pressed(11)) push({ type: 'switchTarget', dir: 1 });
    if (pressed(13)) push({ type: 'recenter' });
    if (pressed(9) || pressed(8)) ctx.setMode('paused');
  }

  // ---- menus: a highlight that moves between the visible buttons ----
  function visibleButtons() {
    const roots = [document.getElementById('voyage'), document.getElementById('menus'), document.getElementById('updates')].filter(Boolean);
    const out = [];
    for (const r of roots) {
      const els = r.querySelectorAll('button, [data-v], input[type="range"], select');
      for (const el of els) {
        if (el.disabled || el.hidden) continue;
        const rc = el.getBoundingClientRect();
        if (rc.width < 4 || rc.height < 4) continue;
        if (rc.bottom < 0 || rc.top > innerHeight || rc.right < 0 || rc.left > innerWidth) continue;
        const cs = getComputedStyle(el);
        if (cs.visibility === 'hidden' || cs.pointerEvents === 'none' || Number(cs.opacity) < 0.05) continue;
        // only the topmost screen: what is under the button's centre must be (inside) it
        const hit = document.elementFromPoint(rc.left + rc.width / 2, rc.top + rc.height / 2);
        if (hit && hit !== el && !el.contains(hit)) continue;
        out.push({ el, rc });
      }
    }
    return out;
  }

  function setFocus(el) {
    if (focus === el) return;
    if (focus) focus.classList.remove('pad-focus');
    focus = el;
    if (focus) {
      focus.classList.add('pad-focus');
      if (focus.scrollIntoView) focus.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    }
  }

  function move(dir) {
    const list = visibleButtons();
    if (!list.length) return;
    const curItem = list.find((b) => b.el === focus);
    if (!curItem) {
      setFocus(pickPrimary(list));
      return;
    }
    const cx = curItem.rc.left + curItem.rc.width / 2;
    const cy = curItem.rc.top + curItem.rc.height / 2;
    let best = null;
    let bestScore = Infinity;
    for (const b of list) {
      if (b === curItem) continue;
      const x = b.rc.left + b.rc.width / 2 - cx;
      const y = b.rc.top + b.rc.height / 2 - cy;
      let along = 0;
      let across = 0;
      if (dir === 'left') [along, across] = [-x, y];
      else if (dir === 'right') [along, across] = [x, y];
      else if (dir === 'up') [along, across] = [-y, x];
      else [along, across] = [y, x];
      if (along <= 4) continue;
      const score = along + 2.2 * Math.abs(across);
      if (score < bestScore) {
        bestScore = score;
        best = b;
      }
    }
    if (best) setFocus(best.el);
  }

  /** The screen's main button: a primary one if there is one, else the first. */
  function pickPrimary(list) {
    const prim = list.find((b) => b.el.classList.contains('mn-primary') && !b.el.classList.contains('mn-continue-hidden')) || list.find((b) => b.el.dataset.act === 'go') || list[0];
    return prim ? prim.el : null;
  }

  function activate(el) {
    if (!el) return;
    if (el.tagName === 'INPUT') return;
    el.click();
  }

  function adjust(el, dir) {
    if (!el || el.tagName !== 'INPUT' || el.type !== 'range') return false;
    const step = Number(el.step) || (Number(el.max) - Number(el.min)) / 20 || 0.05;
    el.value = String(clamp(Number(el.value) + dir * step, Number(el.min), Number(el.max)));
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
    return true;
  }

  function menus(dt) {
    const inp = ctx.input;
    inp.padMoveX = 0;
    inp.padMoveZ = 0;
    inp.padShield = false;
    lookAt = -1;
    lookOff = false;
    if (focus && !focus.isConnected) focus = null;
    // keep the highlight on something visible
    if (focus) {
      const rc = focus.getBoundingClientRect();
      if (rc.width < 4 || getComputedStyle(focus).visibility === 'hidden' || focus.offsetParent === null) setFocus(null);
    }
    const [sx, sy] = stick(pad.lx, pad.ly);
    let dir = '';
    if (cur[12] || sy < -0.6) dir = 'up';
    else if (cur[13] || sy > 0.6) dir = 'down';
    else if (cur[14] || sx < -0.6) dir = 'left';
    else if (cur[15] || sx > 0.6) dir = 'right';
    const now = ctx.time.now;
    if (dir && (dir !== navDir || now >= navNext)) {
      const first = dir !== navDir;
      navDir = dir;
      navNext = now + (first ? PAD.repeatFirst : PAD.repeatNext);
      if (!focus) {
        const list = visibleButtons();
        setFocus(pickPrimary(list));
      } else if ((dir === 'left' || dir === 'right') && adjust(focus, dir === 'left' ? -1 : 1)) {
        /* a slider moved */
      } else move(dir);
    } else if (!dir) navDir = '';
    if (pressed(0)) {
      if (!focus) setFocus(pickPrimary(visibleButtons()));
      else activate(focus);
    }
    if (pressed(9)) {
      // Start: the screen's main button, wherever the highlight is
      const prim = pickPrimary(visibleButtons());
      setFocus(prim);
      activate(prim);
    }
    if (pressed(1) || pressed(8)) {
      if (ctx.menus && ctx.menus.back && ctx.menus.back()) return;
      if (ctx.mode === 'paused') ctx.resume();
      else if (ctx.mode === 'voyage') {
        const skip = document.querySelector('#voyage [data-act="skip"]');
        if (skip && skip.offsetParent !== null) skip.click();
      } else if (ctx.mode === 'gameover') ctx.setMode('title');
    }
  }

  function update(dt) {
    prev.set(cur);
    cur.fill(0);
    pad.lx = pad.ly = pad.rx = pad.ry = pad.lt = pad.rt = 0;
    const was = pad.connected;
    pad.connected = readNative() || readBrowser();
    pad.source = pad.connected ? (native.at ? 'native' : 'browser') : '';
    let any = false;
    for (let i = 0; i < 17; i++) if (cur[i]) any = true;
    if (Math.hypot(pad.lx, pad.ly) > PAD.dead || Math.hypot(pad.rx, pad.ry) > PAD.dead) any = true;
    if (any) seenAt = ctx.time.now;
    // the touch controls step aside while a controller is in use
    const using = pad.connected && ctx.time.now - seenAt < 20;
    document.documentElement.classList.toggle('pad-active', using);
    if (pad.connected && !was && !announced) {
      announced = true;
      ctx.events.emit('padConnected', { source: pad.source });
    }
    if (!pad.connected) {
      ctx.input.padMoveX = 0;
      ctx.input.padMoveZ = 0;
      ctx.input.padShield = false;
      if (focus) setFocus(null);
      return;
    }
    const fighting = (ctx.mode === 'battle' || ctx.mode === 'training') && !ctx.transitioning;
    if (fighting) {
      if (focus) setFocus(null);
      battle(dt);
    } else menus(dt);
  }

  return {
    update,
    get state() {
      return { ...pad, buttons: Array.from(cur) };
    },
    get using() {
      return document.documentElement.classList.contains('pad-active');
    },
  };
}
