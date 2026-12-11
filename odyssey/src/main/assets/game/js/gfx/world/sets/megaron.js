/**
 * Set 'megaron' (STORY.md ch. 14; Od. 21–22): the hall of Odysseus on Ithaca, a Mycenaean
 * megaron 24 m long (z) and 12 m wide under a beamed roof 6 m up. The great doorway with its
 * stone threshold (22.2) is at the +Z end, where the player stands; the round painted hearth
 * between four red columns tapering downward sits in the back half under the smoke hole; a
 * painted plaster floor of netted and waved squares; walls frescoed with a veined dado, a band
 * of running spirals, griffins and lilies on red, and a half-rosette frieze. The suitors'
 * tables and high-backed thronoi run along both long walls, with mixing bowls by the hearth;
 * the raised side door to the storeroom passage is in the right wall (22.126–143). Twelve
 * double axes stand upright in a trench along the axis (21.120–123): their rings make one
 * straight, level line from 5 m in front of the threshold, for an arrow loosed from it.
 *
 * Draw calls: floor, walls, wood, plain (painted/plastered/stone), bronze, flames, daylight,
 * sunbeam = 8.
 */
import { createNoise } from '../../../core/noise.js';
import { createRng } from '../../../core/math.js';
import { makeKit, sstep } from './kit-indoor.js';

const HX = 6; // half width (inner face of the long walls)
const HZ = 12; // half length (inner faces of the end walls)
const H = 6; // ceiling
const HEARTH = [0, -3.5];
const HEARTH_R = 1.75;
const COL_D = 2.4; // columns at hearth ± COL_D in x and z
const DOOR_HW = 1.6;
const DOOR_H = 3.8;
const SIDE_DOOR = { z0: -7.6, z1: -6.4, sill: 1.0, top: 3.2 };
const RING_Y = 1.2;
const RING_Z0 = 6.6;
const RING_STEP = 0.5;
const HOLE = { x0: -1.2, x1: 1.2, z0: HEARTH[1] - 1.2, z1: HEARTH[1] + 1.2, top: 7.6 };

// --- Paintings -------------------------------------------------------------------------

const PLASTER = '#eadcbd';
const RED = '#a83a26';
const DEEP_RED = '#7c2417';
const OCHRE = '#c98f35';
const BLUE = '#3f6d9a';
const BLACK = '#211a16';

function paintFloor(g, w) {
  // 4 × 4 squares of 1 m: Pylos-style painted plaster, each square with its own pattern.
  const c = w / 4;
  g.fillStyle = PLASTER;
  g.fillRect(0, 0, w, w);
  let s = 11;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  const motifs = [0, 1, 2, 3, 0, 2, 1, 4, 3, 0, 4, 1, 2, 4, 3, 1];
  for (let j = 0; j < 4; j++) {
    for (let i = 0; i < 4; i++) {
      const x0 = i * c + 14;
      const y0 = j * c + 14;
      const cw = c - 28;
      g.save();
      g.beginPath();
      g.rect(x0, y0, cw, cw);
      g.clip();
      const m = motifs[j * 4 + i];
      if ((i + j) % 2) {
        g.fillStyle = '#e3cfa6';
        g.fillRect(x0, y0, cw, cw);
      }
      g.lineCap = 'round';
      if (m === 0) {
        // Net: blue lattice with red knots.
        g.strokeStyle = BLUE;
        g.lineWidth = 4;
        for (let k = -cw; k < cw * 2; k += 26) {
          g.beginPath(); g.moveTo(x0 + k, y0); g.lineTo(x0 + k + cw, y0 + cw); g.stroke();
          g.beginPath(); g.moveTo(x0 + k, y0 + cw); g.lineTo(x0 + k + cw, y0); g.stroke();
        }
        g.fillStyle = RED;
        for (let a = 0; a < cw; a += 26) for (let b = 13; b < cw; b += 26) { g.beginPath(); g.arc(x0 + b, y0 + a, 3.5, 0, 7); g.fill(); }
      } else if (m === 1) {
        // Waves: ochre and red lines.
        for (let k = 0; k < 9; k++) {
          g.strokeStyle = k % 3 === 0 ? RED : OCHRE;
          g.lineWidth = k % 3 === 0 ? 5 : 3;
          g.beginPath();
          for (let x = 0; x <= cw; x += 4) g.lineTo(x0 + x, y0 + 14 + k * 24 + Math.sin(x * 0.06 + k) * 7);
          g.stroke();
        }
      } else if (m === 2) {
        // Zigzags (chevrons), red on cream, black edges.
        for (let k = 0; k < 7; k++) {
          g.strokeStyle = k % 2 ? BLACK : RED;
          g.lineWidth = k % 2 ? 2 : 6;
          g.beginPath();
          for (let x = 0, up = 0; x <= cw; x += 18, up ^= 1) g.lineTo(x0 + x, y0 + 20 + k * 32 + (up ? -10 : 10));
          g.stroke();
        }
      } else if (m === 3) {
        // Scales (overlapping arcs), blue with black outline.
        for (let r = 0; r < 9; r++) {
          for (let k = -1; k < 8; k++) {
            const cx = x0 + k * 32 + (r % 2) * 16;
            const cy = y0 + r * 26;
            g.fillStyle = r % 3 === 1 ? '#6c93b8' : BLUE;
            g.strokeStyle = BLACK;
            g.lineWidth = 2;
            g.beginPath(); g.arc(cx, cy, 17, 0, Math.PI); g.fill(); g.stroke();
          }
        }
      } else {
        // A rosette.
        const cx = x0 + cw / 2, cy = y0 + cw / 2;
        for (let k = 0; k < 12; k++) {
          const a = (k / 12) * Math.PI * 2;
          g.fillStyle = k % 2 ? RED : BLUE;
          g.beginPath(); g.ellipse(cx + Math.cos(a) * 46, cy + Math.sin(a) * 46, 34, 13, a, 0, 7); g.fill();
        }
        g.fillStyle = OCHRE;
        g.beginPath(); g.arc(cx, cy, 22, 0, 7); g.fill();
        g.strokeStyle = BLACK; g.lineWidth = 3; g.stroke();
      }
      g.restore();
    }
  }
  // Red grid between the squares, with a thin black inner line.
  g.strokeStyle = RED;
  g.lineWidth = 16;
  for (let k = 0; k <= 4; k++) {
    g.beginPath(); g.moveTo(k * c, 0); g.lineTo(k * c, w); g.stroke();
    g.beginPath(); g.moveTo(0, k * c); g.lineTo(w, k * c); g.stroke();
  }
  // Wear: scuffs and grime.
  for (let k = 0; k < 1400; k++) {
    g.fillStyle = rnd() < 0.7 ? 'rgba(60,40,25,0.08)' : 'rgba(255,245,220,0.08)';
    g.beginPath(); g.arc(rnd() * w, rnd() * w, 2 + rnd() * 9, 0, 7); g.fill();
  }
}

