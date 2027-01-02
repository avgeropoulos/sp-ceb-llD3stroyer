/**
 * Character atlases and shared materials.
 *
 * Every character uses at most two materials: group 0 (non-metal: skin, cloth, leather,
 * wood, wicker) maps a canvas atlas of tiles, group 1 (metal: bronze, iron, gold, silver,
 * scale, shield faces) maps a metal atlas plus a roughness/metalness atlas. Tiles are drawn
 * from ctx.textures.get(name) when it returns a texture, otherwise painted here. Materials
 * are shared by every kind; setBloodied picks one of four pre-built variants that share a
 * single program (only a uniform differs), so bleeding never compiles a shader.
 */
import * as THREE from 'three';
import { BONES } from './rig.js';
import { LOOK } from '../look.js';

/** Non-metal tiles, 4 columns × 8 rows. */
export const CLOTH_TILES = [
  'skinG', 'skinG2', 'skinP', 'skinP2',
  'faceG', 'faceA', 'faceS', 'hair', // faceA: Achilles, young and fierce (the slot of the Persians' face, which no one here wears)
  'linen', 'crimson', 'leather', 'leatherDark',
  'wood', 'woodDark', 'wicker', 'felt',
  'robeA', 'robeB', 'robeC', 'leopard', // leopard: the skin Paris wears (Il. 3.17)
  'tunicRed', 'tunicBlue', 'tunicOchre', 'faceH',
  'trouserDiamond', 'trouserStripe', 'turban', 'feltDark',
  'straw', 'dogskin', 'wool', 'horsehair',
  // the Odyssey: the Cyclops' one-eyed face, a giant's weathered skin, a fleece, the grey of the dead
  'faceC', 'skinC', 'fleece', 'ash',
  // faces: a beardless youth, a woman, an old man, a weathered man of middle years (Odysseus);
  // a woman's skin, white hair
  'faceY', 'faceF', 'faceO', 'faceW',
  'skinF', 'hairWhite', 'linenPlain', 'linenPurple',
  // a faded red wool cloak, Laertes' patched tunic, the boar's-tusk helmet, Circe's silvery robe
  'woolRed', 'patched', 'boarTusk', 'peplosW',
  // Athena's peplos and aegis, a garland of flowers, a beggar's rags
  'peplosA', 'aegis', 'flowers', 'rags',
  // the Iliad, Late Bronze Age: dappled ox-hide shields (white and black, red and white), a
  // Mycenaean kilt with woven borders, the fair hair of Achilles (Il. 1.197)
  'oxhide', 'oxhideRed', 'mycKilt', 'hairFair',
];
/** Metal tiles, 4 × 4. */
export const METAL_TILES = [
  'bronze', 'bronzeDark', 'iron', 'gold',
  'silver', 'scaleBronze', 'scaleIron', 'ironDark',
  'blazonFly', 'blazonGorgon', 'blazonLion', 'blazonBoar',
  'blazonClub', 'blazonScorpion', 'greave', 'helmet',
  // Homeric shield devices (Mycenaean octopus, dolphin, bird, spiral)
  'blazonOctopus', 'blazonDolphin', 'blazonBird', 'blazonSpiral',
  // the Iliad: the Shield of Achilles (Il. 18.478-608), the plates of a Dendra panoply,
  // Trojan scale of gilded bronze, bright new bronze
  'achillesShield', 'dendra', 'scaleGold', 'bronzeBright',
];
export const BLAZONS = ['blazonFly', 'blazonGorgon', 'blazonLion', 'blazonBoar', 'blazonClub', 'blazonScorpion'];
/** Bronze Age devices for Odysseus' companions and the Ithacans. */
export const HOMERIC_BLAZONS = ['blazonOctopus', 'blazonDolphin', 'blazonBird', 'blazonSpiral', 'blazonBoar', 'blazonGorgon', 'blazonLion'];

/** Head UV metrics shared by the head geometry and the face painter (head-local metres). */
export const FACE = {
  yBot: -0.082, yTop: 0.168,
  eyeY: 0.040, eyeT: 0.34, browY: 0.064, mouthY: -0.036, noseY: 0.0, earT: 1.5,
};
export const faceV = (y) => (y - FACE.yBot) / (FACE.yTop - FACE.yBot);
/** Around the head: u = 0.5 at the front, widened there so the face gets most of the tile. */
export const faceU = (t) => 0.5 + 0.5 * Math.sign(t) * Math.pow(Math.min(1, Math.abs(t) / Math.PI), 0.6);

const COLS_C = 4, ROWS_C = 14, COLS_M = 4, ROWS_M = 6;

/** UV rects [u0, v0, u1, v1] for a grid atlas with gutters. */
function rectsFor(names, cols, rows, T, gutter) {
  const W = cols * T, H = rows * T;
  const out = {};
  names.forEach((name, i) => {
    const c = i % cols, r = Math.floor(i / cols);
    const x0 = c * T, y0 = r * T;
    out[name] = [(x0 + gutter) / W, 1 - (y0 + T - gutter) / H, (x0 + T - gutter) / W, 1 - (y0 + gutter) / H];
  });
  return out;
}

/** Tile rects without needing any canvas (geometry can be built before textures exist). */
export function atlasRects(quality) {
  const T = quality === 'low' ? 128 : 256;
  const g = T >= 256 ? 4 : 2;
  return { cloth: rectsFor(CLOTH_TILES, COLS_C, ROWS_C, T, g), metal: rectsFor(METAL_TILES, COLS_M, ROWS_M, T, g), T, g };
}

// ---------------------------------------------------------------------------------------
// Small tileable value noise for the fallback painters.

function hash2(x, y, seed) {
  let h = (x * 374761393 + y * 668265263 + seed * 2246822519) | 0;
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

/** Tileable fbm in [0,1]: P×P samples, base period `cells`, `oct` octaves. */
function fbmTile(P, cells, oct, seed, gain = 0.5) {
  const out = new Float32Array(P * P);
  let amp = 1, norm = 0;
  for (let o = 0; o < oct; o++) {
    const C = cells << o;
    for (let y = 0; y < P; y++) {
      const fy = (y / P) * C;
      const iy = Math.floor(fy), ty = fy - iy;
      const sy = ty * ty * (3 - 2 * ty);
      const y0 = iy % C, y1 = (iy + 1) % C;
      for (let x = 0; x < P; x++) {
        const fx = (x / P) * C;
        const ix = Math.floor(fx), tx = fx - ix;
        const sx = tx * tx * (3 - 2 * tx);
        const x0 = ix % C, x1 = (ix + 1) % C;
        const a = hash2(x0, y0, seed + o), b = hash2(x1, y0, seed + o);
        const c = hash2(x0, y1, seed + o), d = hash2(x1, y1, seed + o);
        out[y * P + x] += amp * (a + (b - a) * sx + (c - a + (d - c - b + a) * sx) * sy);
      }
    }
    norm += amp;
    amp *= gain;
  }
  for (let i = 0; i < out.length; i++) out[i] /= norm;
  return out;
}

function makeCanvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

const hex = (c) => [(c >> 16) & 255, (c >> 8) & 255, c & 255];

/** Fills a P×P canvas with base colour modulated by noise (amp per channel). */
function noiseFill(cv, base, amp, cells, oct, seed, extra) {
  const P = cv.width;
  const g = cv.getContext('2d');
  const img = g.createImageData(P, P);
  const n = fbmTile(P, cells, oct, seed);
  const f = extra ? fbmTile(P, cells * 8, 2, seed + 77) : null;
  const [r0, g0, b0] = hex(base);
  for (let i = 0; i < P * P; i++) {
    let k = (n[i] - 0.5) * 2;
    if (f) k = k * 0.7 + (f[i] - 0.5) * 0.6;
    img.data[i * 4] = Math.max(0, Math.min(255, r0 + k * amp[0]));
    img.data[i * 4 + 1] = Math.max(0, Math.min(255, g0 + k * amp[1]));
    img.data[i * 4 + 2] = Math.max(0, Math.min(255, b0 + k * amp[2]));
    img.data[i * 4 + 3] = 255;
  }
  g.putImageData(img, 0, 0);
  return g;
}

function rng(seed) {
  let s = seed >>> 0 || 1;
  return () => {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = s;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Draws an external texture image into a P×P canvas; returns false if it can't. */
function drawExternal(g, tex, P, reps = 1) {
  const img = tex && tex.image;
  if (!img) return false;
  try {
    if (!(img.width >= 8 && img.height >= 8)) return false;
    if (img.data && !(img instanceof HTMLCanvasElement)) {
      const src = makeCanvas(img.width, img.height);
      const d = src.getContext('2d').createImageData(img.width, img.height);
      if (img.data.length !== d.data.length) return false;
      d.data.set(img.data);
      src.getContext('2d').putImageData(d, 0, 0);
      return drawExternal(g, { image: src }, P, reps);
    }
    if (!(img.width >= 8 && img.height >= 8)) return false;
    const s = P / reps;
    for (let y = 0; y < reps; y++) for (let x = 0; x < reps; x++) g.drawImage(img, x * s, y * s, s, s);
    return true;
  } catch (err) {
    return false;
  }
}

function tint(g, P, color, op = 'multiply', alpha = 1) {
  g.save();
  g.globalCompositeOperation = op;
  g.globalAlpha = alpha;
  g.fillStyle = color;
  g.fillRect(0, 0, P, P);
  g.restore();
}

// ---------------------------------------------------------------------------------------
// Fallback painters (and decorators applied over shared textures). Each paints P×P, tileable.

const SKIN = { skinG: 0xb07a55, skinG2: 0x9c6744, skinP: 0xa47452, skinP2: 0x8d5f3f };

function paintSkin(g, P, base, seed) {
  noiseFill(g.canvas, base, [16, 12, 10], 4, 4, seed, true);
}

function paintCloth(g, P, base, seed, weave = 1) {
  noiseFill(g.canvas, base, [18, 16, 14], 3, 3, seed);
  // weave: fine crossing threads
  g.save();
  g.globalAlpha = 0.09 * weave;
  g.fillStyle = '#000';
  const step = Math.max(2, Math.round(P / 96));
  for (let y = 0; y < P; y += step * 2) g.fillRect(0, y, P, step * 0.6);
  g.globalAlpha = 0.06 * weave;
  for (let x = 0; x < P; x += step * 2) g.fillRect(x, 0, step * 0.6, P);
  g.restore();
  // soft vertical folds
  const r = rng(seed + 3);
  g.save();
  for (let i = 0; i < 7; i++) {
    const x = r() * P, w = (0.04 + r() * 0.08) * P;
    const grad = g.createLinearGradient(x - w, 0, x + w, 0);
    grad.addColorStop(0, 'rgba(0,0,0,0)');
    grad.addColorStop(0.5, `rgba(0,0,0,${0.08 + r() * 0.08})`);
    grad.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = grad;
    for (const dx of [-P, 0, P]) {
      g.save();
      g.translate(dx, 0);
      g.fillRect(x - w, 0, w * 2, P);
      g.restore();
    }
  }
  g.restore();
}

function paintLeather(g, P, base, seed) {
  noiseFill(g.canvas, base, [26, 18, 12], 6, 4, seed, true);
  const r = rng(seed);
  g.save();
  g.strokeStyle = 'rgba(30,15,5,0.25)';
  g.lineWidth = Math.max(1, P / 200);
  for (let i = 0; i < 14; i++) {
    const x = r() * P, y = r() * P;
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + (r() - 0.5) * P * 0.2, y + (r() - 0.5) * P * 0.1);
    g.stroke();
  }
  g.restore();
}

function paintWood(g, P, base, seed) {
  const img = g.createImageData(P, P);
  const n = fbmTile(P, 2, 3, seed);
  const [r0, g0, b0] = hex(base);
  for (let y = 0; y < P; y++) {
    for (let x = 0; x < P; x++) {
      const i = y * P + x;
      // grain runs along v (vertical), so shafts mapped with v along their length show it
      const k = Math.sin((x / P) * Math.PI * 2 * 9 + n[i] * 9) * 0.5 + (n[i] - 0.5);
      img.data[i * 4] = r0 + k * 22;
      img.data[i * 4 + 1] = g0 + k * 16;
      img.data[i * 4 + 2] = b0 + k * 10;
      img.data[i * 4 + 3] = 255;
    }
  }
  g.putImageData(img, 0, 0);
}

function paintWicker(g, P, base, seed) {
  noiseFill(g.canvas, base, [14, 12, 8], 4, 2, seed);
  const rows = 16, cols = 8;
  const rh = P / rows, cw = P / cols;
  g.save();
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      const x = c * cw + ((r % 2) * cw) / 2, y = r * rh;
      for (const dx of [0, -P]) {
        const grad = g.createLinearGradient(0, y, 0, y + rh);
        grad.addColorStop(0, 'rgba(255,240,200,0.20)');
        grad.addColorStop(0.5, 'rgba(255,240,200,0.05)');
        grad.addColorStop(1, 'rgba(30,18,6,0.5)');
        g.fillStyle = grad;
        g.beginPath();
        g.ellipse(x + dx + cw / 2, y + rh / 2, cw * 0.48, rh * 0.42, 0, 0, Math.PI * 2);
        g.fill();
      }
    }
  }
  // vertical stakes between the weave
  g.fillStyle = 'rgba(30,20,8,0.35)';
  for (let c = 0; c < cols; c++) g.fillRect(c * cw - 1, 0, 2, P);
  g.restore();
}

/**
 * Wear on a wicker shield face (over the shared texture or the painted fallback): weathered,
 * dirty patches, then a dark rawhide binding lashed round the rim. The tile maps the whole
 * face (gerron, spara), so its border is the shield's edge.
 */
