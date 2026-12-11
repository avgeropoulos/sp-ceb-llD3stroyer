/**
 * The voyage map (STORY.md): between chapters, a sea chart painted like a black-figure vase:
 * terracotta clay for the sea, black figures for the lands with cream incised coastlines, a
 * meander border and rosettes. The black ship sails the leg while the passage Homer only tells is
 * told. Continue starts the next chapter; the last leg leads home, to the victory.
 *
 * Mode 'voyage' (main.js): setMode('voyage', { to }) where `to` is the 1-based chapter number,
 * or CHAPTERS.length + 1 for the homecoming.
 */
import { CHAPTERS, LEGS, LINES, PLACES, REWARDS } from '../game/chapters.js';
import { lineSeconds, ttsHold, voiceLine } from '../game/story.js';
import { clamp } from '../core/math.js';

// Map units: x 0..1000 ↔ lon −8..30, y 0..620 ↔ lat 46..30.
const lonX = (lon) => ((lon + 8) * 1000) / 38;
const latY = (lat) => ((46 - lat) * 620) / 16;
const P = (pts) => pts.map(([lon, lat]) => [lonX(lon), latY(lat)]);

/** Coastlines (lon, lat), closed through the map's edges where they run off it. */
const LANDS = [
  // Europe: Iberia to the Dardanelles, closed along the top edge.
  P([[-8, 37.0], [-7.4, 37.2], [-6.3, 36.8], [-5.6, 36.0], [-4.4, 36.7], [-2.1, 36.7], [-0.7, 37.6], [0.2, 38.7], [-0.3, 39.4], [0.0, 39.9], [0.8, 40.7], [2.2, 41.4], [3.2, 41.9], [3.2, 42.4], [3.0, 43.0], [4.0, 43.5], [5.0, 43.3], [6.2, 43.1], [7.4, 43.7], [8.7, 44.4], [9.8, 44.1], [10.3, 43.5], [10.5, 42.95], [11.1, 42.4], [12.2, 41.8], [13.0, 41.25], [13.9, 41.2], [14.3, 40.85], [14.4, 40.6], [15.0, 40.25], [15.6, 40.05], [15.8, 39.4], [16.1, 38.95], [15.65, 38.25], [15.9, 37.95], [16.15, 38.0], [16.55, 38.45], [17.15, 38.95], [17.15, 39.4], [16.55, 39.7], [16.9, 40.4], [17.5, 40.3], [18.4, 39.8], [18.5, 40.15], [18.0, 40.65], [16.6, 41.2], [15.9, 41.6], [16.15, 41.9], [15.15, 41.95], [14.1, 42.6], [13.6, 43.55], [12.4, 44.2], [12.3, 45.3], [13.7, 45.7], [13.9, 45.0], [14.5, 45.25], [15.2, 44.3], [15.9, 43.6], [17.4, 43.0], [18.5, 42.45], [19.35, 41.85], [19.45, 41.3], [19.35, 40.4], [20.0, 39.7], [20.65, 39.05], [21.1, 38.75], [21.55, 38.4], [22.8, 38.1], [22.95, 37.95], [23.5, 38.0], [24.05, 37.65], [24.05, 38.2], [23.6, 38.4], [22.9, 38.8], [23.0, 39.3], [22.7, 39.9], [22.6, 40.5], [23.0, 40.6], [23.7, 40.2], [24.0, 40.7], [24.9, 40.9], [25.9, 40.85], [26.6, 40.6], [26.2, 40.35], [26.7, 40.55], [27.5, 40.97], [29.0, 41.05], [30, 41.2], [30, 46], [-8, 46]]),
  // Anatolia.
  P([[26.4, 40.1], [26.15, 39.95], [26.05, 39.45], [26.9, 39.3], [26.75, 38.75], [26.3, 38.3], [26.55, 38.0], [27.25, 37.9], [27.25, 37.35], [28.0, 36.8], [29.0, 36.6], [30, 36.3], [30, 40.8], [29.0, 40.45], [27.5, 40.35], [26.7, 40.45]]),
  // The Peloponnese.
  P([[21.1, 37.8], [21.6, 37.4], [21.7, 36.8], [22.1, 36.85], [22.45, 36.4], [22.8, 36.75], [23.2, 36.44], [23.05, 36.9], [22.7, 37.5], [23.15, 37.55], [23.4, 37.8], [23.0, 37.95], [22.4, 38.15], [21.7, 38.25], [21.35, 38.2], [21.1, 37.95]]),
  // Africa, closed along the bottom edge.
  P([[-8, 33.5], [-6.8, 34.0], [-5.9, 35.8], [-5.3, 35.9], [-2.0, 35.1], [1.0, 36.5], [3.0, 36.8], [5.0, 36.7], [8.6, 36.95], [9.8, 37.3], [10.3, 36.8], [11.05, 37.05], [10.5, 36.4], [11.1, 35.25], [10.5, 34.6], [10.1, 34.1], [11.0, 33.6], [12.5, 32.9], [15.2, 32.4], [15.5, 31.6], [17.5, 31.0], [19.0, 30.3], [20.1, 31.0], [20.0, 32.2], [21.3, 32.9], [23.0, 32.6], [25.1, 31.8], [27.5, 31.3], [30, 31.3], [30, 30], [-8, 30]]),
  // Sicily, Sardinia, Corsica, Crete.
  P([[12.4, 37.8], [12.7, 38.15], [13.35, 38.2], [14.3, 38.0], [15.65, 38.27], [15.3, 37.5], [15.1, 36.68], [14.4, 36.75], [12.9, 37.55]]),
  P([[8.4, 39.0], [8.2, 40.6], [8.6, 40.9], [9.2, 41.25], [9.8, 40.95], [9.65, 39.2], [9.0, 39.1]]),
  P([[8.6, 41.4], [8.6, 42.3], [9.35, 43.0], [9.55, 42.6], [9.4, 41.6], [9.2, 41.37]]),
  P([[23.5, 35.3], [24.3, 35.35], [25.4, 35.3], [26.3, 35.3], [26.1, 35.0], [24.7, 34.95], [23.6, 35.2]]),
];
/** Small islands as blobs: [lon, lat, radius in map units]. */
const ISLES = [[20.6, 38.25, 7], [20.67, 38.43, 4], [19.9, 39.6, 5], [14.95, 38.47, 3], [10.9, 33.8, 4], [14.3, 36.05, 3], [25.4, 37.05, 3], [24.9, 37.4, 2.5], [25.6, 36.4, 2.5], [26.1, 38.4, 5], [25.0, 39.95, 4], [24.6, 40.6, 3.5]];

