// Campaign data (§13) and the waves state machine (§11) with a fake ai/player/combat.
// node --test odyssey/tests/unit/ai-waves.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import {
  DAYS, VOICE, RESPITE, SPAWN, ALLY_SLOTS, ITHACA_SLOTS, LEONIDAS_X, PARTS, LEADERS, MELEE_KINDS, HEAVY_KINDS,
  firstEntryOfDay, meleeCount,
} from '../../src/main/assets/game/js/game/campaign.js';
import { createWaves } from '../../src/main/assets/game/js/game/waves.js';
import { SPEAKERS } from '../../src/main/assets/game/js/audio/audio.js';
import { ENEMIES } from '../../src/main/assets/game/js/game/rules.js';
import { EventBus } from '../../src/main/assets/game/js/core/events.js';
import { createRng } from '../../src/main/assets/game/js/core/math.js';

test('campaign data matches §13: the voyage from Ismarus to Ithaca', () => {
  assert.deepEqual(DAYS.map((d) => [d.day, d.time, d.title]), [
    [1, 'morning', 'Ismarus'], [1, 'dusk', 'The Cicones Return'], [2, 'dusk', 'The Cyclops'],
    [2, 'noon', 'The Laestrygonians'], [2, 'underworld', 'The House of Hades'], [3, 'afternoon', 'Ithaca'],
  ]);
  assert.deepEqual(PARTS, { 1: 'Ismarus', 2: 'The Wanderings', 3: 'Ithaca' });
  assert.deepEqual(DAYS.map((d) => d.endSource || null), [null, 'Odyssey 9.62-63', 'Odyssey 9.502-505', 'Odyssey 10.131-132', 'Achilles, Odyssey 11.489-491', 'Odyssey 24.546-548']);
  // Every wave has men, and every kind in a wave is a melee kind (or archers) with stats.
  const waves = DAYS.flatMap((d) => d.waves || d.phases.flatMap((p) => p.waves));
  for (const w of waves) {
    assert.ok(meleeCount(w) > 0);
    assert.ok(w.alive > 0);
    for (const k of Object.keys(w)) {
      if (['alive', 'subtitle', 'volleyEvery', 'behindShare', 'surge', 'archer'].includes(k)) continue;
      assert.ok(MELEE_KINDS.includes(k), `kind ${k}`);
      assert.ok(ENEMIES[k], `stats for ${k}`);
    }
  }
  for (const k of HEAVY_KINDS) assert.ok(MELEE_KINDS.includes(k));
  // The Cyclops is fought alone; the Laestrygonians throw rocks, with no archers.
  assert.deepEqual(DAYS[2].waves.map((w) => [w.cyclops, w.alive]), [[1, 1]]);
  assert.equal(DAYS[3].volley, 'rocks');
  assert.ok(DAYS[3].waves.every((w) => w.giant > 0 && !w.archer && w.volleyEvery > 0));
  assert.ok(DAYS[4].waves.every((w) => w.shade > 0));
  // Ithaca: three phases, the storeroom surges come partly from behind; the Odyssey ends in victory.
  const ith = DAYS[5];
  assert.deepEqual(ith.phases.map((p) => [p.id, p.title]), [['A', 'The Suitors'], ['B', 'The Storeroom'], ['C', 'The Kinsmen']]);
  const [A, B, C] = ith.phases;
  assert.equal(A.waves.length, 3);
  assert.ok(B.waves.every((w) => w.surge && w.behindShare > 0));
  assert.equal(B.lull, 6);
  assert.equal(C.waves.length, 2);
  assert.ok(!C.endless && !B.killAlly && !B.noRefill && !C.swordOnly);
  assert.equal(ith.victory, true);
  assert.deepEqual(ith.endLines, ['athena']);
  assert.deepEqual(DAYS[2].endLines, ['nobodyKills']);
  assert.deepEqual([...ith.allySlots], [...ITHACA_SLOTS]);
  assert.deepEqual([...ITHACA_SLOTS], [-1.4, 1.4]);
  assert.deepEqual(RESPITE, { motion: 18, touch: 10, readyAfter: 3, heal: 0.35, spears: 5 });
  assert.deepEqual(SPAWN.interval, [1.2, 2.0]);
  assert.deepEqual(SPAWN.front, { x: [-6, 7], z: [-26, -20] });
  assert.deepEqual(SPAWN.archer, { x: [-6, 7], z: [-45, -35] });
  assert.equal(SPAWN.respiteLead, 6);
  assert.deepEqual(DAYS[0].vanguard, { count: 4, z: -16 });
  assert.deepEqual(SPAWN.behind.z, [30, 40]);
  assert.deepEqual([...ALLY_SLOTS], [-4.2, -2.8, -1.4, 1.4, 2.8, 4.2, 5.6]);
  assert.equal(LEONIDAS_X, -1.4);
  assert.deepEqual([firstEntryOfDay(1), firstEntryOfDay(2), firstEntryOfDay(3)], [0, 2, 5]);
});