function griffin(g, cx, base, s, f) {
  // A Mycenaean griffin (Pylos, Knossos): a lion's body, an eagle's head with an open hooked
  // beak and a plume of curls, and a great sickle wing raised from the shoulder.
  g.save();
  g.translate(cx, base);
  g.scale(f * s, s);
  g.lineJoin = 'round';
  g.lineCap = 'round';
  const body = '#efe2c4';
  const line = (w) => { g.strokeStyle = BLACK; g.lineWidth = w; };
  // Tail, curling up behind.
  line(0.03);
  g.beginPath(); g.moveTo(-0.55, -0.6); g.bezierCurveTo(-0.85, -0.6, -0.95, -0.85, -0.82, -1.0); g.bezierCurveTo(-0.75, -1.08, -0.66, -1.0, -0.72, -0.94); g.stroke();
  // Far legs (darker).
  g.fillStyle = '#cdbb98';
  line(0.016);
  for (const [x, lean] of [[-0.38, 0.06], [0.32, 0.1]]) {
    g.beginPath(); g.moveTo(x - 0.06, -0.5); g.lineTo(x + lean - 0.04, -0.03); g.lineTo(x + lean + 0.1, 0); g.lineTo(x + 0.06, -0.5); g.closePath(); g.fill(); g.stroke();
  }
  // Body: deep chest, slim waist, haunch.
  g.fillStyle = body;
  g.beginPath();
  g.moveTo(-0.6, -0.62);
  g.bezierCurveTo(-0.6, -0.78, -0.3, -0.72, 0.0, -0.7);
  g.bezierCurveTo(0.25, -0.72, 0.42, -0.85, 0.5, -0.72);
  g.bezierCurveTo(0.58, -0.55, 0.5, -0.4, 0.3, -0.38);
  g.bezierCurveTo(0.1, -0.44, -0.15, -0.44, -0.35, -0.38);
  g.bezierCurveTo(-0.55, -0.38, -0.66, -0.5, -0.6, -0.62);
  g.fill(); g.stroke();
  // Near legs with paws.
  for (const [x, lean] of [[-0.48, -0.04], [0.22, 0.02]]) {
    g.beginPath(); g.moveTo(x - 0.07, -0.48); g.lineTo(x + lean - 0.04, -0.03); g.lineTo(x + lean + 0.11, 0); g.lineTo(x + 0.07, -0.46); g.closePath(); g.fill(); g.stroke();
  }
  // Neck and head.
  g.beginPath();
  g.moveTo(0.32, -0.7);
  g.bezierCurveTo(0.36, -0.9, 0.42, -1.05, 0.5, -1.12);
  g.bezierCurveTo(0.62, -1.2, 0.72, -1.14, 0.7, -1.04);
  g.bezierCurveTo(0.62, -0.95, 0.58, -0.8, 0.54, -0.62);
  g.closePath(); g.fill(); g.stroke();
  // Open hooked beak.
  g.fillStyle = OCHRE;
  g.beginPath(); g.moveTo(0.68, -1.13); g.bezierCurveTo(0.8, -1.15, 0.86, -1.08, 0.82, -1.0); g.lineTo(0.76, -1.06); g.lineTo(0.69, -1.06); g.closePath(); g.fill(); g.stroke();
  g.beginPath(); g.moveTo(0.69, -1.03); g.lineTo(0.78, -1.0); g.lineTo(0.7, -0.99); g.closePath(); g.fill(); g.stroke();
  g.fillStyle = BLACK;
  g.beginPath(); g.arc(0.62, -1.11, 0.018, 0, 7); g.fill();
  // Plume of curls from the crown.
  g.strokeStyle = BLUE;
  g.lineWidth = 0.028;
  for (let k = 0; k < 4; k++) {
    const x = 0.56 - k * 0.04, y = -1.17;
    g.beginPath(); g.moveTo(x, y); g.bezierCurveTo(x - 0.05, y - 0.15 - k * 0.04, x - 0.2 - k * 0.05, y - 0.15 - k * 0.03, x - 0.17 - k * 0.05, y - 0.06 - k * 0.02); g.stroke();
  }
  // The wing: a great sickle raised from the shoulder, blue with ochre and white feather bands.
  const wing = () => {
    g.beginPath();
    g.moveTo(0.3, -0.7);
    g.bezierCurveTo(0.2, -1.1, -0.05, -1.45, -0.45, -1.6);
    g.bezierCurveTo(-0.3, -1.42, -0.25, -1.3, -0.22, -1.18);
    g.bezierCurveTo(-0.12, -1.0, -0.05, -0.85, 0.02, -0.7);
    g.closePath();
  };
  g.fillStyle = BLUE;
  wing(); g.fill();
  g.save();
  wing(); g.clip();
  for (let k = 0; k < 7; k++) {
    g.strokeStyle = k % 2 ? PLASTER : OCHRE;
    g.lineWidth = 0.035;
    g.beginPath(); g.moveTo(0.35 - k * 0.1, -0.68 - k * 0.14); g.lineTo(-0.15 - k * 0.07, -0.72 - k * 0.12); g.stroke();
  }
  g.restore();
  line(0.016);
  wing(); g.stroke();
  // A spiral at the wing root.
  g.strokeStyle = RED;
  g.lineWidth = 0.022;
  g.beginPath();
  for (let a = 0; a < Math.PI * 3.5; a += 0.3) g.lineTo(0.2 + Math.cos(a) * a * 0.012, -0.72 + Math.sin(a) * a * 0.012);
  g.stroke();
  // Adder marks along the body.
  g.fillStyle = RED;
  for (let k = 0; k < 6; k++) { g.beginPath(); g.ellipse(-0.42 + k * 0.14, -0.55 + (k % 2) * 0.05, 0.035, 0.018, 0.5, 0, 7); g.fill(); }
  g.restore();
}

