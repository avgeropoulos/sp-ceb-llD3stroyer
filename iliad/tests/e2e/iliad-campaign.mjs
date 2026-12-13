// Plays every chapter of the Iliad to its end with a simple bot (god mode): it walks to the
// objective marker, strikes when it gets there, and cuts down any foe that comes within reach.
// Checks each chapter completes (story state 'complete'/'done') without errors.
// Usage: node iliad/tests/e2e/iliad-campaign.mjs [view=first|third] [chapters=1,2,...] [shotsDir]
import { launch } from './lib.mjs';

const view = process.argv[2] || 'first';
const only = process.argv[3] ? process.argv[3].split(',').map(Number) : [1, 2, 3, 4, 5, 6, 7];
const shots = process.argv[4] || '';
const l = await launch();
let failed = 0;
try {
  for (const day of only) {
    const page = await l.newPage({ width: 640, height: 360 });
    await page.goto(`${l.game}?manual=1&seed=7&quality=low&control=touch&view=${view}`);
    await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 240000 });
    const res = await page.evaluate(async ({ day, shots }) => {
      const g = window.__game;
      const c = g.ctx;
      const draw = c.renderer.render.bind(c.renderer);
      c.renderer.render = () => {};
      c.setMode('battle', { day });
      const story = c.story;
      const log = [];
      let lastObj = '';
      const t0 = c.time.gnow;
      const shotsAt = [];
      while (c.time.gnow - t0 < 900) {
        g.step(4, 1 / 30);
        if (c.mode !== 'battle') break;
        const p = c.player;
        p.hp = p.maxHp;
        const o = story.objective;
        const txt = o ? o.text : '';
        if (txt !== lastObj) {
          log.push(`${(c.time.gnow - t0).toFixed(0)}s ${txt}`);
          lastObj = txt;
          if (txt) shotsAt.push(txt);
        }
        if (story.state === 'complete' || story.state === 'done' || story.state === 'over' || story.state === 'failing') break;
        // nearest hostile
        let foe = null;
        let fd = 1e9;
        for (const a of c.actors) {
          if (!a.alive || a.team !== 'persian' || a.role === 'npc' || a.role === 'dummy') continue;
          const d = Math.hypot(a.pos.x - p.pos.x, a.pos.z - p.pos.z);
          if (d < fd) {
            fd = d;
            foe = a;
          }
        }
        const mp = story.markerPoint();
        let goal = null;
        if (foe && fd < 30) goal = foe.pos;
        else if (mp) goal = mp;
        if (goal && !p.moveLocked) {
          const dx = goal.x - p.pos.x;
          const dz = goal.z - p.pos.z;
          const d = Math.hypot(dx, dz);
          const step = Math.min(d, (c.story.chapter.id === "games" ? 7.6 : 6.6) * (4 / 30));
          if (d > 1.4) {
            p.pos.x += (dx / d) * step;
            p.pos.z += (dz / d) * step;
          }
          p.yaw = Math.atan2(-dx, -dz);
        }
        if (foe && fd < 2.6) {
          foe.takeHit({ damage: 60, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', point: foe.pos.clone() });
          g.action({ type: 'slash', dir: 0, power: 1 });
        } else if (mp && Math.hypot(mp.x - p.pos.x, mp.z - p.pos.z) < 2.0 && Math.floor(c.time.gnow * 2) % 2 === 0) {
          g.action({ type: 'slash', dir: 0, power: 1 });
        } else if (!mp && !foe && /Shout/.test(txt)) {
          g.action({ type: 'slash', dir: 0, power: 1 });
        }
      }
      if (shots) {
        c.renderer.render = draw;
        g.render();
      }
      return { state: story.state, t: (c.time.gnow - t0).toFixed(0), log, errors: g.errors.slice(0, 6), mode: c.mode };
    }, { day, shots });
    if (shots) await page.screenshot({ path: `${shots}/end-${view}-${day}.png` });
    const ok = (res.state === 'complete' || res.state === 'done') && !res.errors.length && !page.errors.length;
    if (!ok) failed++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} chapter ${day}: ${res.state} after ${res.t}s`);
    console.log('     ' + res.log.join('\n     '));
    if (res.errors.length) console.log(res.errors.join('\n'));
    if (page.errors.length) console.log(page.errors.slice(0, 6).join('\n'));
    await page.context().close();
  }
} finally {
  await l.close();
}
process.exitCode = failed ? 1 : 0;