test('voice lines: known speakers, and the Homeric lines in their mouths', () => {
  const lines = Object.values(VOICE).map((v) => `${v.speaker}: ${v.text}`);
  for (const l of [
    'Polyphemus: Strangers, who are you?', 'Odysseus: Nobody is my name. Nobody, they call me.',
    'Polyphemus: Nobody is killing me, by guile and not by force!', 'Athena: Hold back from grievous war, men of Ithaca!',
    'Odysseus: You dogs! You thought I would never come home from the land of Troy.',
  ]) assert.ok(lines.includes(l), l);
  for (const v of Object.values(VOICE)) assert.ok(SPEAKERS[v.speaker], v.speaker);
  // Every line an entry or phase names exists.
  for (const e of DAYS) {
    for (const k of [...(e.intro || []), ...(e.endLines || []), ...(e.volleyLines || []), ...(e.phases || []).flatMap((p) => p.intro || [])]) assert.ok(VOICE[k], k);
  }
});

/** A fake world around createWaves: the "player" kills every melee enemy `killAfter` s after it spawns. */
function harness({ motion = false, killAfter = 3, readyAfter = null } = {}) {
  const events = new EventBus();
  const log = [];
  const t = { gnow: 0 };
  const actors = [];
  const calls = { volley: [], heal: [], refill: 0, ensure: [], helot: 0, kill: [], retreat: 0, time: [], music: [], banner: [], clearCorpses: 0, spawns: [], dismiss: [] };
  const ctx = {
    events, rng: createRng(7), time: t, actors,
    settings: { control: motion ? 'motion' : 'touch' },
    player: { maxHp: 100, hp: 100, kills: 3, score: 1234, heal: (n) => calls.heal.push([t.gnow, n]), refillSpears: () => calls.refill++ },
    combat: { volley: (o) => calls.volley.push({ t: t.gnow, ...o }) },
    world: { setTimeOfDay: (x) => calls.time.push(x) },
    audio: { setMusic: (m) => calls.music.push(m) },
    hud: { banner: (text) => calls.banner.push(text) },
    ai: {
      spawnEnemy(kind, x, z, opts) {
        const a = { kind, role: kind === 'archer' ? 'archer' : 'melee', alive: true, born: t.gnow, pos: { x, z }, fromBehind: !!(opts && opts.fromBehind) };
        actors.push(a);
        calls.spawns.push({ t: t.gnow, kind, x, z, fromBehind: a.fromBehind });
        return a;
      },
      get enemiesAlive() { return actors.filter((a) => a.alive && a.role === 'melee').length; },
      playerAttackers: [],
      ensureAllies: (xs, o) => calls.ensure.push([t.gnow, xs && xs.length, !!(o && o.walkIn)]),
      dismissAllies: (xs) => calls.dismiss.push([t.gnow, [...xs]]),
      spawnHelot: () => calls.helot++,
      killAlly: (n) => calls.kill.push([t.gnow, n]),
      retreatArchers: () => { calls.retreat++; for (const a of actors) if (a.role === 'archer') a.alive = false; },
      clearCorpses: () => calls.clearCorpses++,
    },
  };
  for (const n of ['dayStart', 'waveStart', 'waveCleared', 'respite', 'phase', 'voice', 'gameOver', 'victory', 'scene']) events.on(n, (e) => log.push({ n, t: +t.gnow.toFixed(3), ...e }));
  const waves = createWaves(ctx);
  ctx.waves = waves;
  const step = (dt) => {
    t.gnow += dt;
    for (const a of actors) if (a.alive && a.role === 'melee' && t.gnow - a.born > killAfter) a.alive = false;
    ctx.ai.playerAttackers.length = actors.some((a) => a.alive && a.role === 'melee') ? 1 : 0;
    if (readyAfter !== null && waves.inRespite) {
      const r = log.filter((e) => e.n === 'respite').pop();
      if (r && t.gnow - r.t >= readyAfter) waves.ready();
    }
    waves.update(dt);
  };
  return { ctx, waves, log, calls, step, t, events };
}