/** Label placement per place: [dx, dy, align] from its dot, so the crowd round Sicily stays legible. */
const LABEL_AT = {
  troy: [8, 4, 'left'],
  ismarus: [0, -12, 'center'],
  aeolia: [-8, -3, 'right'],
  strait: [9, -3, 'left'],
  cyclops: [9, 8, 'left'],
  thrinacia: [-8, 6, 'right'],
  ogygia: [0, 15, 'center'],
  sirens: [9, -3, 'left'],
  aiaia: [0, -12, 'center'],
  ithaca: [9, 3, 'left'],
  scheria: [-8, -3, 'right'],
  hades: [7, 3, 'left'],
};
const CLAY = '#c4693a';
const CLAY_HI = '#d98a52';
const BLACK = '#1b100a';
const CREAM = '#f0dcb0';
const SHIP_SPEED = 120; // map units per second

/** Total length of a polyline of places. */
function pathPoints(path) {
  return path.map((k) => PLACES[k]).filter(Boolean);
}

/** @param {object} ctx shared context (§4) */
export function createVoyage(ctx) {
  const root = document.createElement('div');
  root.id = 'voyage';
  root.innerHTML = `
    <canvas></canvas>
    <div class="vy-top"><div class="vy-top-k"></div><div class="vy-top-t"></div></div>
    <div class="vy-gear"></div>
    <div class="vy-btns">
      <button type="button" class="vy-btn is-ghost" data-act="skip">Skip</button>
      <button type="button" class="vy-btn" data-act="go" hidden>Sail on</button>
    </div>
    <div class="vy-text">
      <div class="vy-speaker"></div>
      <div class="vy-greek"></div>
      <div class="vy-line"></div>
      <div class="vy-cite"></div>
    </div>`;
  document.body.appendChild(root);
  const canvas = root.querySelector('canvas');
  const g = canvas.getContext('2d');
  const q = (s) => root.querySelector(s);
  const topK = q('.vy-top-k');
  const topT = q('.vy-top-t');
  const gearEl = q('.vy-gear');
  const btnGo = q('[data-act="go"]');
  const btnSkip = q('[data-act="skip"]');
  const spk = q('.vy-speaker');
  const grk = q('.vy-greek');
  const txt = q('.vy-line');
  const cite = q('.vy-cite');

  let base = null; // the painted chart (offscreen), redrawn on resize
  const S = { shown: false, to: 1, leg: null, pts: [], seg: 0, segT: 0, lines: [], li: -1, lineLeft: 0, said: null, saidAt: 0, t: 0, done: false, cam: { x: 500, y: 310, z: 1 }, camT: { x: 500, y: 310, z: 1 }, wake: [] };

  btnGo.addEventListener('click', go);
  btnSkip.addEventListener('click', skip);

  function go() {
    if (!S.shown || ctx.transitioning) return;
    if (ctx.audio && ctx.audio.unlock) ctx.audio.unlock();
    if (ctx.platform && ctx.platform.voice) ctx.platform.voice.stop();
    const to = S.to;
    const sail = () => {
      // The chart may have been left meanwhile (the back button during the fade).
      if (!S.shown || ctx.mode !== 'voyage') return;
      if (to > CHAPTERS.length) {
        const T = ctx.voyageTotals || { kills: 0, score: 0 };
        ctx.events.emit('victory', { day: CHAPTERS.length, wave: 0, kills: T.kills, score: T.score, title: 'Ithaca' });
        ctx.setMode('gameover');
      } else ctx.setMode('battle', { day: to });
    };
    // Through black into the chapter (main.js ctx.transition): its scene is built at full black.
    if (typeof ctx.transition === 'function') ctx.transition(sail);
    else sail();
  }
  function skip() {
    if (S.done) return go();
    // Jump to the end of the leg and the last line.
    S.seg = Math.max(0, S.pts.length - 2);
    S.segT = 1;
    S.li = S.lines.length;
    S.said = null;
    root.classList.add('is-told');
    finish();
    if (ctx.platform && ctx.platform.voice) ctx.platform.voice.stop();
  }
  /** False when recorded lines can't play here: they are spoken by TTS, which takes longer. */
  function clipsPlay() {
    const a = ctx.audio;
    return !a || typeof a.canPlayClips !== 'function' || a.canPlayClips();
  }
  function finish() {
    S.done = true;
    btnGo.hidden = false;
    btnSkip.hidden = true;
  }

  function show({ to = 1 } = {}) {
    S.shown = true;
    S.to = clamp(to | 0, 1, CHAPTERS.length + 1);
    const key = S.to > CHAPTERS.length ? 'home' : CHAPTERS[S.to - 1].id;
    S.leg = LEGS.find((l) => l.to === key) || LEGS[0];
    S.pts = pathPoints(S.leg.path);
    if (S.pts.length === 1) S.pts.push(S.pts[0]);
    S.seg = 0;
    S.segT = 0;
    S.lines = S.leg.lines.filter((k) => LINES[k]);
    S.li = -1;
    S.lineLeft = 0.8;
    S.said = null;
    root.classList.remove('is-told');
    S.t = 0;
    S.done = false;
    S.wake.length = 0;
    btnGo.hidden = true;
    btnSkip.hidden = false;
    const ch = S.to <= CHAPTERS.length ? CHAPTERS[S.to - 1] : null;
    topK.textContent = ch ? `${ch.book} · Next: ${ch.title}` : 'The homecoming';
    topT.textContent = S.leg.title;
    btnGo.textContent = ch ? `Sail on · ${ch.title}` : 'Home';
    renderGear();
    spk.textContent = '';
    grk.textContent = '';
    txt.textContent = '';
    cite.textContent = '';
    // Frame the whole leg.
    frameLeg(true);
    root.classList.add('is-shown');
    resize();
  }

  function hide() {
    S.shown = false;
    S.said = null;
    root.classList.remove('is-shown');
    // Give back the chart (2000x1240, ~10 MB) and the full-screen canvas for the battles, where
    // the map is never seen; show() -> resize() repaints both (~30 ms behind the transition).
    canvas.width = canvas.height = 0;
    base = null;
  }

  /** The gear gained so far, at the top left. */
  function renderGear() {
    const got = [];
    for (let i = 0; i < S.to - 1 && i < CHAPTERS.length; i++) {
      const r = REWARDS[CHAPTERS[i].id];
      if (r) got.push(r.name);
    }
    gearEl.innerHTML = got.length ? `<b>Carried</b>${got.map((n) => `<div>${n}</div>`).join('')}` : '';
  }

  function frameLeg(snap) {
    let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
    for (const p of S.pts) {
      x0 = Math.min(x0, p.x);
      y0 = Math.min(y0, p.y);
      x1 = Math.max(x1, p.x);
      y1 = Math.max(y1, p.y);
    }
    const w = Math.max(260, x1 - x0 + 220);
    const h = Math.max(180, y1 - y0 + 200);
    const cw = canvas.width || 1;
    const chh = canvas.height || 1;
    const z = clamp(Math.min(cw / w, (chh * 0.72) / h) / Math.min(cw / 1000, chh / 620), 1, 2.6);
    S.camT.x = (x0 + x1) / 2;
    S.camT.y = (y0 + y1) / 2 + 40 / z;
    S.camT.z = z;
    if (snap) Object.assign(S.cam, S.camT);
  }

  function resize() {
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = Math.max(1, Math.round(window.innerWidth * dpr));
    const h = Math.max(1, Math.round(window.innerHeight * dpr));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
    }
    // The place names are baked into the chart: repaint it when the screen's fit changes their size.
    const k = labelScale();
    if (base && base.labelK !== k) base = null;
    if (!base) base = paintChart(k);
    frameLeg(true);
  }
  window.addEventListener('resize', () => S.shown && resize());

  /**
   * How much larger than 10/9 map units to bake the place names. The whole map fits a phone in
   * landscape at ~0.6 CSS px per map unit, which left the English names at 5-6 px; this brings
   * them to about 8 px at the widest framing (and 11+ px once the leg zooms in) on short screens,
   * and leaves big screens as drawn.
   */
  function labelScale() {
    const fit = Math.min(window.innerWidth / 1000, window.innerHeight / 620) || 1;
    return Math.round(clamp(0.9 / fit, 1, 1.6) * 20) / 20;
  }

  /** The chart itself (2000×1240), painted once per show (labels scaled by `lk`). */
  function paintChart(lk = 1) {
    const W = 2000, H = 1240;
    const c = document.createElement('canvas');
    c.labelK = lk;
    c.width = W;
    c.height = H;
    const x = c.getContext('2d');
    x.scale(2, 2);
    // Clay ground with a soft burnish and firing blush.
    const grad = x.createRadialGradient(520, 300, 60, 500, 310, 720);
    grad.addColorStop(0, CLAY_HI);
    grad.addColorStop(1, CLAY);
    x.fillStyle = grad;
    x.fillRect(0, 0, 1000, 620);
    let seed = 7;
    const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
    x.globalAlpha = 0.05;
    for (let i = 0; i < 2600; i++) {
      x.fillStyle = rnd() < 0.5 ? '#7a3a18' : '#f2b27a';
      x.fillRect(rnd() * 1000, rnd() * 620, 1 + rnd() * 2, 1 + rnd() * 2);
    }
    x.globalAlpha = 1;
    // Waves: rows of little black hooks across the sea, like a painted sea.
    x.strokeStyle = 'rgba(27,16,10,0.22)';
    x.lineWidth = 1.1;
    for (let row = 30; row < 600; row += 26) {
      for (let col = (row / 26) % 2 ? 0 : 13; col < 1000; col += 26) {
        x.beginPath();
        x.arc(col, row, 5, Math.PI * 1.05, Math.PI * 1.85);
        x.stroke();
      }
    }
    // The lands: black figure with a cream incised line just inside the coast.
    const isleBlob = (lon, lat, r) => {
      const cx = lonX(lon), cy = latY(lat);
      const pts = [];
      for (let k = 0; k < 10; k++) {
        const a = (k / 10) * Math.PI * 2;
        const rr = r * (0.75 + 0.5 * rnd());
        pts.push([cx + Math.cos(a) * rr, cy + Math.sin(a) * rr * 0.8]);
      }
      return pts;
    };
    const shapes = [...LANDS, ...ISLES.map(([lo, la, r]) => isleBlob(lo, la, r))];
    const trace = (pts) => {
      x.beginPath();
      pts.forEach(([px, py], i) => (i ? x.lineTo(px, py) : x.moveTo(px, py)));
      x.closePath();
    };
    x.fillStyle = BLACK;
    x.lineJoin = 'round';
    for (const s of shapes) {
      trace(s);
      x.fill();
    }
    // A thin clay halo round the coasts (the reserved line potters left around figures).
    x.strokeStyle = 'rgba(240,190,140,0.55)';
    x.lineWidth = 1.4;
    for (const s of shapes) {
      trace(s);
      x.stroke();
    }
    // Incised inner line.
    x.save();
    for (const s of LANDS) {
      trace(s);
      x.save();
      x.clip();
      x.strokeStyle = 'rgba(240,220,176,0.55)';
      x.lineWidth = 0.9;
      x.setLineDash([5, 3]);
      trace(s);
      x.lineWidth = 7;
      x.globalAlpha = 0.18;
      x.stroke();
      x.globalAlpha = 1;
      x.lineWidth = 0.8;
      x.stroke();
      x.restore();
    }
    x.restore();
    // Rosettes in the open sea, as on Orientalizing vases.
    const rosette = (cx, cy, r) => {
      x.fillStyle = BLACK;
      for (let k = 0; k < 8; k++) {
        const a = (k / 8) * Math.PI * 2;
        x.beginPath();
        x.ellipse(cx + Math.cos(a) * r * 0.55, cy + Math.sin(a) * r * 0.55, r * 0.42, r * 0.18, a, 0, Math.PI * 2);
        x.fill();
      }
      x.beginPath();
      x.arc(cx, cy, r * 0.22, 0, Math.PI * 2);
      x.fillStyle = CREAM;
      x.fill();
    };
    for (const [rx, ry] of [[260, 300], [390, 335], [700, 450], [940, 470], [560, 470], [160, 160]]) rosette(rx, ry, 11);
    // Meander border, top and bottom; a black band at the sides.
    const meander = (y0) => {
      x.fillStyle = BLACK;
      x.fillRect(0, y0, 1000, 16);
      x.strokeStyle = CLAY_HI;
      x.lineWidth = 1.6;
      for (let mx = 4; mx < 1000; mx += 16) {
        x.beginPath();
        x.moveTo(mx, y0 + 13);
        x.lineTo(mx, y0 + 3);
        x.lineTo(mx + 11, y0 + 3);
        x.lineTo(mx + 11, y0 + 10);
        x.lineTo(mx + 5, y0 + 10);
        x.lineTo(mx + 5, y0 + 7);
        x.stroke();
      }
    };
    meander(0);
    meander(604);
    // Place labels.
    x.textAlign = 'center';
    for (const [k, p] of Object.entries(PLACES)) {
      x.fillStyle = BLACK;
      x.beginPath();
      x.arc(p.x, p.y, 3.2, 0, Math.PI * 2);
      x.fill();
      x.strokeStyle = CREAM;
      x.lineWidth = 1;
      x.stroke();
      x.font = `600 ${(10 * lk).toFixed(1)}px "Palatino Linotype", Palatino, Georgia, serif`;
      const [dx, dy, al] = LABEL_AT[k] || [0, 15, 'center'];
      x.textAlign = al;
      // Offsets grow with the text so the names keep clear of their dots.
      const lx = p.x + dx * (al === 'center' ? 1 : lk);
      const ly = p.y + dy * (dy < 0 ? lk : 1) + (dy >= 0 ? (lk - 1) * 6 : 0);
      x.lineWidth = 3;
      x.strokeStyle = 'rgba(196,105,58,0.85)';
      x.strokeText(p.greek, lx, ly);
      x.fillStyle = CREAM;
      x.fillText(p.greek, lx, ly);
      x.font = `italic ${(9 * lk).toFixed(1)}px "Palatino Linotype", Palatino, Georgia, serif`;
      x.strokeText(p.name, lx, ly + 10 * lk);
      x.fillStyle = BLACK;
      x.fillText(p.name, lx, ly + 10 * lk);
    }
    x.textAlign = 'center';
    x.font = 'italic 12px "Palatino Linotype", Palatino, Georgia, serif';
    x.fillStyle = 'rgba(27,16,10,0.6)';
    x.fillText('ΩΚΕΑΝΟΣ', 44, 374);
    x.fillText('the wine-dark sea', 560, 430);
    return c;
  }

  /** The black ship: hull, curved stern post, eye at the bow, a square sail. */
  function drawShip(x, y, dir, scale) {
    g.save();
    g.translate(x, y);
    g.scale(scale * (dir < 0 ? -1 : 1), scale);
    g.fillStyle = BLACK;
    g.beginPath();
    g.moveTo(-26, -2);
    g.quadraticCurveTo(-30, -14, -22, -20); // stern post curling up
    g.quadraticCurveTo(-26, -10, -20, -3);
    g.lineTo(18, -3);
    g.lineTo(28, -7); // ram/bow
    g.lineTo(24, 2);
    g.quadraticCurveTo(0, 8, -26, -2);
    g.fill();
    // Mast and sail.
    g.fillRect(-1.2, -30, 2.4, 28);
    g.beginPath();
    g.moveTo(-12, -28);
    g.lineTo(12, -28);
    g.lineTo(11, -9);
    g.lineTo(-11, -9);
    g.closePath();
    g.fill();
    g.strokeStyle = CLAY_HI;
    g.lineWidth = 0.8;
    for (let i = -8; i <= 8; i += 4) {
      g.beginPath();
      g.moveTo(i, -27);
      g.lineTo(i, -10);
      g.stroke();
    }
    // Oars.
    g.strokeStyle = BLACK;
    g.lineWidth = 1.1;
    for (let i = -14; i <= 12; i += 4.5) {
      g.beginPath();
      g.moveTo(i, 0);
      g.lineTo(i - 3, 9);
      g.stroke();
    }
    // The eye.
    g.fillStyle = CREAM;
    g.beginPath();
    g.arc(19, -2.5, 1.6, 0, Math.PI * 2);
    g.fill();
    g.restore();
  }

  function shipAt() {
    const a = S.pts[Math.min(S.seg, S.pts.length - 1)];
    const b = S.pts[Math.min(S.seg + 1, S.pts.length - 1)];
    const t = S.segT;
    // A gentle arc over each leg.
    const mx = (a.x + b.x) / 2 + (b.y - a.y) * 0.12;
    const my = (a.y + b.y) / 2 - (b.x - a.x) * 0.12;
    const u = 1 - t;
    return {
      x: u * u * a.x + 2 * u * t * mx + t * t * b.x,
      y: u * u * a.y + 2 * u * t * my + t * t * b.y,
      dir: b.x >= a.x ? 1 : -1,
      a,
      b,
      mx,
      my,
    };
  }

  function update(dt) {
    if (!S.shown) return;
    S.t += dt;
    // Sail.
    if (S.seg < S.pts.length - 1) {
      const a = S.pts[S.seg];
      const b = S.pts[S.seg + 1];
      const len = Math.max(1, Math.hypot(b.x - a.x, b.y - a.y) * 1.08);
      // Pace the leg to the telling: the ship takes about as long as the lines.
      const total = S.lines.reduce((s, k) => s + lineSeconds(voiceLine(k), clipsPlay()), 0);
      const legLen = S.pts.slice(1).reduce((s, p, i) => s + Math.hypot(p.x - S.pts[i].x, p.y - S.pts[i].y), 0) || 1;
      const speed = Math.max(SHIP_SPEED * 0.35, Math.min(SHIP_SPEED, legLen / Math.max(4, total * 0.85)));
      S.segT += (speed * dt) / len;
      if (S.segT >= 1) {
        S.seg++;
        S.segT = 0;
      }
      const sp = shipAt();
      if (S.wake.length === 0 || Math.hypot(sp.x - S.wake[S.wake.length - 1][0], sp.y - S.wake[S.wake.length - 1][1]) > 7) S.wake.push([sp.x, sp.y]);
    }
    // Tell.
    if (S.li < S.lines.length) {
      S.lineLeft -= dt;
      // A line audio had to speak by TTS after all holds the telling for its own length.
      // (Only while it holds: 0 means no fallback, and the 0.4 s breath must not become a floor.)
      const hold = S.said ? ttsHold(S.said, S.t - S.saidAt) : 0;
      if (hold > 0) S.lineLeft = Math.max(S.lineLeft, hold + 0.4);
      if (S.lineLeft <= 0) {
        S.li++;
        if (S.li < S.lines.length) {
          const key = S.lines[S.li];
          const L = LINES[key];
          spk.textContent = L.speaker === 'Narrator' ? '' : L.speaker;
          grk.textContent = L.greek || '';
          txt.textContent = L.text;
          cite.textContent = L.cite ? `Odyssey ${L.cite}` : '';
          const v = { ...voiceLine(key), map: true };
          ctx.events.emit('voice', v);
          S.said = v;
          S.saidAt = S.t;
          S.lineLeft = Math.max(lineSeconds(v, clipsPlay()), ttsHold(v, 0)) + 0.4;
        } else {
          // The telling is over: the empty text panel would only cover the lower map.
          root.classList.add('is-told');
        }
      }
    }
    if (!S.done && S.li >= S.lines.length && S.seg >= S.pts.length - 1) finish();
    // Camera eases toward the ship's leg.
    const sp = shipAt();
    const k = 1 - Math.exp(-1.5 * dt);
    S.cam.x += (S.camT.x * 0.6 + sp.x * 0.4 - S.cam.x) * k;
    S.cam.y += (S.camT.y * 0.6 + sp.y * 0.4 - S.cam.y) * k;
    S.cam.z += (S.camT.z - S.cam.z) * k;
    draw(sp);
  }

  function draw(sp) {
    const W = canvas.width, H = canvas.height;
    g.setTransform(1, 0, 0, 1, 0, 0);
    g.fillStyle = '#160d08';
    g.fillRect(0, 0, W, H);
    const fit = Math.min(W / 1000, H / 620);
    const z = fit * S.cam.z;
    g.setTransform(z, 0, 0, z, W / 2 - S.cam.x * z, H / 2 - S.cam.y * z);
    if (base) g.drawImage(base, 0, 0, 1000, 620);
    // The whole route sailed so far (faint), and this leg's wake (dotted).
    g.strokeStyle = 'rgba(240,220,176,0.9)';
    g.lineWidth = 1.6 / S.cam.z;
    g.setLineDash([4 / S.cam.z, 4 / S.cam.z]);
    g.beginPath();
    S.wake.forEach(([wx, wy], i) => (i ? g.lineTo(wx, wy) : g.moveTo(wx, wy)));
    if (S.wake.length) g.lineTo(sp.x, sp.y);
    g.stroke();
    g.setLineDash([]);
    // Next stop, glowing.
    const dest = S.pts[S.pts.length - 1];
    const pulse = 0.5 + 0.5 * Math.sin(S.t * 3);
    g.strokeStyle = `rgba(240,213,143,${0.5 + 0.4 * pulse})`;
    g.lineWidth = 2 / S.cam.z;
    g.beginPath();
    g.arc(dest.x, dest.y, 7 + 3 * pulse, 0, Math.PI * 2);
    g.stroke();
    // The ship, bobbing.
    const bob = Math.sin(S.t * 2.2) * 1.2;
    drawShip(sp.x, sp.y - 6 + bob, sp.dir, 0.55);
  }

  return { show, hide, update, go, skip, get shown() { return S.shown; }, get done() { return S.done; }, _S: S };
}
