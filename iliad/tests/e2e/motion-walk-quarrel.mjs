// Motion control, window grip: chapter 1 (the Quarrel) from start to finish, walking only with
// the thumb stick and turning only with the gyro (motion-walk-lib.mjs). Screenshots of the motion
// layout with the stick and the first-fight tip go to the directory given as argv[2].
// Usage: node iliad/tests/e2e/motion-walk-quarrel.mjs [shots-dir]
import { openGame } from './review-motion-lib.mjs';
import { installPilot } from './motion-walk-lib.mjs';
const shots = process.argv[2] || '';
const t0 = Date.now();
const G = await openGame({ source: 'android' });
let fail = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'PASS' : 'FAIL'} ${what}`);
  if (!ok) fail++;
};
try {
  await G.page.evaluate(installPilot);
  const day = await G.ev((R, g, ctx) => {
    localStorage.removeItem('iliad.tips');
    ctx.settings.control = 'motion';
    ctx.settings.gyroLook = true;
    ctx.applyControls();
    // the Quarrel's day
    for (let d = 1; d <= 24; d++) {
      g.startBattle(d);
      if (ctx.waves.chapter && ctx.waves.chapter.id === 'quarrel') return d;
    }
    return -1;
  });
  check(day > 0, `the Quarrel starts (day ${day}) in the motion control on the fake Android bridge`);
  const a = await G.ev((R, g, ctx) => {
    const P = window.__P;
    const c = document.querySelector('#controls');
    const out = { kind: ctx.platform.kind, layout: c.className, motion: ctx.input.motion, grip: ctx.input.grip };
    P.still(0.5);
    // the opening speeches (the player is held), then the first objective
    R.until(() => ctx.waves.objective && /Draw your sword/.test(ctx.waves.objective.text), 60 * 90);
    P.note('objective 1');
    out.stickShown = getComputedStyle(document.querySelector('.ctl-stick')).display;
    const tip = document.querySelector('.ctl-tip');
    // the tip is due 3 s into the battle, once the cards are gone
    R.until(() => tip.classList.contains('is-shown'), 600);
    out.tip = { shown: tip.classList.contains('is-shown'), label: tip.querySelector('b').textContent, text: tip.querySelector('span').textContent };
    out.tipStored = JSON.parse(localStorage.getItem('iliad.tips') || '{}');
    P.push(0, 0.9);
    P.frames(6);
    out.stickOn = document.querySelector('.ctl-stick').classList.contains('is-on');
    out.moveZ = +ctx.input.moveZ.toFixed(2);
    out.shieldWhileStick = ctx.input.shieldHeld;
    P.shot();
    return out;
  });
  console.log(JSON.stringify(a));
  check(a.kind === 'android' && a.motion === true && a.grip === 'window' && /ctl-motion/.test(a.layout) && !/ctl-hilt/.test(a.layout), 'motion layout, window grip, platform android');
  check(a.stickShown === 'block' && a.stickOn && a.moveZ > 0.5, `the stick is shown and a thumb on the left of the glass drives it (moveZ ${a.moveZ})`);
  check(a.shieldWhileStick === false, 'the stick thumb does not raise the shield');
  check(a.tip.shown && a.tip.label === 'Motion' && /Turn your body/.test(a.tip.text) && /stick/.test(a.tip.text) && /Pause, Settings, Controls/.test(a.tip.text) && a.tipStored.motion === true, `the first-fight tip shows once: "${a.tip.text}"`);
  if (shots) await G.page.waitForTimeout(700);
  if (shots) await G.page.screenshot({ path: `${shots}/motion-stick-tip.png` });

  const b = await G.ev((R, g, ctx) => {
    const P = window.__P;
    const out = {};
    const aga = ctx.actors.find((x) => x.name === 'Agamemnon');
    out.d0 = +P.dist(aga).toFixed(2);
    out.reachedAga = P.walkTo(aga, 3.0, 30);
    P.note('at Agamemnon');
    out.d1 = +P.dist(aga).toFixed(2);
    // draw: one swing of the phone
    R.clearLog();
    P.swing(0, 10);
    P.still(0.3);
    out.gestures = R.evs('gesture').map((e) => e.type).join(',');
    out.attacked = ctx.waves.stats.attacked;
    R.until(() => ctx.waves.objective && /hold your hand/.test(ctx.waves.objective.text), 60 * 60);
    P.note('objective 2 (stand still)');
    out.obj2 = ctx.waves.objective ? ctx.waves.objective.text : null;
    // stand still: the phone at rest, no thumb on the glass
    P.still(3.2);
    R.until(() => ctx.waves.objective && /shore/.test(ctx.waves.objective.text), 60 * 90);
    P.note('objective 3 (the shore)');
    out.obj3 = ctx.waves.objective ? ctx.waves.objective.text : null;
    out.stillBreaks = ctx.waves.stats.stillBreaks;
    return out;
  });
  console.log(JSON.stringify(b));
  check(b.reachedAga && b.d1 <= 3.0 && b.d0 > 3.6, `walked to the assembly with the stick: ${b.d0} m → ${b.d1} m from Agamemnon`);
  check(/slash|thrust/.test(b.gestures), `the phone's swing drew the sword (gestures: ${b.gestures})`);
  check(/hold your hand/.test(b.obj2 || ''), `Athena's objective came: "${b.obj2}"`);
  check(/shore/.test(b.obj3 || ''), `stood still, then: "${b.obj3}" (still breaks ${b.stillBreaks})`);

  const c = await G.ev((R, g, ctx) => {
    const P = window.__P;
    const out = {};
    const shore = ctx.waves.markerPoint();
    const target = [shore.x, 0, shore.z];
    out.d0 = +P.dist(target).toFixed(2);
    P.turned = 0;
    const done = () => ctx.waves.state === 'complete' || ctx.mode !== 'battle';
    out.reached = P.walkTo(target, 1.8, 60, () => !ctx.waves.objective);
    out.turned = +P.turned.toFixed(2);
    P.note('at the shore');
    out.d1 = +P.dist(target).toFixed(2);
    R.until(done, 60 * 120);
    P.note('end');
    out.done = done();
    out.state = ctx.waves.state;
    out.mode = ctx.mode;
    out.shieldSeen = P.shieldSeen;
    out.shieldEvents = R.evs('shield').length;
    out.log = P.log;
    out.control = ctx.settings.control;
    return out;
  });
  console.log(JSON.stringify(c, null, 1));
  check(c.reached, `walked down to the shore with the stick, turning with the gyro (${c.d0} m → ${c.d1} m; the view turned ${c.turned} rad)`);
  check(c.done, `the Quarrel is complete (mode ${c.mode})`);
  check(c.shieldSeen === 0, `the shield never rose under the stick thumb (${c.shieldSeen} frames)`);
  check(c.control === 'motion', 'still in the motion control at the end');
  const errs = await G.errors();
  check(errs.length === 0, `no page errors${errs.length ? ': ' + errs.slice(0, 3).join(' | ') : ''}`);
} finally {
  await G.close();
}
console.log(`${fail ? 'FAILED ' + fail : 'ALL PASS'} in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
process.exit(fail ? 1 : 0);
