// Motion control upkeep, in the real game with real touches (PointerEvents on the DOM) and the
// fake Android bridge:
//  A. a phone without a gyroscope (the bridge says so) falls back to touch on the title, although
//     this Chromium defines DeviceMotionEvent.requestPermission;
//  B. the sensor watchdog: a battle with no samples for 3 s pauses and goes on by touch;
//  C. the window grip's glass: the stick side walks (mirrored for the left hand), the other side
//     is the shield, and with Gyro look off a finger dragged there turns the view;
//  D. the Grip choice is not offered while the hilt grip is unreleased.
// Usage: node iliad/tests/e2e/motion-walk-checks.mjs [shots-dir]
import { launch } from './lib.mjs';
import { openGame } from './review-motion-lib.mjs';
const shots = process.argv[2] || '';
const t0 = Date.now();
let fail = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'PASS' : 'FAIL'} ${what}`);
  if (!ok) fail++;
};
const l = await launch();
try {
  // ---- A: no gyroscope on Android ----
  {
    const page = await l.newPage({ mobile: true });
    await page.addInitScript(() => {
      window.SpartanNative = {
        motionAvailable: () => false, startMotion() {}, stopMotion() {}, pollMotion: () => '',
        motionInfo: () => '{"gyroRange":null,"accRange":null,"rateHz":0}', vibrate() {}, vibratePattern() {},
        say() {}, stopSpeech() {}, rotation: () => 90, lockOrientation() {}, exit() {},
      };
    });
    await page.goto(`${l.game}?seed=7&quality=low&control=motion`);
    await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 240000 });
    await page.waitForTimeout(1200);
    const r = await page.evaluate(() => {
      const c = window.__game.ctx;
      return {
        kind: c.platform.kind,
        requestPermission: typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission,
        control: c.settings.control,
        na: document.querySelector('.mn-seg[data-field="control"] [data-v="motion"]').classList.contains('is-na'),
        toast: document.querySelector('.mn-title .mn-toast').textContent,
        toastShown: document.querySelector('.mn-title .mn-toast').classList.contains('is-shown'),
      };
    });
    console.log('A', JSON.stringify(r));
    check(r.kind === 'android' && r.control === 'touch' && r.na && r.toastShown && /gyroscope/.test(r.toast),
      `A: no gyroscope on Android → touch, Motion marked unavailable, the notice shown (DeviceMotionEvent.requestPermission is a ${r.requestPermission} here)`);
    await page.context().close();
  }

  // ---- B: the watchdog ----
  {
    const G = await openGame({ source: 'android', query: 'watchdog=1', l });
    const r = await G.ev((R, g, ctx) => {
      const out = {};
      ctx.settings.control = 'motion';
      ctx.applyControls();
      g.startBattle(6);
      // a live sensor: "holding still" samples every frame for 10 s
      R.play([{ kind: 'idle', duration: 10 }], { rot: 90 }, { source: 'android' });
      out.live = { mode: ctx.mode, control: ctx.settings.control };
      // the sensor goes silent
      R.noFiller = true;
      R.frames(170);
      out.at2_8s = { mode: ctx.mode, control: ctx.settings.control };
      R.frames(20);
      const n = document.querySelector('.mn-notice');
      out.at3_2s = {
        mode: ctx.mode, control: ctx.settings.control, motion: ctx.input.motion,
        notice: n.classList.contains('is-on'), title: n.querySelector('.mn-notice-h').textContent, text: n.querySelector('.mn-notice-p').textContent,
        layout: document.querySelector('#controls').className,
      };
      R.draw();
      return out;
    });
    console.log('B', JSON.stringify(r));
    check(r.live.mode === 'battle' && r.live.control === 'motion', 'B: with a live sensor (10 s of a phone held still) the fight goes on in the motion control');
    check(r.at2_8s.mode === 'battle' && r.at2_8s.control === 'motion', 'B: 2.8 s without a sample: still fighting');
    check(r.at3_2s.mode === 'paused' && r.at3_2s.control === 'touch' && r.at3_2s.notice && /sensor/.test(r.at3_2s.text), `B: 3.2 s without a sample: paused, touch controls, notice "${r.at3_2s.title}: ${r.at3_2s.text}"`);
    if (shots) {
      await G.page.waitForTimeout(1500);
      const op = await G.ev(() => ({ notice: getComputedStyle(document.querySelector('.mn-notice')).opacity, menus: getComputedStyle(document.querySelector('.mn-notice').parentElement).opacity, cls: document.querySelector('.mn-notice').className + ' | ' + document.querySelector('.mn-notice').parentElement.className }));
      console.log('B opacity', JSON.stringify(op));
      await G.page.screenshot({ path: `${shots}/motion-watchdog-notice.png` });
    }
    // OK, Resume: the fight goes on by touch
    const r2 = await G.ev((R, g, ctx) => {
      document.querySelector('.mn-notice [data-act]').click();
      R.frames(2);
      const top = document.querySelector('.mn-pause').classList.contains('is-on');
      ctx.resume();
      R.frames(10);
      return { top, mode: ctx.mode, control: ctx.settings.control, layout: document.querySelector('#controls').className, motion: ctx.input.motion };
    });
    console.log('B2', JSON.stringify(r2));
    check(r2.top && r2.mode === 'battle' && /ctl-touch/.test(r2.layout) && r2.motion === false, 'B: after the notice the pause menu, and Resume fights on in the touch layout');
    const errs = await G.errors();
    check(errs.length === 0, `B: no page errors${errs.length ? ': ' + errs.slice(0, 3).join(' | ') : ''}`);
    await G.close();
  }

  // ---- C, D ----
  {
    const G = await openGame({ source: 'android', l });
    const d = await G.ev((R, g, ctx) => {
      const out = {};
      const pick = document.querySelector('.mn-grippick');
      const row = document.querySelector('.mn-settings .mn-field[data-key="grip"]');
      ctx.settings.control = 'motion';
      ctx.menus.show('title');
      out.hidden = { title: getComputedStyle(pick).display, settings: getComputedStyle(row).display, released: false };
      ctx.menus.forceRelease = true;
      ctx.menus.show('settings');
      out.forced = { title: document.querySelector('.mn-title').classList.contains('is-motion'), settings: document.querySelector('.mn-settings').classList.contains('is-nogrip') };
      ctx.menus.forceRelease = false;
      ctx.menus.back();
      out.hint = document.querySelector('.mn-settings .mn-field[data-key="gyroLook"] small').textContent;
      return out;
    });
    console.log('D', JSON.stringify(d));
    check(d.hidden.title === 'none' && d.hidden.settings === 'none', 'D: with Motion on and the hilt grip unreleased, neither the title nor Settings offers a Grip');
    check(d.forced.title === true && d.forced.settings === false, 'D: once released (the test hook) both offer it again');
    check(/drag a finger/.test(d.hint), `D: the Gyro look hint: "${d.hint}"`);
    if (shots) {
      const how = await G.ev((R, g, ctx) => {
        ctx.settings.control = 'motion';
        document.querySelector('.mn-title [data-act="howto"]').click();
        const s = document.querySelector('.mn-howto');
        return { on: s.classList.contains('is-on'), grip: getComputedStyle(s.querySelector('.mn-howgrip')).display, note: s.querySelector('[data-set="window"] .mn-note').textContent };
      });
      console.log('D', JSON.stringify(how));
      check(how.on && how.grip === 'none' && /Walk/.test(how.note), 'D: How to play (Motion) names the stick and offers no grip');
      await G.page.waitForTimeout(500);
      await G.page.screenshot({ path: `${shots}/motion-howto.png` });
      await G.ev((R, g, ctx) => {
        ctx.menus.back();
        ctx.menus.show('safety');
      });
      await G.page.waitForTimeout(500);
      await G.page.screenshot({ path: `${shots}/motion-safety.png` });
      await G.ev((R, g, ctx) => ctx.menus.back());
    }

    const c = await G.ev((R, g, ctx) => {
      const out = {};
      const W = window.innerWidth, H = window.innerHeight;
      const yaw = () => ctx.player.yaw;
      const reset = () => {
        R.arena();
        R.play([{ kind: 'idle', duration: 0.6 }], { rot: 90 }, { source: 'android' });
      };
      // 1. right-handed: a thumb on the left walks and raises nothing
      reset();
      const z0 = ctx.player.pos.z;
      R.touch('pointerdown', W * 0.2, H * 0.6, 11);
      R.touch('pointermove', W * 0.2, H * 0.6 - 56, 11);
      R.frames(60);
      out.leftStick = { moveZ: +ctx.input.moveZ.toFixed(2), shield: ctx.input.shieldHeld, walked: +(z0 - ctx.player.pos.z).toFixed(2), shieldPointers: ctx.inputCtl.shieldPointers };
      // 2. …while the sword hand's thumb on the right raises the shield, and the walk goes on
      R.touch('pointerdown', W * 0.8, H * 0.6, 21);
      R.frames(30);
      out.both = { moveZ: +ctx.input.moveZ.toFixed(2), shield: ctx.input.shieldHeld, raise: +ctx.player.shieldRaise.toFixed(2) };
      R.touch('pointerup', W * 0.8, H * 0.6, 21);
      R.frames(30);
      out.afterShield = { moveZ: +ctx.input.moveZ.toFixed(2), shield: ctx.input.shieldHeld };
      // 3. a swing of the phone with the stick thumb down still cuts
      R.clearLog();
      R.play([{ kind: 'swing', dir: 0, speed: 10 }, { kind: 'idle', duration: 0.3 }], { rot: 90 }, { source: 'android' });
      out.swingWithStick = R.evs('gesture').map((e) => e.type).join(',');
      // 4. ten seconds resting on the stick with three cuts: no resting-thumb tip
      for (let i = 0; i < 4; i++) R.play([{ kind: 'swing', dir: i % 2 ? Math.PI : 0, speed: 10 }, { kind: 'idle', duration: 2.2 }], { rot: 90 }, { source: 'android' });
      const tip = document.querySelector('.ctl-tip');
      out.restTip = tip.classList.contains('is-shown') && /Shield tip/i.test(tip.querySelector('b').textContent);
      R.touch('pointerup', W * 0.2, H * 0.6, 11);
      R.frames(5);
      out.lifted = +ctx.input.moveZ.toFixed(2);
      // 5. Gyro look ON: a finger dragged on the right does not turn the view; the phone does
      reset();
      let y0 = yaw();
      R.touch('pointerdown', W * 0.7, H * 0.5, 21);
      for (let i = 1; i <= 20; i++) { R.touch('pointermove', W * 0.7 - i * 6, H * 0.5, 21); R.frames(2); }
      R.touch('pointerup', W * 0.7 - 120, H * 0.5, 21);
      R.frames(5);
      out.gyroOnDrag = +(yaw() - y0).toFixed(3);
      y0 = yaw();
      R.play([{ kind: 'turn', yaw: 0.8, duration: 1.0 }, { kind: 'idle', duration: 0.6 }], { rot: 90 }, { source: 'android' });
      out.gyroOnTurn = +(yaw() - y0).toFixed(3);
      // 6. Gyro look OFF: the phone no longer turns the view; the finger does (120 px → 0.66 rad)
      ctx.settings.gyroLook = false;
      reset();
      y0 = yaw();
      R.play([{ kind: 'turn', yaw: 0.8, duration: 1.0 }, { kind: 'idle', duration: 0.6 }], { rot: 90 }, { source: 'android' });
      out.gyroOffTurn = +(yaw() - y0).toFixed(3);
      y0 = yaw();
      R.touch('pointerdown', W * 0.7, H * 0.5, 21);
      R.frames(2);
      out.dragShield = ctx.input.shieldHeld;
      for (let i = 1; i <= 20; i++) { R.touch('pointermove', W * 0.7 - i * 6, H * 0.5, 21); R.frames(2); }
      R.touch('pointerup', W * 0.7 - 120, H * 0.5, 21);
      R.frames(5);
      out.gyroOffDrag = +(yaw() - y0).toFixed(3);
      // …a drag on the stick side still only walks
      y0 = yaw();
      R.touch('pointerdown', W * 0.2, H * 0.6, 11);
      R.touch('pointermove', W * 0.2 + 50, H * 0.6, 11);
      R.frames(10);
      out.gyroOffStick = { yaw: +(yaw() - y0).toFixed(3), moveX: +ctx.input.moveX.toFixed(2) };
      R.touch('pointerup', W * 0.2 + 50, H * 0.6, 11);
      ctx.settings.gyroLook = true;
      // 7. left-handed: the stick is on the right
      ctx.settings.leftHanded = true;
      reset();
      R.touch('pointerdown', W * 0.8, H * 0.6, 11);
      R.touch('pointermove', W * 0.8, H * 0.6 - 56, 11);
      R.frames(5);
      out.leftHanded = { moveZ: +ctx.input.moveZ.toFixed(2), shield: ctx.input.shieldHeld };
      R.touch('pointerdown', W * 0.2, H * 0.6, 21);
      R.frames(5);
      out.leftHandedShield = ctx.input.shieldHeld;
      R.touch('pointerup', W * 0.2, H * 0.6, 21);
      R.touch('pointerup', W * 0.8, H * 0.6, 11);
      ctx.settings.leftHanded = false;
      // 8. the hilt grip: no stick, the whole glass is the shield as before
      R.arena({ grip: 'hilt' });
      R.frames(5);
      out.hiltStick = getComputedStyle(document.querySelector('.ctl-stick')).display;
      R.touch('pointerdown', W * 0.3, H * 0.5, 11);
      R.frames(3);
      out.hilt = { shield: ctx.input.shieldHeld, moveZ: ctx.input.moveZ };
      R.touch('pointerup', W * 0.3, H * 0.5, 11);
      return out;
    });
    console.log('C', JSON.stringify(c));
    check(c.leftStick.moveZ > 0.9 && c.leftStick.shield === false && c.leftStick.walked > 1 && c.leftStick.shieldPointers === 0, `C: the left thumb walks (${c.leftStick.walked} m in 1 s) and raises no shield`);
    check(c.both.shield === true && c.both.raise > 0.7 && c.both.moveZ > 0.9 && c.afterShield.shield === false && c.afterShield.moveZ > 0.9, 'C: the right thumb on the glass raises the shield while the left keeps walking');
    check(/slash/.test(c.swingWithStick), `C: a swing of the phone with the stick thumb down cuts (${c.swingWithStick})`);
    check(c.restTip === false && c.lifted === 0, 'C: ten seconds on the stick with four cuts never shows the resting-thumb tip; lifting stops the walk');
    check(Math.abs(c.gyroOnDrag) < 1e-6 && Math.abs(c.gyroOnTurn) > 0.5, `C: Gyro look on: the finger does not turn the view (${c.gyroOnDrag}), turning the phone does (${c.gyroOnTurn} rad)`);
    check(Math.abs(c.gyroOffTurn) < 1e-6 && Math.abs(Math.abs(c.gyroOffDrag) - 0.66) < 0.02 && c.dragShield === true, `C: Gyro look off: the phone does not turn the view (${c.gyroOffTurn}), a 120 px drag on the sword side does (${c.gyroOffDrag} rad), shield up meanwhile`);
    check(c.gyroOffStick.yaw === 0 && c.gyroOffStick.moveX > 0.5, 'C: Gyro look off: a drag on the stick side only walks');
    check(c.leftHanded.moveZ > 0.9 && c.leftHanded.shield === false && c.leftHandedShield === true, 'C: left-handed: the stick is on the right, the shield on the left');
    check(c.hiltStick === 'none' && c.hilt.shield === true && c.hilt.moveZ === 0, 'C: the hilt grip is as before: no stick, the glass is the shield');
    const errs = await G.errors();
    check(errs.length === 0, `C: no page errors${errs.length ? ': ' + errs.slice(0, 3).join(' | ') : ''}`);
    await G.close();
  }
} finally {
  await l.close();
}
console.log(`${fail ? 'FAILED ' + fail : 'ALL PASS'} in ${((Date.now() - t0) / 1000).toFixed(0)} s`);
process.exit(fail ? 1 : 0);