function paintWickerWear(g, P, seed) {
  const r = rng(seed);
  g.save();
  for (let i = 0; i < 9; i++) {
    const x = r() * P, y = r() * P, rad = P * (0.08 + r() * 0.16);
    const grad = g.createRadialGradient(x, y, 0, x, y, rad);
    grad.addColorStop(0, `rgba(28,17,6,${(0.18 + r() * 0.16).toFixed(2)})`);
    grad.addColorStop(1, 'rgba(28,17,6,0)');
    g.fillStyle = grad;
    for (const dx of [-P, 0, P]) for (const dy of [-P, 0, P]) g.fillRect(x + dx - rad, y + dy - rad, rad * 2, rad * 2);
  }
  // rawhide binding: a dark band round the rim, a shadow inside it and the lashing across it
  const b = Math.max(2, Math.round(P * 0.04));
  g.fillStyle = 'rgba(20,12,5,0.35)';
  g.fillRect(b, b, P - 2 * b, Math.ceil(b * 0.5));
  g.fillRect(b, P - b - Math.ceil(b * 0.5), P - 2 * b, Math.ceil(b * 0.5));
  g.fillRect(b, b, Math.ceil(b * 0.5), P - 2 * b);
  g.fillRect(P - b - Math.ceil(b * 0.5), b, Math.ceil(b * 0.5), P - 2 * b);
  g.fillStyle = 'rgb(66,44,26)';
  g.fillRect(0, 0, P, b);
  g.fillRect(0, P - b, P, b);
  g.fillRect(0, 0, b, P);
  g.fillRect(P - b, 0, b, P);
  g.strokeStyle = 'rgba(120,92,60,0.55)';
  g.lineWidth = Math.max(1, b * 0.22);
  const n = 22;
  g.beginPath();
  for (let i = 0; i < n; i++) {
    const t = ((i + 0.5) / n) * P;
    g.moveTo(t - b * 0.35, 0);
    g.lineTo(t + b * 0.35, b);
    g.moveTo(t - b * 0.35, P - b);
    g.lineTo(t + b * 0.35, P);
    g.moveTo(0, t - b * 0.35);
    g.lineTo(b, t + b * 0.35);
    g.moveTo(P - b, t - b * 0.35);
    g.lineTo(P, t + b * 0.35);
  }
  g.stroke();
  g.restore();
}

function paintPattern(g, P, kind, seed) {
  if (kind === 'robeA') {
    // saffron robe with rosettes
    paintCloth(g, P, 0x9c6a2a, seed);
    g.save();
    const n = 4;
    for (let y = 0; y < n; y++) {
      for (let x = 0; x < n; x++) {
        const cx = ((x + (y % 2) * 0.5) / n) * P, cy = ((y + 0.5) / n) * P;
        for (const dx of [0, -P, P]) {
          g.fillStyle = 'rgba(235,225,190,0.85)';
          for (let k = 0; k < 8; k++) {
            const a = (k / 8) * Math.PI * 2;
            g.beginPath();
            g.ellipse(cx + dx + Math.cos(a) * P * 0.035, cy + Math.sin(a) * P * 0.035, P * 0.022, P * 0.012, a, 0, Math.PI * 2);
            g.fill();
          }
          g.fillStyle = 'rgba(120,30,20,0.9)';
          g.beginPath();
          g.arc(cx + dx, cy, P * 0.016, 0, Math.PI * 2);
          g.fill();
        }
      }
    }
    g.restore();
  } else if (kind === 'robeB') {
    // dark purple robe with stepped merlon bands
    paintCloth(g, P, 0x4a2c46, seed);
    g.save();
    for (const by of [0.12, 0.62]) {
      g.fillStyle = 'rgba(205,170,90,0.9)';
      g.fillRect(0, by * P, P, P * 0.05);
      const m = 8;
      for (let i = 0; i < m; i++) {
        const x = (i / m) * P, w = P / m;
        g.fillRect(x + w * 0.2, by * P - P * 0.04, w * 0.6, P * 0.04);
        g.fillRect(x + w * 0.35, by * P - P * 0.07, w * 0.3, P * 0.03);
      }
    }
    g.restore();
  } else if (kind === 'robeC') {
    // striped robe
    paintCloth(g, P, 0x6b7a8c, seed);
    g.save();
    const n = 8;
    for (let i = 0; i < n; i++) {
      g.fillStyle = i % 2 ? 'rgba(160,40,30,0.55)' : 'rgba(225,210,170,0.45)';
      g.fillRect((i / n) * P, 0, P / n / 3, P);
    }
    g.restore();
  } else if (kind === 'trouserDiamond') {
    paintCloth(g, P, 0x6a3b2a, seed);
    g.save();
    g.strokeStyle = 'rgba(220,190,120,0.55)';
    g.lineWidth = Math.max(1, P / 90);
    const n = 6;
    for (let i = -n; i <= n * 2; i++) {
      g.beginPath();
      g.moveTo((i / n) * P, 0);
      g.lineTo((i / n) * P + P, P);
      g.stroke();
      g.beginPath();
      g.moveTo((i / n) * P, 0);
      g.lineTo((i / n) * P - P, P);
      g.stroke();
    }
    g.restore();
  } else if (kind === 'trouserStripe') {
    paintCloth(g, P, 0x2f3c55, seed);
    g.save();
    const n = 6;
    for (let i = 0; i < n; i++) {
      g.fillStyle = 'rgba(200,170,90,0.45)';
      g.fillRect((i / n) * P, 0, P / n / 4, P);
    }
    g.restore();
  } else if (kind === 'quilted') {
    // quilted linen: puffed panels between stitched seams (vertical and horizontal)
    paintCloth(g, P, 0xb09c74, seed, 0.6);
    g.save();
    const nx = 6, ny = 8, cw = P / nx, ch = P / ny;
    for (let y = 0; y < ny; y++) {
      for (let x = 0; x < nx; x++) {
        const cx = (x + 0.5) * cw, cy = (y + 0.5) * ch;
        const grad = g.createRadialGradient(cx - cw * 0.12, cy - ch * 0.15, 0, cx, cy, Math.max(cw, ch) * 0.62);
        grad.addColorStop(0, 'rgba(255,250,230,0.22)');
        grad.addColorStop(0.6, 'rgba(255,250,230,0.0)');
        grad.addColorStop(1, 'rgba(70,50,30,0.32)');
        g.fillStyle = grad;
        g.fillRect(x * cw, y * ch, cw, ch);
      }
    }
    g.strokeStyle = 'rgba(70,50,30,0.55)';
    g.lineWidth = Math.max(1, P / 200);
    g.setLineDash([Math.max(2, P / 90), Math.max(1, P / 160)]);
    for (let i = 0; i <= nx; i++) {
      g.beginPath();
      g.moveTo(i * cw, 0);
      g.lineTo(i * cw, P);
      g.stroke();
    }
    for (let i = 0; i <= ny; i++) {
      g.beginPath();
      g.moveTo(0, i * ch);
      g.lineTo(P, i * ch);
      g.stroke();
    }
    g.restore();
  } else if (kind === 'turban') {
    paintCloth(g, P, 0xd8ccb0, seed, 0.6);
    g.save();
    g.strokeStyle = 'rgba(90,60,40,0.35)';
    g.lineWidth = Math.max(1, P / 64);
    for (let i = -8; i < 16; i++) {
      g.beginPath();
      g.moveTo((i / 8) * P, 0);
      g.lineTo((i / 8) * P + P * 0.5, P);
      g.stroke();
    }
    g.restore();
  }
}

function paintHair(g, P, base, seed) {
  noiseFill(g.canvas, base, [12, 9, 7], 8, 3, seed, true);
  const r = rng(seed);
  g.save();
  // dense small curls: dark troughs and faint lit crests
  const n = Math.round((P * P) / 90);
  for (let i = 0; i < n; i++) {
    const x = r() * P, y = r() * P, rad = P * (0.004 + r() * 0.006);
    const dark = r() < 0.6;
    g.strokeStyle = dark ? `rgba(0,0,0,${0.25 + r() * 0.25})` : `rgba(255,225,190,${0.05 + r() * 0.08})`;
    g.lineWidth = Math.max(1, P / 300) * (dark ? 1.4 : 1);
    const a = r() * 6.28;
    g.beginPath();
    g.arc(x, y, rad, a, a + 2.2 + r() * 1.5);
    g.stroke();
  }
  g.restore();
}

/**
 * Hair as locks: strands running down the tile (the way every hair part maps it: caps, beards and
 * the locks on the back all run v along the fall), gathered into wavy locks with a dark parting
 * between them and a lit band across, so a head of hair shows its fall from across a field.
 */
function paintLocks(g, P, base, seed) {
  noiseFill(g.canvas, base, [14, 11, 8], 6, 3, seed, true);
  const r = rng(seed);
  const light = ((base >> 16) & 255) > 150;
  g.save();
  // the locks: a dark gap down each side, wavering; they tile across u
  const locks = 9;
  for (let i = 0; i < locks; i++) {
    const x0 = ((i + 0.5) / locks) * P, amp = P * (0.012 + r() * 0.012), ph = r() * 6.28, w = P / locks;
    for (const [dx, col, lw] of [[-0.5, light ? 'rgba(70,60,48,0.42)' : 'rgba(0,0,0,0.55)', 0.22], [0.0, light ? 'rgba(255,255,250,0.2)' : 'rgba(255,214,160,0.13)', 0.42]]) {
      g.strokeStyle = col;
      g.lineWidth = w * lw;
      g.beginPath();
      for (let k = 0; k <= 16; k++) {
        const y = (k / 16) * P, x = x0 + dx * w + Math.sin((k / 16) * 6.28 * 2 + ph) * amp;
        if (k) g.lineTo(x, y);
        else g.moveTo(x, y);
      }
      g.stroke();
    }
  }
  // strands: fine dark and lit hairs along the fall (two waves each: the tile repeats in v)
  const n = Math.round(P * 1.6);
  for (let i = 0; i < n; i++) {
    const x0 = r() * P, ph = r() * 6.28, amp = P * (0.006 + r() * 0.014), y0 = r() * P, len = P * (0.25 + r() * 0.5);
    const dark = r() < 0.55;
    g.strokeStyle = dark ? (light ? `rgba(84,72,58,${0.16 + r() * 0.2})` : `rgba(0,0,0,${0.22 + r() * 0.26})`) : light ? `rgba(255,255,255,${0.12 + r() * 0.16})` : `rgba(255,206,150,${0.07 + r() * 0.12})`;
    g.lineWidth = Math.max(1, P / 250) * (0.7 + r() * 0.8);
    for (const oy of [0, -P]) {
      g.beginPath();
      for (let k = 0; k <= 6; k++) {
        const y = y0 + oy + (k / 6) * len, x = x0 + Math.sin((y / P) * 6.28 * 2 + ph) * amp;
        if (k) g.lineTo(x, y);
        else g.moveTo(x, y);
      }
      g.stroke();
    }
  }
  // the sheen: one soft lit band across the fall
  const gr = g.createLinearGradient(0, 0, 0, P);
  const hi = light ? '255,255,255' : '255,214,160';
  gr.addColorStop(0, `rgba(${hi},0)`);
  gr.addColorStop(0.3, `rgba(${hi},${light ? 0.12 : 0.1})`);
  gr.addColorStop(0.45, `rgba(${hi},0)`);
  gr.addColorStop(1, `rgba(${hi},0)`);
  g.fillStyle = gr;
  g.fillRect(0, 0, P, P);
  g.restore();
}

/**
 * The Cyclops' single eye (Odyssey 9.383: "the eye in the middle of his forehead"): one great
 * almond eye where the bridge of the nose would be, a deep socket round it and one heavy brow.
 */
function paintCyclopsEye(g, P, X, Y, PY, blob, path, r, hair, rgba) {
  const TAU = Math.PI * 2;
  const y = FACE.eyeY + 0.006;
  blob(0, y + 0.002, 0.42, 0.03, [70, 30, 22], 0.6);
  blob(0, y + 0.02, 0.5, 0.012, [255, 220, 190], 0.1);
  const top = [], bot = [];
  for (let i = 0; i <= 14; i++) {
    const f = i / 14, t = -0.3 + 0.6 * f, sh = Math.sin(f * Math.PI);
    top.push([t, y + 0.0105 * Math.pow(sh, 0.7)]);
    bot.push([t, y - 0.0075 * Math.pow(sh, 0.9)]);
  }
  const outline = top.concat(bot.slice().reverse());
  path(outline, true);
  g.fillStyle = '#d8ccb0';
  g.fill();
  g.save();
  path(outline, true);
  g.clip();
  const irx = Math.abs(X(0.12) - X(0)), iry = 0.0115 * PY;
  g.fillStyle = '#5a3a18';
  g.beginPath();
  g.ellipse(X(0), Y(y + 0.0008), irx, iry, 0, 0, TAU);
  g.fill();
  g.fillStyle = '#0b0705';
  g.beginPath();
  g.ellipse(X(0), Y(y + 0.0008), irx * 0.42, iry * 0.42, 0, 0, TAU);
  g.fill();
  g.fillStyle = 'rgba(255,250,240,0.55)';
  g.beginPath();
  g.arc(X(0) - irx * 0.3, Y(y + 0.004), Math.max(0.8, iry * 0.22), 0, TAU);
  g.fill();
  path(top);
  g.strokeStyle = 'rgba(30,14,8,0.45)';
  g.lineWidth = 0.01 * PY;
  g.stroke();
  g.restore();
  path(top);
  g.strokeStyle = 'rgba(30,14,8,0.95)';
  g.lineWidth = Math.max(1, 0.0028 * PY);
  g.stroke();
  path(bot);
  g.strokeStyle = 'rgba(70,34,22,0.6)';
  g.lineWidth = Math.max(1, 0.0018 * PY);
  g.stroke();
  // one shaggy brow across the forehead
  for (let i = 0; i < 90; i++) {
    const f = i / 89, t = -0.42 + 0.84 * f + (r() - 0.5) * 0.02;
    const yb = y + 0.022 + 0.006 * Math.sin(f * Math.PI) + (r() - 0.5) * 0.003;
    g.strokeStyle = rgba(hair, 0.6 + r() * 0.35);
    g.lineWidth = Math.max(1, 0.0016 * PY * (0.8 + r() * 0.6));
    g.beginPath();
    g.moveTo(X(t), Y(yb - 0.004));
    g.lineTo(X(t + (t < 0 ? -1 : 1) * 0.04), Y(yb + 0.005));
    g.stroke();
  }
}

/**
 * Painted face over a skin tile, in the head's mapping (u = faceU(θ), v = faceV(y)): form
 * shading, almond eyes with lids, bushy brows, nose and mouth, hairline, beard and moustache.
 */
