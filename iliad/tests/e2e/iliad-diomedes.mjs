// Diomedes (Book V), two ways:
//   shots: the campaign bot (god mode) plays the chapter and stops for a picture at each moment:
//     the haze, the mist lifted, Aphrodite, her wound, the retreat, Ares, an opening, a wound, his
//     going up, the end card and the laurels.
//   pad: the fight with Ares from its checkpoint through the controller hooks Android calls
//     (window.__padButton / __padAxes), WITHOUT god mode: the stick backs away from him, LB blocks
//     at the last moment, B bashes, X cuts (with the right stick down: from overhead), Y thrusts.
//     Checks the retreat is made, every wound comes through an opening, and the fight is won alive.
//   pad-mash: the same, but the player only mashes X (plain cuts) and never blocks: no blow may
//     wound the god, and the fight is lost. pad-thrust: only Y (on a controller every thrust is a
//     hard one): it wounds him once, then he guards against it; reported, not judged. pad-casual:
//     no perfect blocks at all, the shield up early, bash, cut, cut, overhead: must still win.
// Usage: node iliad/tests/e2e/iliad-diomedes.mjs shots|pad|pad-mash|pad-thrust|pad-casual [first|third] [shotsDir]
import { launch } from './lib.mjs';
import { chapterNumber } from '../../src/main/assets/game/js/game/chapters.js';

