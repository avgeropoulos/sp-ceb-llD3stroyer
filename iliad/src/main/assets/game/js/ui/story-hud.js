/**
 * The story overlay (STORY.md): the objective line with its progress and the distance to the
 * marker, chapter and end cards in the style of a painted vase, the curtain for changes of light,
 * gained items, and the story's one-off effects (the blinding, the thunderbolt, the aegis).
 * Listens to game/story.js events; owns #story-hud (styles in story.css) and the results card
 * #story-results (styles in style.css): the chapter's time and tallies, its three laurels
 * (game/trials.js) and medals, with Continue (story.finish(): chapterComplete, on to the chart)
 * and Retry (the chapter again).
 */
import * as THREE from 'three';
import { clamp } from '../core/math.js';
import { MEDALS, clockTime } from '../game/trials.js';

const CARD_FADE = 0.6;
/** s after the results card shows before a controller's A press counts (no mashed-through card). */
const RESULTS_ARM = 0.6;

/** @param {object} ctx shared context (§4) */
export function createStoryHud(ctx) {
  const ev = ctx.events;
  const root = document.createElement('div');
  root.id = 'story-hud';
  root.innerHTML = `
    <div class="sh-obj" aria-live="polite">
      <div class="sh-obj-text"></div>
      <div class="sh-obj-sub"></div>
      <div class="sh-obj-bar"><i></i></div>
    </div>
    <div class="sh-item"><b></b><span></span></div>
    <div class="sh-way" aria-hidden="true"><svg viewBox="-20 -20 40 40"><path d="M14 0 L-8 -11 L-3 0 L-8 11 Z"/></svg><span></span></div>
    <div class="sh-curtain"></div>
    <div class="sh-flash"></div>`;
  (ctx.overlay || document.body).appendChild(root);
  // The cards get a layer of their own above #controls: a quote in the middle of a landscape
  // screen runs under RAGE and the sword pad, and dimming the controls alone (below) would still
  // draw them over the text. The layer takes no touches, so the controls under it keep working.
  const cardLayer = document.createElement('div');
  cardLayer.id = 'story-cards';
  cardLayer.innerHTML = `
    <div class="sh-card">
      <div class="sh-card-k"></div>
      <div class="sh-card-t"></div>
      <div class="sh-card-rule"></div>
      <div class="sh-card-s"></div>
    </div>`;
  (ctx.overlay || document.body).appendChild(cardLayer);
  // The results card: above the controls (it takes the taps), below the menus (a pause covers it).
  const resEl = document.createElement('div');
  resEl.id = 'story-results';
  resEl.setAttribute('role', 'dialog');
  resEl.setAttribute('aria-label', 'Chapter results');
  resEl.innerHTML = `
    <div class="sr-panel">
      <div class="sr-k"></div>
      <div class="sr-t">Chapter won</div>
      <div class="sr-laurels">
        <div class="sr-laurel"><i class="laurel"></i><span></span></div>
        <div class="sr-laurel"><i class="laurel"></i><span></span></div>
        <div class="sr-laurel"><i class="laurel"></i><span></span></div>
      </div>
      <dl class="sr-stats">
        <div><dt>Time</dt><dd data-s="time"></dd></div>
        <div><dt>Kills</dt><dd data-s="kills"></dd></div>
        <div><dt>Best chain</dt><dd data-s="chain"></dd></div>
        <div><dt>Perfect blocks</dt><dd data-s="perfects"></dd></div>
        <div><dt>Damage taken</dt><dd data-s="hurt"></dd></div>
      </dl>
      <div class="sr-medals">${MEDALS.map((m) => `<span class="sr-medal" data-m="${m.id}">${m.label}</span>`).join('')}</div>
      <div class="sr-kleos"></div>
      <div class="sr-btns">
        <button type="button" class="mn-btn" data-act="retry">Retry</button>
        <button type="button" class="mn-btn mn-primary" data-act="continue">Continue</button>
      </div>
    </div>`;
  (ctx.overlay || document.body).appendChild(resEl);
  const q = (s) => root.querySelector(s) || cardLayer.querySelector(s);
  const objEl = q('.sh-obj');
  const objText = q('.sh-obj-text');
  const objSub = q('.sh-obj-sub');
  const objBar = q('.sh-obj-bar');
  const objFill = q('.sh-obj-bar i');
  const cardEl = q('.sh-card');
  const cardK = q('.sh-card-k');
  const cardT = q('.sh-card-t');
  const cardS = q('.sh-card-s');
  const itemEl = q('.sh-item');
  const curtainEl = q('.sh-curtain');
  const flashEl = q('.sh-flash');
  const wayEl = q('.sh-way');
  const wayArrow = q('.sh-way svg');
  const wayDist = q('.sh-way span');
  let wayOn = false;
  let wayLast = '';
  const wayV = new THREE.Vector3();
  const resK = resEl.querySelector('.sr-k');
  const resLaurels = resEl.querySelectorAll('.sr-laurel');
  const resStat = (k) => resEl.querySelector(`[data-s="${k}"]`);
  const resKleos = resEl.querySelector('.sr-kleos');
  const resBtns = [resEl.querySelector('[data-act="retry"]'), resEl.querySelector('[data-act="continue"]')];
  let results = null; // the chapterResults payload on show, or null
  let resAge = 0;
  let padFocus = -1; // index into resBtns of the controller's highlight
  const padPrev = new Uint8Array(17);

  let objective = null;
  let lastSub = '';
  let lastDist = -1;
  let cardLeft = 0;
  let itemLeft = 0;
  const itemQueue = [];
  const curtain = { t: 0, in: 0, hold: 0, out: 0, on: false };
  let flash = 0;
  let flashColor = '';
  const tmp = new THREE.Vector3();

  ev.on('objective', (o) => {
    objective = o || null;
    objEl.classList.toggle('is-shown', !!o);
    if (!o) return;
    objText.textContent = o.text || '';
    lastSub = o.sub || '';
    lastDist = -1;
    objSub.textContent = lastSub;
    const p = o.progress;
    objBar.classList.toggle('is-on', Array.isArray(p));
    if (Array.isArray(p)) objFill.style.width = `${Math.round(clamp(p[0] / Math.max(1, p[1]), 0, 1) * 100)}%`;
  });

  ev.on('storyCard', (c) => {
    if (!c) return;
    cardK.textContent = c.kicker || '';
    cardT.textContent = c.title || '';
    cardS.textContent = c.sub || '';
    cardEl.classList.toggle('is-quote', !!c.quote || String(c.title || '').length > 40);
    cardEl.classList.remove('is-shown');
    // Restart the entrance on the next frame.
    // Only if it is still due: a long frame can outlast a short card, which would then stay up.
    requestAnimationFrame(() => {
      if (cardLeft > CARD_FADE) cardEl.classList.add('is-shown');
    });
    cardLeft = Math.max(1.5, c.seconds || 4);
  });

  ev.on('storyItem', (it) => {
    if (!it) return;
    itemQueue.push(it);
  });

  ev.on('curtain', (c) => {
    curtain.on = true;
    curtain.t = 0;
    curtain.in = (c && c.in) || 0.6;
    curtain.hold = (c && c.hold) || 0.6;
    curtain.out = (c && c.out) || 1;
  });

  ev.on('storyFx', (e) => {
    if (!e) return;
    const fx = ctx.fx;
    const at = e.at ? tmp.set(e.at[0], e.at[1] || 1, e.at[2]) : null;
    switch (e.kind) {
      case 'blind':
        if (fx && at) {
          at.y = 0.6;
          fx.blood(at, { x: 0, y: 1, z: 0 }, 2);
          fx.sparks(at, { x: 0, y: 1, z: 0 }, 1.5);
          fx.steam && fx.steam(at, 1.5);
        }
        fx && fx.shake(0.9, 0.6);
        feel('cyclopsRoar');
        doFlash('rgba(255,120,40,0.45)');
        break;
      case 'cable':
        if (fx && at) fx.splinters(at, { x: 0, y: 0, z: -1 }, 1.5);
        break;
      case 'snatch':
        if (fx && at) fx.blood(at, { x: -1, y: 1, z: 0 }, 1.2);
        fx && fx.shake(0.5, 0.3);
        feel('snatch');
        break;
      case 'mark':
        if (fx && at) fx.dust(at, 1.5);
        break;
      case 'axes':
        doFlash('rgba(255,230,160,0.35)');
        break;
      case 'aegis':
        fx && fx.shake(0.6, 0.8);
        feel('aegis');
        doFlash('rgba(200,220,255,0.55)');
        break;
      case 'shout':
        // Achilles' war cry at the trench (Il. 18.217-229): a brazen blast, gold light from the aegis
        fx && fx.shake(0.9, 0.7);
        feel('aegis');
        doFlash('rgba(255,214,120,0.6)');
        if (ctx.audio && ctx.audio.play) ctx.audio.play('thunder', { volume: 0.55, rate: 1.25, prio: 5 });
        break;
      case 'divine':
        // a god appears or goes (Athena, 1.194-200)
        doFlash('rgba(255,244,214,0.75)');
        if (fx && at) fx.sparks && fx.sparks(at, { x: 0, y: 1, z: 0 }, 1.2);
        feel('aegis');
        break;
      case 'mist':
        // a god hides a man in mist (Aeneas, Hector, 20.321, 20.444); Thetis rising like a mist (1.359)
        doFlash('rgba(236,240,246,0.85)');
        if (fx && at) {
          fx.dust(at, 3);
          fx.steam && fx.steam(at, 2.5);
        }
        break;
      case 'unveil':
        // Athena takes the mist from his eyes (5.127-128): a grey veil that clears
        doFlash('rgba(214,220,230,0.92)');
        feel('aegis');
        break;
      case 'ichor':
        // the blood of a god (5.339-342): a bright spatter, gold not red
        doFlash('rgba(255,236,170,0.5)');
        if (fx && at) fx.sparks && fx.sparks(at, { x: 0, y: 1, z: 0 }, 2.2);
        fx && fx.shake(0.45, 0.35);
        feel('snatch');
        break;
      case 'bellow':
        // wounded Ares roars like nine or ten thousand men (5.859-861): the ground shakes, the light goes red
        fx && fx.shake(1.1, 1.0);
        feel('cyclopsRoar');
        doFlash('rgba(150,24,16,0.55)');
        if (fx && at) fx.dust(at, 2.5);
        if (ctx.audio && ctx.audio.play) {
          ctx.audio.play('warcry', { volume: 1, rate: 0.55, prio: 6 });
          ctx.audio.play('thunder', { volume: 0.7, rate: 0.8, prio: 5 });
        }
        break;
      case 'cloud':
        // a god goes up in a dark cloud (Apollo with Aeneas, 5.344-345; Ares, 5.864-867)
        doFlash('rgba(34,28,40,0.8)');
        if (fx && at) {
          fx.dust(at, 3.5);
          fx.steam && fx.steam(at, 3);
        }
        break;
      case 'fire':
        // Hephaestus' fire on the river (21.342-355)
        fx && fx.shake(0.5, 0.6);
        doFlash('rgba(255,140,40,0.55)');
        break;
      case 'laertesSpear':
        if (fx && at) fx.blood(at, { x: 0, y: 0, z: -1 }, 1.5);
        break;
      case 'crash':
        // The mast comes down on the stern (Od. 12.409-411).
        fx && fx.shake(0.9, 0.6);
        if (fx && at) fx.splinters(at, { x: 0, y: 1, z: 0 }, 2);
        feel('snatch');
        break;
      case 'lightning': {
        // A stroke in Zeus' storm (Thrinacia): the white-out, a jolt when it is close, and the
        // thunder after the light by the sound's own delay (343 m/s), louder the nearer it fell.
        const k = Math.min(1, Math.max(0, e.strength ?? 1));
        doFlash(`rgba(220,228,255,${(0.12 + 0.4 * k).toFixed(2)})`);
        if (k > 0.6) {
          fx && fx.shake(0.45 * k, 0.45);
          feel('lightning');
        }
        const delay = Math.min(2.5, Math.max(0, (e.dist || 0) / 343));
        if (ctx.audio && ctx.audio.play) ctx.audio.play('thunder', { volume: 0.3 + 0.7 * k, rate: 0.92 + 0.16 * (1 - k), prio: 5, delay });
        break;
      }
      case 'thunderbolt':
        fx && fx.shake(1.2, 0.9);
        doFlash('rgba(255,255,255,0.9)');
        if (fx && at) fx.dust(at, 3);
        feel('thunderbolt');
        // Zeus' bolt (Od. 24.539): the crack overhead and the long roll down the hills.
        if (ctx.audio && ctx.audio.play) ctx.audio.play('thunder', { volume: 1, prio: 6, exact: true });
        break;
      default:
        break;
    }
  });

  /** The big moment's haptic pattern (fx.feel picks the grip's row; platform.js the setting). */
  function feel(key) {
    const fx = ctx.fx;
    if (fx && typeof fx.feel === 'function') fx.feel(key);
  }

  function doFlash(color) {
    flash = 1;
    if (color !== flashColor) {
      flashColor = color;
      flashEl.style.background = color;
    }
  }

  // While a card is up the controls dim like in a cutscene (style.css, #controls.is-carded), so
  // the card reads as the thing to look at. Its own class: input.js owns is-cinematic.
  // A story beat (game/story.js 'storyBeat': bound to the mast, a line told with nobody to fight)
  // dims them the same way, under the letterbox hud.js draws.
  let ctlEl = null;
  let dimmed = false;
  let beatOn = false;
  ev.on('storyBeat', (e) => {
    beatOn = !!(e && e.on);
  });
  function setCardDim(on) {
    if (on === dimmed) return;
    if (!ctlEl) ctlEl = document.getElementById('controls');
    if (!ctlEl) return;
    dimmed = on;
    ctlEl.classList.toggle('is-carded', on);
  }

  // ---- the results card (game/story.js 'chapterResults') ----
  ev.on('chapterResults', (r) => {
    if (!r) return;
    results = r;
    resAge = 0;
    padFocus = -1;
    padPrev.fill(1); // a button already held when the card shows must be let go first
    resK.textContent = (ctx.waves && ctx.waves.title) || '';
    const trials = r.trials || [];
    const prev = r.prevStars || [];
    for (let i = 0; i < resLaurels.length; i++) {
      const el = resLaurels[i];
      const won = !!(r.stars && r.stars[i]);
      el.classList.toggle('is-won', won);
      el.classList.toggle('is-new', won && !prev[i]);
      el.classList.toggle('is-kept', !won && !!prev[i]);
      el.querySelector('span').textContent = trials[i] ? trials[i].label : '';
    }
    const st = r.stats || {};
    resStat('time').textContent = r.resume ? `${clockTime(r.time)} (from the checkpoint)` : clockTime(r.time);
    resStat('kills').textContent = String(r.kills | 0);
    resStat('chain').textContent = String(st.maxChain | 0);
    resStat('perfects').textContent = String(st.perfects | 0);
    resStat('hurt').textContent = String(Math.round(r.hpLost || 0));
    const medals = r.medals || [];
    for (const m of resEl.querySelectorAll('.sr-medal')) m.classList.toggle('is-won', medals.includes(m.dataset.m));
    const k = r.kleosGained | 0;
    resKleos.textContent = `+${k} Kleos${r.newBest ? ' · New best score' : ''}`;
    resEl.classList.remove('is-shown');
    // Restart the laurels' entrance on the next frame.
    requestAnimationFrame(() => {
      if (results) resEl.classList.add('is-shown');
    });
  });

  function hideResults() {
    results = null;
    resEl.classList.remove('is-shown');
    setPadFocus(-1);
  }

  /** Continue: on to the chart (story.finish() sends chapterComplete; main.js sails on). */
  function resultsContinue() {
    if (!results) return;
    hideResults();
    if (ctx.waves && ctx.waves.finish) ctx.waves.finish();
  }

  /**
   * Retry: the clear is kept (the ledger takes chapterComplete) and the chapter starts again. The
   * pause in between keeps main.js from sailing on to the chart on that chapterComplete.
   */
  function resultsRetry() {
    if (!results) return;
    const n = results.number || (ctx.waves && ctx.waves.day) || 1;
    hideResults();
    const go = () => {
      if (ctx.mode === 'battle') ctx.setMode('paused');
      if (ctx.waves && ctx.waves.finish) ctx.waves.finish();
      if (ctx.mode === 'paused' || ctx.mode === 'battle') ctx.setMode('battle', { day: n });
    };
    if (ctx.transition) ctx.transition(go);
    else go();
  }

  resBtns[0].addEventListener('click', resultsRetry);
  resBtns[1].addEventListener('click', resultsContinue);

  function setPadFocus(i) {
    if (i === padFocus) return;
    if (padFocus >= 0) resBtns[padFocus].classList.remove('pad-focus');
    padFocus = i;
    if (i >= 0) resBtns[i].classList.add('pad-focus');
  }

  /**
   * The controller on the results card (ui/gamepad.js drives only the menus outside a fight): the
   * d-pad moves the highlight between Retry and Continue, A presses it.
   */
  function updateResultsPad() {
    const gp = ctx.gamepad;
    if (!gp || !gp.using) return;
    const b = gp.state.buttons;
    const down = (i) => !!b[i] && !padPrev[i];
    if (padFocus < 0) setPadFocus(1);
    if (down(14)) setPadFocus(0);
    if (down(15)) setPadFocus(1);
    const press = down(0) && resAge >= RESULTS_ARM;
    for (let i = 0; i < padPrev.length; i++) padPrev[i] = b[i] ? 1 : 0;
    if (press) resBtns[padFocus].click();
  }

  const hideAll = () => {
    hideResults();
    beatOn = false;
    setCardDim(false);
    objective = null;
    objEl.classList.remove('is-shown');
    cardEl.classList.remove('is-shown');
    itemEl.classList.remove('is-shown');
    cardLeft = itemLeft = 0;
    itemQueue.length = 0;
    curtain.on = false;
    curtainEl.style.opacity = '0';
    flash = 0;
    flashEl.style.opacity = '0';
  };
  ev.on('modeChanged', (e) => {
    if (e && (e.mode === 'title' || e.mode === 'voyage' || e.mode === 'training')) hideAll();
    root.classList.toggle('is-paused', !!e && e.mode === 'paused');
  });
  ev.on('gameOver', hideAll);
  ev.on('chapterStart', hideResults);

  function update(dt) {
    const playing = ctx.mode === 'battle';
    root.classList.toggle('is-off', !(playing || ctx.mode === 'paused'));
    if (cardLeft > 0) {
      cardLeft -= dt;
      if (cardLeft <= CARD_FADE) cardEl.classList.remove('is-shown');
    }
    setCardDim(cardLeft > CARD_FADE || (beatOn && playing) || !!results);
    if (results) {
      resAge += dt;
      if (playing) updateResultsPad();
    }
    if (itemLeft > 0) {
      itemLeft -= dt;
      if (itemLeft <= 0.5) itemEl.classList.remove('is-shown');
    } else if (itemQueue.length && cardLeft <= 0.5) {
      const it = itemQueue.shift();
      itemEl.querySelector('b').textContent = it.name || '';
      itemEl.querySelector('span').textContent = it.desc || '';
      itemEl.classList.add('is-shown');
      itemLeft = 5;
    }
    if (curtain.on) {
      curtain.t += dt;
      const { t } = curtain;
      let a;
      if (t < curtain.in) a = t / curtain.in;
      else if (t < curtain.in + curtain.hold) a = 1;
      else a = 1 - (t - curtain.in - curtain.hold) / curtain.out;
      if (a <= 0 && t > curtain.in) {
        a = 0;
        curtain.on = false;
      }
      curtainEl.style.opacity = a.toFixed(3);
    }
    if (flash > 0) {
      flash = Math.max(0, flash - dt * 1.6);
      flashEl.style.opacity = flash.toFixed(3);
    }
    // The distance to the marker, under the objective.
    if (objective && playing && ctx.waves && ctx.waves.markerDistance) {
      const d = ctx.waves.markerDistance();
      const r = d === null ? -1 : Math.round(d);
      if (r !== lastDist) {
        lastDist = r;
        const sub = objective.sub || '';
        objSub.textContent = r > 2 ? (sub ? `${sub} · ${r} m` : `${r} m`) : sub;
      }
    }
    updateWay(playing);
    if (objective && objective.progress && Array.isArray(objective.progress)) {
      const p = objective.progress;
      objFill.style.width = `${Math.round(clamp(p[0] / Math.max(1, p[1]), 0, 1) * 100)}%`;
    }
  }

  /**
   * The waymark: a bronze arrow at the edge of the screen pointing to the objective's marker while
   * it is off screen or behind (the beacon itself shows when it is in view).
   */
  function updateWay(playing) {
    const cam = ctx.camera;
    const st = ctx.waves;
    const pt = playing && objective && cam && st && st.markerPoint ? st.markerPoint() : null;
    let show = false;
    if (pt) {
      cam.updateMatrixWorld();
      wayV.set(pt.x, pt.y + 1.2, pt.z).applyMatrix4(cam.matrixWorldInverse);
      const front = wayV.z < -0.2;
      const W = root.clientWidth || window.innerWidth;
      const H = root.clientHeight || window.innerHeight;
      let nx = 0;
      let ny = 0;
      if (front) {
        const v = wayV.clone().applyMatrix4(cam.projectionMatrix);
        nx = v.x;
        ny = v.y;
      }
      const onScreen = front && Math.abs(nx) < 0.92 && Math.abs(ny) < 0.88;
      if (!onScreen) {
        // Direction on screen: in front, from the projection; behind, mostly to the side it is on.
        let ax = front ? nx : wayV.x;
        let ay = front ? ny : Math.min(0, wayV.y) * 0.25 - 0.05;
        if (!front && Math.abs(ax) < 0.05) ax = ax < 0 ? -0.05 : 0.05;
        const a = Math.atan2(ay, ax);
        const rx = W / 2 - 46;
        const ry = H / 2 - 56;
        // Where the ray from the centre meets the edge (a rounded rectangle of the screen).
        const c = Math.cos(a);
        const sn = Math.sin(a);
        const k = Math.min(rx / Math.max(1e-4, Math.abs(c)), ry / Math.max(1e-4, Math.abs(sn)));
        const x = W / 2 + c * k;
        const y = H / 2 - sn * k;
        wayEl.style.transform = `translate(${x.toFixed(0)}px, ${y.toFixed(0)}px)`;
        wayArrow.style.transform = `rotate(${(-a * 180 / Math.PI).toFixed(1)}deg)`;
        const d = st.markerDistance ? st.markerDistance() : null;
        const txt = d !== null && d > 2 ? `${Math.round(d)} m` : '';
        if (txt !== wayLast) {
          wayLast = txt;
          wayDist.textContent = txt;
        }
        show = true;
      }
    }
    if (show !== wayOn) {
      wayOn = show;
      wayEl.classList.toggle('is-on', show);
    }
  }

  return {
    update,
    root,
    hideAll,
    /** game/story.js: chapterComplete waits for Continue on the results card. */
    holdsResults: true,
    /** Test hook: the results card's payload while it is up, or null. */
    get results() {
      return results;
    },
  };
}