/**
 * What each face tile is: hair colour (scalp, brows, painted beard), and the marks of age and
 * temper. At a fighting distance a head is twenty pixels tall, so a face is built from masses that
 * survive that: a dark brow over a shaded socket, an eye that is mostly iris, the shadow beside
 * and under the nose, a mouth, a beard with a lit chin. Fine lines are for the close view only.
 */
const FACE_LOOKS = {
  faceG: { hair: [52, 35, 22] },
  // Achilles: young, beardless, fair (Il. 1.197), the brows drawn down
  faceA: { hair: [138, 100, 54], brow: [88, 58, 30], beardless: true, fierce: 1, jaw: 1 },
  faceS: { hair: [58, 42, 28], persian: true },
  faceH: { hair: [44, 30, 20], helmet: true },
  faceC: { hair: [40, 28, 18], cyclops: true },
  faceY: { hair: [52, 35, 22], beardless: true, young: true },
  faceF: { hair: [30, 19, 12], beardless: true, female: true },
  faceO: { hair: [186, 180, 170], old: 1 },
  // Odysseus: a man of middle years, weathered, grey coming into a dark beard
  faceW: { hair: [64, 42, 27], old: 0.55, grey: 0.3 },
};

function paintFace(g, P, kind) {
  const TAU = Math.PI * 2;
  const L = FACE_LOOKS[kind] || FACE_LOOKS.faceG;
  const X = (t) => faceU(t) * P;
  const Y = (y) => (1 - faceV(y)) * P;
  const PY = P / (FACE.yTop - FACE.yBot);
  const helmet = !!L.helmet, cyclops = !!L.cyclops, persian = !!L.persian;
  const young = !!L.young, female = !!L.female;
  const old = L.old || 0;
  const beardless = !!L.beardless;
  const hair = L.hair;
  const browC = L.brow || (old >= 1 ? [150, 144, 134] : hair);
  const rgba = (c, a) => `rgba(${c[0]},${c[1]},${c[2]},${a})`;
  const r = rng(kind.length * 977 + kind.charCodeAt(4) * 31 + 3);
  const path = (pts, close) => {
    g.beginPath();
    pts.forEach(([t, y], i) => (i ? g.lineTo(X(t), Y(y)) : g.moveTo(X(t), Y(y))));
    if (close) g.closePath();
  };
  const blob = (t, y, rt, ry, col, a) => {
    const cx = X(t), cy = Y(y);
    const rx = Math.max(1, (Math.abs(X(t + rt) - cx) + Math.abs(X(t - rt) - cx)) / 2), rr = Math.max(1, ry * PY);
    g.save();
    g.translate(cx, cy);
    g.scale(rx / rr, 1);
    const gr = g.createRadialGradient(0, 0, 0, 0, 0, rr);
    gr.addColorStop(0, rgba(col, a));
    gr.addColorStop(1, rgba(col, 0));
    g.fillStyle = gr;
    g.fillRect(-rr, -rr, rr * 2, rr * 2);
    g.restore();
  };
  if (helmet) tint(g, P, 'rgb(84,68,60)');
  g.save();
  // form: lit forehead, cheekbones and nose bridge; shaded sockets, temples, cheek hollows and jaw
  blob(0, 0.09, 0.55, 0.035, [255, 226, 196], 0.13);
  blob(0, 0.026, 0.07, 0.03, [255, 230, 202], 0.2);
  for (const s of cyclops ? [] : [-1, 1]) {
    blob(s * 0.36, 0.048, 0.3, 0.026, [52, 24, 18], 0.7);
    blob(s * 0.52, 0.006, 0.22, 0.016, [255, 218, 188], 0.16);
    blob(s * 0.95, 0.015, 0.45, 0.07, [84, 42, 30], 0.36);
    blob(s * 0.62, -0.032, 0.26, 0.032, [80, 38, 26], 0.36 + 0.12 * (L.jaw || 0));
    // the blood in the cheek
    if (!helmet && !female) blob(s * 0.5, -0.008, 0.2, 0.018, [196, 84, 62], 0.13);
  }
  if (!helmet && !cyclops) blob(0, 0.0, 0.09, 0.012, [196, 84, 62], 0.1);
  if (female) for (const s of [-1, 1]) blob(s * 0.55, -0.006, 0.2, 0.02, [205, 96, 84], 0.2);
  if (old) {
    // age: a furrowed brow, crow's feet, the folds from nose to mouth, sunken cheeks
    g.strokeStyle = `rgba(70,34,22,${0.34 * Math.min(1, old + 0.25)})`;
    g.lineWidth = Math.max(1, 0.0016 * PY);
    for (const y of old >= 1 ? [0.078, 0.088, 0.098] : [0.08, 0.092]) path([[-0.4, y - 0.002], [-0.15, y + 0.001], [0, y], [0.15, y + 0.001], [0.4, y - 0.002]]), g.stroke();
    for (const s of [-1, 1]) {
      for (const k of [-1, 0, 1]) path([[s * 0.56, FACE.eyeY + k * 0.002], [s * 0.68, FACE.eyeY + k * 0.008]]), g.stroke();
      path([[s * 0.2, 0.0], [s * 0.3, -0.022], [s * 0.3, -0.045]]);
      g.stroke();
      blob(s * 0.62, -0.03, 0.2, 0.026, [70, 34, 22], 0.22 * old);
    }
  }
  if (cyclops) paintCyclopsEye(g, P, X, Y, PY, blob, path, r, hair, rgba);
  // eyes: more iris than white (a white eye at twenty pixels is a doll's), a heavy upper lid
  for (const s of cyclops ? [] : [-1, 1]) {
    const y = FACE.eyeY;
    const inner = s * 0.19, outer = s * 0.53;
    const top = [], bot = [];
    for (let i = 0; i <= 10; i++) {
      const f = i / 10, t = inner + (outer - inner) * f, sh = Math.sin(f * Math.PI);
      top.push([t, y + (0.0064 - 0.0014 * (L.fierce || 0)) * Math.pow(sh, 0.7) - 0.0012 * f]);
      bot.push([t, y - 0.0042 * Math.pow(sh, 0.9) - 0.0008 * f]);
    }
    const outline = top.concat(bot.slice().reverse());
    path(outline, true);
    g.fillStyle = helmet ? '#6e655b' : '#a39079';
    g.fill();
    g.save();
    path(outline, true);
    g.clip();
    // the ball turns away into shade at both corners
    blob(inner, y, 0.1, 0.01, [60, 30, 22], 0.55);
    blob(outer, y, 0.12, 0.01, [60, 30, 22], 0.5);
    const ic = s * 0.35;
    const irx = Math.abs(X(ic + 0.082) - X(ic)), iry = 0.0074 * PY;
    g.fillStyle = L.blind ? '#b9b6ae' : helmet ? '#21140c' : kind === 'faceA' ? '#3a3220' : '#2c190d';
    g.beginPath();
    g.ellipse(X(ic), Y(y + 0.0008), irx, iry, 0, 0, TAU);
    g.fill();
    g.fillStyle = '#070403';
    g.beginPath();
    g.ellipse(X(ic), Y(y + 0.0008), irx * 0.5, iry * 0.5, 0, 0, TAU);
    g.fill();
    // the upper lid's shadow across the eyeball
    path(top);
    g.strokeStyle = 'rgba(30,14,8,0.5)';
    g.lineWidth = 0.007 * PY;
    g.stroke();
    g.restore();
    if (!helmet) {
      g.fillStyle = 'rgba(255,250,240,0.55)';
      g.beginPath();
      g.arc(X(ic) - s * irx * 0.32, Y(y + 0.0024), Math.max(0.8, iry * 0.2), 0, TAU);
      g.fill();
    }
    path(top);
    g.strokeStyle = persian || female ? 'rgba(10,6,4,0.95)' : 'rgba(24,12,7,0.92)';
    g.lineWidth = Math.max(1, (persian ? 0.0036 : female ? 0.0034 : 0.0036) * PY);
    g.stroke();
    if (persian || female) {
      // kohl line out past the outer corner
      g.beginPath();
      g.moveTo(X(outer), Y(y - 0.0012));
      g.lineTo(X(outer + s * 0.08), Y(y + 0.0015));
      g.stroke();
    }
    path(bot);
    g.strokeStyle = 'rgba(60,28,18,0.55)';
    g.lineWidth = Math.max(1, 0.0016 * PY);
    g.stroke();
    path(top.map(([t, yy]) => [t, yy + 0.0062]));
    g.strokeStyle = 'rgba(70,34,22,0.4)';
    g.lineWidth = Math.max(1, 0.002 * PY);
    g.stroke();
    // brow: a solid arch (the mass that reads from afar) under short hairs, thick at the inner
    // end; a fierce one is drawn down over the nose
    const fierce = L.fierce || 0;
    const browW = persian ? 1.25 : female ? 0.5 : old >= 1 ? 1.3 : 1.1;
    const browY = (f) => 0.061 + (female ? 0.003 : 0) + 0.0095 * Math.pow(Math.sin(Math.min(1, f * 1.15) * Math.PI * 0.5 + f * 0.6), 0.8) - 0.006 * f + fierce * (f - 0.45) * 0.009;
    const arch = [];
    for (let i = 0; i <= 12; i++) arch.push([s * (0.1 + 0.56 * (i / 12)), browY(i / 12)]);
    g.lineCap = 'round';
    for (let i = 0; i < 12; i++) {
      path([arch[i], arch[i + 1]]);
      g.strokeStyle = rgba(browC, 0.8);
      g.lineWidth = Math.max(1, 0.0062 * PY * browW * (1 - 0.6 * (i / 12)));
      g.stroke();
    }
    g.lineCap = 'butt';
    for (let i = 0; i < 46; i++) {
      const f = i / 45;
      const t = s * (0.1 + 0.56 * f + (r() - 0.5) * 0.02);
      const yb = browY(f);
      const w = (1 - 0.55 * f) * browW;
      g.strokeStyle = rgba(browC.map((v) => v * 0.7), 0.5 + r() * 0.4);
      g.lineWidth = Math.max(1, 0.0014 * PY * (0.8 + r() * 0.6));
      g.beginPath();
      g.moveTo(X(t), Y(yb - 0.0036 * w + (r() - 0.5) * 0.002));
      g.lineTo(X(t + s * (0.035 + r() * 0.02)), Y(yb + 0.0036 * w + (r() - 0.5) * 0.002));
      g.stroke();
    }
    if (fierce) blob(s * 0.1, 0.058, 0.1, 0.012, [52, 24, 18], 0.45); // the knot between the brows
  }
  // nose: the shade down each side of the bridge, nostril shadows, wings, a lit tip
  for (const s of [-1, 1]) {
    // the nose's own side planes (the nose part maps |t| < 0.19) and the cheek beside it
    path([[s * 0.03, 0.052], [s * 0.13, 0.05], [s * 0.2, -0.002], [s * 0.1, -0.006], [s * 0.035, 0.002]], true);
    g.fillStyle = 'rgba(120,58,38,0.3)';
    g.fill();
    blob(s * 0.15, 0.002, 0.07, 0.012, [96, 46, 30], 0.3);
    blob(s * 0.24, 0.012, 0.09, 0.02, [84, 40, 26], 0.24);
    blob(s * 0.13, -0.007, 0.07, 0.006, [46, 18, 13], 0.8);
    // the fold from the wing of the nose toward the corner of the mouth: soft, deeper with age
    blob(s * 0.3, -0.02, 0.07, 0.016, [84, 40, 26], 0.16 + 0.2 * old);
  }
  // under the tip
  blob(0, -0.008, 0.16, 0.005, [60, 26, 18], 0.45);
  blob(0, 0.008, 0.045, 0.01, [255, 232, 206], 0.3);
  // the shadow the nose throws on the upper lip
  blob(0, -0.016, 0.22, 0.01, [62, 28, 20], 0.42);
  // mouth: upper lip in shade, fuller lower lip with a highlight
  const my = FACE.mouthY, mw = 0.25;
  const lip = (y0, h, col) => {
    const pts = [];
    for (let i = 0; i <= 10; i++) {
      const f = i / 10, t = (f * 2 - 1) * mw;
      pts.push([t, y0 + h * Math.pow(1 - Math.abs(f * 2 - 1), 0.6)]);
    }
    path(pts.concat([[mw, y0], [-mw, y0]]), true);
    g.fillStyle = col;
    g.fill();
  };
  lip(my, female ? 0.0062 : 0.0058, female ? 'rgba(150,48,46,0.92)' : 'rgba(108,48,38,0.9)');
  lip(my, female ? -0.0085 : -0.0078, female ? 'rgba(176,62,58,0.92)' : 'rgba(150,70,56,0.85)');
  blob(0, my - 0.004, 0.08, 0.0025, [255, 220, 200], 0.22);
  path([[-mw, my], [-mw * 0.5, my + 0.0008 - 0.0012 * (L.fierce || 0)], [0, my - 0.0005], [mw * 0.5, my + 0.0008 - 0.0012 * (L.fierce || 0)], [mw, my - 0.0016 * (L.fierce || 0)]]);
  g.strokeStyle = 'rgba(34,14,9,0.9)';
  g.lineWidth = Math.max(1, 0.002 * PY);
  g.stroke();
  // the shade under the lower lip, above the chin
  blob(0, my - 0.016, 0.16, 0.006, [70, 32, 22], 0.3);
  // hair: scalp above a soft hairline, temples, sideburns
  const hl = female
    // a woman's hair: parted in the middle, swept down over the temples and the ears
    ? [[-Math.PI, -0.07], [-1.45, -0.07], [-1.2, -0.02], [-0.95, 0.05], [-0.6, 0.092], [-0.25, 0.104], [0, 0.112],
      [0.25, 0.104], [0.6, 0.092], [0.95, 0.05], [1.2, -0.02], [1.45, -0.07], [Math.PI, -0.07], [Math.PI, 0.2], [-Math.PI, 0.2]]
    : [[-Math.PI, 0.03], [-1.6, 0.03], [-1.42, 0.07], [-1.05, 0.085], [-0.62, 0.104], [-0.3, 0.112], [0, 0.114],
      [0.3, 0.112], [0.62, 0.104], [1.05, 0.085], [1.42, 0.07], [1.6, 0.03], [Math.PI, 0.03], [Math.PI, 0.2], [-Math.PI, 0.2]];
  path(hl, true);
  g.fillStyle = rgba(hair, 1);
  g.fill();
  path(hl.slice(0, 13));
  g.strokeStyle = rgba(hair, 0.35);
  g.lineWidth = 0.008 * PY;
  g.stroke();
  // strands on the scalp, falling back from the hairline
  for (let i = 0; i < 70; i++) {
    const t = (r() - 0.5) * 2.8, y0 = 0.112 + r() * 0.05;
    g.strokeStyle = r() < 0.5 ? 'rgba(0,0,0,0.16)' : rgba(hair.map((v) => Math.min(255, v * 1.3 + 20)), 0.2);
    g.lineWidth = Math.max(1, 0.0014 * PY);
    path([[t, y0], [t + (r() - 0.5) * 0.06, y0 + 0.02 + r() * 0.02]]);
    g.stroke();
  }
  if (female) {
    // the parting
    path([[0, 0.112], [0, 0.2]]);
    g.strokeStyle = 'rgba(150,100,80,0.5)';
    g.lineWidth = Math.max(1, 0.003 * PY);
    g.stroke();
  }
  if (beardless) {
    if (young) blob(0, -0.05, 0.3, 0.03, [70, 44, 30], 0.12);
    if (L.jaw) {
      // a shaven jaw: the blue of the beard under the skin, and a hard chin
      for (const s of [-1, 1]) blob(s * 0.5, -0.05, 0.5, 0.028, [60, 44, 40], 0.22);
      blob(0, -0.06, 0.16, 0.012, [255, 226, 200], 0.14);
      blob(0, -0.078, 1.0, 0.014, [40, 18, 12], 0.4);
    }
    g.restore();
    return;
  }
  // beard: cheeks, jaw and chin, with a soft stubble edge; moustache over the upper lip
  const beard = [[-1.6, 0.03], [-1.25, 0.012], [-0.85, 0.0], [-0.55, -0.012], [-0.38, -0.024], [-0.3, -0.042],
    [-0.12, -0.05], [0, -0.052], [0.12, -0.05], [0.3, -0.042], [0.38, -0.024], [0.55, -0.012], [0.85, 0.0],
    [1.25, 0.012], [1.6, 0.03], [1.6, -0.2], [-1.6, -0.2]];
  path(beard.slice(0, 15));
  g.strokeStyle = rgba(hair, 0.3);
  g.lineWidth = 0.014 * PY;
  g.stroke();
  path(beard, true);
  g.fillStyle = rgba(hair, persian ? 1 : 0.95);
  g.fill();
  // the beard's upper edge at |t| (the right half of the outline above)
  const edge = (a) => {
    for (let i = 7; i < 14; i++) if (a <= beard[i + 1][0]) return beard[i][1] + ((beard[i + 1][1] - beard[i][1]) * (a - beard[i][0])) / (beard[i + 1][0] - beard[i][0]);
    return 0.03;
  };
  const grey = L.grey || 0;
  const lit = old >= 1 ? [255, 255, 255] : [255, 210, 160];
  for (const s of [-1, 1]) {
    for (let i = 0; i < 30; i++) {
      const f = i / 29;
      const t0 = s * (0.03 + 0.27 * f);
      g.strokeStyle = r() < grey * 0.6 ? 'rgba(150,140,128,0.7)' : rgba(hair, 0.75 + r() * 0.25);
      g.lineWidth = Math.max(1, 0.002 * PY);
      g.beginPath();
      g.moveTo(X(t0), Y(my + 0.013 - 0.002 * f));
      g.quadraticCurveTo(X(t0 + s * 0.05), Y(my + 0.006), X(t0 + s * (0.08 + 0.04 * f)), Y(my - 0.004 - 0.013 * f));
      g.stroke();
    }
  }
  // the beard's own form: lit on the chin, dark under the jaw
  blob(0, -0.055, 0.34, 0.022, lit, old >= 1 ? 0.16 : 0.14);
  blob(0, -0.078, 1.2, 0.02, [0, 0, 0], 0.32);
  // the lower lip shows through the beard; the chin tuft below it
  lip(my - 0.0005, -0.0078, 'rgba(146,68,54,0.92)');
  // hairs: short strokes growing down and out from the cheeks, dark and lit (and grey, with age)
  for (let i = 0; i < 380; i++) {
    const t = (r() - 0.5) * 3.0, y = -0.008 - r() * 0.074;
    if (Math.abs(t) < mw * 1.1 && y > my - 0.012) continue;
    if (y > edge(Math.abs(t)) - 0.004) continue;
    const q = r();
    g.strokeStyle = q < grey ? `rgba(170,160,146,${0.3 + r() * 0.25})` : q < 0.55 ? 'rgba(0,0,0,0.38)' : rgba(lit, old >= 1 ? 0.3 : 0.17);
    g.lineWidth = Math.max(1, 0.0014 * PY);
    path([[t, y], [t + Math.sign(t) * (0.02 + r() * 0.05) + (r() - 0.5) * 0.03, y - 0.006 - r() * 0.008]]);
    g.stroke();
  }
  g.restore();
}

