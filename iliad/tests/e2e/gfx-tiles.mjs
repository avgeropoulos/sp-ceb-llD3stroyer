// Graphics review: character atlas tiles as the game paints them, side by side in one PNG.
// Usage: node iliad/tests/e2e/gfx-tiles.mjs <out.png> [quality=medium] [tile ...]   (default: the faces and hair)
import fs from 'node:fs';
import { launch } from './lib.mjs';

const [, , out = 'tiles.png', quality = 'medium', ...names] = process.argv;
const tiles = names.length ? names : ['faceG', 'faceA', 'faceW', 'faceY', 'faceO', 'faceF', 'hair', 'hairFair', 'hairWhite'];
const l = await launch();
try {
  const page = await l.newPage({ width: 640, height: 360 });
  await page.goto(`${l.base}/tests/sandbox/characters-close.html?manual=1&quality=${quality}&kind=trojan`);
  await page.waitForFunction(() => window.__chars || (window.__sandbox && window.__sandbox.errors.length), null, { timeout: 60000 });
  const url = await page.evaluate(async (tiles) => {
    const { atlasRects } = await import('/src/main/assets/game/js/gfx/characters/atlas.js');
    const c = window.__chars;
    const mesh = c.visuals[0].mesh;
    const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
    const src = mats[0].map.image;
    const R = atlasRects(c.ctx.quality || 'medium');
    const S = 256;
    const cv = document.createElement('canvas');
    cv.width = S * tiles.length;
    cv.height = S;
    const g = cv.getContext('2d');
    tiles.forEach((n, i) => {
      const r = R.cloth[n];
      if (!r) return;
      const [u0, v0, u1, v1] = r;
      g.drawImage(src, u0 * src.width, (1 - v1) * src.height, (u1 - u0) * src.width, (v1 - v0) * src.height, i * S, 0, S, S);
    });
    return cv.toDataURL('image/png');
  }, tiles);
  fs.writeFileSync(out, Buffer.from(url.split(',')[1], 'base64'));
  const errs = page.errors;
  if (errs.length) console.error(errs.slice(0, 5).join('\n'));
  console.log(out, tiles.join(' '));
} finally {
  await l.close();
}