function lily(g, cx, base, s) {
  g.save();
  g.translate(cx, base);
  g.scale(s, s);
  g.strokeStyle = '#2f5d3a';
  g.lineWidth = 0.025;
  g.beginPath(); g.moveTo(0, 0); g.bezierCurveTo(0.03, -0.4, -0.03, -0.8, 0, -1.05); g.stroke();
  g.fillStyle = PLASTER;
  g.strokeStyle = BLACK;
  g.lineWidth = 0.014;
  for (const a of [-1, 0, 1]) {
    g.beginPath();
    g.moveTo(0, -1.05);
    g.quadraticCurveTo(a * 0.2, -1.2, a * 0.22 + (a === 0 ? 0 : 0), -1.38 + Math.abs(a) * 0.1);
    g.quadraticCurveTo(a * 0.05, -1.2, 0, -1.05);
    g.fill(); g.stroke();
  }
  g.fillStyle = OCHRE;
  g.beginPath(); g.arc(0, -1.06, 0.04, 0, 7); g.fill();
  g.restore();
}

function paintFresco(g, w, h) {
  // 12 m × 6 m of wall; y in metres from the floor → canvas rows.
  const pm = w / 12;
  const Y = (m) => h - m * pm;
  const band = (m0, m1, col) => { g.fillStyle = col; g.fillRect(0, Y(m1), w, Y(m0) - Y(m1)); };
  band(0, 6, PLASTER);
  // Dado: veined panels of imitation stone.
  band(0, 0.15, DEEP_RED);
  let s = 5;
  const rnd = () => ((s = (s * 16807) % 2147483647) / 2147483647);
  for (let k = 0; k < 12; k++) {
    g.fillStyle = k % 2 ? OCHRE : '#b8644a';
    g.fillRect(k * pm + 6, Y(0.88), pm - 12, Y(0.17) - Y(0.88));
    g.strokeStyle = k % 2 ? '#7a4a1e' : '#5a2418';
    g.lineWidth = 3;
    for (let v = 0; v < 5; v++) {
      g.beginPath();
      let x = k * pm + 10 + rnd() * (pm - 20);
      g.moveTo(x, Y(0.86));
      for (let y = 0.86; y > 0.18; y -= 0.06) { x += (rnd() - 0.5) * 22; g.lineTo(Math.min(Math.max(x, k * pm + 8), k * pm + pm - 8), Y(y)); }
      g.stroke();
    }
  }
  band(0.88, 0.94, BLACK);
  band(0.94, 0.98, PLASTER);
  // Running spirals.
  band(0.98, 1.38, '#e8d6ae');
  {
    const yc = Y(1.18);
    const step = pm * 0.42;
    for (let x = step / 2; x < w + step; x += step) {
      g.strokeStyle = BLUE;
      g.lineWidth = 5;
      g.beginPath();
      for (let a = 0; a < Math.PI * 4.2; a += 0.2) {
        const r = 4 + a * 3.1;
        g.lineTo(x + Math.cos(a) * r, yc + Math.sin(a) * r);
      }
      g.stroke();
      g.strokeStyle = BLACK;
      g.lineWidth = 3;
      g.beginPath(); g.moveTo(x, yc - 44); g.bezierCurveTo(x + step * 0.4, yc - 44, x + step * 0.6, yc + 44, x + step, yc + 44); g.stroke();
    }
  }
  band(1.38, 1.44, BLACK);
  band(1.44, 1.5, RED);
  // Main field: griffins and lilies on red.
  band(1.5, 3.62, '#b04a30');
  for (let k = 0; k < 4; k++) {
    const x0 = k * 3 * pm;
    griffin(g, x0 + 0.85 * pm, Y(1.62), pm * 1.25, 1);
    lily(g, x0 + 1.5 * pm, Y(1.55), pm * 1.25);
    griffin(g, x0 + 2.15 * pm, Y(1.62), pm * 1.25, -1);
    lily(g, x0 + 2.95 * pm, Y(1.55), pm * 1.0);
  }
  band(3.62, 3.68, BLACK);
  band(3.68, 3.72, PLASTER);
  // Half-rosette and triglyph frieze.
  band(3.72, 4.18, BLUE);
  {
    const unit = pm * 0.5;
    for (let x = 0; x < w; x += unit) {
      g.fillStyle = PLASTER;
      for (let k = 0; k < 3; k++) g.fillRect(x + 6 + k * 14, Y(4.16), 8, Y(3.74) - Y(4.16));
      for (const top of [true, false]) {
        const cx = x + unit * 0.72;
        const cy = top ? Y(4.18) : Y(3.72);
        g.fillStyle = top ? RED : OCHRE;
        g.beginPath(); g.arc(cx, cy, unit * 0.26, top ? 0 : Math.PI, top ? Math.PI : Math.PI * 2); g.fill();
        g.strokeStyle = BLACK; g.lineWidth = 2.5; g.stroke();
      }
    }
  }
  band(4.18, 4.24, BLACK);
  band(4.24, 4.3, RED);
  // Upper wall: plaster, faintly mottled.
  for (let k = 0; k < 900; k++) {
    g.fillStyle = 'rgba(90,60,40,0.05)';
    g.beginPath(); g.arc(rnd() * w, rnd() * Y(4.3), 3 + rnd() * 14, 0, 7); g.fill();
  }
}

// --- Build ---------------------------------------------------------------------------