/** Straight strands along v (horsehair crests, bows). */
function paintStrands(g, P, base, seed) {
  noiseFill(g.canvas, base, [20, 10, 8], 3, 3, seed);
  const r = rng(seed);
  g.save();
  for (let i = 0; i < 420; i++) {
    const x = r() * P, w = Math.max(1, P / 256) * (0.6 + r());
    g.fillStyle = r() < 0.55 ? `rgba(15,4,2,${0.25 + r() * 0.3})` : `rgba(255,190,150,${0.06 + r() * 0.1})`;
    g.fillRect(x, 0, w, P);
  }
  g.restore();
}

function paintLinen(g, P) {
  // linothorax: white linen with a painted meander band near the top and a border at the waist
  g.save();
  const band = (y, h, col) => {
    g.fillStyle = col;
    g.fillRect(0, y, P, h);
  };
  band(P * 0.05, P * 0.045, 'rgba(120,30,25,0.9)');
  band(P * 0.115, P * 0.012, 'rgba(40,40,70,0.8)');
  band(P * 0.86, P * 0.05, 'rgba(120,30,25,0.9)');
  g.strokeStyle = 'rgba(235,225,200,0.95)';
  g.lineWidth = Math.max(1, P / 220);
  const m = 12;
  for (let i = 0; i < m; i++) {
    const x = (i / m) * P, w = P / m, y = P * 0.058, h = P * 0.03;
    g.beginPath();
    g.moveTo(x, y + h);
    g.lineTo(x, y);
    g.lineTo(x + w * 0.75, y);
    g.lineTo(x + w * 0.75, y + h * 0.66);
    g.lineTo(x + w * 0.33, y + h * 0.66);
    g.lineTo(x + w * 0.33, y + h * 0.33);
    g.stroke();
  }
  g.restore();
}

function paintStraw(g, P, seed) {
  noiseFill(g.canvas, 0xb59a5e, [30, 26, 16], 8, 3, seed, true);
  const r = rng(seed);
  g.save();
  g.lineWidth = Math.max(1, P / 200);
  for (let i = 0; i < 300; i++) {
    const x = r() * P, y = r() * P;
    g.strokeStyle = r() < 0.5 ? 'rgba(60,40,10,0.35)' : 'rgba(255,240,180,0.25)';
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + (r() - 0.5) * P * 0.05, y + P * 0.06);
    g.stroke();
  }
  g.restore();
}

/**
 * The folds a hanging cloth falls into, painted (the skirts and cloaks are a few quads): soft
 * vertical shade and light, tileable across the tile, deepening toward the hem at the bottom,
 * with the cloth a little darker there where the ground and the body shade it.
 */
function paintFolds(g, P, seed, k = 1) {
  const r = rng(seed + 400);
  const ph = [r() * 6.283, r() * 6.283, r() * 6.283];
  g.save();
  for (let x = 0; x < P; x++) {
    const a = (x / P) * Math.PI * 2;
    const f = 0.55 * Math.sin(a * 5 + ph[0]) + 0.3 * Math.sin(a * 8 + ph[1]) + 0.15 * Math.sin(a * 13 + ph[2]);
    const gr = g.createLinearGradient(0, 0, 0, P);
    const col = f < 0 ? '0,0,0' : '255,244,224';
    const top = Math.abs(f) * (f < 0 ? 0.1 : 0.04) * k, bot = Math.abs(f) * (f < 0 ? 0.42 : 0.16) * k;
    gr.addColorStop(0, `rgba(${col},${top.toFixed(3)})`);
    gr.addColorStop(1, `rgba(${col},${bot.toFixed(3)})`);
    g.fillStyle = gr;
    g.fillRect(x, 0, 1, P);
  }
  const hem = g.createLinearGradient(0, P * 0.55, 0, P);
  hem.addColorStop(0, 'rgba(0,0,0,0)');
  hem.addColorStop(1, `rgba(0,0,0,${(0.16 * k).toFixed(3)})`);
  g.fillStyle = hem;
  g.fillRect(0, 0, P, P);
  g.restore();
}

/** A woven border band (hem at the bottom of the tile, so at the hem of a skirt or cloak). */
function paintBorder(g, P, col, o = {}) {
  g.save();
  const y = P * (1 - (o.at ?? 0.06) - (o.h ?? 0.07));
  g.fillStyle = col;
  g.fillRect(0, y, P, P * (o.h ?? 0.07));
  if (o.top) g.fillRect(0, P * 0.03, P, P * (o.h ?? 0.07) * 0.6);
  if (o.pattern) {
    g.strokeStyle = o.pattern;
    g.lineWidth = Math.max(1, P / 200);
    const n = 16, h = P * (o.h ?? 0.07);
    g.beginPath();
    for (let i = 0; i <= n; i++) {
      const x = (i / n) * P;
      g.lineTo(x, y + (i % 2 ? h * 0.25 : h * 0.75));
    }
    g.stroke();
  }
  g.restore();
}

/** Laertes' tunic: coarse dull wool, stitched patches of other cloths (Od. 24.227-228). */
function paintPatched(g, P) {
  paintCloth(g, P, 0x7c6c50, 62, 1.2);
  const r = rng(63);
  const cols = ['#5e5240', '#8f805e', '#6b5b46', '#9a8e74', '#554a3a'];
  g.save();
  for (let i = 0; i < 9; i++) {
    const w = P * (0.12 + r() * 0.16), h = P * (0.1 + r() * 0.14), x = r() * P, y = r() * P, a = (r() - 0.5) * 0.4;
    g.save();
    g.translate(x, y);
    g.rotate(a);
    g.fillStyle = cols[i % cols.length];
    g.fillRect(-w / 2, -h / 2, w, h);
    g.strokeStyle = 'rgba(30,22,14,0.75)';
    g.lineWidth = Math.max(1, P / 220);
    g.setLineDash([Math.max(2, P / 80), Math.max(2, P / 110)]);
    g.strokeRect(-w / 2 + 2, -h / 2 + 2, w - 4, h - 4);
    g.restore();
  }
  g.restore();
}

/** A beggar's rags: dirty, mottled, torn (dark holes and frayed tears). */
function paintRags(g, P) {
  noiseFill(g.canvas, 0x6e6250, [34, 30, 24], 5, 4, 64, true);
  const r = rng(65);
  g.save();
  for (let i = 0; i < 14; i++) {
    const x = r() * P, y = r() * P, rx = P * (0.01 + r() * 0.04), ry = P * (0.02 + r() * 0.06);
    g.fillStyle = 'rgba(20,14,8,0.8)';
    g.beginPath();
    g.ellipse(x, y, rx, ry, r() * 3, 0, Math.PI * 2);
    g.fill();
  }
  g.strokeStyle = 'rgba(25,18,10,0.5)';
  g.lineWidth = Math.max(1, P / 180);
  for (let i = 0; i < 30; i++) {
    const x = r() * P, y = r() * P;
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + (r() - 0.5) * P * 0.06, y + P * (0.04 + r() * 0.1));
    g.stroke();
  }
  // a ragged, darker hem
  g.fillStyle = 'rgba(30,22,12,0.55)';
  for (let x = 0; x < P; x += P / 24) g.fillRect(x, P * (0.9 + r() * 0.05), P / 30, P * 0.12);
  g.restore();
}

/**
 * The boar's-tusk helmet (Il. 10.261-265): rows of white tusk plates, each row's curve
 * turned against the next, sewn on a leather cap between felt bands. u runs round the
 * head, v up it: rows are horizontal.
 */
function paintBoarTusk(g, P) {
  paintLeather(g, P, 0x4a321e, 66);
  const rows = 5, rh = P / rows;
  const r = rng(67);
  g.save();
  for (let row = 0; row < rows; row++) {
    const y0 = row * rh;
    g.fillStyle = 'rgba(40,26,14,0.9)';
    g.fillRect(0, y0, P, rh * 0.16);
    const n = 14, w = P / n, dir = row % 2 ? 1 : -1;
    for (let i = 0; i < n; i++) {
      const x = i * w + (row % 2) * w * 0.5;
      for (const dx of [0, -P]) {
        const cx = x + dx;
        const k = (r() - 0.5) * 18;
        const grad = g.createLinearGradient(0, y0 + rh * 0.2, 0, y0 + rh);
        grad.addColorStop(0, `rgb(${236 + k},${226 + k},${200 + k})`);
        grad.addColorStop(1, `rgb(${176 + k},${162 + k},${130 + k})`);
        g.fillStyle = grad;
        g.beginPath();
        g.moveTo(cx + w * 0.06, y0 + rh * 0.22);
        g.quadraticCurveTo(cx + w * (0.5 + 0.35 * dir), y0 + rh * 0.55, cx + w * 0.1, y0 + rh * 0.94);
        g.lineTo(cx + w * 0.9, y0 + rh * 0.94);
        g.quadraticCurveTo(cx + w * (0.5 + 0.45 * dir), y0 + rh * 0.55, cx + w * 0.94, y0 + rh * 0.22);
        g.closePath();
        g.fill();
        g.strokeStyle = 'rgba(70,50,30,0.6)';
        g.lineWidth = Math.max(1, P / 300);
        g.stroke();
      }
    }
  }
  g.restore();
}