test('the campaign runs from Ismarus to Ithaca and ends in victory', () => {
  const h = harness({ readyAfter: 6 });
  h.waves.start(1);
  assert.equal(h.waves.state, 'intro');
  assert.equal(h.waves.title, 'Ismarus');
  assert.equal(h.waves.phaseTitle, '');
  let bAt = null;
  const titles = new Set();
  for (let i = 0; i < 200000 && h.waves.state !== 'over'; i++) {
    h.step(0.05);
    if (bAt === null && h.waves.phase === 'B') bAt = h.t.gnow;
    if (h.waves.phaseTitle) titles.add(h.waves.phaseTitle);
  }
  assert.equal(h.waves.state, 'over');
  assert.equal(h.waves.running, false);
  const seq = h.log.filter((e) => e.n !== 'voice' && e.n !== 'scene').map((e) => `${e.n}:${e.day}${e.phase || ''}${e.wave ? '#' + e.wave : ''}`);
  assert.deepEqual(seq.filter((s) => s.startsWith('dayStart')), ['dayStart:1', 'dayStart:1', 'dayStart:2', 'dayStart:2', 'dayStart:2', 'dayStart:3']);
  assert.deepEqual(h.log.filter((e) => e.n === 'dayStart').map((e) => e.title), DAYS.map((d) => d.title));
  assert.deepEqual(seq.filter((s) => s.startsWith('phase')), ['phase:3A', 'phase:3B', 'phase:3C']);
  assert.deepEqual([...titles], ['The Suitors', 'The Storeroom', 'The Kinsmen']);
  assert.equal(seq.filter((s) => s.startsWith('waveStart')).length, 3 + 2 + 1 + 2 + 2 + 3 + 3 + 2);
  // Respites between waves (none for the lone Cyclops; Ithaca's storeroom surges have lulls instead).
  assert.equal(seq.filter((s) => s.startsWith('respite')).length, 2 + 1 + 0 + 1 + 1 + 2 + 0 + 1);
  // Victory, not gameOver, and nothing after it.
  assert.equal(h.log.filter((e) => e.n === 'gameOver').length, 0);
  const win = h.log.find((e) => e.n === 'victory');
  assert.ok(win, 'victory');
  assert.deepEqual({ day: win.day, kills: win.kills, score: win.score, title: win.title }, { day: 3, kills: 3, score: 1234, title: 'Ithaca' });
  assert.equal(h.log[h.log.length - 1].n, 'victory');
  // Time of day, the scene (no army in the distance unless an entry asks for one).
  assert.deepEqual(h.calls.time, ['morning', 'dusk', 'dusk', 'noon', 'underworld', 'afternoon']);
  const scenes = h.log.filter((e) => e.n === 'scene');
  assert.deepEqual(scenes.map((e) => e.time), ['morning', 'dusk', 'dusk', 'noon', 'underworld', 'afternoon']);
  assert.deepEqual(scenes.map((e) => e.horde), DAYS.map((d) => (Number.isFinite(d.horde) ? d.horde : 0)));
  assert.equal(h.calls.kill.length, 0, 'no scripted deaths');
  // Ithaca: only Telemachus and Philoetius stand by Odysseus.
  const ithAt = h.log.find((e) => e.n === 'dayStart' && e.day === 3).t;
  const dis = h.calls.dismiss.filter(([t]) => t >= ithAt);
  assert.ok(dis.length >= 1 && dis.every(([, xs]) => xs.length === 2 && xs[0] === -1.4 && xs[1] === 1.4));
  assert.ok(h.calls.ensure.filter(([t]) => t >= ithAt).every(([, n]) => n === ITHACA_SLOTS.length));
  assert.ok(h.calls.ensure.filter(([t]) => t < ithAt).every(([, n]) => n === ALLY_SLOTS.length));
  // Ismarus' vanguard (4 Cicones at z ≈ −16, placed at Set sail); every other front spawn at z −26…−20.
  const front = h.calls.spawns.filter((s) => !s.fromBehind && s.kind !== 'archer');
  assert.deepEqual(front.slice(0, 4).map((s) => [s.t, s.kind]), [[0, 'cicone'], [0, 'cicone'], [0, 'cicone'], [0, 'cicone']]);
  assert.ok(front.slice(0, 4).every((s) => s.z >= -16.5 && s.z <= -15));
  assert.ok(front.slice(4).every((s) => s.z >= -26 && s.z <= -20 && s.x >= -6 && s.x <= 7));
  assert.ok(h.calls.spawns.filter((s) => s.kind === 'archer').every((s) => s.z >= -45 && s.z <= -35));
  // The storeroom and the kinsmen: some suitors come round from behind (z 30..40), never before phase B.
  const behind = h.calls.spawns.filter((s) => s.fromBehind);
  assert.ok(behind.length > 3 && behind.every((s) => (s.kind === 'suitor' || s.kind === 'lord') && s.z >= 30 && s.z <= 40 && s.t >= bAt));
  // Rocks fly only at the Laestrygonians; arrows elsewhere.
  const lAt = h.log.filter((e) => e.n === 'dayStart')[3].t, hAt = h.log.filter((e) => e.n === 'dayStart')[4].t;
  const rocks = h.calls.volley.filter((v) => v.projectile === 'rock');
  // (The giants fall before their first throw here; the Laestrygonians test below times the rocks.)
  assert.ok(rocks.every((v) => v.t > lAt && v.t < hAt && v.count === 26));
  assert.ok(h.calls.volley.filter((v) => v.projectile !== 'rock').every((v) => v.projectile === 'arrow' && (v.t < lAt || v.t > hAt)));
  // End cards in order, each entry's endLines first.
  assert.deepEqual(h.calls.banner, DAYS.filter((d) => d.endCard).map((d) => d.endCard));
  const voices = h.log.filter((e) => e.n === 'voice');
  const cry = voices.find((v) => v.key === 'nobodyKills');
  const athena = voices.find((v) => v.key === 'athena');
  assert.ok(cry && cry.speaker === 'Polyphemus' && athena && athena.speaker === 'Athena');
  assert.ok(athena.t < win.t);
  // 'Shields up!' at a volley warning, at most once per 12 s, by the leader.
  const shields = voices.filter((v) => v.key === 'shieldsUp');
  assert.ok(shields.length >= 2);
  assert.ok(shields.every((v, i) => i === 0 || v.t - shields[i - 1].t >= 12 - 1e-6));
  assert.ok(shields.every((v) => h.calls.volley.some((x) => Math.abs(x.t - v.t) < 1e-6)));
  // Battle barks belong to the leader of each part.
  for (const v of voices.filter((x) => ['holdTheLine', 'shieldsUp', 'warcry'].includes(x.key))) {
    const day = h.log.filter((e) => e.n === 'dayStart' && e.t <= v.t).pop().day;
    assert.equal(v.speaker, LEADERS[day], `${v.key} at ${v.t}`);
  }
  assert.deepEqual(h.log.filter((e) => e.n === 'waveCleared' && e.phase === 'B').map((e) => e.title), ['Driven back (1/3)', 'Driven back (2/3)', 'Driven back (3/3)']);
});

