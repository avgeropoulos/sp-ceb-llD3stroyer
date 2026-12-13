// The boss (game/ai.js makeBoss, waves.js wave.boss): Hydarnes on the real game. He is scaled up
// with boss health, his bar shows once he comes on, he enrages below half his health, and at 10%
// he is driven off — he falls back off the field instead of dying, no longer a melee foe — with the
// final blow's slow motion, a score bonus and a full rage meter. The Immortals' second wave brings him.
// Usage: node spartan/tests/e2e/boss.mjs [outDir]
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
  await page.addInitScript(() => { window.__booted = true; });
  await page.goto(`${l.game}?manual=1&seed=5&quality=low`);
  await page.waitForFunction(() => window.__game && (window.__game.ready || window.__game.errors.length), null, { timeout: 180000 });
  await sleep(2000);
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const shoot = async (name) => { if (OUT) await page.screenshot({ path: `${OUT}/${name}.png` }); };
  const step = (n = 1) => ev((k) => window.__game.step(k, 1 / 60), n);
  const B = DAYS[1].waves[1].boss;

  await ev((b) => {
    const g = window.__game, ctx = g.ctx;
    ctx.settings.control = 'buttons';
    ctx.applyControls();
    g.startBattle(1);
    ctx.waves.stop();
    ctx.ai.clear();
    window.__ev = [];
    for (const n of ['bossSpawn', 'bossEnrage', 'bossDefeated', 'finalBlow', 'kill']) ctx.events.on(n, (e) => window.__ev.push({ n, boss: !!(e && e.boss), name: e && e.name }));
    window.__boss = ctx.ai.spawnEnemy(b.kind, 0, -9, { facing: 0, delay: 1, boss: b });
  }, B);
  await step(10);
  const born = await ev(() => {
    const a = window.__boss;
    return { hp: a.hp, maxHp: a.maxHp, scale: a.visual.root.scale.x, heavy: !!a.stats.heavy, height: a.height, idleBar: document.querySelector('#hud .hud-boss').classList.contains('is-shown') };
  });
  check('Hydarnes is a champion: boss health, scaled up, heavy blows', born.maxHp === B.hp && born.hp === B.hp && born.scale > 1.1 && born.heavy && born.height > 2, JSON.stringify(born));
  check('his bar waits while he stands back', !born.idleBar);
  await step(60 * 6); // the day's title card goes first: the bar never sits on a card
  const bar = await ev(() => ({ shown: document.querySelector('#hud .hud-boss').classList.contains('is-shown'), name: document.querySelector('#hud .hud-boss-n').textContent, state: window.__boss.state }));
  check('once he comes on, his bar shows with his name', bar.shown && bar.name === 'Hydarnes', JSON.stringify(bar));
  await shoot('01-boss-bar');

  // Wound him past half: he enrages.
  const hitBoss = (dmg) => ev((d) => {
    const ctx = window.__game.ctx;
    const a = window.__boss;
    a.takeHit({ damage: d, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', ignoreGuard: true, knockback: 0, stagger: 0, knockdown: false, point: a.pos.clone() });
    return { hp: a.hp, enraged: a.boss.enraged, alive: a.alive, role: a.role, state: a.state, enemies: ctx.ai.enemiesAlive };
  }, dmg);
  const half = await hitBoss(B.hp * 0.55);
  await step(5);
  const enr = await ev(() => document.querySelector('#hud .hud-boss').classList.contains('is-enraged'));
  check('below half his health he enrages, and his bar turns red', half.enraged && enr && half.alive, JSON.stringify(half));
  await shoot('02-enraged');

  const score0 = await ev(() => window.__game.ctx.player.score);
  const off = await hitBoss(B.hp * 0.4);
  await step(4);
  const after = await ev(() => ({ score: window.__game.ctx.player.score, rage: window.__game.ctx.player.rage, scale: window.__game.ctx.time.scale, beaten: document.querySelector('#hud .hud-boss').classList.contains('is-beaten'), title: document.querySelector('#hud .hud-boss-t').textContent }));
  const evs = await ev(() => window.__ev.slice());
  check('at 10% he is driven off, not slain: he falls back, alive, and no longer counts as a foe', off.alive && off.role === 'archer' && off.state === 'retreat' && off.enemies === 0 && !evs.some((e) => e.n === 'kill'), JSON.stringify(off));
  check('driving him off plays the final blow (slow motion, flash) and reads "Driven off!"', evs.some((e) => e.n === 'bossDefeated') && evs.some((e) => e.n === 'finalBlow' && e.boss) && after.scale < 0.5 && after.beaten && /Driven off/.test(after.title), JSON.stringify({ after, evs }));
  check('it earns 1000 points and a full rage meter', after.score - score0 >= 1000 && after.rage === 1, JSON.stringify({ gained: after.score - score0, rage: after.rage }));
  await shoot('03-driven-off');
  await step(60 * 20);
  const gone = await ev(() => ({ alive: window.__boss.alive, bar: document.querySelector('#hud .hud-boss').classList.contains('is-shown') }));
  check('he leaves the field and his bar goes', !gone.bar, JSON.stringify(gone));

  // The real wave: the Immortals' second wave spawns him (idle at the back).
  await ev(() => {
    const g = window.__game, ctx = g.ctx;
    window.__ev.length = 0;
    g.startBattle(1);
    ctx.waves.start(1, 1);
  });
  for (let i = 0; i < 400; i++) {
    const done = await ev(() => window.__ev.some((e) => e.n === 'bossSpawn'));
    if (done) break;
    await ev(() => {
      const ctx = window.__game.ctx;
      for (const a of ctx.actors) if (a.alive && a.team === 'persian' && !a.boss && a.role === 'melee') a.hp = 0.01, a.takeHit({ damage: 5, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', ignoreGuard: true, knockback: 0, stagger: 0, knockdown: false, point: a.pos.clone() });
      window.__game.step(30, 1 / 60);
    });
  }
  const spawned = await ev(() => window.__ev.filter((e) => e.n === 'bossSpawn').map((e) => e.name));
  check("the Immortals' second wave brings Hydarnes", spawned.length === 1 && spawned[0] === 'Hydarnes', JSON.stringify(spawned));

  // Kill streaks: two kills in a row → 'Two slain'.
  const streak = await ev(() => {
    const ctx = window.__game.ctx;
    const foes = [ctx.ai.spawnEnemy('levy', 0.3, -1.6), ctx.ai.spawnEnemy('levy', -0.3, -1.6)];
    // combat.js emits 'kill' for a killing blow; a direct takeHit does not, so send it as combat would.
    for (const a of foes) {
      a.takeHit({ damage: 999, kind: 'slash', dir: { x: 0, z: -1 }, power: 1, byPlayer: true, attacker: 'player', ignoreGuard: true, knockback: 0, stagger: 0, knockdown: false, point: a.pos.clone() });
      ctx.events.emit('kill', { target: a, attacker: 'player', byPlayer: true, kind: 'slash', spear: false, cause: 'weapon' });
    }
    window.__game.step(3, 1 / 60);
    return { best: ctx.player.stats.bestStreak, popup: [...document.querySelectorAll('#hud .hud-combo.is-streak .hud-combo-n')].map((e) => e.textContent) };
  });
  check('two kills in a row: "Two slain" pops up and the streak is counted', streak.best >= 2 && streak.popup.includes('Two slain'), JSON.stringify(streak));
  await shoot('04-streak');

  // Game over: the rank and the deeds.
  await ev(() => { const p = window.__game.ctx.player; p.stats.perfect = 3; p.damage(9999, {}); });
  for (let i = 0; i < 40; i++) {
    if (await ev(() => window.__game.ctx.mode === 'gameover' || !!document.querySelector('#menus .mn-gameover.is-on'))) break;
    await step(15);
  }
  await sleep(600);
  const go = await ev(() => ({ rank: document.querySelector('.mn-rank-n').textContent, deeds: document.querySelector('.mn-deeds').textContent, shown: document.querySelector('.mn-deeds').classList.contains('is-on') }));
  check('the game-over screen gives a Spartan rank and the battle\'s deeds', go.rank.length > 0 && go.shown && /Best streak/.test(go.deeds) && /Perfect blocks: 3/.test(go.deeds), JSON.stringify(go));
  await shoot('05-gameover');

  const errors = await ev(() => window.__game.errors.slice());
  check('no page errors', errors.length === 0 && page.errors.length === 0, [...errors, ...page.errors].join(' | ').slice(0, 300));
} finally {
  await l.close();
}
const failed = results.filter((r) => !r.ok);
console.log(failed.length ? `${failed.length} FAILED of ${results.length}` : `${results.length}/${results.length} passed`);
process.exit(failed.length ? 1 : 0);