/** A leopard's pelt: tawny hair with dark rosettes. */
function paintLeopard(g, P, seed) {
  noiseFill(g.canvas, 0xc08a44, [16, 13, 9], 5, 3, seed, true);
  const r = rng(seed + 5);
  const n = 7, cell = P / n;
  g.save();
  g.lineCap = 'round';
  // rosettes: a broken dark ring round a browner heart, one to a jittered cell, wrapped at the edges
  for (let i = 0; i < n * n; i++) {
    const cx = ((i % n) + 0.5 + (r() - 0.5) * 0.5 + (Math.floor(i / n) % 2) * 0.5) * cell;
    const cy = (Math.floor(i / n) + 0.5 + (r() - 0.5) * 0.5) * cell;
    const R0 = cell * (0.24 + r() * 0.1), a0 = r() * 6.28;
    for (const dx of [-P, 0, P]) {
      for (const dy of [-P, 0, P]) {
        g.fillStyle = 'rgba(120,70,28,0.6)';
        g.beginPath();
        g.arc(cx + dx, cy + dy, R0 * 0.8, 0, 6.29);
        g.fill();
        g.strokeStyle = 'rgba(28,16,9,0.95)';
        g.lineWidth = R0 * 0.5;
        for (let k = 0; k < 4; k++) {
          g.beginPath();
          g.arc(cx + dx, cy + dy, R0, a0 + k * 1.57, a0 + k * 1.57 + 0.85);
          g.stroke();
        }
      }
    }
  }
  g.restore();
}

/**
 * Ox-hide with the hair on, as on Mycenaean shields (the Lion Hunt dagger, the Shaft Grave
 * frescoes): a cream ground dappled with dark patches whose edges are ragged with hair, the hair
 * combed one way. The tile is one whole shield face (u across, v up; the back shows it too), so
 * it also carries what the flat slab can't: the hide darker toward the rim and soiled at the foot,
 * lighter down the bulge of the middle, and the thong that stitches the layers inside the rim.
 */
function paintOxhide(g, P, ground, patch, seed) {
  const img = g.createImageData(P, P);
  const d = img.data;
  const big = fbmTile(P, 3, 4, seed, 0.55); // the dapples
  const rag = fbmTile(P, 28, 2, seed + 5); // their hairy edges
  const mot = fbmTile(P, 7, 3, seed + 9); // soiling and the hide's own unevenness
  const [gr, gg, gb] = hex(ground), [pr, pg, pb] = hex(patch);
  const ss = (a, b, x) => {
    const t = Math.max(0, Math.min(1, (x - a) / (b - a)));
    return t * t * (3 - 2 * t);
  };
  for (let y = 0; y < P; y++) {
    const v = y / (P - 1);
    for (let x = 0; x < P; x++) {
      const i = y * P + x, u = x / (P - 1);
      const k = ss(0.575, 0.61, big[i] + (rag[i] - 0.5) * 0.1);
      const m = (mot[i] - 0.5) * 2;
      // the ground yellows where it is soiled; a patch is never one flat colour
      const gk = 0.93 + 0.1 * m, pk = 0.82 + 0.5 * (rag[i] - 0.5) + 0.16 * m;
      let r = gr * gk + (pr * pk - gr * gk) * k;
      let gc = gg * (gk - 0.015 * (1 - m)) + (pg * pk - gg * gk) * k;
      let b = gb * (gk - 0.05 * (1 - m)) + (pb * pk - gb * gk) * k;
      const e = Math.min(u, 1 - u, v, 1 - v);
      const uu = 2 * u - 1;
      const shade = (0.7 + 0.3 * ss(0, 0.09, e)) * (0.9 + 0.1 * (1 - uu * uu)) * (1 - 0.2 * ss(0.72, 1, v));
      r *= shade;
      gc *= shade * (1 - 0.03 * ss(0.72, 1, v));
      b *= shade * (1 - 0.08 * ss(0.72, 1, v));
      d[i * 4] = Math.max(0, Math.min(255, r));
      d[i * 4 + 1] = Math.max(0, Math.min(255, gc));
      d[i * 4 + 2] = Math.max(0, Math.min(255, b));
      d[i * 4 + 3] = 255;
    }
  }
  g.putImageData(img, 0, 0);
  const r = rng(seed + 3);
  g.save();
  // the hair: short strokes, all leaning one way
  g.lineWidth = Math.max(1, P / 256);
  for (let i = 0; i < 2200; i++) {
    const x = r() * P, y = r() * P, l = P * (0.01 + r() * 0.016);
    g.strokeStyle = r() < 0.5 ? 'rgba(255,248,230,0.10)' : 'rgba(20,10,4,0.11)';
    g.beginPath();
    g.moveTo(x, y);
    g.lineTo(x + l * 0.3, y + l);
    g.stroke();
  }
  // the thong that stitches the hides together, a hand's breadth inside the rim
  const o = P * 0.075, w = P - o * 2, rad = P * 0.09;
  const round = () => {
    g.beginPath();
    g.moveTo(o + rad, o);
    g.arcTo(o + w, o, o + w, o + w, rad);
    g.arcTo(o + w, o + w, o, o + w, rad);
    g.arcTo(o, o + w, o, o, rad);
    g.arcTo(o, o, o + w, o, rad);
    g.closePath();
  };
  g.lineCap = 'butt';
  g.strokeStyle = 'rgba(30,18,10,0.35)';
  g.lineWidth = Math.max(2, P / 64);
  round();
  g.stroke();
  g.setLineDash([P / 42, P / 64]);
  g.strokeStyle = 'rgba(96,62,36,0.95)';
  g.lineWidth = Math.max(1.5, P / 100);
  round();
  g.stroke();
  g.restore();
}

/** A Mycenaean kilt: linen with woven borders of running spirals and a fringe (the Pylos frescoes). */
function paintMycKilt(g, P) {
  paintCloth(g, P, 0xd9cfb4, 83, 0.7);
  g.save();
  for (const y0 of [P * 0.06, P * 0.74]) {
    g.fillStyle = 'rgba(126,36,24,0.95)';
    g.fillRect(0, y0, P, P * 0.16);
    g.strokeStyle = 'rgba(232,206,150,0.95)';
    g.lineWidth = Math.max(1.5, P / 110);
    const n = 8;
    for (let i = 0; i < n; i++) {
      const cx = (i + 0.5) * (P / n), cy = y0 + P * 0.08, rr = P * 0.035;
      g.beginPath();
      g.arc(cx, cy, rr, 0, Math.PI * 1.6);
      g.stroke();
    }
    g.fillStyle = 'rgba(36,40,72,0.9)';
    g.fillRect(0, y0, P, P * 0.018);
    g.fillRect(0, y0 + P * 0.142, P, P * 0.018);
  }
  g.restore();
}

/**
 * The Shield of Achilles (Il. 18.478-608), as a painted face: the river Ocean round the rim, then
 * rings of tiny figures (the dancers, the reapers, the herds, the city at war), and in the centre
 * the earth, the sky, the sea, the sun, the full moon and the stars.
 */
function paintAchillesShield(g, P) {
  paintMetal(g, P, 0xb8873e, 91, false);
  const c = P / 2;
  const TAU = Math.PI * 2;
  const ring = (r0, r1, col) => {
    g.fillStyle = col;
    g.beginPath();
    g.arc(c, c, r1, 0, TAU);
    g.arc(c, c, r0, 0, TAU, true);
    g.fill();
  };
  g.save();
  // Ocean at the rim: silver waves
  ring(P * 0.4, P * 0.5, 'rgb(196,200,208)');
  g.strokeStyle = 'rgba(70,90,110,0.9)';
  g.lineWidth = Math.max(1.5, P / 150);
  g.beginPath();
  for (let i = 0; i <= 160; i++) {
    const a = (i / 160) * TAU;
    const r = P * 0.45 + P * 0.018 * Math.sin(a * 40);
    if (i === 0) g.moveTo(c + Math.cos(a) * r, c + Math.sin(a) * r);
    else g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r);
  }
  g.stroke();
  // rings of figures in gold, tin and dark bronze
  const bands = [[0.32, 0.4, 'rgb(220,176,80)'], [0.24, 0.32, 'rgb(150,104,52)'], [0.17, 0.24, 'rgb(210,212,214)']];
  for (const [a, b, col] of bands) {
    ring(P * a, P * b, col);
    const rm = (P * (a + b)) / 2;
    const n = Math.round(rm / (P * 0.022));
    g.fillStyle = 'rgba(40,24,10,0.85)';
    for (let i = 0; i < n; i++) {
      const ang = (i / n) * TAU;
      const x = c + Math.cos(ang) * rm, y = c + Math.sin(ang) * rm;
      g.save();
      g.translate(x, y);
      g.rotate(ang + Math.PI / 2);
      const h = P * (b - a) * 0.55;
      g.fillRect(-P * 0.003, -h / 2, P * 0.006, h * 0.7); // a body
      g.beginPath();
      g.arc(0, -h / 2 - P * 0.005, P * 0.006, 0, TAU); // a head
      g.fill();
      g.fillRect(-P * 0.007, h * 0.05, P * 0.004, h * 0.4); // legs, striding
      g.fillRect(P * 0.003, h * 0.05, P * 0.004, h * 0.4);
      g.restore();
    }
    g.strokeStyle = 'rgba(60,40,16,0.9)';
    g.lineWidth = Math.max(1, P / 220);
    g.beginPath();
    g.arc(c, c, P * a, 0, TAU);
    g.stroke();
  }
  // the centre: dark blue enamel (kyanos) heaven, the sun, the full moon, the stars
  ring(0, P * 0.17, 'rgb(34,44,82)');
  g.fillStyle = 'rgb(240,196,90)';
  g.beginPath();
  g.arc(c - P * 0.06, c - P * 0.03, P * 0.035, 0, TAU);
  g.fill();
  g.fillStyle = 'rgb(226,228,232)';
  g.beginPath();
  g.arc(c + P * 0.065, c - P * 0.035, P * 0.028, 0, TAU);
  g.fill();
  const r = rng(92);
  g.fillStyle = 'rgb(250,236,190)';
  for (let i = 0; i < 26; i++) {
    const a = r() * TAU, rr = P * (0.04 + r() * 0.12);
    g.beginPath();
    g.arc(c + Math.cos(a) * rr, c + Math.sin(a) * rr + P * 0.02, P * 0.005, 0, TAU);
    g.fill();
  }
  // a gold boss
  g.fillStyle = 'rgb(232,190,96)';
  g.beginPath();
  g.arc(c, c + P * 0.06, P * 0.025, 0, TAU);
  g.fill();
  g.restore();
}

/**
 * The face each hero's shield wears in first person (heroShieldFace), from tiles the atlas already
 * paints: Achilles' shield of many rings, which Patroclus carries into battle (Il. 16.135-136);
 * the hide each other hero's look in kinds.js HERO_LOOKS carries (shieldTile): Ajax's and Hector's
 * ox-hide (7.219-223, 6.117-118) and Menelaus', Diomedes' dappled red and white. Any other hero
 * (Odysseus included): bronze with an octopus.
 */
export const HERO_SHIELD_FACES = Object.freeze({
  achilles: 'achillesShield', patroclus: 'achillesShield',
  ajax: 'oxhide', hector: 'oxhide', menelaus: 'oxhide', diomedes: 'oxhideRed',
});

/**
 * The face of the player's own shield in first person (gfx/viewmodel.js), by HERO_SHIELD_FACES;
 * for Odysseus and the rest, bronze with a Mycenaean octopus. Returns a P×P canvas.
 */
export function heroShieldFace(hero, P = 512) {
  const cv = makeCanvas(P, P);
  const g = cv.getContext('2d');
  const face = HERO_SHIELD_FACES[hero];
  if (face === 'achillesShield') paintAchillesShield(g, P);
  else if (face && CLOTH_SPEC[face]) CLOTH_SPEC[face].paint(g, P);
  else paintBlazon(g, P, 'blazonOctopus', 61);
  return cv;
}

/** The Dendra panoply (c. 1400 BC): overlapping bronze plates in horizontal hoops, rivets along each edge. */
function paintDendra(g, P) {
  paintMetal(g, P, 0xbf8f45, 93);
  const rows = 5;
  g.save();
  for (let i = 0; i < rows; i++) {
    const y = (i / rows) * P;
    const grad = g.createLinearGradient(0, y, 0, y + P / rows);
    grad.addColorStop(0, 'rgba(255,236,190,0.28)');
    grad.addColorStop(0.15, 'rgba(0,0,0,0)');
    grad.addColorStop(0.85, 'rgba(0,0,0,0)');
    grad.addColorStop(1, 'rgba(40,22,6,0.55)');
    g.fillStyle = grad;
    g.fillRect(0, y, P, P / rows);
    g.fillStyle = 'rgba(52,30,10,0.9)';
    g.fillRect(0, y, P, Math.max(1, P / 160));
    g.fillStyle = 'rgba(255,228,160,0.7)';
    for (let k = 0; k < 12; k++) {
      g.beginPath();
      g.arc((k + 0.5) * (P / 12), y + P * 0.025, Math.max(1, P / 120), 0, Math.PI * 2);
      g.fill();
    }
  }
  g.restore();
}

/** The aegis (Il. 5.738-742): a scaly goatskin, gold-fringed, its scales edged dark. */
function paintAegis(g, P) {
  noiseFill(g.canvas, 0x3a3018, [10, 8, 6], 4, 2, 68);
  const rows = 11, cols = 9;
  const w = P / cols, h = P / rows;
  const r = rng(69);
  g.save();
  for (let row = rows; row >= -1; row--) {
    for (let c = -1; c <= cols; c++) {
      const x = c * w + ((row % 2) * w) / 2, y = row * h;
      const k = (r() - 0.5) * 30;
      const grad = g.createLinearGradient(0, y - h * 0.3, 0, y + h * 1.1);
      grad.addColorStop(0, `rgb(${196 + k},${166 + k},${84 + k})`);
      grad.addColorStop(1, `rgb(${104 + k},${84 + k},${40 + k})`);
      g.fillStyle = grad;
      g.beginPath();
      g.moveTo(x + w * 0.05, y - h * 0.3);
      g.lineTo(x + w * 0.95, y - h * 0.3);
      g.quadraticCurveTo(x + w * 0.95, y + h * 0.9, x + w * 0.5, y + h * 1.2);
      g.quadraticCurveTo(x + w * 0.05, y + h * 0.9, x + w * 0.05, y - h * 0.3);
      g.fill();
      g.strokeStyle = 'rgba(40,26,10,0.7)';
      g.lineWidth = Math.max(1, P / 260);
      g.stroke();
    }
  }
  // the golden tassels along the hem
  g.fillStyle = '#d8b04a';
  for (let i = 0; i < 20; i++) g.fillRect((i / 20) * P, P * 0.93, P / 50, P * 0.07);
  g.restore();
}