export function build(api) {
  const { THREE } = api;
  const kit = makeKit(api);
  const N = createNoise(2112);
  const R = createRng(2120);
  const group = new THREE.Group();

  const floorTex = kit.canvasTex(1024, 1024, paintFloor);
  const frescoTex = kit.canvasTex(2048, 1024, paintFresco);
  const floorMat = kit.mat('hallFloor', { map: floorTex, roughness: 0.75 });
  const wallMat = kit.mat('hallWall', { map: frescoTex, roughness: 0.92 });
  const woodMat = kit.mat('hallWood', { map: kit.woodTex('#6b4a2c', '#3a2414', '#8c6a46'), roughness: 0.8 });
  const plainMat = kit.mat('hallPlain', { roughness: 0.82 });
  const bronzeMat = kit.mat('hallBronze', { color: 0xd8a868, metalness: 0.85, roughness: 0.38 });
  const dayMat = kit.glowMat(new THREE.Color(1.0, 0.94, 0.82).multiplyScalar(1.5));

  const soot = (y) => 0.86 - 0.5 * sstep(3.8, 6, y);

  // --- Floor ---
  {
    const b = kit.bucket();
    const g = new THREE.PlaneGeometry(HX * 2, HZ * 2 + 1.2, 24, 50).rotateX(-Math.PI / 2);
    g.translate(0, 0, 0.6);
    const uv = g.attributes.uv;
    const pa = g.attributes.position;
    for (let i = 0; i < pa.count; i++) uv.setXY(i, (pa.getX(i) + HX) / 4, (pa.getZ(i) + HZ) / 4);
    b.add(g, {
      color: (x, y, z) => {
        const d = Math.hypot(x - HEARTH[0], z - HEARTH[1]);
        const ash = 1 - 0.4 * sstep(3.6, 1.8, d);
        const edge = 0.8 + 0.2 * sstep(HX, HX - 1.5, Math.abs(x));
        const grime = 0.9 + 0.1 * N.noise3(x * 0.4, 0, z * 0.4);
        const t = ash * edge * grime;
        return [t, t * 0.97, t * 0.92];
      },
      ao: (x, y, z) => 0.7 + 0.3 * sstep(HX, HX - 1.2, Math.abs(x)) * sstep(HZ, HZ - 1.2, Math.abs(z)),
    });
    group.add(b.mesh(floorMat, { name: 'hallFloor' }));
  }

  // --- Walls ---
  {
    const b = kit.bucket();
    // A wall quad from (x0,z0) to (x1,z1), y0..y1, facing `inward`; u continues `u0` metres in.
    const quad = (x0, z0, x1, z1, y0, y1, u0 = 0) => {
      const len = Math.hypot(x1 - x0, z1 - z0);
      const sx = Math.max(1, Math.ceil(len / 1)), sy = Math.max(1, Math.ceil((y1 - y0) / 0.5));
      const g = new THREE.PlaneGeometry(1, 1, sx, sy);
      const pa = g.attributes.position;
      const uv = g.attributes.uv;
      for (let i = 0; i < pa.count; i++) {
        const u = pa.getX(i) + 0.5;
        const v = pa.getY(i) + 0.5;
        const y = y0 + (y1 - y0) * v;
        pa.setXYZ(i, x0 + (x1 - x0) * u, y, z0 + (z1 - z0) * u);
        uv.setXY(i, (u0 + u * len) / 12, y / H);
      }
      // The plane's front faces cross(run, up): inward for runs with the room on their left.
      g.computeVertexNormals();
      b.add(g, {
        color: (x, y) => { const t = soot(y); return [t, t * 0.97, t * 0.93]; },
        ao: (x, y, z) => {
          const corner = Math.min(HX - Math.abs(x), HZ - Math.abs(z));
          return (0.75 + 0.25 * sstep(0, 0.9, y)) * (0.8 + 0.2 * sstep(0, 1.2, corner)) * (0.85 + 0.15 * sstep(H, H - 0.8, y));
        },
      });
    };
    quad(-HX, -HZ, HX, -HZ, 0, H);
    // Right wall (x = +HX), back to front, with the raised side door.
    quad(HX, -HZ, HX, SIDE_DOOR.z0, 0, H, 12);
    quad(HX, SIDE_DOOR.z0, HX, SIDE_DOOR.z1, 0, SIDE_DOOR.sill, 12 + HZ + SIDE_DOOR.z0);
    quad(HX, SIDE_DOOR.z0, HX, SIDE_DOOR.z1, SIDE_DOOR.top, H, 12 + HZ + SIDE_DOOR.z0);
    quad(HX, SIDE_DOOR.z1, HX, HZ, 0, H, 12 + HZ + SIDE_DOOR.z1);
    // Front wall (z = +HZ), right to left, with the great doorway.
    quad(HX, HZ, DOOR_HW, HZ, 0, H, 0);
    quad(DOOR_HW, HZ, -DOOR_HW, HZ, DOOR_H, H, HX - DOOR_HW);
    quad(-DOOR_HW, HZ, -HX, HZ, 0, H, HX + DOOR_HW);
    // Left wall (x = −HX), front to back.
    quad(-HX, HZ, -HX, -HZ, 0, H, 3);
    group.add(b.mesh(wallMat, { name: 'hallWalls' }));
  }

  // --- Wood: ceiling, beams, door frames and leaves, tables, thronoi, axe hafts, logs ---
  const tables = [];
  const chairs = [];
  {
    const b = kit.bucket();
    const wc = (t) => [t, t * 0.95, t * 0.9];
    const box = (x, y, z, sx, sy, sz, t = 0.85, rot = [0, 0, 0], ao = 0.9) =>
      b.add(new THREE.BoxGeometry(sx, sy, sz), { pos: [x, y, z], rot, color: wc(t), ao, uvScale: [Math.max(sx, sz), Math.max(sy, 0.3)] });
    // Ceiling boards around the smoke hole (facing down).
    const ceil = (x0, x1, z0, z1) => {
      const g = new THREE.PlaneGeometry(x1 - x0, z1 - z0, 2, 4).rotateX(Math.PI / 2);
      const uv = g.attributes.uv;
      for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * (x1 - x0) * 0.25, uv.getY(i) * (z1 - z0) * 3);
      b.add(g, { pos: [(x0 + x1) / 2, H, (z0 + z1) / 2], color: (x, y, z) => { const t = 0.35 + 0.15 * sstep(3, 9, Math.hypot(x, z - HEARTH[1])); return wc(t); }, ao: 0.8 });
    };
    ceil(-HX, HX, -HZ, HOLE.z0);
    ceil(-HX, HX, HOLE.z1, HZ);
    ceil(-HX, HOLE.x0, HOLE.z0, HOLE.z1);
    ceil(HOLE.x1, HX, HOLE.z0, HOLE.z1);
    // Cross beams every 2 m, and two long beams over the columns.
    for (let z = -HZ + 1; z < HZ; z += 2) {
      if (z > HOLE.z0 - 0.3 && z < HOLE.z1 + 0.3) continue;
      box(0, H - 0.18, z, HX * 2, 0.36, 0.3, 0.42);
    }
    for (const x of [-COL_D, COL_D]) box(x, H - 0.5, 0, 0.42, 0.4, HZ * 2, 0.45);
    // Great doorway: jambs, lintel, and the two leaves folded back against the inner wall.
    box(-DOOR_HW - 0.15, DOOR_H / 2, HZ + 0.3, 0.3, DOOR_H, 0.8, 0.7);
    box(DOOR_HW + 0.15, DOOR_H / 2, HZ + 0.3, 0.3, DOOR_H, 0.8, 0.7);
    box(0, DOOR_H + 0.15, HZ + 0.3, DOOR_HW * 2 + 0.6, 0.3, 0.8, 0.7);
    for (const sx of [-1, 1]) {
      box(sx * (DOOR_HW + 0.35 + 0.8), DOOR_H / 2 - 0.05, HZ - 0.1, DOOR_HW, DOOR_H - 0.2, 0.09, 0.6);
      // Bronze-studded cross bars are bronze; the bars here.
      box(sx * (DOOR_HW + 0.35 + 0.8), 1.0, HZ - 0.16, DOOR_HW - 0.1, 0.12, 0.05, 0.5);
      box(sx * (DOOR_HW + 0.35 + 0.8), 2.8, HZ - 0.16, DOOR_HW - 0.1, 0.12, 0.05, 0.5);
    }
    // Side door frame (raised).
    const sdz = (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2;
    const sdh = SIDE_DOOR.top - SIDE_DOOR.sill;
    box(HX + 0.05, SIDE_DOOR.sill + sdh / 2, SIDE_DOOR.z0 - 0.1, 0.5, sdh, 0.2, 0.6);
    box(HX + 0.05, SIDE_DOOR.sill + sdh / 2, SIDE_DOOR.z1 + 0.1, 0.5, sdh, 0.2, 0.6);
    box(HX + 0.05, SIDE_DOOR.top + 0.1, sdz, 0.5, 0.2, SIDE_DOOR.z1 - SIDE_DOOR.z0 + 0.4, 0.6);
    // Tables and thronoi of the suitors along the long walls.
    const left = [-9.5, -6.0, -2.0, 1.8, 5.4];
    const right = [-10.0, -3.6, 0.4, 4.6];
    for (const [side, zs] of [[-1, left], [1, right]]) {
      for (const z of zs) {
        const tx = side * 4.35;
        tables.push([tx, z]);
        box(tx, 0.74, z, 0.85, 0.06, 2.1, 0.75);
        for (const dx of [-0.34, 0.34]) for (const dz of [-0.95, 0.95]) box(tx + dx, 0.36, z + dz, 0.07, 0.72, 0.07, 0.6);
        for (const dz of [-0.5, 0.5]) {
          const cx = side * 5.3;
          const cz = z + dz;
          chairs.push([cx, cz]);
          box(cx, 0.46, cz, 0.55, 0.06, 0.52, 0.8);
          for (const lx of [-0.22, 0.22]) for (const lz of [-0.2, 0.2]) box(cx + lx, 0.22, cz + lz, 0.05, 0.46, 0.05, 0.55);
          // High back against the wall, leaning a little.
          box(cx + side * 0.27, 1.05, cz, 0.06, 1.15, 0.5, 0.75, [0, 0, side * 0.08]);
          // Footstool.
          box(cx - side * 0.5, 0.1, cz, 0.3, 0.12, 0.42, 0.7);
        }
      }
    }
    // Axe hafts, upright in the trench.
    for (let i = 0; i < 12; i++) {
      const z = RING_Z0 - i * RING_STEP;
      b.add(new THREE.CylinderGeometry(0.022, 0.026, RING_Y - 0.06 + 0.2, 6), { pos: [0, (RING_Y - 0.06 - 0.2) / 2, z], color: wc(0.7), ao: 0.9 });
    }
    // Logs on the hearth.
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * Math.PI * 2;
      b.add(new THREE.CylinderGeometry(0.08, 0.1, 1.3, 6), {
        pos: [HEARTH[0] + Math.cos(a) * 0.45, 0.24, HEARTH[1] + Math.sin(a) * 0.45], rot: [0, -a, Math.PI / 2 - 0.18],
        color: (x, y) => (y < 0.3 ? [0.2, 0.12, 0.08] : [0.35, 0.26, 0.18]), ao: 0.7,
      });
    }
    group.add(b.mesh(woodMat, { name: 'hallWood' }));
  }

  // --- Plain (vertex-painted): columns, hearth, threshold and stone, kraters, fleeces, trench ---
  {
    const b = kit.bucket();
    const stone = [0.66, 0.63, 0.57];
    // Columns: red shafts tapering downward, black cushion capitals, stone bases.
    for (const sx of [-1, 1]) {
      for (const sz of [-1, 1]) {
        const x = HEARTH[0] + sx * COL_D;
        const z = HEARTH[1] + sz * COL_D;
        b.add(new THREE.CylinderGeometry(0.55, 0.6, 0.22, 16), { pos: [x, 0.11, z], color: stone, ao: (px, y) => 0.7 + 0.3 * sstep(0, 0.2, y) });
        const shaftH = H - 0.22 - 0.95;
        const shaft = new THREE.CylinderGeometry(0.34, 0.25, shaftH, 20, 6);
        b.add(shaft, {
          pos: [x, 0.22 + shaftH / 2, z],
          color: (px, y, pz) => { const t = (0.9 + 0.1 * N.noise3(px * 3, y * 0.7, pz * 3)) * soot(y + 0.5); return [0.62 * t, 0.12 * t, 0.07 * t]; },
          ao: (px, y) => 0.75 + 0.25 * sstep(0.2, 1.2, y),
        });
        const capY = 0.22 + shaftH;
        b.add(new THREE.CylinderGeometry(0.36, 0.36, 0.08, 20), { pos: [x, capY + 0.04, z], color: [0.12, 0.05, 0.04], ao: 0.85 });
        b.add(kit.vessel([[0, 0], [0.36, 0], [0.5, 0.18], [0.56, 0.34], [0.5, 0.42], [0, 0.42]], 20), { pos: [x, capY + 0.08, z], color: [0.1, 0.08, 0.07], ao: 0.85 });
        b.add(new THREE.BoxGeometry(1.1, 0.42, 1.1), { pos: [x, H - 0.21, z], color: [0.18, 0.1, 0.07], ao: 0.85 });
      }
    }
    // The hearth: a low round clay platform with a painted rim, ash and embers in the middle.
    {
      const prof = [[HEARTH_R + 0.02, 0.0], [HEARTH_R, 0.22], [HEARTH_R - 0.05, 0.27], [1.32, 0.26], [1.25, 0.12], [0.0, 0.12]];
      const g = kit.vessel(prof, 64);
      b.add(g, {
        pos: [HEARTH[0], 0, HEARTH[1]],
        color: (x, y, z) => {
          const r = Math.hypot(x - HEARTH[0], z - HEARTH[1]);
          if (r < 1.28) { const e = sstep(0.6, 0.0, r); return [0.03 + e * 0.25, 0.025 + e * 0.06, 0.02]; }
          const a = Math.atan2(z - HEARTH[1], x - HEARTH[0]);
          // Outer face: a running band of red flame tongues on white; the top cream with a red ring.
          if (r > HEARTH_R - 0.03) return Math.sin(a * 24) > 0.2 ? [0.62, 0.16, 0.1] : [0.9, 0.85, 0.74];
          return r > 1.55 ? [0.62, 0.16, 0.1] : [0.88, 0.82, 0.7];
        },
        ao: (x, y) => 0.75 + 0.25 * sstep(0, 0.2, y),
      });
    }
    // The great threshold: a long slab of worn stone through the doorway (22.2).
    b.add(new THREE.BoxGeometry(DOOR_HW * 2 + 0.7, 0.1, 1.5), { pos: [0, 0.03, HZ + 0.35], color: [0.7, 0.67, 0.6], ao: 0.9 });
    // The steps up to the raised side door.
    for (let k = 0; k < 3; k++) {
      const top = ((k + 1) / 3) * SIDE_DOOR.sill;
      const depth = 0.9 - k * 0.3;
      b.add(new THREE.BoxGeometry(depth, top, SIDE_DOOR.z1 - SIDE_DOOR.z0 + 0.2), { pos: [HX - depth / 2, top / 2, (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2], color: stone, ao: 0.85 });
    }
    // The passage beyond the side door: dark.
    b.add(new THREE.PlaneGeometry(1.6, 2.6).rotateY(-Math.PI / 2), { pos: [HX + 1.2, SIDE_DOOR.sill + 1.1, (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2], color: [0.03, 0.025, 0.02], ao: 1 });
    b.add(new THREE.PlaneGeometry(1.4, 1.4).rotateX(-Math.PI / 2), { pos: [HX + 0.6, SIDE_DOOR.sill, (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2], color: [0.3, 0.28, 0.25], ao: 0.6 });
    // The smoke-hole lantern: plastered shaft walls up to the sky.
    const lh = HOLE.top - H;
    const lw = HOLE.x1 - HOLE.x0;
    for (const [px, pz, ry] of [[0, HOLE.z0, 0], [0, HOLE.z1, Math.PI], [HOLE.x0, HEARTH[1], Math.PI / 2], [HOLE.x1, HEARTH[1], -Math.PI / 2]]) {
      b.add(new THREE.PlaneGeometry(lw, lh), { pos: [px, H + lh / 2, pz], rot: [0, ry, 0], color: (x, y) => { const t = 0.25 + 0.5 * sstep(H, HOLE.top, y); return [t, t * 0.95, t * 0.9]; }, ao: 1 });
    }
    // The trench of the axes: heaped earth along the axis.
    {
      const len = RING_Z0 - (RING_Z0 - 11 * RING_STEP) + 0.8;
      const g = new THREE.CylinderGeometry(0.2, 0.2, len, 8, 1, false, 0, Math.PI).rotateX(Math.PI / 2).rotateZ(Math.PI / 2);
      b.add(g, { pos: [0, -0.12, RING_Z0 - 11 * RING_STEP / 2], scl: [1, 1.0, 1], color: [0.32, 0.25, 0.18], ao: 0.8 });
    }
    // Mixing bowls (kraters) on stands, by the hearth and at the back.
    const krater = (x, z, s) => {
      const prof = [[0, 0], [0.22, 0], [0.18, 0.05], [0.1, 0.18], [0.14, 0.24], [0.38, 0.38], [0.46, 0.56], [0.44, 0.72], [0.5, 0.78], [0.46, 0.8], [0.4, 0.74]];
      b.add(kit.vessel(prof, 20), {
        pos: [x, 0.0, z], scl: s,
        color: (px, y) => {
          const h = y / s;
          if (h > 0.7) return [0.12, 0.08, 0.06];
          if (h > 0.48 && h < 0.62) return Math.sin(Math.atan2(z - 0, px - x) * 10) > 0 ? [0.12, 0.08, 0.06] : [0.75, 0.38, 0.2];
          if (h > 0.36 && h < 0.4) return [0.12, 0.08, 0.06];
          return [0.78, 0.48, 0.3];
        },
        ao: (px, y) => 0.7 + 0.3 * sstep(0, 0.4 * s, y),
      });
      b.add(new THREE.CircleGeometry(0.4, 16).rotateX(-Math.PI / 2), { pos: [x, 0.74 * s, z], scl: s, color: [0.18, 0.03, 0.04], ao: 1 });
      for (const sx of [-1, 1]) b.add(new THREE.TorusGeometry(0.1, 0.025, 5, 10), { pos: [x + sx * 0.46 * s, 0.6 * s, z], rot: [0, Math.PI / 2, 0], scl: s, color: [0.12, 0.08, 0.06], ao: 0.9 });
    };
    krater(-1.2, -7.4, 1.1);
    krater(1.3, -7.6, 1.1);
    krater(-3.4, 8.2, 0.9);
    // Fleeces on the thronoi.
    for (const [cx, cz] of chairs) {
      const g = kit.lumpy(new THREE.SphereGeometry(1, 8, 5), N, 0.15, 5, cx + cz);
      b.add(g, { pos: [cx, 0.51, cz], scl: [0.3, 0.05, 0.3], color: [0.85, 0.8, 0.7], ao: 0.9 });
    }
    // Bread and meat on the tables (22.20: food falls to the floor when Antinous is struck).
    for (const [tx, tz] of tables) {
      for (let k = 0; k < 3; k++) {
        b.add(new THREE.SphereGeometry(0.09, 7, 5), { pos: [tx + (R.next() - 0.5) * 0.4, 0.8, tz + (k - 1) * 0.6 + (R.next() - 0.5) * 0.2], scl: [1, 0.55, 1.2], color: k === 1 ? [0.55, 0.25, 0.15] : [0.78, 0.6, 0.38], ao: 0.85 });
      }
    }
    group.add(b.mesh(plainMat, { name: 'hallPlain' }));
  }

  // --- Bronze: double axes with their rings, braziers, cups ---
  const rings = [];
  {
    const b = kit.bucket();
    const shape = new THREE.Shape();
    shape.moveTo(0, 0.035);
    shape.quadraticCurveTo(0.1, 0.04, 0.2, 0.13);
    shape.quadraticCurveTo(0.25, 0, 0.2, -0.13);
    shape.quadraticCurveTo(0.1, -0.04, 0, -0.035);
    shape.quadraticCurveTo(-0.1, -0.04, -0.2, -0.13);
    shape.quadraticCurveTo(-0.25, 0, -0.2, 0.13);
    shape.quadraticCurveTo(-0.1, 0.04, 0, 0.035);
    const axeHead = () => new THREE.ExtrudeGeometry(shape, { depth: 0.014, bevelEnabled: false, curveSegments: 6 }).translate(0, 0, -0.007);
    for (let i = 0; i < 12; i++) {
      const z = RING_Z0 - i * RING_STEP;
      rings.push([0, RING_Y, z]);
      b.add(axeHead(), { pos: [0, 0.82, z], color: [1, 1, 1], ao: 1 });
      // The ring at the haft end, its hole facing along the hall.
      b.add(new THREE.TorusGeometry(0.06, 0.013, 6, 18), { pos: [0, RING_Y, z], color: [0.95, 0.9, 0.85], ao: 1 });
      b.add(new THREE.CylinderGeometry(0.03, 0.03, 0.08, 8), { pos: [0, 0.8, z], color: [0.9, 0.85, 0.8], ao: 1 });
    }
    // Tripod braziers (lampteres, 18.307–311).
    for (const [x, z] of [[-3.0, 8.6], [3.0, 8.6], [-3.6, -10.6], [3.6, -10.6]]) {
      b.add(kit.vessel([[0, 0.9], [0.3, 0.92], [0.42, 1.12], [0.4, 1.14], [0.28, 0.98], [0, 0.98]], 14), { pos: [x, 0, z], color: [0.75, 0.6, 0.5], ao: 0.9 });
      for (let k = 0; k < 3; k++) {
        const a = (k / 3) * Math.PI * 2;
        b.add(new THREE.CylinderGeometry(0.02, 0.025, 1.0, 5), { pos: [x + Math.cos(a) * 0.17, 0.48, z + Math.sin(a) * 0.17], rot: [Math.sin(a) * 0.3, 0, -Math.cos(a) * 0.3], color: [0.7, 0.55, 0.45], ao: 0.9 });
      }
    }
    // Cups on the tables.
    for (const [tx, tz] of tables) {
      for (let k = 0; k < 2; k++) {
        b.add(kit.vessel([[0, 0], [0.04, 0], [0.015, 0.02], [0.015, 0.07], [0.07, 0.1], [0.08, 0.14], [0.07, 0.14], [0, 0.11]], 10), { pos: [tx + (k ? 0.2 : -0.2), 0.77, tz + (k ? -0.3 : 0.45)], color: [1, 0.85, 0.5], ao: 1 });
      }
    }
    group.add(b.mesh(bronzeMat, { name: 'hallBronze' }));
  }

  // --- Fire: the hearth and the braziers ---
  {
    const fl = [];
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * Math.PI * 2;
      const r = i === 0 ? 0 : 0.32;
      fl.push({ pos: [HEARTH[0] + Math.cos(a) * r, 0.25, HEARTH[1] + Math.sin(a) * r], w: 0.7 - r * 0.7, h: 1.5 - r * 1.4, seed: i * 1.9 });
    }
    fl.push({ pos: [HEARTH[0], 0.5, HEARTH[1]], w: 3.4, h: 3.4, glow: true, seed: 3 });
    for (const [x, z] of [[-3.0, 8.6], [3.0, 8.6], [-3.6, -10.6], [3.6, -10.6]]) {
      fl.push({ pos: [x, 1.05, z], w: 0.4, h: 0.6, seed: x * z });
      fl.push({ pos: [x + 0.08, 1.05, z - 0.06], w: 0.3, h: 0.45, seed: x * z + 2 });
      fl.push({ pos: [x, 1.25, z], w: 1.4, h: 1.4, glow: true, seed: x });
    }
    group.add(kit.flames(fl));
  }

  // --- Daylight: the doorway at the player's back and the sky over the smoke hole ---
  {
    const b = kit.bucket();
    b.add(new THREE.PlaneGeometry(DOOR_HW * 2 + 0.4, DOOR_H + 0.4).rotateY(Math.PI), { pos: [0, DOOR_H / 2, HZ + 0.75], color: [1, 1, 1], ao: 1 });
    b.add(new THREE.PlaneGeometry(HOLE.x1 - HOLE.x0, HOLE.z1 - HOLE.z0).rotateX(Math.PI / 2), { pos: [0, HOLE.top, HEARTH[1]], color: [0.8, 0.88, 1.0], ao: 1 });
    const day = b.mesh(dayMat, { name: 'hallDaylight' });
    day.material.vertexColors = true;
    group.add(day);
  }
  // A shaft of sunlight through the smoke and the hole, falling past the hearth.
  {
    const top = [[HOLE.x0, HOLE.z0], [HOLE.x1, HOLE.z0], [HOLE.x1, HOLE.z1], [HOLE.x0, HOLE.z1]];
    const off = [1.6, 0.9];
    const pos = [];
    const col = [];
    const idx = [];
    for (let k = 0; k < 4; k++) {
      const a = top[k];
      const c = top[(k + 1) % 4];
      const base = pos.length / 3;
      pos.push(a[0], H, a[1], c[0], H, c[1], c[0] * 1.15 + off[0], 0, c[1] * 1.0 + off[1] + HEARTH[1] * 0.0, a[0] * 1.15 + off[0], 0, a[1] + off[1]);
      col.push(0.022, 0.02, 0.015, 0.022, 0.02, 0.015, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0);
      idx.push(base, base + 1, base + 2, base, base + 2, base + 3);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
    g.setIndex(idx);
    const m = new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false });
    m.name = 'hallSunbeam';
    const beam = new THREE.Mesh(g, m);
    beam.name = 'hallSunbeam';
    beam.renderOrder = 4;
    kit.freeze(beam);
    group.add(beam);
  }

  // --- Colliders (nothing on the axe line: x = 0, y ≈ 1.2, z from the threshold to the hearth) ---
  const colliders = [
    { type: 'box', min: [HEARTH[0] - HEARTH_R, 0, HEARTH[1] - HEARTH_R], max: [HEARTH[0] + HEARTH_R, 0.4, HEARTH[1] + HEARTH_R] },
  ];
  for (const sx of [-1, 1]) for (const sz of [-1, 1]) {
    const x = HEARTH[0] + sx * COL_D, z = HEARTH[1] + sz * COL_D;
    colliders.push({ type: 'box', min: [x - 0.38, 0, z - 0.38], max: [x + 0.38, H, z + 0.38] });
  }
  for (const [tx, tz] of tables) {
    const s = Math.sign(tx);
    colliders.push({ type: 'box', min: [s > 0 ? tx - 0.45 : -HX, 0, tz - 1.1], max: [s > 0 ? HX : tx + 0.45, 0.8, tz + 1.1] });
  }
  for (const [x, z] of [[-1.2, -7.4], [1.3, -7.6], [-3.4, 8.2], [-3.0, 8.6], [3.0, 8.6], [-3.6, -10.6], [3.6, -10.6]]) {
    colliders.push({ type: 'box', min: [x - 0.4, 0, z - 0.4], max: [x + 0.4, 1.0, z + 0.4] });
  }
  // The side-door steps (walkable as an obstacle only; actors go round to the door marker).
  colliders.push({ type: 'box', min: [HX - 0.9, 0, SIDE_DOOR.z0 - 0.1], max: [HX, SIDE_DOOR.sill, SIDE_DOOR.z1 + 0.1] });

  const fx = api.fireLights;
  const hearthCol = new THREE.Color(1.0, 0.62, 0.3);
  const brazierCol = new THREE.Color(1.0, 0.66, 0.36);

  return {
    group,
    preset: 'hall',
    // Dust turning in the sunbeam from the smoke hole, and sparks going up from the hearth.
    ambient: [
      { kind: 'motes', count: 250, anchor: [0.8, 3.0, HEARTH[1] + 0.45], box: [4.4, 6, 4.4], beam: { a: [0, H, HEARTH[1]], b: [1.6, 0, HEARTH[1] + 0.9], r: 1.5 } },
      { kind: 'embers', count: 150, anchor: [HEARTH[0], 0.35, HEARTH[1]], box: [1.1, 3.6, 1.1] },
    ],
    bounds: { minX: -HX + 0.5, maxX: HX - 0.5, minZ: -HZ + 0.5, maxZ: HZ - 0.1 },
    actorBounds: { minX: -HX + 0.4, maxX: HX - 0.4, minZ: -HZ + 0.4, maxZ: HZ - 0.3 },
    colliders,
    ground: () => 0,
    markers: {
      threshold: [0, 0, HZ - 0.35],
      axeRings: rings,
      storeroom: [HX - 1.3, 0, (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2],
      storeroomDoor: [HX + 0.3, SIDE_DOOR.sill, (SIDE_DOOR.z0 + SIDE_DOOR.z1) / 2],
      suitors: [0, 0, -8.6],
      antinous: [-5.3, 0, 5.9],
      hearth: [HEARTH[0], 0, HEARTH[1]],
      tables: tables.map(([x, z]) => [x, 0, z]),
      seats: chairs.map(([x, z]) => [x, 0, z]),
    },
    onShow() {
      fx[0].position.set(HEARTH[0], 1.3, HEARTH[1]);
      fx[0].color.copy(hearthCol);
      fx[0].distance = 32;
      fx[0].decay = 2;
      fx[1].position.set(0, 2.2, 8.4);
      fx[1].color.copy(brazierCol);
      fx[1].distance = 20;
      fx[1].decay = 2;
    },
    update(dt, t) {
      const f = kit.flicker(t, 0);
      fx[0].intensity = 55 * f;
      fx[1].intensity = 9 * kit.flicker(t, 4.2);
      if (api.ambient) api.ambient.flicker = f;
    },
  };
}
