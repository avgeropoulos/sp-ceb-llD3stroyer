// Graphics review: the same in-game shots in one view, for before/after pairs.
// Usage: node iliad/tests/e2e/gfx-shots.mjs <outDir> <prefix> <first|third> [quality=medium] [scene ...]
// Scenes: portrait (three foes at sword's length), fight (chapter 6, a crowded fight), achilles
// (chapter 8), close (one foe, morning), dusk (chapter 4's plain at dusk, Ajax), camp (chapter 7,
// the camp at dusk), moon (chapter 12's moonlit camp, then chapter 5's night raid), chapters (all 12),
// ground (four sets, the view tipped down), faces (named foes in a rank at a fighting distance).
// Prints draw calls, triangles and programs for each shot.
import fs from 'node:fs';
import path from 'node:path';
import { launch } from './lib.mjs';

const [, , outDir = '.', prefix = 'shot', view = 'first', quality = 'medium', ...wanted] = process.argv;
fs.mkdirSync(outDir, { recursive: true });
const l = await launch();
const page = await l.newPage({ width: 960, height: 540 });
const ev = (fn, arg) => page.evaluate(fn, arg);
async function shot(name) {
  const file = path.join(outDir, `${prefix}-${name}-${view}.png`);
  await page.waitForTimeout(300);
  await page.screenshot({ path: file, timeout: 300000 });
  const s = await ev(() => ({ ...window.__game.stats(), foes: window.__game.ctx.actors.length, tex: window.__game.ctx.renderer.info.memory.textures }));
  console.log(`${file} calls=${s.calls} tris=${s.triangles} programs=${s.programs} actors=${s.foes} textures=${s.tex}`);
}
const start = (day, entry = 0, frames = 40) =>
  ev(([day, entry, frames]) => {
    const g = window.__game;
    g.startBattle(day, entry);
    g.step(frames);
    if (frames < 50) {
      g.ctx.waves.stop();
      g.ctx.ai.clear();
    }
  }, [day, entry, frames]);
const ring = (kinds, r0 = 2.6, frames = 50) =>
  ev(([kinds, r0, frames]) => {
    const g = window.__game, p = g.ctx.player;
    const fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
    kinds.forEach((k, i) => {
      const side = (i - (kinds.length - 1) / 2) * 1.5;
      const d = r0 + (i % 2) * 1.6;
      g.spawn(k, p.pos.x + fx * d + fz * side, p.pos.z + fz * d - fx * side);
    });
    g.step(frames);
  }, [kinds, r0, frames]);

const scenes = {
  /** Every chapter's opening light, two foes in front: chapter-1 … chapter-13. */
  async chapters() {
    for (let day = 1; day <= 13; day++) {
      await start(day, 0, 30);
      await ring(['trojan', 'trojanLord'], 2.6, 16);
      await shot(`chapter-${day}`);
    }
  },
  async portrait() {
    await start(3, 0, 30);
    await ev(() => {
      const g = window.__game, p = g.ctx.player;
      const fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
      [['hector', -0.75, 1.7], ['trojan', 0.75, 1.8], ['paris', 0, 2.6]].forEach(([k, s, d]) => g.spawn(k, p.pos.x + fx * d + fz * s, p.pos.z + fz * d - fx * s));
      g.step(12);
    });
    await shot('portrait');
  },
  async fight() {
    await start(7, 0, 30);
    await ring(['trojan', 'trojanLord', 'trojanShield', 'trojan', 'trojanSkirmisher', 'trojanArcher', 'trojan', 'trojanShield']);
    await shot('fight');
  },
  async achilles() {
    await start(9, 0, 30);
    await ring(['hector', 'trojanLord'], 2.2, 14);
    await shot('achilles');
  },
  async close() {
    await start(3, 0, 30);
    await ring(['trojanLord'], 1.9);
    await shot('close');
  },
  async dusk() {
    await start(5, 0, 30);
    await ev(() => {
      window.__game.scene({ base: 'coast', sets: ['plain'], time: 'dusk' });
    });
    await ring(['ajax'], 2.4);
    await shot('dusk');
  },
  async camp() {
    await start(8, 0, 30);
    await ring(['trojan', 'hector', 'trojanShield'], 2.6);
    await shot('camp');
  },
  /** The ground itself, the view tipped down: the plain (chapter 3), the camp (1), under Troy's wall (4), the river (9). */
  async ground() {
    for (const [day, name] of [[3, 'plain'], [1, 'camp'], [4, 'walls'], [9, 'river']]) {
      await start(day, 0, 30);
      await ev(() => {
        const g = window.__game;
        g.ctx.player.pitch = -0.42;
        g.step(3);
      });
      await shot(`ground-${name}`);
    }
  },
  /** Faces at a fighting distance: the named men in a rank four paces off (crop the heads to judge them). */
  async faces() {
    await start(3, 0, 30);
    await ev(() => {
      const g = window.__game, p = g.ctx.player;
      const fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
      ['hector', 'paris', 'trojan', 'trojanLord', 'rhesus'].forEach((k, i) => g.spawn(k, p.pos.x + fx * 3.4 + fz * (i - 2) * 0.95, p.pos.z + fz * 3.4 - fx * (i - 2) * 0.95));
      g.step(6);
    });
    await shot('faces');
  },
  async moon() {
    await start(13, 0, 30);
    await ev(() => {
      window.__game.scene({ base: 'coast', sets: ['camp'], time: 'moonlit' });
    });
    await ring(['myrmidon', 'achilles'], 3, 20);
    await shot('moon');
    await start(6, 0, 30);
    await ring(['thracian', 'rhesus', 'thracian'], 2.4);
    await shot('moonfight');
  },
};
try {
  await page.goto(`${l.game}?manual=1&seed=7&nohud=1&quality=${quality}${view === 'third' ? '&view=third' : ''}`);
  await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 180000 });
  for (const name of wanted.length ? wanted : Object.keys(scenes)) {
    if (!scenes[name]) { console.error(`unknown scene ${name}`); continue; }
    await scenes[name]();
  }
  const errs = page.errors.concat(await ev(() => window.__game.errors));
  if (errs.length) { console.error(errs.slice(0, 8).join('\n')); process.exitCode = 1; }
} finally {
  await l.close();
}