test('gameOver comes 3.2 s after death, with the place', () => {
  const h = harness({ killAfter: 1e9 });
  h.waves.start(2, 1);
  for (let i = 0; i < 40 * 20; i++) h.step(0.05);
  const dead = h.t.gnow;
  h.events.emit('playerDeath', {});
  for (let i = 0; i < 10 * 20; i++) h.step(0.05);
  const over = h.log.find((e) => e.n === 'gameOver');
  assert.ok(over, 'gameOver');
  assert.ok(Math.abs(over.t - dead - 3.2) < 0.051, `gameOver at +${over.t - dead}`);
  assert.deepEqual({ day: over.day, wave: over.wave, kills: over.kills, score: over.score, title: over.title }, { day: 2, wave: 1, kills: 3, score: 1234, title: 'The Laestrygonians' });
  assert.equal(h.log.filter((e) => e.n === 'victory').length, 0);
  assert.equal(h.waves.state, 'over');
});

test('respites last 10 s (touch) / 18 s (motion); READY ends them at ≥ 3 s', () => {
  for (const [motion, ready, want] of [[false, null, 10], [true, null, 18], [true, 2, 3], [true, 9, 9]]) {
    const h = harness({ motion, killAfter: 1 });
    h.waves.start(1);
    let rAt = null, readyRes = null;
    for (let i = 0; i < 40000; i++) {
      h.step(0.05);
      const r = h.log.find((e) => e.n === 'respite');
      if (r && rAt === null) rAt = r.t;
      if (rAt !== null && ready !== null && readyRes === null && h.t.gnow - rAt >= ready - 1e-9) readyRes = h.waves.ready();
      if (rAt !== null && h.log.some((e) => e.n === 'waveStart' && e.t > rAt)) break;
    }
    const next = h.log.find((e) => e.n === 'waveStart' && e.t > rAt).t;
    assert.ok(Math.abs(next - rAt - want) < 0.11, `motion=${motion} ready=${ready}: ${next - rAt}`);
    const r = h.log.find((e) => e.n === 'respite');
    assert.equal(r.seconds, motion ? 18 : 10);
    if (ready !== null) assert.equal(readyRes, true);
    // 35% heal, spears, helot and walk-in allies.
    assert.ok(h.calls.heal.some(([, n]) => Math.abs(n - 35) < 1e-9));
    assert.ok(h.calls.helot >= 1 && h.calls.ensure.some((e) => e[2] === true));
  }
});

