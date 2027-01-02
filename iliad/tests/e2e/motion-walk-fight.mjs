// Motion control, window grip: the first fight of a combat chapter, by default chapter 6,
// "Odysseus Alone" (Book XI: ringed by four Trojans, who come from every side), walking only with
// the thumb stick, turning only with the gyro, cutting only by swinging the phone, and blocking
// with a thumb held on the glass (motion-walk-lib.mjs). 'returns' (chapter 8) is the long walk:
// its first wave stands forty metres down the plain. Usage: node iliad/tests/e2e/motion-walk-fight.mjs [shots-dir] [chapter-id]
import { openGame } from './review-motion-lib.mjs';
import { installPilot } from './motion-walk-lib.mjs';
const shots = process.argv[2] || '';
const chapter = process.argv[3] || 'alone';
const t0 = Date.now();
const G = await openGame({ source: 'android' });
let fail = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'PASS' : 'FAIL'} ${what}`);
  if (!ok) fail++;
};
try {
  await G.page.evaluate(installPilot);
  const day = await G.ev((R, g, ctx, id) => {
    ctx.settings.control = 'motion';
    ctx.settings.gyroLook = true;
    ctx.applyControls();
    for (let d = 1; d <= 24; d++) {
      g.startBattle(d);
      if (ctx.waves.chapter && ctx.waves.chapter.id === id) return d;
    }
    return -1;
  }, chapter);
  check(day > 0, `"${chapter}" starts (chapter ${day}) in the motion control, window grip`);
  const a = await G.ev((R, g, ctx) => {
    const P = window.__P;
    const out = { steps: [] };
    const hostile = (x) => x.alive && x.team !== 'greek' && x.team !== 'neutral' && x.role !== 'helot' && x !== ctx.player;
    const foes = () => ctx.actors.filter(hostile);
    const nearest = () => foes().sort((p, q) => P.dist(p) - P.dist(q))[0] || null;
    P.still(0.5);
    R.until(() => foes().length > 0, 60 * 60);
    out.foes0 = foes().length;
    out.objective = ctx.waves.objective ? ctx.waves.objective.text : null;
    const first = foes().slice();
    out.dist0 = +Math.min(...first.map((f) => P.dist(f))).toFixed(1);
    // the might of Athena is full at the start: the RAGE button, a real touch
    const rb = document.querySelector('#controls .ctl-rage').getBoundingClientRect();
    // a thumb on the sword hand's side of the glass: the shield
    const SH = { x: Math.round(window.innerWidth * 0.8), y: Math.round(window.innerHeight * 0.6) };
    const t0g = ctx.time.gnow;
    let swings = 0;
    let dir = 0;
    let raged = false;
    let blocks = 0;
    const hurt0 = R.evs('playerHurt').length;
    // A foe winds up on the player: the sword hand's thumb goes on the glass (a real touch, a
    // second pointer beside the stick thumb) until his blow has landed.
    let shieldUntil = -1;
    let both = 0;
    ctx.events.on('enemyWindup', (e) => {
      if (!e.targetIsPlayer || e.unblockable || shieldUntil >= 0) return;
      P.shieldTouch = true;
      R.touch('pointerdown', SH.x, SH.y, 21);
      shieldUntil = ctx.time.gnow + (e.timeToStrike || 0.5) + 0.3;
      blocks++;
    });
    P.onFrame = () => {
      if (shieldUntil < 0) return;
      if (P.stick && ctx.input.shieldHeld && Math.abs(ctx.input.moveZ) > 0.5) both++;
      if (ctx.time.gnow < shieldUntil) return;
      R.touch('pointerup', SH.x, SH.y, 21);
      shieldUntil = -1;
      P.shieldTouch = false;
    };
    while (first.some((f) => f.alive) && ctx.player.alive && ctx.mode === 'battle' && ctx.time.gnow - t0g < 150) {
      const f = nearest();
      if (!f) break;
      if (P.dist(f) > 2.1) {
        P.walkTo(f, 2.0, 1.2);
        continue;
      }
      if (!raged) {
        raged = true;
        R.touch('pointerdown', rb.left + rb.width / 2, rb.top + rb.height / 2, 31);
        R.touch('pointerup', rb.left + rb.width / 2, rb.top + rb.height / 2, 31);
      }
      if (Math.abs(Math.atan2(Math.sin(P.bearing(f) - ctx.player.yaw), Math.cos(P.bearing(f) - ctx.player.yaw))) > 0.25) P.face(P.bearing(f), 0.15);
      P.swing(dir, 11);
      dir = dir === 0 ? Math.PI : 0;
      swings++;
    }
    P.lift();
    out.firstDead = first.filter((f) => !f.alive).length;
    out.firstTotal = first.length;
    out.alive = ctx.player.alive;
    out.hp = +(ctx.player.hp / ctx.player.maxHp).toFixed(2);
    out.mode = ctx.mode;
    out.seconds = +(ctx.time.gnow - t0g).toFixed(1);
    out.walked = +P.walked.toFixed(1);
    out.swings = swings;
    out.shieldHolds = blocks;
    out.stickAndShieldFrames = both;
    out.slashes = R.evs('gesture', (e) => e.type === 'slash').length;
    out.hits = R.evs('hit', (e) => !e.targetIsPlayer).length;
    out.kills = R.evs('kill').length;
    out.blocks = R.evs('block').length;
    out.hurts = R.evs('playerHurt').length - hurt0;
    out.turned = +P.turned.toFixed(1);
    out.shieldUnderStick = P.shieldSeen;
    out.objectiveAfter = ctx.waves.objective ? ctx.waves.objective.text : null;
    out.control = ctx.settings.control;
    P.shot();
    return out;
  });
  console.log(JSON.stringify(a, null, 1));
  if (shots) await G.page.screenshot({ path: `${shots}/motion-fight-${chapter}.png` });
  check(a.foes0 > 0 && a.dist0 > 5, `the first wave stands ${a.dist0} m away (${a.foes0} foes)`);
  check(a.walked > 3 && a.turned > 1.5, `walked ${a.walked} m down the plain with the thumb stick, turning ${a.turned} rad with the gyro`);
  check(a.firstDead === a.firstTotal && a.alive, `the first fight is won: ${a.firstDead}/${a.firstTotal} of the first wave dead, the player alive at ${Math.round(a.hp * 100)}% (${a.seconds} s, ${a.slashes} swings read as slashes, ${a.shieldHolds} shield holds, ${a.hurts} blows taken)`);
  check(a.shieldUnderStick === 0, 'the shield never rose under the stick thumb alone');
  check(a.control === 'motion' && a.mode === 'battle', 'still fighting in the motion control');
  const errs = await G.errors();
  check(errs.length === 0, `no page errors${errs.length ? ': ' + errs.slice(0, 3).join(' | ') : ''}`);
} finally {
  await G.close();
}
console.log(`${fail ? 'FAILED ' + fail : 'ALL PASS'} in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
process.exit(fail ? 1 : 0);