/** A garland: leaves with white and rose lotus blossoms. */
function paintFlowers(g, P) {
  noiseFill(g.canvas, 0x3e5a26, [20, 28, 14], 6, 3, 70, true);
  const r = rng(71);
  g.save();
  for (let i = 0; i < 26; i++) {
    const x = r() * P, y = r() * P, R = P * (0.03 + r() * 0.03);
    const col = r() < 0.5 ? [240, 236, 222] : r() < 0.6 ? [226, 138, 150] : [150, 170, 220];
    for (const dx of [0, -P, P]) {
      for (let k = 0; k < 6; k++) {
        const a = (k / 6) * Math.PI * 2 + r();
        g.fillStyle = `rgba(${col[0]},${col[1]},${col[2]},0.95)`;
        g.beginPath();
        g.ellipse(x + dx + Math.cos(a) * R * 0.6, y + Math.sin(a) * R * 0.6, R * 0.55, R * 0.25, a, 0, Math.PI * 2);
        g.fill();
      }
      g.fillStyle = '#e0b030';
      g.beginPath();
      g.arc(x + dx, y, R * 0.25, 0, Math.PI * 2);
      g.fill();
    }
  }
  g.restore();
}

/** A goddess's robe: fine cloth with woven bands and a scatter of small figures. */
function paintPeplos(g, P, base, band, dots, seed) {
  paintCloth(g, P, base, seed, 0.5);
  g.save();
  const r = rng(seed + 1);
  g.fillStyle = dots;
  for (let y = 0; y < 7; y++) {
    for (let x = 0; x < 8; x++) {
      const cx = ((x + (y % 2) * 0.5) / 8) * P, cy = (0.12 + y * 0.1) * P;
      g.beginPath();
      for (let k = 0; k < 4; k++) {
        const a = (k / 4) * Math.PI * 2 + r() * 0.2;
        g.lineTo(cx + Math.cos(a) * P * 0.012, cy + Math.sin(a) * P * 0.012);
      }
      g.fill();
    }
  }
  g.restore();
  paintBorder(g, P, band, { h: 0.08, at: 0.04, pattern: dots, top: true });
}

// --- metal painters ---

function paintMetal(g, P, base, seed, dents = true) {
  noiseFill(g.canvas, base, [24, 20, 14], 3, 4, seed, true);
  if (!dents) return;
  const r = rng(seed + 9);
  g.save();
  for (let i = 0; i < 90; i++) {
    const x = r() * P, y = r() * P, s = P * (0.008 + r() * 0.02);
    const grad = g.createRadialGradient(x - s * 0.3, y - s * 0.3, 0, x, y, s);
    grad.addColorStop(0, 'rgba(255,240,200,0.10)');
    grad.addColorStop(1, 'rgba(0,0,0,0.08)');
    g.fillStyle = grad;
    g.beginPath();
    g.arc(x, y, s, 0, Math.PI * 2);
    g.fill();
  }
  g.restore();
}

function paintScale(g, P, base, seed) {
  noiseFill(g.canvas, 0x2a2018, [10, 8, 6], 4, 2, seed);
  const [r0, g0, b0] = hex(base);
  const rows = 12, cols = 10;
  const w = P / cols, h = P / rows;
  const r = rng(seed);
  g.save();
  for (let row = rows; row >= -1; row--) {
    for (let c = -1; c <= cols; c++) {
      const x = c * w + ((row % 2) * w) / 2, y = row * h;
      const k = (r() - 0.5) * 30;
      const grad = g.createLinearGradient(0, y - h * 0.4, 0, y + h * 1.2);
      grad.addColorStop(0, `rgb(${r0 + 30 + k},${g0 + 25 + k},${b0 + 15 + k})`);
      grad.addColorStop(1, `rgb(${r0 - 40 + k},${g0 - 35 + k},${b0 - 25 + k})`);
      g.fillStyle = grad;
      g.beginPath();
      g.moveTo(x + w * 0.04, y - h * 0.3);
      g.lineTo(x + w * 0.96, y - h * 0.3);
      g.lineTo(x + w * 0.96, y + h * 0.75);
      g.quadraticCurveTo(x + w * 0.5, y + h * 1.45, x + w * 0.04, y + h * 0.75);
      g.closePath();
      g.fill();
    }
  }
  g.restore();
}

/** Simple painted emblems on a bronze disc, used when textures.js has no blazon. */
function paintBlazon(g, P, name, seed) {
  paintMetal(g, P, 0xb88a42, seed);
  blazonShapes(g, P, name);
}