test('READY is ignored outside a respite and in phase B lulls', () => {
  const h = harness({ killAfter: 1 });
  assert.equal(h.waves.ready(), false);
  h.waves.start(3);
  assert.equal(h.waves.ready(), false);
  let lullSeen = false;
  for (let i = 0; i < 40000 && !lullSeen; i++) {
    h.step(0.05);
    if (h.waves.phase === 'B' && h.waves.state === 'respite') {
      lullSeen = true;
      assert.equal(h.waves.inRespite, false);
      assert.equal(h.waves.canReady, false);
      assert.equal(h.waves.ready(), false);
      assert.ok(h.waves.respiteLeft > 0 && h.waves.respiteLeft <= 6);
    }
  }
  assert.ok(lullSeen);
});

test('stop() cancels everything silently', () => {
  const h = harness({ killAfter: 1e9 });
  h.waves.start(2);
  for (let i = 0; i < 25 * 20; i++) h.step(0.05);
  assert.equal(h.waves.state, 'fighting');
  const n = h.log.length, v = h.calls.volley.length, s = h.calls.spawns.length;
  h.waves.stop();
  h.events.emit('playerDeath', {});
  for (let i = 0; i < 200 * 20; i++) h.step(0.05);
  assert.equal(h.log.length, n);
  assert.equal(h.calls.volley.length, v);
  assert.equal(h.calls.spawns.length, s);
  assert.equal(h.waves.state, 'over');
});