const what = process.argv[2] || 'shots';
const view = process.argv[3] || 'third';
const dir = process.argv[4] || '';
const day = chapterNumber('diomedes');
const l = await launch();
let failed = 0;
const check = (ok, msg, data) => {
  if (!ok) failed++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${msg}${data !== undefined ? ' ' + JSON.stringify(data) : ''}`);
};

/** In the page: the campaign bot's loop until stop(state) says so, or `max` game seconds. */
function botUntil({ stop, max }) {
  const g = window.__game;
  const c = g.ctx;
  const story = c.story;
  const W = (window.__dio = window.__dio || { fx: [], beat: -1, hooked: false });
  if (!W.hooked) {
    W.hooked = true;
    c.events.on('storyFx', (e) => W.fx.push(e.kind));
  }
  const fxN = (k) => W.fx.filter((x) => x === k).length;
  const t0 = c.time.gnow;
  const test = new Function('txt', 'sub', 'fxN', 'state', 'ares', `return (${stop});`);
  const draw = c.renderer.render;
  c.renderer.render = () => {};
  let out = 'timeout';
  while (c.time.gnow - t0 < max) {
    g.step(2, 1 / 30);
    const p = c.player;
    p.hp = p.maxHp;
    const o = story.objective;
    const txt = o ? o.text : '';
    const ares = c.actors.find((a) => a.alive && a.name === 'Ares') || null;
    if (test(txt, o ? o.sub : '', fxN, story.state, ares)) {
      out = 'ok';
      break;
    }
    if (story.state !== 'playing') continue;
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
    if (/^Give ground/.test(txt) && mp) {
      const dx = mp.x - p.pos.x;
      const dz = mp.z - p.pos.z;
      const d = Math.hypot(dx, dz);
      const step = Math.min(d, 2.2 * (2 / 30));
      if (d > 0.5) {
        p.pos.x += (dx / d) * step;
        p.pos.z += (dz / d) * step;
      }
      if (foe) p.yaw = Math.atan2(p.pos.x - foe.pos.x, p.pos.z - foe.pos.z);
      continue;
    }
    const goal = foe && fd < 30 ? foe.pos : mp;
    if (goal && !p.moveLocked) {
      const dx = goal.x - p.pos.x;
      const dz = goal.z - p.pos.z;
      const d = Math.hypot(dx, dz);
      const step = Math.min(d, 6.6 * (2 / 30));
      if (d > 1.9) {
        p.pos.x += (dx / d) * step;
        p.pos.z += (dz / d) * step;
      }
      p.yaw = Math.atan2(-dx, -dz);
    }
    const n = Math.floor(c.time.gnow / 0.55);
    if (/^Wound Ares/.test(txt)) {
      if (fd < 2.6 && n !== W.beat) {
        W.beat = n;
        g.action(n % 3 === 0 ? { type: 'bash', power: 1 } : { type: 'slash', dir: -Math.PI / 2, power: 1 });
      }
    } else if (foe && fd < 2.6) {
      foe.takeHit({ damage: 30, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', point: foe.pos.clone() });
      if (n !== W.beat) {
        W.beat = n;
        g.action({ type: 'slash', dir: 0, power: 1 });
      }
    } else if (mp && Math.hypot(mp.x - p.pos.x, mp.z - p.pos.z) < 2.4 && n !== W.beat) {
      W.beat = n;
      g.action({ type: 'slash', dir: 0, power: 1 });
    }
  }
  c.renderer.render = draw;
  g.render();
  return { out, t: +(c.time.gnow - t0).toFixed(1), obj: story.objective ? `${story.objective.text} | ${story.objective.sub}` : '', state: story.state };
}

async function shots() {
  const page = await l.newPage({ width: 960, height: 540 });
  await page.goto(`${l.game}?manual=1&seed=7&quality=medium&control=touch&view=${view}`);
  await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 240000 });
  await page.evaluate((day) => window.__game.ctx.setMode('battle', { day }), day);
  const stage = async (name, stop, max = 120, settle = 0) => {
    let r = await page.evaluate(botUntil, { stop, max });
    if (settle > 0) r = { ...r, settled: (await page.evaluate(botUntil, { stop: 'false', max: settle })).obj };
    check(r.out === 'ok', `${name}: ${r.obj} (${r.t}s)`, r.out === 'ok' ? undefined : r);
    if (dir) await page.screenshot({ path: `${dir}/dio-${view}-${name}.png` });
  };
  await stage('1-haze', '/Break the Trojan front/.test(txt)', 20, 5);
  await stage('2-unveil', 'fxN("unveil") > 0', 150, 0.15);
  await stage('3-mist-lifted', 'true', 5, 2.5);
  await stage('4-pandarus', '/Kill Pandarus/.test(txt)', 60, 1.5);
  await stage('5-aeneas', '/Fight Aeneas/.test(txt)', 90, 2);
  await stage('6-aphrodite', '/Strike the goddess/.test(txt)', 120, 1.2);
  await stage('7-ichor', 'fxN("ichor") > 0', 60, 0.25);
  await stage('8-retreat', '/Give ground/.test(txt)', 120, 6);
  await stage('9-ares', '/Wound Ares/.test(txt)', 120, 3.5);
  await stage('10-opening', '/strike now/.test(sub)', 60, 0.2);
  await stage('11-wound', 'fxN("bellow") > 0', 90, 0.3);
  await stage('12-roar', 'true', 5, 1.0);
  await stage('13-third-wound', 'fxN("bellow") >= 3', 180, 1.2);
  await stage('14-cloud', 'fxN("cloud") >= 2', 30, 1.1);
  await stage('14b-rises', 'true', 5, 1.4);
  await stage('15-end-card', 'state === "complete"', 90, 2);
  await stage('16-laurels', 'state === "results"', 30, 0.5);
  const errs = page.errors.concat(await page.evaluate(() => window.__game.errors));
  check(!errs.length, 'no errors', errs.slice(0, 5));
  await page.context().close();
}

/** In the page: the fight from the checkpoint, played through the pad hooks only. */
function padFight({ day, max, style }) {
  const g = window.__game;
  const c = g.ctx;
  const story = c.story;
  story._S.checkpoint = { index: day - 1, part: 'ares', stats: {} };
  c.setMode('battle', { day, retry: true });
  const p = c.player;
  const ev = { windups: [], perfect: 0, blocks: 0, hurt: 0, bellows: 0, wounds: [], turned: 0, pressed: {} };
  const pad = { lx: 0, ly: 0, rx: 0, ry: 0 };
  const axes = () => window.__padAxes(pad.lx, pad.ly, pad.rx, pad.ry, 0, 0, 0, 0);
  const holds = []; // [button, releaseAt]
  const press = (i, t, hold = 0.07) => {
    window.__padButton(i, 1);
    holds.push([i, t + hold]);
    ev.pressed[i] = (ev.pressed[i] || 0) + 1;
  };
  let lastMove = '';
  let ares = null;
  c.events.on('enemyWindup', (e) => {
    if (e && e.targetIsPlayer && e.actor === ares) ev.windups.push({ at: c.time.gnow + e.timeToStrike, kind: e.kind || 'blow' });
  });
  c.events.on('block', (e) => {
    if (!e || e.by !== 'player') return;
    ev.blocks++;
    if (e.perfect) ev.perfect++;
  });
  c.events.on('playerHurt', (e) => {
    if (e && e.damage > 0) ev.hurt += e.damage;
  });
  c.events.on('storyFx', (e) => {
    if (e.kind === 'bellow') ev.bellows++;
  });
  c.events.on('hit', (e) => {
    if (!e || e.target !== ares || !e.byPlayer || e.kind === 'bash' || e.kind === 'parry') return;
    if (e.guarded || !(e.damage > 0)) ev.turned++;
    else ev.wounds.push(`${lastMove}${ares.state === 'stagger' ? '+reel' : ''}`);
  });
  const t0 = c.time.gnow;
  let nextAct = 0;
  let plan = 0;
  let hpMin = p.hp;
  const log = [];
  let lastObj = '';
  let retreatFacing = true;
  while (c.time.gnow - t0 < max) {
    const t = c.time.gnow;
    for (let i = holds.length - 1; i >= 0; i--) {
      if (t >= holds[i][1]) {
        window.__padButton(holds[i][0], 0);
        holds.splice(i, 1);
      }
    }
    const o = story.objective;
    const txt = o ? o.text : '';
    if (txt !== lastObj) {
      lastObj = txt;
      log.push(`${(t - t0).toFixed(0)}s ${txt}`);
    }
    if (story.state !== 'playing') break;
    ares = ares && ares.alive ? ares : c.actors.find((a) => a.alive && a.name === 'Ares') || null;
    hpMin = Math.min(hpMin, p.hp);
    pad.lx = pad.ly = pad.rx = pad.ry = 0;
    if (/^Give ground/.test(txt)) {
      // the left stick pulled back: he walks backward, the lock-on keeps his face to the foe
      pad.ly = 1;
      if (ares) {
        const dx = ares.pos.x - p.pos.x;
        const dz = ares.pos.z - p.pos.z;
        const d = Math.hypot(dx, dz) || 1;
        if ((-Math.sin(p.yaw) * dx - Math.cos(p.yaw) * dz) / d < 0) retreatFacing = false;
      }
    } else if (/^Wound Ares/.test(txt) && ares) {
      const d = Math.hypot(ares.pos.x - p.pos.x, ares.pos.z - p.pos.z);
      while (ev.windups.length && ev.windups[0].at < t - 0.05) ev.windups.shift();
      const due = ev.windups.length ? ev.windups[0].at - t : 9;
      const reels = ares.state === 'stagger' || ares.state === 'knockdown';
      if (d > 2.2) pad.ly = -1; // close with him
      if (style === 'casual') {
        // no perfect blocks: the shield goes up early (a plain block: his heavy blows break it), and
        // between his blows a bash, two cuts, then a cut from overhead, at a human's pace
        if (due < 0.55 && due > 0 && !holds.some((h) => h[0] === 4)) press(4, t, due + 0.25);
        else if (t >= nextAct && due > 0.9 && d < 2.5 && !holds.some((h) => h[0] === 4)) {
          const k = plan++ % 4;
          if (k === 0) {
            lastMove = 'bash';
            press(1, t);
          } else if (k === 3) {
            lastMove = 'overhead';
            pad.ry = 1;
            axes();
            g.step(2, 1 / 30);
            press(2, c.time.gnow);
          } else {
            lastMove = 'cut';
            press(2, t);
          }
          nextAct = c.time.gnow + (k === 0 ? 0.4 : 0.6);
        }
      } else if (style !== 'skill') {
        // one button, no shield
        if (t >= nextAct && d < 2.6) {
          lastMove = style === 'mash' ? 'cut' : 'thrust';
          press(style === 'mash' ? 2 : 3, t);
          nextAct = t + 0.45;
        }
      } else if (due < 0.16 && due > 0 && !holds.some((h) => h[0] === 4)) {
        press(4, t, 0.3); // LB at the last moment: the perfect block
      } else if (t >= nextAct && due > 0.7 && d < 2.5 && !holds.some((h) => h[0] === 4)) {
        if (reels) {
          lastMove = 'cut';
          press(2, t);
          nextAct = t + 0.42;
        } else {
          // no opening of his own making: make one, each way in turn
          const k = plan++ % 3;
          if (k === 0) {
            lastMove = 'bash';
            press(1, t);
            nextAct = t + 0.34;
          } else if (k === 1) {
            lastMove = 'overhead';
            pad.ry = 1; // the right stick down, then X: the overhead cut
            axes();
            g.step(2, 1 / 30);
            press(2, c.time.gnow);
            nextAct = c.time.gnow + 0.8;
          } else {
            lastMove = 'thrust';
            press(3, t);
            nextAct = t + 0.9;
          }
        }
      }
    }
    axes();
    g.step(1, 1 / 30);
  }
  for (const h of holds) window.__padButton(h[0], 0);
  window.__padAxes(0, 0, 0, 0, 0, 0, 0, 0);
  return {
    state: story.state, t: +(c.time.gnow - t0).toFixed(0), hp: Math.round(p.hp), hpMin: Math.round(hpMin), maxHp: p.maxHp, alive: p.alive,
    perfect: ev.perfect, blocks: ev.blocks, hurt: Math.round(ev.hurt), bellows: ev.bellows, wounds: ev.wounds, turned: ev.turned, pressed: ev.pressed,
    stats: { backTurned: story.stats.backTurned, aresParries: story.stats.aresParries }, retreatFacing, log, view: c.view, pad: c.gamepad.state.connected,
    difficulty: c.settings.difficulty, errors: g.errors.slice(0, 5),
  };
}

async function pad(style) {
  const page = await l.newPage({ width: 960, height: 540 });
  await page.goto(`${l.game}?manual=1&seed=11&quality=low&view=${view}`);
  await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 240000 });
  const r = await page.evaluate(padFight, { day, max: 240, style });
  console.log(JSON.stringify(r));
  check(r.pad, 'the controller is seen');
  if (style !== 'skill') {
    if (style === 'mash') {
      check(r.wounds.length === 0 && r.bellows === 0 && r.turned > 5, 'plain cuts never wound the god', { wounds: r.wounds.length, turned: r.turned });
      check(!r.alive || r.state !== 'complete', 'mashing loses the fight', { state: r.state, hp: r.hp, t: r.t });
    } else if (style === 'casual') {
      check(r.state === 'complete' && r.alive && r.perfect === 0, 'won without one perfect block: the bash and the overhead cut are enough', { state: r.state, t: r.t, hp: r.hp, hpMin: r.hpMin, hurt: r.hurt, perfect: r.perfect, blocks: r.blocks });
    } else console.log(`     only Y: ${r.state} after ${r.t}s, ${r.wounds.length} wounds found, ${r.turned} thrusts turned, ${r.bellows} bellows, hp ${r.hp}`);
    check(!r.errors.length && !page.errors.length, 'no errors', r.errors.concat(page.errors).slice(0, 5));
    await page.context().close();
    return;
  }
  check(r.log.some((s) => /Give ground/.test(s)) && r.log.some((s) => /Wound Ares/.test(s)), 'the stick pulled back brings him to his own line', r.log);
  check(r.retreatFacing && r.stats.backTurned === 0, 'walking backward keeps his face to the god');
  check(r.bellows === 3 && r.state === 'complete', 'three wounds, and Ares is gone', { bellows: r.bellows, state: r.state, t: r.t });
  check(r.alive && r.hp > 0, 'won alive, without god mode', { hp: r.hp, hpMin: r.hpMin, hurt: r.hurt });
  check(r.wounds.length >= 12, 'twelve blows found an opening', r.wounds.length);
  const ways = new Set(r.wounds.map((w) => w.replace('+reel', '')));
  check(r.wounds.some((w) => /reel/.test(w)), 'a blow landed while he reeled (after a perfect block or a bash)');
  check(ways.has('overhead') || ways.has('thrust'), 'the overhead cut or the hard thrust wounded him by itself', [...ways]);
  check(r.perfect >= 1, 'a perfect block was made with LB', r.perfect);
  check(!r.errors.length && !page.errors.length, 'no errors', r.errors.concat(page.errors).slice(0, 5));
  await page.context().close();
}

try {
  if (what.startsWith('pad')) await pad(what === 'pad' ? 'skill' : what.slice(4));
  else await shots();
} finally {
  await l.close();
}
process.exitCode = failed ? 1 : 0;
