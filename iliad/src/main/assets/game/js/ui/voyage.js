/**
 * The voyage map (STORY.md): between chapters, a sea chart painted like a black-figure vase:
 * terracotta clay for the sea, black figures for the lands with cream incised coastlines, a
 * meander border and rosettes. The black ship sails the leg while the passage Homer only tells is
 * told. Continue starts the next chapter; the last leg leads home, to the victory.
 *
 * Mode 'voyage' (main.js): setMode('voyage', { to }) where `to` is the 1-based chapter number,
 * or CHAPTERS.length + 1 for the end of the poem.
 */
import { CHAPTERS, LEGS, LINES, PLACES, earnedGear, heroOf } from '../game/chapters.js';
import { lineSeconds, ttsHold, voiceLine } from '../game/story.js';
import { clamp } from '../core/math.js';

// The war map of the Troad, drawn straight in map units (x 0..1000 west→east, y 0..620 north→south):
// the Thracian Chersonese at the top left, the Hellespont running down to the Aegean, and the land
// of Troy filling the right, with the Scamander and the Simoeis coming down from Ida.
const LANDS = [
  // The Chersonese (Gallipoli), across the Hellespont, closed along the top and left edges.
  [[0, 0], [372, 0], [356, 40], [330, 82], [300, 120], [262, 150], [214, 170], [150, 182], [80, 196], [0, 206]],
  // The Troad: the Asian shore of the Hellespont, Cape Sigeum, the Aegean coast south to Lectum.
  [[520, 0], [500, 46], [486, 92], [470, 140], [446, 182], [420, 204], [404, 226], [400, 260], [378, 300], [360, 352], [338, 404], [318, 452], [300, 500], [282, 552], [270, 604], [270, 620], [1000, 620], [1000, 0]],
];
/** Small islands as blobs in map units: Tenedos off the coast, Imbros beyond the Chersonese. */
const ISLES = [[150, 520, 36], [70, 286, 26]];
/** Rivers in map units (cream lines on the black land). */
const RIVERS = [
  // Scamander from Ida down past Troy to the sea by the ships
  [[900, 560], [840, 520], [780, 500], [720, 470], [676, 430], [640, 398], [600, 368], [560, 342], [520, 300], [480, 262], [452, 226]],
  // Simoeis joining it below the city
  [[960, 330], [880, 340], [800, 350], [720, 362], [660, 372], [612, 372]],
];

/** Label placement per place: [dx, dy, align] from its dot. */
const LABEL_AT = {
  ships: [-10, -4, 'right'],
  troy: [10, 4, 'left'],
  scamander: [-10, 4, 'right'],
  plain: [0, -12, 'center'],
  thracians: [10, -3, 'left'],
  tenedos: [0, 52, 'center'],
  ida: [-10, 4, 'right'],
  hellespont: [0, 0, 'center'],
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
      <button type="button" class="vy-btn" data-act="go" hidden>Onward</button>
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
        ctx.events.emit('victory', { day: CHAPTERS.length, wave: 0, kills: T.kills, score: T.score, title: 'Troy' });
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
    root.classList.add('is-told'); // no empty text panel before the first line
    S.t = 0;
    S.done = false;
    S.wake.length = 0;
    btnGo.hidden = true;
    btnSkip.hidden = false;
    const ch = S.to <= CHAPTERS.length ? CHAPTERS[S.to - 1] : null;
    topK.textContent = ch ? `${ch.book} · Next: ${ch.title}` : 'The end of the poem';
    topT.textContent = S.leg.title;
    btnGo.textContent = ch ? `Onward · ${ch.title}` : 'The end';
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

  /** The gear the next chapter's hero carries (chapters.js earnedGear, as story.js gives it), at the top left. */
  function renderGear() {
    const next = CHAPTERS[Math.min(S.to, CHAPTERS.length) - 1];
    const got = earnedGear(S.to - 1, heroOf(next)).map((r) => r.name);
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
    const isleBlob = (cx, cy, r) => {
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
    // The rivers, incised in cream.
    x.strokeStyle = 'rgba(240,220,176,0.8)';
    x.lineWidth = 2.2;
    x.lineCap = 'round';
    for (const r of RIVERS) {
      x.beginPath();
      r.forEach(([px, py], i) => (i ? x.lineTo(px, py) : x.moveTo(px, py)));
      x.stroke();
    }
    // Troy's walls: a ring of towers on its hill.
    {
      const t = PLACES.troy;
      x.strokeStyle = CREAM;
      x.lineWidth = 1.6;
      x.beginPath();
      x.ellipse(t.x, t.y, 22, 15, 0, 0, Math.PI * 2);
      x.stroke();
      for (let k = 0; k < 10; k++) {
        const a = (k / 10) * Math.PI * 2;
        x.fillStyle = CREAM;
        x.fillRect(t.x + Math.cos(a) * 22 - 2, t.y + Math.sin(a) * 15 - 2, 4, 4);
      }
    }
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
    for (const [rx, ry] of [[150, 300], [240, 420], [70, 420], [210, 580], [60, 560]]) rosette(rx, ry, 11);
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
      if (k === 'hellespont') {
        x.save();
        x.translate(p.x + 70, p.y);
        x.rotate(1.2);
        x.font = 'italic 12px "Palatino Linotype", Palatino, Georgia, serif';
        x.fillStyle = 'rgba(27,16,10,0.6)';
        x.fillText('ΕΛΛΗΣΠΟΝΤΟΣ', 0, 0);
        x.restore();
        continue;
      }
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
    x.fillText('ΑΙΓΑΙΟΝ ΠΕΛΑΓΟΣ', 150, 360);
    x.fillText('the wine-dark sea', 170, 470);
    return c;
  }

  /** The marker: a round shield with a Gorgon's face, a spear behind it. */
  function drawShip(x, y, dir, scale) {
    g.save();
    g.translate(x, y - 10 * scale);
    g.scale(scale * (dir < 0 ? -1 : 1), scale);
    g.strokeStyle = BLACK;
    g.lineWidth = 2.2;
    g.beginPath();
    g.moveTo(-18, 16);
    g.lineTo(20, -22);
    g.stroke();
    g.fillStyle = BLACK;
    g.beginPath();
    g.moveTo(20, -22);
    g.lineTo(15, -14);
    g.lineTo(24, -18);
    g.closePath();
    g.fill();
    g.beginPath();
    g.arc(0, 0, 13, 0, Math.PI * 2);
    g.fill();
    g.strokeStyle = CREAM;
    g.lineWidth = 1.4;
    g.beginPath();
    g.arc(0, 0, 10.5, 0, Math.PI * 2);
    g.stroke();
    g.fillStyle = CREAM;
    g.beginPath();
    g.arc(-3, -2, 1.4, 0, Math.PI * 2);
    g.arc(3, -2, 1.4, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.arc(0, 3, 3.2, 0.15 * Math.PI, 0.85 * Math.PI);
    g.stroke();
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
          cite.textContent = L.cite ? `Iliad ${L.cite}` : '';
          root.classList.remove('is-told');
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