/** The painted emblem alone (dark paint on whatever is below). */
function blazonShapes(g, P, name) {
  const c = P / 2;
  g.save();
  g.translate(c, c);
  g.fillStyle = '#1b1210';
  g.strokeStyle = '#1b1210';
  const s = P / 256;
  g.scale(s, s);
  g.lineCap = 'round';
  g.lineJoin = 'round';
  if (name === 'blazonFly') {
    g.beginPath();
    g.ellipse(0, 18, 12, 30, 0, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.arc(0, -20, 12, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = 'rgba(27,18,16,0.85)';
    for (const sx of [-1, 1]) {
      g.beginPath();
      g.ellipse(sx * 30, 0, 30, 11, sx * -0.5, 0, Math.PI * 2);
      g.fill();
      g.lineWidth = 3;
      for (const k of [-1, 0, 1]) {
        g.beginPath();
        g.moveTo(sx * 8, 8 + k * 12);
        g.lineTo(sx * 30, 14 + k * 22);
        g.stroke();
      }
    }
  } else if (name === 'blazonGorgon') {
    g.fillStyle = '#8a2a1c';
    g.beginPath();
    g.arc(0, 0, 44, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = '#1b1210';
    g.lineWidth = 6;
    for (let k = 0; k < 12; k++) {
      const a = (k / 12) * Math.PI * 2;
      g.beginPath();
      g.moveTo(Math.cos(a) * 44, Math.sin(a) * 44);
      g.quadraticCurveTo(Math.cos(a + 0.3) * 62, Math.sin(a + 0.3) * 62, Math.cos(a) * 72, Math.sin(a) * 72);
      g.stroke();
    }
    for (const sx of [-1, 1]) {
      g.beginPath();
      g.arc(sx * 16, -10, 7, 0, Math.PI * 2);
      g.fill();
    }
    g.fillRect(-18, 16, 36, 8);
    g.fillStyle = '#e8dcc0';
    for (let k = -2; k <= 2; k++) g.fillRect(k * 7 - 2, 16, 4, 8);
  } else if (name === 'blazonLion') {
    g.beginPath();
    g.moveTo(-70, 30);
    g.quadraticCurveTo(-60, -10, -20, -12);
    g.lineTo(30, -14);
    g.quadraticCurveTo(48, -40, 66, -24);
    g.quadraticCurveTo(76, -6, 60, 4);
    g.lineTo(54, 34);
    g.lineTo(42, 34);
    g.lineTo(40, 10);
    g.lineTo(-30, 12);
    g.lineTo(-40, 36);
    g.lineTo(-52, 36);
    g.lineTo(-50, 14);
    g.quadraticCurveTo(-74, 0, -86, -30);
    g.lineTo(-80, -32);
    g.quadraticCurveTo(-72, -8, -60, 4);
    g.closePath();
    g.fill();
  } else if (name === 'blazonBoar') {
    g.beginPath();
    g.ellipse(-6, 0, 58, 28, 0, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.moveTo(40, -14);
    g.lineTo(76, 4);
    g.lineTo(42, 18);
    g.fill();
    g.fillRect(-46, 18, 10, 26);
    g.fillRect(24, 18, 10, 26);
    g.lineWidth = 4;
    for (let k = -4; k <= 3; k++) {
      g.beginPath();
      g.moveTo(k * 12, -26);
      g.lineTo(k * 12 + 4, -40);
      g.stroke();
    }
    g.strokeStyle = '#e8dcc0';
    g.beginPath();
    g.moveTo(58, 8);
    g.quadraticCurveTo(66, -4, 60, -12);
    g.stroke();
  } else if (name === 'blazonClub') {
    g.rotate(-0.6);
    g.beginPath();
    g.moveTo(-8, 80);
    g.lineTo(8, 80);
    g.lineTo(20, -60);
    g.quadraticCurveTo(0, -84, -20, -60);
    g.closePath();
    g.fill();
    for (let k = 0; k < 6; k++) {
      g.beginPath();
      g.arc((k % 2 ? 1 : -1) * 16, -50 + k * 18, 6, 0, Math.PI * 2);
      g.fill();
    }
  } else if (name === 'blazonOctopus') {
    // the Mycenaean octopus: a round mantle, two eyes, eight curling arms
    g.beginPath();
    g.ellipse(0, -40, 26, 30, 0, 0, Math.PI * 2);
    g.fill();
    g.lineWidth = 9;
    for (let k = 0; k < 8; k++) {
      const a = Math.PI * (0.12 + (0.76 * k) / 7);
      const sx = Math.cos(a), sy = Math.sin(a);
      const cx = sx * 62, cy = -14 + sy * 70;
      g.beginPath();
      g.moveTo(sx * 14, -18 + sy * 10);
      g.quadraticCurveTo(sx * 40, -6 + sy * 40, cx, cy);
      g.arc(cx + (sx >= 0 ? -10 : 10), cy, 10, sx >= 0 ? 0 : Math.PI, sx >= 0 ? Math.PI * 1.4 : -Math.PI * 0.4, sx < 0);
      g.stroke();
    }
    g.fillStyle = '#e8dcc0';
    for (const sx of [-1, 1]) {
      g.beginPath();
      g.arc(sx * 11, -30, 5, 0, Math.PI * 2);
      g.fill();
    }
  } else if (name === 'blazonDolphin') {
    // two leaping dolphins
    for (const [dy, sc] of [[-26, 1], [34, -1]]) {
      g.save();
      g.translate(0, dy);
      g.scale(sc, 1);
      g.beginPath();
      g.moveTo(-74, 8);
      g.quadraticCurveTo(-30, -36, 30, -22);
      g.quadraticCurveTo(58, -16, 76, -2);
      g.lineTo(58, 2);
      g.quadraticCurveTo(20, 6, -40, 14);
      g.lineTo(-62, 30);
      g.lineTo(-58, 12);
      g.closePath();
      g.fill();
      g.beginPath();
      g.moveTo(-6, -26);
      g.lineTo(8, -46);
      g.lineTo(16, -24);
      g.fill();
      g.restore();
    }
  } else if (name === 'blazonBird') {
    // a bird with spread wings, seen from below
    g.beginPath();
    g.ellipse(0, 6, 14, 40, 0, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.arc(0, -40, 13, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.moveTo(-6, -50);
    g.lineTo(0, -66);
    g.lineTo(6, -50);
    g.fill();
    for (const sx of [-1, 1]) {
      g.beginPath();
      g.moveTo(sx * 8, -16);
      g.quadraticCurveTo(sx * 50, -46, sx * 88, -30);
      for (let k = 0; k < 5; k++) g.lineTo(sx * (84 - k * 12), -18 + k * 8 + (k % 2) * 6);
      g.quadraticCurveTo(sx * 30, 8, sx * 8, 14);
      g.closePath();
      g.fill();
    }
    g.beginPath();
    g.moveTo(-10, 40);
    g.lineTo(-22, 74);
    g.lineTo(0, 64);
    g.lineTo(22, 74);
    g.lineTo(10, 40);
    g.fill();
  } else if (name === 'blazonSpiral') {
    // running spirals round a central boss
    g.lineWidth = 8;
    const spiral = (cx, cy, R, turns, dir) => {
      g.beginPath();
      for (let i = 0; i <= 60; i++) {
        const f = i / 60, a = dir * f * turns * Math.PI * 2, rr = R * (1 - f * 0.9);
        const x = cx + Math.cos(a) * rr, y = cy + Math.sin(a) * rr;
        if (i) g.lineTo(x, y);
        else g.moveTo(x, y);
      }
      g.stroke();
    };
    spiral(0, 0, 30, 1.6, 1);
    for (let k = 0; k < 6; k++) {
      const a = (k / 6) * Math.PI * 2;
      spiral(Math.cos(a) * 66, Math.sin(a) * 66, 18, 1.3, k % 2 ? 1 : -1);
    }
  } else {
    // scorpion
    g.beginPath();
    g.ellipse(0, 10, 18, 34, 0, 0, Math.PI * 2);
    g.fill();
    g.lineWidth = 8;
    g.beginPath();
    g.moveTo(0, 40);
    g.quadraticCurveTo(10, 80, -16, 86);
    g.quadraticCurveTo(-40, 70, -30, 40);
    g.stroke();
    g.lineWidth = 5;
    for (const sx of [-1, 1]) {
      for (let k = 0; k < 4; k++) {
        g.beginPath();
        g.moveTo(sx * 14, k * 12);
        g.lineTo(sx * 40, k * 14 + 8);
        g.lineTo(sx * 46, k * 16 + 20);
        g.stroke();
      }
      g.beginPath();
      g.moveTo(sx * 10, -22);
      g.quadraticCurveTo(sx * 30, -52, sx * 34, -60);
      g.stroke();
      g.beginPath();
      g.ellipse(sx * 34, -66, 9, 14, sx * 0.4, 0, Math.PI * 2);
      g.fill();
    }
  }
  g.restore();
}

/** Embossed line: a dark groove with a light lip below it (path built by draw()). */
function emboss(g, P, draw, w = 1) {
  const lw = Math.max(1, P / 210) * w;
  g.save();
  g.lineCap = 'round';
  g.lineJoin = 'round';
  g.translate(0, lw * 1.1);
  g.strokeStyle = 'rgba(255,236,190,0.32)';
  g.lineWidth = lw * 1.5;
  draw();
  g.stroke();
  g.restore();
  g.save();
  g.lineCap = 'round';
  g.lineJoin = 'round';
  g.strokeStyle = 'rgba(42,24,10,0.62)';
  g.lineWidth = lw;
  draw();
  g.stroke();
  g.restore();
}

/**
 * Corinthian helmet details in the helmet's mapping (u = 0.5 + θ/2π with the face at the
 * centre, v = (y + 0.13)/0.34 in head metres): arched brows meeting over the nasal, the
 * carination round the skull, and borders along the lower edge and the face opening.
 */
function paintHelmet(g, P) {
  const X = (t) => (0.5 + t / (Math.PI * 2)) * P;
  const Y = (y) => (1 - (y + 0.13) / 0.34) * P;
  const sm = (a, b, v) => {
    const t = Math.min(1, Math.max(0, (v - a) / (b - a)));
    return t * t * (3 - 2 * t);
  };
  // darker patina low on the cheek pieces and neck guard
  const grad = g.createLinearGradient(0, Y(0.0), 0, Y(-0.11));
  grad.addColorStop(0, 'rgba(60,40,20,0)');
  grad.addColorStop(1, 'rgba(60,40,20,0.28)');
  g.fillStyle = grad;
  g.fillRect(0, Y(0.0), P, Y(-0.11) - Y(0.0));
  for (const sd of [-1, 1]) {
    emboss(g, P, () => {
      g.beginPath();
      g.moveTo(X(0), Y(0.058));
      g.quadraticCurveTo(X(sd * 0.36), Y(0.09), X(sd * 0.98), Y(0.07));
      g.quadraticCurveTo(X(sd * 1.7), Y(0.096), X(sd * Math.PI), Y(0.094));
    }, 1.2);
  }
  // borders: along the lower edge (following its notch and flare) and down the cheek slit
  emboss(g, P, () => {
    g.beginPath();
    for (let i = 0; i <= 64; i++) {
      const t = -Math.PI + (i / 64) * Math.PI * 2, a = Math.abs(t);
      const y = -0.086 + 0.022 * Math.exp(-(((a - 1.45) / 0.3) ** 2)) - 0.03 * sm(1.8, 2.7, a);
      if (i === 0) g.moveTo(X(t), Y(y));
      else g.lineTo(X(t), Y(y));
    }
  });
  for (const sd of [-1, 1]) {
    emboss(g, P, () => {
      g.beginPath();
      g.moveTo(X(sd * 0.26), Y(-0.095));
      g.lineTo(X(sd * 0.26), Y(-0.02));
      g.quadraticCurveTo(X(sd * 0.3), Y(0.012), X(sd * 0.68), Y(0.03));
    }, 0.8);
  }
}

/** Anatomical greave in the shin mapping (front at u = 0.5, v = (y − 0.11)/0.41). */
function paintGreave(g, P) {
  const X = (t) => (0.5 + t / (Math.PI * 2)) * P;
  const Y = (y) => (1 - (y - 0.11) / 0.41) * P;
  // knee boss
  for (const r of [0.028, 0.016]) {
    emboss(g, P, () => {
      g.beginPath();
      g.ellipse(X(0), Y(0.465), (r / 0.06) * P * 0.16, r * P * 2.2, 0, 0, Math.PI * 2);
    }, 0.9);
  }
  // calf muscles and the shin ridge
  for (const sd of [-1, 1]) {
    emboss(g, P, () => {
      g.beginPath();
      g.moveTo(X(sd * 0.5), Y(0.43));
      g.bezierCurveTo(X(sd * 1.6), Y(0.4), X(sd * 1.9), Y(0.3), X(sd * 1.2), Y(0.2));
    });
  }
  emboss(g, P, () => {
    g.beginPath();
    g.moveTo(X(0), Y(0.42));
    g.lineTo(X(0), Y(0.16));
  }, 0.7);
  // rolled rims at the top and the ankle
  for (const y of [0.5, 0.122]) {
    emboss(g, P, () => {
      g.beginPath();
      g.moveTo(0, Y(y));
      g.lineTo(P, Y(y));
    }, 1.1);
  }
}

/**
 * The aspis rim in the planar shield mapping (tile radius 0.5 = the shield's edge): a groove
 * where the offset rim meets the bowl and a running guilloche on the rim, as on many aspides.
 */
function paintAspisRim(g, P) {
  const c = P / 2, rIn = (0.4 / 0.455) * c, rOut = c * 0.985;
  const TAU = Math.PI * 2;
  g.save();
  g.strokeStyle = 'rgba(36,22,10,0.6)';
  g.lineWidth = Math.max(1, P / 150);
  g.beginPath();
  g.arc(c, c, rIn, 0, TAU);
  g.stroke();
  g.strokeStyle = 'rgba(255,236,190,0.25)';
  g.lineWidth = Math.max(1, P / 260);
  g.beginPath();
  g.arc(c, c, rIn + P / 160, 0, TAU);
  g.stroke();
  const rm = (rIn + rOut) / 2, w = (rOut - rIn) * 0.3;
  const n = 30, steps = n * 10;
  g.strokeStyle = 'rgba(30,18,8,0.7)';
  g.lineWidth = Math.max(1, P / 230);
  for (const ph of [0, Math.PI]) {
    g.beginPath();
    for (let i = 0; i <= steps; i++) {
      const a = (i / steps) * TAU;
      const r = rm + w * Math.sin(a * n + ph);
      if (i === 0) g.moveTo(c + Math.cos(a) * r, c + Math.sin(a) * r);
      else g.lineTo(c + Math.cos(a) * r, c + Math.sin(a) * r);
    }
    g.stroke();
  }
  g.fillStyle = 'rgba(30,18,8,0.6)';
  for (let i = 0; i < n; i++) {
    const a = ((i + 0.5) / n) * TAU;
    g.beginPath();
    g.arc(c + Math.cos(a) * rm, c + Math.sin(a) * rm, Math.max(0.8, P / 300), 0, TAU);
    g.fill();
  }
  g.restore();
}

// ---------------------------------------------------------------------------------------

const CLOTH_SPEC = {
  skinG: { tex: 'skinGreek', paint: (g, P) => paintSkin(g, P, SKIN.skinG, 11) },
  skinG2: { tex: 'skinGreek', tint: 'rgb(214,196,186)', paint: (g, P) => paintSkin(g, P, SKIN.skinG2, 12) },
  skinP: { tex: 'skinPersian', paint: (g, P) => paintSkin(g, P, SKIN.skinP, 13) },
  skinP2: { tex: 'skinPersian', tint: 'rgb(214,198,190)', paint: (g, P) => paintSkin(g, P, SKIN.skinP2, 14) },
  faceG: { tex: 'skinGreek', paint: (g, P) => paintSkin(g, P, SKIN.skinG, 15), face: true },
  faceA: { tex: 'skinGreek', paint: (g, P) => paintSkin(g, P, SKIN.skinG, 16), face: true },
  faceS: { tex: 'skinPersian', tint: 'rgb(236,226,216)', paint: (g, P) => paintSkin(g, P, 0xa77a58, 17), face: true },
  hair: { paint: (g, P) => paintLocks(g, P, 0x3a2818, 18) },
  linen: { tex: 'linen', paint: (g, P) => paintCloth(g, P, 0xd8ceb4, 19, 0.7), deco: paintLinen },
  crimson: { tex: 'crimson', paint: (g, P) => paintCloth(g, P, 0x8a1c16, 20), deco: (g, P) => paintFolds(g, P, 100) },
  leather: { tex: 'leather', paint: (g, P) => paintLeather(g, P, 0x6e4a2c, 21) },
  leatherDark: { tex: 'leather', tint: 'rgb(130,110,100)', paint: (g, P) => paintLeather(g, P, 0x3e2a1c, 22) },
  wood: { tex: 'wood', paint: (g, P) => paintWood(g, P, 0x8a6a45, 23) },
  woodDark: { tex: 'wood', tint: 'rgb(150,125,110)', paint: (g, P) => paintWood(g, P, 0x5a4029, 24) },
  // darker and more saturated than raw straw: a weathered shield, not the brightest thing in view
  wicker: { tex: 'wicker', tint: 'rgb(199,186,180)', paint: (g, P) => paintWicker(g, P, 0x83653a, 25), deco: (g, P) => paintWickerWear(g, P, 43) },
  felt: { tex: 'felt', tint: 'rgb(220,196,150)', paint: (g, P) => noiseFill(g.canvas, 0xa8956e, [18, 16, 12], 6, 4, 26, true) },
  robeA: { tex: 'persianRobeA', paint: (g, P) => paintPattern(g, P, 'robeA', 27) },
  robeB: { tex: 'persianRobeB', paint: (g, P) => paintPattern(g, P, 'robeB', 28) },
  robeC: { tex: 'persianRobeC', paint: (g, P) => paintPattern(g, P, 'robeC', 29) },
  leopard: { paint: (g, P) => paintLeopard(g, P, 30) },
  tunicRed: { tex: 'linen', tint: '#9c3a26', paint: (g, P) => paintCloth(g, P, 0x8e3622, 31), deco: (g, P) => paintFolds(g, P, 101) },
  tunicBlue: { tex: 'linen', tint: '#4a5a86', paint: (g, P) => paintCloth(g, P, 0x3c4a72, 32), deco: (g, P) => paintFolds(g, P, 102) },
  tunicOchre: { tex: 'linen', tint: '#b88a3a', paint: (g, P) => paintCloth(g, P, 0xa67a34, 33), deco: (g, P) => paintFolds(g, P, 103) },
  // the face inside a Corinthian helmet: in deep shade, only the eyes catch light
  faceH: { tex: 'skinGreek', paint: (g, P) => paintSkin(g, P, SKIN.skinG, 34), face: true },
  trouserDiamond: { paint: (g, P) => paintPattern(g, P, 'trouserDiamond', 35) },
  trouserStripe: { paint: (g, P) => paintPattern(g, P, 'trouserStripe', 36) },
  turban: { paint: (g, P) => paintPattern(g, P, 'turban', 37) },
  feltDark: { tex: 'felt', tint: 'rgb(150,110,80)', paint: (g, P) => noiseFill(g.canvas, 0x7a5a3a, [16, 12, 10], 6, 4, 38, true) },
  straw: { paint: (g, P) => paintStraw(g, P, 39) },
  dogskin: { paint: (g, P) => paintHair(g, P, 0x6a4a30, 40) },
  wool: { paint: (g, P) => paintCloth(g, P, 0x9a8a6c, 41), deco: (g, P) => paintFolds(g, P, 107) },
  horsehair: { paint: (g, P) => paintStrands(g, P, 0x6a1a12, 42) },
  faceC: { tex: 'skinGreek', tint: 'rgb(226,206,190)', paint: (g, P) => paintSkin(g, P, 0x9a6a4a, 44), face: true },
  skinC: { tex: 'skinGreek', tint: 'rgb(226,206,190)', paint: (g, P) => paintSkin(g, P, 0x9a6a4a, 45) },
  fleece: { tex: 'felt', tint: 'rgb(236,228,210)', paint: (g, P) => paintHair(g, P, 0xd6ccb4, 46) },
  ash: { tex: 'linen', tint: 'rgb(112,118,128)', paint: (g, P) => paintCloth(g, P, 0x5c626c, 47, 0.7), deco: (g, P) => paintFolds(g, P, 113) },
  faceY: { tex: 'skinGreek', paint: (g, P) => paintSkin(g, P, SKIN.skinG, 72), face: true },
  faceF: { tex: 'skinGreek', tint: 'rgb(250,236,224)', paint: (g, P) => paintSkin(g, P, 0xc8977a, 73), face: true },
  faceO: { tex: 'skinGreek', tint: 'rgb(220,200,186)', paint: (g, P) => paintSkin(g, P, 0x9a6a4c, 74), face: true },
  // a man of middle years, burnt by sun and salt
  faceW: { tex: 'skinGreek', tint: 'rgb(236,214,196)', paint: (g, P) => paintSkin(g, P, 0xa67048, 75), face: true },
  skinF: { tex: 'skinGreek', tint: 'rgb(250,236,224)', paint: (g, P) => paintSkin(g, P, 0xc8977a, 76) },
  hairWhite: { paint: (g, P) => paintLocks(g, P, 0xc2bcb0, 77) },
  // undyed linen: warm, a little grey, never paper-white
  linenPlain: { tex: 'linen', tint: 'rgb(222,208,180)', paint: (g, P) => paintCloth(g, P, 0xc8bb9a, 78, 0.7), deco: (g, P) => paintFolds(g, P, 104) },
  linenPurple: { tex: 'linen', tint: 'rgb(222,208,180)', paint: (g, P) => paintCloth(g, P, 0xc8bb9a, 79, 0.7), deco: (g, P) => (paintFolds(g, P, 105), paintBorder(g, P, 'rgba(92,30,86,0.95)', { top: true })) },
  woolRed: { paint: (g, P) => paintCloth(g, P, 0x7e3a28, 80, 1.3), deco: (g, P) => (paintFolds(g, P, 106), paintBorder(g, P, 'rgba(40,24,20,0.85)', { h: 0.05, at: 0.03 })) },
  patched: { paint: paintPatched, deco: (g, P) => paintFolds(g, P, 111) },
  boarTusk: { paint: paintBoarTusk },
  peplosW: { paint: (g, P) => paintPeplos(g, P, 0xe4e2dc, 'rgba(190,150,60,0.95)', 'rgba(160,150,170,0.5)', 81), deco: (g, P) => paintFolds(g, P, 108) },
  peplosA: { paint: (g, P) => paintPeplos(g, P, 0x3a4a78, 'rgba(200,160,70,0.95)', 'rgba(220,200,150,0.55)', 82), deco: (g, P) => paintFolds(g, P, 109) },
  aegis: { paint: paintAegis },
  flowers: { paint: paintFlowers },
  rags: { paint: paintRags, deco: (g, P) => paintFolds(g, P, 112) },
  oxhide: { paint: (g, P) => paintOxhide(g, P, 0xdccfb2, 0x2a1c14, 84) },
  oxhideRed: { paint: (g, P) => paintOxhide(g, P, 0xd8c8a8, 0x7c3c1f, 85) },
  mycKilt: { paint: paintMycKilt, deco: (g, P) => paintFolds(g, P, 110) },
  hairFair: { paint: (g, P) => paintLocks(g, P, 0x9c7440, 86) },
};

const METAL_SPEC = {
  bronze: { tex: 'bronze', paint: (g, P) => paintMetal(g, P, 0xb8873e, 51), metal: 1, rough: 0.34 },
  bronzeDark: { tex: 'bronze', tint: 'rgb(190,170,140)', paint: (g, P) => paintMetal(g, P, 0x8e6a36, 52), metal: 1, rough: 0.46 },
  // The Iliad's blades and spearheads are bronze: the 'iron' tiles are a blade's paler, brighter
  // alloy and its shadowed fittings (the names are the part builders', shared with the later ages).
  iron: { paint: (g, P) => paintMetal(g, P, 0xd8ac62, 53), metal: 0.75, rough: 0.32 },
  gold: { paint: (g, P) => paintMetal(g, P, 0xd9ab45, 54, false), metal: 1, rough: 0.28 },
  silver: { paint: (g, P) => paintMetal(g, P, 0xc8c8cc, 55, false), metal: 1, rough: 0.3 },
  scaleBronze: { tex: 'scale', paint: (g, P) => paintScale(g, P, 0xb08040, 56), metal: 1, rough: 0.48 },
  scaleIron: { tex: 'scale', tint: 'rgb(150,150,155)', paint: (g, P) => paintScale(g, P, 0x808084, 57), metal: 1, rough: 0.52 },
  ironDark: { paint: (g, P) => paintMetal(g, P, 0x7a5a30, 58), metal: 1, rough: 0.5 },
  greave: { tex: 'bronze', paint: (g, P) => paintMetal(g, P, 0xb8873e, 59), metal: 1, rough: 0.33, deco: paintGreave },
  helmet: { tex: 'bronze', paint: (g, P) => paintMetal(g, P, 0xb8873e, 60), metal: 1, rough: 0.3, deco: paintHelmet },
  achillesShield: { paint: paintAchillesShield, metal: 1, rough: 0.3 },
  dendra: { paint: paintDendra, metal: 1, rough: 0.32 },
  scaleGold: { tex: 'scale', tint: 'rgb(255,226,160)', paint: (g, P) => paintScale(g, P, 0xd0a050, 94), metal: 1, rough: 0.36 },
  bronzeBright: { paint: (g, P) => paintMetal(g, P, 0xd09a48, 95), metal: 1, rough: 0.24 },
};
for (const b of BLAZONS) METAL_SPEC[b] = { tex: b, paint: (g, P) => paintBlazon(g, P, b, 61), metal: 1, rough: 0.36, blazon: b, deco: paintAspisRim };
// the Homeric devices have no shared texture: painted here
for (const b of ['blazonOctopus', 'blazonDolphin', 'blazonBird', 'blazonSpiral']) METAL_SPEC[b] = { paint: (g, P) => paintBlazon(g, P, b, 61), metal: 1, rough: 0.36, blazon: b, deco: paintAspisRim };

function placeTile(atlasCtx, tileCanvas, x0, y0, T, gutter) {
  const P = tileCanvas.width;
  atlasCtx.save();
  atlasCtx.beginPath();
  atlasCtx.rect(x0, y0, T, T);
  atlasCtx.clip();
  for (let dy = -1; dy <= 1; dy++) {
    for (let dx = -1; dx <= 1; dx++) atlasCtx.drawImage(tileCanvas, x0 + gutter + dx * P, y0 + gutter + dy * P);
  }
  atlasCtx.restore();
}

function getTex(ctx, name, used) {
  try {
    const t = ctx.textures && ctx.textures.get ? ctx.textures.get(name) : null;
    if (t && used) used.add(name);
    return t || null;
  } catch (err) {
    return null;
  }
}

/** Shared textures the atlas reads that something else reads later (viewmodel.js: its aspis). */
const KEEP_SOURCES = new Set(['blazonFly']);

/**
 * Builds one tile canvas (P×P) for a spec. Shield faces also get a paint mask (the emblem and
 * the rim decoration on a transparent ground), so their paint can be made non-metallic in the
 * roughness/metalness atlas without reading pixels back from a canvas.
 */
function buildTile(ctx, name, spec, P, used) {
  const cv = makeCanvas(P, P);
  const g = cv.getContext('2d');
  const ext = spec.tex ? getTex(ctx, spec.tex, used) : null;
  let mask = null;
  if (spec.blazon) {
    // emblems are painted on a transparent ground: lay the bronze first
    const br = getTex(ctx, 'bronze', used);
    if (!(br && drawExternal(g, br, P))) paintMetal(g, P, 0xb88a42, 61);
    mask = makeCanvas(P, P);
    const mg = mask.getContext('2d');
    if (!(ext && drawExternal(mg, ext, P))) blazonShapes(mg, P, spec.blazon);
    g.drawImage(mask, 0, 0);
    if (spec.deco) spec.deco(mg, P);
  } else {
    const used = ext ? drawExternal(g, ext, P, spec.reps || 1) : false;
    if (used) {
      if (spec.tint) tint(g, P, spec.tint);
    } else {
      spec.paint(g, P);
    }
  }
  if (spec.face) paintFace(g, P, name);
  if (spec.deco) spec.deco(g, P);
  return { cv, mask };
}

/**
 * Roughness (G) / metalness (B) tile for a metal tile: the spec's roughness with a little
 * variation, and paint (from the mask) as a rough dielectric. Draw calls only, no readback.
 */
function ormTile(spec, P2, mask, seed) {
  const out = makeCanvas(P2, P2);
  const g = out.getContext('2d');
  const r0 = Math.round(spec.rough * 255);
  // spec.metal < 1 (a blade): some of the bronze's own colour shows whatever the sky mirrors
  const m0 = Math.round((spec.metal ?? 1) * 255);
  g.fillStyle = `rgb(255,${r0},${m0})`;
  g.fillRect(0, 0, P2, P2);
  const r = rng(seed);
  for (let i = 0; i < 40; i++) {
    const v = Math.max(0, Math.min(255, r0 + Math.round((r() - 0.5) * 70)));
    g.fillStyle = `rgba(255,${v},${m0},0.35)`;
    const x = r() * P2, y = r() * P2, s = P2 * (0.05 + r() * 0.2);
    g.beginPath();
    g.arc(x, y, s, 0, Math.PI * 2);
    g.fill();
  }
  if (mask) {
    const m = makeCanvas(P2, P2);
    const mg = m.getContext('2d');
    mg.drawImage(mask, 0, 0, P2, P2);
    mg.globalCompositeOperation = 'source-in';
    mg.fillStyle = 'rgb(255,184,0)';
    mg.fillRect(0, 0, P2, P2);
    g.drawImage(m, 0, 0);
  }
  return out;
}

const BLOOD_LEVELS = [0, 0.35, 0.65, 1];

/**
 * Texel of a skeleton's bone texture that holds the body's blood-stain seed: the first one past
 * the bone matrices (characters.js writes it once; bone updates never reach it). Per instance at
 * no per-draw cost, while the materials stay shared.
 */
export const BLOOD_SEED_TEXEL = BONES.length * 4;

/**
 * Shared onBeforeCompile: blood splatter in bind space (follows the body as it moves), offset
 * per body by its seed so two corpses of a kind never carry the same stains; and the two cheap
 * terms that set a body off from the ground it stands on: the sky's light along the edges turned
 * from the eye (a rim, LOOK.rim, strongest on edges that face up), and the ground's own shade
 * on the shins and the hems (from the bind-space height, so it costs no texture and no pass).
 */
function bloodCompile(shader) {
  shader.uniforms.uBlood = this.userData.uBlood;
  shader.uniforms.uRim = LOOK.rim;
  shader.vertexShader = shader.vertexShader
    .replace('#include <common>', '#include <common>\nvarying vec3 vBindPos;\nvarying float vBloodSeed;\nvarying float vGround;')
    .replace(
      '#include <begin_vertex>',
      `#include <begin_vertex>
vBindPos = position;
vBloodSeed = 0.0;
vGround = 1.0;
#ifdef USE_SKINNING
vGround = clamp( position.y * 1.25, 0.0, 1.0 );
{
  int bSize = textureSize( boneTexture, 0 ).x;
  int bj = ${BLOOD_SEED_TEXEL};
  if ( bj < bSize * bSize ) vBloodSeed = texelFetch( boneTexture, ivec2( bj % bSize, bj / bSize ), 0 ).x;
}
#endif`,
    );
  shader.fragmentShader = shader.fragmentShader
    .replace(
      '#include <common>',
      `#include <common>
varying vec3 vBindPos;
varying float vBloodSeed;
varying float vGround;
uniform float uBlood;
uniform vec3 uRim;
float bHash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float bNoise(vec3 x) {
  vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(bHash(i), bHash(i + vec3(1,0,0)), f.x), mix(bHash(i + vec3(0,1,0)), bHash(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(bHash(i + vec3(0,0,1)), bHash(i + vec3(1,0,1)), f.x), mix(bHash(i + vec3(0,1,1)), bHash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float bloodMask() {
  if (uBlood <= 0.0) return 0.0;
  vec3 p = vBindPos;
  vec3 q = p + vec3(vBloodSeed * 7.1, vBloodSeed * 1.9, vBloodSeed * 3.3);
  float n = bNoise(q * vec3(11.0, 5.0, 11.0)) * 0.65 + bNoise(q * 31.0) * 0.35;
  // Wounds stain the torso; the head and legs stay mostly clean (a dead man is stained, not dyed).
  float torso = smoothstep(0.6, 1.0, p.y) * (1.0 - 0.85 * smoothstep(1.32, 1.48, p.y));
  float region = torso * (0.75 + 0.25 * sign(p.z)) + 0.2;
  float thr = 1.02 - uBlood * 0.32;
  return smoothstep(thr, thr + 0.06, n * region + 0.12 * uBlood);
}`,
    )
    .replace(
      '#include <map_fragment>',
      `#include <map_fragment>
float bMask = bloodMask();
diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.17, 0.012, 0.008), bMask * 0.82);`,
    )
    .replace(
      '#include <metalnessmap_fragment>',
      `#include <metalnessmap_fragment>
metalnessFactor = mix(metalnessFactor, 0.0, bMask);`,
    )
    .replace(
      '#include <roughnessmap_fragment>',
      `#include <roughnessmap_fragment>
roughnessFactor = mix(roughnessFactor, 0.3, bMask);`,
    )
    .replace(
      '#include <aomap_fragment>',
      `#include <aomap_fragment>
float gShade = vGround * vGround * ( 3.0 - 2.0 * vGround );
reflectedLight.indirectDiffuse *= 0.5 + 0.5 * gShade;
reflectedLight.directDiffuse *= 0.84 + 0.16 * gShade;`,
    )
    .replace(
      '#include <opaque_fragment>',
      `float rimF = 1.0 - saturate( dot( normal, normalize( vViewPosition ) ) );
rimF *= rimF * rimF;
outgoingLight += uRim * ( rimF * ( 0.6 + 0.4 * dot( normal, viewMatrix[ 1 ].xyz ) ) ) * ( 0.08 + 0.92 * diffuseColor.rgb );
#include <opaque_fragment>`,
    );
}

/**
 * Lazily builds the atlases and the shared materials. Returns
 * { cloth: [mat×4 blood levels], metal: [mat×4], props: [cloth0, metal0], rects, T }.
 */
export function buildMaterials(ctx) {
  const quality = ctx.quality || 'medium';
  const { cloth: clothRects, metal: metalRects, T, g: gutter } = atlasRects(quality);
  const P = T - gutter * 2;
  const clothCv = makeCanvas(COLS_C * T, ROWS_C * T);
  const cg = clothCv.getContext('2d');
  const used = new Set();
  CLOTH_TILES.forEach((name, i) => {
    const { cv } = buildTile(ctx, name, CLOTH_SPEC[name], P, used);
    placeTile(cg, cv, (i % COLS_C) * T, Math.floor(i / COLS_C) * T, T, gutter);
  });
  const metalCv = makeCanvas(COLS_M * T, ROWS_M * T);
  const mg = metalCv.getContext('2d');
  const half = Math.max(32, T / 2), gh = Math.max(1, gutter / 2), P2 = half - gh * 2;
  const ormCv = makeCanvas(COLS_M * half, ROWS_M * half);
  const og = ormCv.getContext('2d');
  METAL_TILES.forEach((name, i) => {
    const spec = METAL_SPEC[name];
    const { cv, mask } = buildTile(ctx, name, spec, P, used);
    const x = i % COLS_M, y = Math.floor(i / COLS_M);
    placeTile(mg, cv, x * T, y * T, T, gutter);
    placeTile(og, ormTile(spec, P2, mask, 70 + i), x * half, y * half, half, gh);
  });
  const aniso = quality === 'high' ? 8 : 4;
  const mk = (cv, srgb) => {
    const t = new THREE.CanvasTexture(cv);
    t.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
    t.anisotropy = aniso;
    t.generateMipmaps = true;
    t.minFilter = THREE.LinearMipmapLinearFilter;
    t.magFilter = THREE.LinearFilter;
    t.needsUpdate = true;
    return t;
  };
  const clothTex = mk(clothCv, true), metalTex = mk(metalCv, true), ormTex = mk(ormCv, false);
  // The atlases hold their own copies now: the source textures (atlas-only) can be freed.
  for (const name of used) {
    if (KEEP_SOURCES.has(name)) continue;
    try {
      ctx.textures.release?.(name);
    } catch (err) {
      console.warn('characters: texture release failed', name, err);
    }
  }
  const cloth = [], metal = [];
  for (const level of BLOOD_LEVELS) {
    const c = new THREE.MeshStandardMaterial({ map: clothTex, roughness: 0.82, metalness: 0 });
    c.name = `chr-cloth-${level}`;
    c.userData.uBlood = { value: level };
    c.onBeforeCompile = bloodCompile;
    cloth.push(c);
    const m = new THREE.MeshStandardMaterial({ map: metalTex, roughnessMap: ormTex, metalnessMap: ormTex, roughness: 1, metalness: 1 });
    m.name = `chr-metal-${level}`;
    m.userData.uBlood = { value: level };
    m.onBeforeCompile = bloodCompile;
    metal.push(m);
  }
  return { cloth, metal, rects: { ...clothRects, ...metalRects }, T, textures: [clothTex, metalTex, ormTex], levels: BLOOD_LEVELS };
}
