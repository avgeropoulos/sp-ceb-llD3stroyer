// The title's Battles screen (ui/menus.js): every part of the campaign listed, the days not yet
// reached locked, and a pick starting that battle (day and part). 800×360, landscape.
// Usage: node spartan/tests/e2e/battles.mjs [outDir]
import { launch } from './lib.mjs';
import { DAYS } from '../../src/main/assets/game/js/game/campaign.js';

const OUT = process.argv[2] || null;
const results = [];
function check(name, ok, detail = '') {
  results.push({ name, ok: !!ok, detail });
  console.log(`${ok ? 'PASS' : 'FAIL'}  ${name}${detail ? `  (${detail})` : ''}`);
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const l = await launch();
try {
  const page = await l.newPage({ width: 800, height: 360, mobile: true });
  // Day II reached: Day III still locked.
  await page.addInitScript(() => {
    window.__booted = true;
    try { localStorage.setItem('thermopylae.best', JSON.stringify({ score: 900, kills: 12, day: 2 })); } catch (e) { /* none */ }
  });
  await page.goto(`${l.game}?quality=low`);
  await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 180000 });
  await sleep(2500);
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const shoot = async (name) => { if (OUT) await page.screenshot({ path: `${OUT}/${name}.png` }); };

  const title = await ev(() => {
    const out = [];
    for (const b of document.querySelectorAll('#menus .mn-title .mn-title-row button')) {
      const r = b.getBoundingClientRect();
      if (r.width > 0) out.push({ act: b.dataset.act, l: r.left, r: r.right, t: r.top, b: r.bottom });
    }
    return out;
  });
  const overlap = title.some((a, i) => title.some((b, j) => i < j && a.l < b.r - 1 && b.l < a.r - 1 && a.t < b.b - 1 && b.t < a.b - 1));
  const inView = title.every((b) => b.l >= 0 && b.r <= 800 && b.b <= 360);
  check('the title shows Battles, every title button on screen and none overlapping', title.some((b) => b.act === 'battles') && !overlap && inView, JSON.stringify(title.map((b) => b.act)));
  await shoot('01-title');

  await ev(() => document.querySelector('#menus .mn-title [data-act="battles"]').click());
  await sleep(800);
  const list = await ev(() => [...document.querySelectorAll('#menus .mn-battle')].map((b) => ({ t: b.querySelector('b').textContent, locked: b.disabled })));
  check('Battles lists every part of the campaign', list.length === DAYS.length && list.every((x, i) => x.t === DAYS[i].title), JSON.stringify(list.map((x) => x.t)));
  check('days reached are open, later days locked', list.every((x, i) => x.locked === (DAYS[i].day > 2)), JSON.stringify(list.map((x) => x.locked)));
  await shoot('02-battles');

  // A locked battle does nothing.
  const lastLocked = DAYS.findIndex((d) => d.day === 3);
  await ev((i) => document.querySelector(`#menus .mn-battle[data-i="${i}"]`).click(), lastLocked);
  await sleep(500);
  check('tapping a locked battle starts nothing', await ev(() => window.__game.ctx.mode === 'title'));

  // The Night Raid: Day II's third part.
  const raid = DAYS.findIndex((d) => d.title === 'The Night Raid');
  await ev((i) => document.querySelector(`#menus .mn-battle[data-i="${i}"]`).click(), raid);
  await page.waitForFunction(() => window.__game.ctx.mode === 'battle', null, { timeout: 60000 });
  await sleep(1500);
  const w = await ev(() => ({ mode: window.__game.ctx.mode, day: window.__game.ctx.waves.day, time: window.__game.ctx.waves.timeOfDay, entry: window.__game.ctx.waves.entryIndex }));
  check('picking the Night Raid starts Day II at nightfall', w.mode === 'battle' && w.day === 2 && w.time === 'nightfall' && w.entry === 2, JSON.stringify(w));
  await shoot('03-night-raid');

  const errors = await ev(() => window.__game.errors.slice());
  check('no page errors', errors.length === 0 && page.errors.length === 0, [...errors, ...page.errors].join(' | ').slice(0, 300));
} finally {
  await l.close();
}
const failed = results.filter((r) => !r.ok);
console.log(failed.length ? `${failed.length} FAILED of ${results.length}` : `${results.length}/${results.length} passed`);
process.exit(failed.length ? 1 : 0);
