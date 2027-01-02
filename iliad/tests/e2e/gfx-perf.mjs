// Graphics cost proxies in a crowded fight: draw calls, triangles, shader programs, textures and
// geometries held by the renderer, for chapters 6 and 8 in one view on each quality.
// Usage: node iliad/tests/e2e/gfx-perf.mjs <first|third> [qualities=low,medium,high] [chapters=6,8]
import { launch } from './lib.mjs';

const [, , view = 'first', quals = 'low,medium,high', chapters = '6,8'] = process.argv;
const l = await launch();
try {
  for (const q of quals.split(',')) {
    const page = await l.newPage({ width: 960, height: 540 });
    await page.goto(`${l.game}?manual=1&seed=7&nohud=1&quality=${q}${view === 'third' ? '&view=third' : ''}`);
    await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 180000 });
    for (const day of chapters.split(',').map(Number)) {
      const r = await page.evaluate((day) => {
        const g = window.__game, c = g.ctx;
        g.startBattle(day);
        g.step(30);
        c.waves.stop();
        c.ai.clear();
        c.ai.ensureAllies?.();
        const p = c.player, fx = -Math.sin(p.yaw), fz = -Math.cos(p.yaw);
        const kinds = ['trojan', 'trojanLord', 'trojanShield', 'trojan', 'trojanSkirmisher', 'trojanArcher', 'trojan', 'trojanShield', 'hector', 'trojan', 'trojanLord', 'trojan'];
        kinds.forEach((k, i) => {
          const side = (i - (kinds.length - 1) / 2) * 1.2, d = 3 + (i % 3) * 1.5;
          g.spawn(k, p.pos.x + fx * d + fz * side, p.pos.z + fz * d - fx * side);
        });
        g.step(60);
        const info = c.renderer.info;
        return { ...g.stats(), textures: info.memory.textures, geometries: info.memory.geometries, errors: g.errors.length };
      }, day);
      console.log(`${view} ${q} chapter ${day}: calls=${r.calls} tris=${r.triangles} programs=${r.programs} textures=${r.textures} geometries=${r.geometries} actors=${r.actors} errors=${r.errors}`);
    }
    await page.close();
  }
} finally {
  await l.close();
}