test('first volley ≥ 12 s after waveStart, then every volleyEvery', () => {
  // The Cicones at dusk, wave 1: volleyEvery 26 (no archer getters: the clock alone).
  const h = harness({ killAfter: 1e9 });
  h.waves.start(1, 1);
  for (let i = 0; i < 130 * 20; i++) h.step(0.05);
  const ws = h.log.find((e) => e.n === 'waveStart').t;
  const vs = h.calls.volley.map((v) => v.t - ws);
  assert.ok(vs[0] >= 12 && vs[0] <= 15.01, String(vs[0]));
  for (let i = 1; i < vs.length; i++) assert.ok(Math.abs(vs[i] - vs[i - 1] - 26) < 0.06);
  assert.ok(vs.length >= 4);
  assert.ok(h.calls.volley.every((v) => v.projectile === 'arrow' && v.count === 300));
  // Spawns respect the alive cap of 6.
  assert.ok(h.ctx.ai.enemiesAlive <= 6);
});

test('the Laestrygonians hurl rocks on the clock, with no archers', () => {
  const h = harness({ killAfter: 1e9 });
  h.waves.start(2, 1);
  for (let i = 0; i < 90 * 20; i++) h.step(0.05);
  assert.equal(h.waves.title, 'The Laestrygonians');
  const ws = h.log.find((e) => e.n === 'waveStart').t;
  const vs = h.calls.volley.map((v) => v.t - ws);
  assert.ok(vs.length >= 3);
  for (let i = 1; i < vs.length; i++) assert.ok(Math.abs(vs[i] - vs[i - 1] - 20) < 0.06);
  assert.ok(h.calls.volley.every((v) => v.projectile === 'rock' && v.count === 26));
  assert.equal(h.calls.spawns.filter((s) => s.kind === 'archer').length, 0);
  assert.ok(h.calls.spawns.every((s) => s.kind === 'giant'));
});

test('starting on Ithaca: the contest is done, then phase A in the afternoon', () => {
  const h = harness();
  h.waves.start(3);
  for (let i = 0; i < 30 * 20; i++) h.step(0.05);
  const voices = h.log.filter((e) => e.n === 'voice').map((v) => v.speaker + ': ' + v.key);
  assert.equal(voices[0], 'Odysseus: contest');
  assert.equal(voices[1], 'Odysseus: dogs');
  assert.deepEqual(h.calls.time, ['afternoon']);
  assert.equal(h.waves.phase, 'A');
  assert.equal(h.waves.title, 'Ithaca');
  assert.equal(h.waves.phaseTitle, 'The Suitors');
  assert.deepEqual(h.calls.ensure[0].slice(1), [2, false]);
  assert.deepEqual(h.calls.dismiss[0][1], [-1.4, 1.4]);
  assert.equal(h.calls.music[0], 'lastStand');
});

test('heavy kinds go in the second half of their wave', () => {
  for (let seed = 0; seed < 5; seed++) {
    const h = harness({ killAfter: 0.5 });
    h.ctx.rng = createRng(seed + 11);
    h.waves.start(1, 1);
    h.waves.start(1, 1);
    for (let i = 0; i < 400 * 20 && h.log.filter((e) => e.n === 'waveCleared').length < 1; i++) h.step(0.05);
    const c = h.log.find((e) => e.n === 'waveCleared').t;
    const melee = h.calls.spawns.filter((s) => s.t <= c && s.kind !== 'archer').map((s) => s.kind);
    const i = melee.indexOf('chieftain');
    assert.ok(i >= Math.floor(melee.length / 2) - 1, `chieftain at ${i} of ${melee.length}`);
  }
});
