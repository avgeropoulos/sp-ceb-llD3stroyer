// Iliad Heroes with a controller, through the same hooks Android's MainActivity calls
// (window.__padButton / window.__padAxes): menus from the title to the first chapter, then
// walking, looking and fighting in third person.
// Usage: node iliad/tests/e2e/iliad-gamepad.mjs [shotsDir]
import { launch } from './lib.mjs';

const shots = process.argv[2] || '';
const l = await launch();
let failed = 0;
const check = (ok, msg, data) => {
  if (!ok) failed++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${msg}${data !== undefined ? ' ' + JSON.stringify(data) : ''}`);
};
try {
  const page = await l.newPage({ width: 960, height: 540 });
  await page.goto(`${l.game}?manual=1&quality=low&view=third`);
  await page.waitForFunction(() => window.__game && window.__game.ready, null, { timeout: 240000 });
  const step = (n = 6) => page.evaluate((n) => window.__game.step(n, 1 / 30), n);
  const tap = async (i) => {
    await page.evaluate((i) => window.__padButton(i, 1), i);
    await step(2);
    await page.evaluate((i) => window.__padButton(i, 0), i);
    await step(2);
  };
  const st = () => page.evaluate(() => {
    const c = window.__game.ctx;
    const f = document.querySelector('.pad-focus');
    return { mode: c.mode, focus: f ? (f.dataset.act || f.textContent.trim().slice(0, 30)) : null, view: c.view, pad: c.gamepad.state.connected };
  });
  await step(10);
  // A: the highlight lands on the main button; A again presses it.
  await tap(0);
  let s = await st();
  check(s.pad && s.view === 'third', 'controller seen, third-person view', s);
  check(s.focus === 'fight', 'A highlights "To war"', s);
  // d-pad right moves the highlight, d-pad left brings it back
  await tap(15);
  const moved = await st();
  check(moved.focus && moved.focus !== 'fight', 'd-pad right moves the highlight', moved);
  await tap(14);
  check((await st()).focus !== moved.focus, 'd-pad left moves it on', await st());
  await tap(9); // Start: the main button ("To war") whatever is highlighted
  await step(30);
  s = await st();
  // the war map (or a first-run screen); A presses Onward/Skip until the battle starts
  for (let i = 0; i < 12 && s.mode !== 'battle'; i++) {
    await tap(9); // Start presses the screen's main button
    await step(40);
    s = await st();
  }
  check(s.mode === 'battle', 'Start through the war map into the first chapter', s);
  // the assembly holds Achilles through its opening lines (story.js quarrel); then walk forward
  // with the left stick
  await step(120);
  for (let i = 0; i < 40 && (await page.evaluate(() => window.__game.ctx.player.moveLocked)); i++) await step(60);
  const p0 = await page.evaluate(() => ({ x: window.__game.ctx.player.pos.x, z: window.__game.ctx.player.pos.z, yaw: window.__game.ctx.player.yaw }));
  await page.evaluate(() => window.__padAxes(0, -1, 0, 0, 0, 0, 0, 0));
  await step(45);
  await page.evaluate(() => window.__padAxes(0, 0, 0.9, 0, 0, 0, 0, 0));
  await step(15);
  await page.evaluate(() => window.__padAxes(0, 0, 0, 0, 0, 0, 0, 0));
  await step(2);
  const p1 = await page.evaluate(() => ({ x: window.__game.ctx.player.pos.x, z: window.__game.ctx.player.pos.z, yaw: window.__game.ctx.player.yaw }));
  check(Math.hypot(p1.x - p0.x, p1.z - p0.z) > 2, 'the left stick walks the hero', { p0, p1 });
  check(Math.abs(p1.yaw - p0.yaw) > 0.2, 'the right stick turns him', { from: p0.yaw, to: p1.yaw });
  // X punches (the first chapter is fists), LB raises the guard
  const swings = await page.evaluate(() => {
    window.__swings = 0;
    window.__game.ctx.events.on('swing', () => window.__swings++);
    return 0;
  });
  void swings;
  await tap(2);
  await step(20);
  await tap(7);
  await step(20);
  check((await page.evaluate(() => window.__swings)) >= 2, 'X and RT swing', await page.evaluate(() => window.__swings));
  await page.evaluate(() => window.__padButton(4, 1));
  await step(20);
  const guard = await page.evaluate(() => window.__game.ctx.input.shieldHeld);
  await page.evaluate(() => window.__padButton(4, 0));
  await step(4);
  check(guard === true, 'LB holds the guard up');
  // Iliad Heroes runs the lock-on camera; R3 moves the lock
  const lock0 = await page.evaluate(() => ({ on: window.__game.ctx.input.lockOn, mode: window.__game.ctx.player.lockMode }));
  check(lock0.on === true && lock0.mode !== 'off', 'the lock-on runs in third person', lock0);
  await page.evaluate(() => {
    window.__locks = 0;
    window.__game.ctx.events.on('lockOn', () => window.__locks++);
  });
  await tap(11);
  check((await page.evaluate(() => window.__locks)) >= 1, 'R3 switches the lock (or reports no other foe)', await page.evaluate(() => window.__locks));
  // X with the right stick held down: an aimed cut along the stick (the overhead chop, dir -PI/2)
  await page.evaluate(() => {
    window.__dirs = [];
    window.__game.ctx.events.on('swing', (e) => window.__dirs.push(e.dir));
  });
  await step(30);
  // out of the free look the stick test left (a lock, or 'front' with no foe near), then aim
  const mode0 = await page.evaluate(() => {
    const p = window.__game.ctx.player;
    const foe = window.__game.ctx.actors.find((a) => a.alive && a.team === 'persian');
    p.setLock(foe || null);
    return p.lockMode;
  });
  await page.evaluate(() => window.__padAxes(0, 0, 0, 1, 0, 0, 0, 0));
  await step(2); // the stick is pushed a moment before X comes
  await tap(2);
  const mode1 = await page.evaluate(() => window.__game.ctx.player.lockMode);
  await page.evaluate(() => window.__padAxes(0, 0, 0, 0, 0, 0, 0, 0));
  await step(30);
  const dirs = await page.evaluate(() => window.__dirs);
  check(dirs.some((d) => Math.abs(d + Math.PI / 2) < 1e-6), 'X with the right stick down cuts downward', dirs);
  check(mode1 === mode0 && mode1 !== 'free', 'the aimed cut keeps the lock (the stick does not look)', { mode0, mode1 });
  const vis = await page.evaluate(() => {
    const v = window.__game.ctx.thirdPerson.visual;
    return v ? { kind: v.kind, variant: v.variant, visible: v.root.visible } : null;
  });
  check(vis && vis.kind === 'achilles', 'Achilles (the first chapter\'s hero) is seen in third person', vis);
  if (shots) {
    await page.evaluate(() => window.__game.step(1));
    await page.screenshot({ path: `${shots}/pad-battle.png` });
  }
  // Start pauses; B resumes
  await tap(9);
  check((await st()).mode === 'paused', 'Start pauses');
  await tap(1);
  await step(4);
  check((await st()).mode === 'battle', 'B resumes');
  check((await page.evaluate(() => document.documentElement.classList.contains('pad-active'))), 'touch controls step aside while the controller is used');
  const errs = page.errors.concat(await page.evaluate(() => window.__game.errors));
  check(!errs.length, 'no errors', errs.slice(0, 5));
} finally {
  await l.close();
}
process.exitCode = failed ? 1 : 0;
