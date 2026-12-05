// Rasterises SVG icons with Chromium for tools/make_icons.py.
// Usage: node tools/render_icons.js jobs.json   (jobs: [[svgPath, pngPath, size], ...])
// A null size keeps the SVG's own size (the Play feature graphics). Nunito comes from the
// Android nurse fonts; Inter must be installed (it is in the cloud session image).
// The iOS icons must be opaque: the light, dark and tinted SVGs all paint a full background.
const fs = require('fs');
const { chromium } = require('playwright');

(async () => {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const path = require('path');
  const fontDir = path.join(__dirname, '..', 'android', 'app', 'src', 'nurse', 'res', 'font');
  const face = (w, f) => `@font-face{font-family:Nunito;font-weight:${w};src:url(data:font/ttf;base64,${
    fs.readFileSync(path.join(fontDir, f)).toString('base64')})}`;
  const css = face(400, 'nunito_regular.ttf') + face(600, 'nunito_semibold.ttf')
    + face(700, 'nunito_bold.ttf') + face(800, 'nunito_extrabold.ttf');
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  for (const [svgPath, pngPath, size] of jobs) {
    let svg = fs.readFileSync(svgPath, 'utf8');
    if (size) svg = svg.replace(/width="1024" height="1024"/, `width="${size}" height="${size}"`);
    const [, w, h] = svg.match(/width="(\d+)" height="(\d+)"/);
    await page.setViewportSize({ width: +w, height: +h });
    await page.setContent(`<html><head><style>${css}</style></head>`
      + `<body style="margin:0;background:transparent">${svg}</body></html>`);
    await page.evaluate(() => document.fonts.ready);
    await page.locator('svg').screenshot({ path: pngPath, omitBackground: true });
  }
  await browser.close();
})().catch((err) => { console.error(err); process.exit(1); });
