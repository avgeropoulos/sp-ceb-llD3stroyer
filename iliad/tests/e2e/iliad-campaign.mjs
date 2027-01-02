// Plays every chapter of the Iliad to its end with a simple bot (god mode): it walks to the
// objective marker, strikes when it gets there, and cuts down any foe that comes within reach.
// In the Duel it also raises its shield and throws its spear when told to; as Diomedes it backs away
// from Ares with its face to him, and wounds him with real bashes and overhead cuts only (its other
// blows find no opening); in the Farewell it stands still for the helmet and the prayer, and fights
// Ajax the same way; in the Ransom it follows Hermes, and stands still for the watch and to kneel.
// Checks each chapter completes without errors, then that its results card (ui/story-hud.js)
// shows its laurels and that Continue on it sends chapterComplete and sails on to the chart.
// Usage: node iliad/tests/e2e/iliad-campaign.mjs [view=first|third] [chapters=1,2,...] [shotsDir]
import { launch } from './lib.mjs';
import { CHAPTERS } from '../../src/main/assets/game/js/game/chapters.js';

const view = process.argv[2] || 'first';
const only = process.argv[3] ? process.argv[3].split(',').map(Number) : CHAPTERS.map((_, i) => i + 1);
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
      let shieldKey = false;
      let beat = -1;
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
        // The Duel: take Paris' spear on the shield, then throw at him from where he stands.
        const shieldUp = /Raise your shield/.test(txt);
        if (shieldUp !== shieldKey) {
          shieldKey = shieldUp;
          window.dispatchEvent(new KeyboardEvent(shieldUp ? 'keydown' : 'keyup', { code: 'KeyK' }));
        }
        if (shieldUp || /Throw your spear/.test(txt)) {
          if (mp) p.yaw = Math.atan2(p.pos.x - mp.x, p.pos.z - mp.z);
          if (!shieldUp && p.weapon === 'spear' && Math.floor(c.time.gnow * 2) % 2 === 0) g.action({ type: 'throw', power: 1 });
          continue;
        }
        // The Farewell: Hector stands still, for the boy's fright and for the prayer.
        // The Ransom: Priam, while the watch goes by, and before Achilles.
        if (/Take off your helmet|Pray for your son|^Stand still|^Kneel/.test(txt)) continue;
        // Diomedes gives ground: backward to the marker, his face to the god.
        if (/^Give ground/.test(txt) && mp) {
          const dx = mp.x - p.pos.x;
          const dz = mp.z - p.pos.z;
          const d = Math.hypot(dx, dz);
          const step = Math.min(d, 2.2 * (4 / 30));
          if (d > 0.5) {
            p.pos.x += (dx / d) * step;
            p.pos.z += (dz / d) * step;
          }
          if (foe) p.yaw = Math.atan2(p.pos.x - foe.pos.x, p.pos.z - foe.pos.z);
          continue;
        }
        const ajax = /blows on Ajax|^Wound Ares/.test(txt);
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
        if (ajax) {
          // the great shield turns a plain cut: bash it aside, then cut down twice
          const n = Math.floor(c.time.gnow / 0.55);
          if (fd < 2.4 && n !== beat) {
            beat = n;
            g.action(n % 3 === 0 ? { type: 'bash', power: 1 } : { type: 'slash', dir: -Math.PI / 2, power: 1 });
          }
        } else if (foe && fd < 2.6) {
          foe.takeHit({ damage: 60, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', point: foe.pos.clone() });
          g.action({ type: 'slash', dir: 0, power: 1 });
        } else if (mp && Math.hypot(mp.x - p.pos.x, mp.z - p.pos.z) < 2.0 && Math.floor(c.time.gnow * 2) % 2 === 0) {
          g.action({ type: 'slash', dir: 0, power: 1 });
        } else if (!mp && !foe && /Shout/.test(txt)) {
          g.action({ type: 'slash', dir: 0, power: 1 });
        }
      }
      // The end card, then the results card: it holds the chapter until Continue.
      let results = null;
      let continued = false;
      if (story.state === 'complete') {
        let completed = false;
        const onDone = () => {
          completed = true;
        };
        c.events.on('chapterComplete', onDone);
        const t1 = c.time.gnow;
        while (story.state === 'complete' && c.time.gnow - t1 < 15) g.step(4, 1 / 30);
        if (story.state === 'results') {
          const card = document.getElementById('story-results');
          results = { laurels: card.querySelectorAll('.sr-laurel').length, won: card.querySelectorAll('.sr-laurel.is-won').length, shown: !!c.storyHud.results };
          if (shots) {
            c.renderer.render = draw;
            g.render();
          }
          card.querySelector('[data-act="continue"]').click();
          g.step(4, 1 / 30);
          // story.finish(), then main.js sails on to the chart (at once under ?manual=1)
          continued = completed && c.mode === 'voyage';
        }
        c.events.off && c.events.off('chapterComplete', onDone);
      }
      if (shots && !results) {
        c.renderer.render = draw;
        g.render();
      }
      return { state: story.state, t: (c.time.gnow - t0).toFixed(0), log, errors: g.errors.slice(0, 6), mode: c.mode, results, continued };
    }, { day, shots });
    if (shots) await page.screenshot({ path: `${shots}/end-${view}-${day}.png` });
    const carded = !!res.results && res.results.shown && res.results.laurels === 3 && res.results.won >= 1 && res.continued;
    const ok = carded && !res.errors.length && !page.errors.length;
    if (!ok) failed++;
    const card = res.results ? `, laurels ${res.results.won}/3, continued ${res.continued}, mode ${res.mode}` : ', no results card';
    console.log(`${ok ? 'ok  ' : 'FAIL'} chapter ${day}: ${res.state} after ${res.t}s${card}`);
    console.log('     ' + res.log.join('\n     '));
    if (res.errors.length) console.log(res.errors.join('\n'));
    if (page.errors.length) console.log(page.errors.slice(0, 6).join('\n'));
    await page.context().close();
  }
} finally {
  await l.close();
}
process.exitCode = failed ? 1 : 0;
