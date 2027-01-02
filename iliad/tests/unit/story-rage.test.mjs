// The rage tiers and the gifts of the gods in the story (game/story.js): the chapter's tier at its
// start ('dayStart'), the escalations ('phase'), the respites of the combat chapters ('respite'),
// and the real player (game/player.js, headless harness) answering them.
// node --test iliad/tests/unit/story-rage.test.mjs
import { register } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const LIB = new URL('../../src/main/assets/game/lib/three/', import.meta.url).href;
const hook = `
const LIB = ${JSON.stringify(LIB)};
export async function resolve(spec, context, next) {
  if (spec === 'three') return { url: LIB + 'three.module.js', shortCircuit: true };
  if (spec.startsWith('three/addons/')) return { url: LIB + 'addons/' + spec.slice(13), shortCircuit: true };
  return next(spec, context);
}`;
register(`data:text/javascript,${encodeURIComponent(hook)}`, import.meta.url);

const GAME = '../../src/main/assets/game/js/';
const { CHAPTERS } = await import(GAME + 'game/chapters.js');
const { RAGE_TIERS } = await import(GAME + 'game/rage.js');
const { BOONS, HERO_BOON_WEIGHTS } = await import(GAME + 'game/boons.js');
const { RESPITE, createStory } = await import(GAME + 'game/story.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');
const { createHarness, createHeadlessCtx } = await import('../sandbox/gameplay-harness.js');

const storySrc = readFileSync(new URL(GAME + 'game/story.js', import.meta.url), 'utf8');

/** The body of a story script (`*name(` up to the next script, or the scripts' end), as text. */
function scriptBody(name) {
  const at = storySrc.indexOf(`    *${name}(`);
  assert.ok(at >= 0, `script ${name}`);
  const ends = [storySrc.indexOf('\n    *', at + 6), storySrc.indexOf('\n  };', at)].filter((i) => i > 0);
  return storySrc.slice(at, Math.min(...ends));
}
function helperBody(name) {
  const at = storySrc.indexOf(`  function* ${name}(`);
  assert.ok(at >= 0, `helper ${name}`);
  return storySrc.slice(at, storySrc.indexOf('\n  }\n', at));
}

test('story.js starts the rage at the chapter tier and offers gifts at respites', () => {
  assert.match(storySrc, /if \(c\.combat\) ev\.emit\('dayStart', \{ day: c\.tier/);
  assert.match(storySrc, /ev\.emit\('respite'/);
  assert.match(storySrc, /ev\.emit\('phase', \{ day: S\.chapter\.tier \+ 1/);
  assert.match(storySrc, /S\.respites = 0;/);
  // The respite never fires with a foe alive, outside a combat chapter, or past its limit.
  const r = helperBody('respite');
  assert.match(r, /S\.chapter\.combat/);
  assert.match(r, /hostilesAlive\(\) > 0/);
  assert.match(r, /S\.respites >= RESPITE\.max/);
  assert.equal(RESPITE.max, 2);
  // Each combat chapter has a respite (the river and returns through their second halves).
  for (const id of ['alone', 'hector']) assert.match(scriptBody(id), /yield\* respite\(\)/, id);
  assert.match(helperBody('dolonCamp'), /yield\* respite\(\)/, 'dolon (its camp part)');
  for (const h of ['riverFlood', 'returnsHector']) assert.match(helperBody(h), /escalate\(\);\s*yield\* respite\(\)/, h);
});

test('the combat chapters are flagged; the others never offer gifts', () => {
  const combat = CHAPTERS.filter((c) => c.combat === true).map((c) => c.id);
  assert.deepEqual(combat.sort(), ['alone', 'diomedes', 'dolon', 'duel', 'farewell', 'hector', 'returns', 'river']);
  for (const id of combat) assert.ok(CHAPTERS.find((c) => c.id === id));
  for (const id of ['quarrel', 'thersites', 'trench', 'games', 'priam']) {
    assert.ok(!CHAPTERS.find((c) => c.id === id).combat, id);
    assert.doesNotMatch(scriptBody(id), /respite\(\)/, `${id} has no respite`);
  }
  for (const c of CHAPTERS) assert.ok(c.tier >= 1 && c.tier <= 3, `${c.id} tier ${c.tier}`);
});

test('the real player: dayStart { day } raises the rage tier, a story escalation too, a reset goes back to the first', () => {
  const ctx = createHeadlessCtx({ EventBus, createRng });
  const h = createHarness(ctx);
  const P = h.player;
  const tiers = [];
  ctx.events.on('rageTier', (e) => tiers.push(e));
  h.reset();
  assert.equal(P.ragePerks.tier, 1);
  ctx.events.emit('dayStart', { day: 3, story: true });
  assert.equal(P.ragePerks.tier, 3);
  assert.equal(P.ragePerks.name, RAGE_TIERS[2].name);
  assert.deepEqual(tiers.map((e) => e.tier), [3]);
  ctx.events.emit('dayStart', { day: 2, story: true });
  assert.equal(P.ragePerks.tier, 3, 'it never falls within a chapter');
  ctx.events.emit('phase', { day: 4, phase: 2, story: true });
  assert.equal(P.ragePerks.tier, 3, 'rageTier caps a day past 3 without phase C at the third');
  h.reset();
  assert.equal(P.ragePerks.tier, 1);
  ctx.events.emit('phase', { day: 3, phase: 2, story: true });
  assert.equal(P.ragePerks.tier, 3);
});

test('the real player: a respite offers three gifts weighted by the chapter hero; boonPending follows the offer', () => {
  const ctx = createHeadlessCtx({ EventBus, createRng });
  const h = createHarness(ctx);
  const P = h.player;
  const tagOf = new Map(BOONS.map((b) => [b.id, b.tag]));
  const count = (hero) => {
    ctx.waves = { chapter: CHAPTERS.find((c) => c.hero === hero && c.combat) };
    const n = { wrath: 0, cunning: 0, divine: 0 };
    for (let i = 0; i < 200; i++) {
      h.reset();
      ctx.events.emit('respite', { story: true });
      assert.equal(P.boonOffer.length, 3);
      assert.equal(P.boonPending, true);
      for (const id of P.boonOffer) n[tagOf.get(id)]++;
      assert.ok(P.pickBoon(0));
      assert.equal(P.boonPending, false);
    }
    return n;
  };
  const a = count('achilles');
  const o = count('odysseus');
  assert.ok(a.wrath > a.cunning, `Achilles: ${JSON.stringify(a)}`);
  assert.ok(o.cunning > o.wrath, `Odysseus: ${JSON.stringify(o)}`);
  assert.ok(HERO_BOON_WEIGHTS.achilles.wrath > 1 && HERO_BOON_WEIGHTS.odysseus.cunning > 1);
  delete ctx.waves;
});

/**
 * The real story with stand-ins: foes spawn dead (every fight is won at once) and never join
 * ctx.actors unless asked; the player answers 'respite' with three gifts, as player.js does.
 */
function storyRun({ view, liveFoe = false } = {}) {
  const events = new EventBus();
  const log = [];
  const picks = [];
  const player = {
    pos: new THREE.Vector3(),
    yaw: 0,
    rage: 0,
    alive: true,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    boonOffer: null,
    setLoadout() {},
    pickBoon(i) {
      picks.push(i);
      this.boonOffer = null;
      return true;
    },
  };
  const actors = [];
  const dead = (kind, x, z) => ({ kind, alive: false, team: 'persian', role: 'melee', hp: 0, maxHp: 100, pos: new THREE.Vector3(x, 0, z) });
  const ai = {
    spawnEnemy: (kind, x, z) => dead(kind, x, z),
    spawnAlly: (x) => ({ alive: true, team: 'greek', role: 'ally', pos: new THREE.Vector3(x, 0, 0) }),
    spawnNpc: (kind, x, z) => ({ kind, alive: true, team: 'neutral', role: 'npc', pos: new THREE.Vector3(x, 0, z) }),
    ensureAllies() {},
    playClip() {},
  };
  if (liveFoe) actors.push({ alive: true, team: 'persian', role: 'archer', pos: new THREE.Vector3() });
  const ctx = { events, player, actors, ai, view, rng: createRng(7), world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  for (const name of ['dayStart', 'phase', 'respite', 'chapterComplete']) events.on(name, (e) => log.push([name, e, story.state]));
  events.on('respite', () => {
    player.boonOffer = ['a', 'b', 'c'];
  });
  const story = createStory(ctx);
  const DT = 1 / 30;
  const step = (s) => {
    for (let i = 0, n = Math.round(s / DT); i < n; i++) story.update(DT);
  };
  /** Steps until `pred` (at most `max` s); the game seconds it took. */
  const until = (pred, max = 600) => {
    let t = 0;
    while (!pred() && t < max) {
      story.update(DT);
      t += DT;
    }
    assert.ok(pred(), `within ${max} s`);
    return t;
  };
  return { story, player, log, picks, step, until, count: (name) => log.filter((e) => e[0] === name).length };
}

const RETURNS = CHAPTERS.findIndex((c) => c.id === 'returns') + 1;

test('Achilles Returns, run: the rage starts at the tier, rises for Hector, and the gods choose after RESPITE.wait', () => {
  const r = storyRun();
  r.story.start(RETURNS);
  assert.deepEqual(r.log.map((e) => e[0]), ['dayStart']);
  assert.equal(r.log[0][1].day, 2);
  r.until(() => r.count('respite') > 0);
  const phase = r.log.find((e) => e[0] === 'phase');
  assert.ok(phase && phase[1].day === 3 && phase[1].phase === 2, 'the escalation before the respite');
  assert.ok(r.log.indexOf(phase) < r.log.findIndex((e) => e[0] === 'respite'));
  assert.equal(r.player.boonOffer.length, 3);
  // The script waits on the pick: nothing chosen, nothing further, until RESPITE.wait.
  r.step(RESPITE.wait - 1);
  assert.deepEqual(r.picks, []);
  assert.ok(r.player.boonOffer);
  r.step(1.5);
  assert.deepEqual(r.picks, [0], 'the gods choose the first');
  assert.equal(r.player.boonOffer, null);
  r.until(() => r.story.state === 'done');
  assert.equal(r.count('respite'), 1, 'one respite in the chapter');
});

test('a pick ends the wait at once; a retry at the Hector checkpoint offers again (the count is per start)', () => {
  const r = storyRun();
  r.story.start(RETURNS);
  r.until(() => r.count('respite') > 0);
  r.player.pickBoon(1);
  r.step(1);
  r.until(() => r.story.state === 'done');
  assert.deepEqual(r.picks, [1], 'the gods never chose over the pick');
  r.story.start(RETURNS, { retry: true });
  r.until(() => r.count('respite') > 1, 30);
  assert.deepEqual(r.log.filter((e) => e[0] === 'dayStart').map((e) => e[1].day), [2, 2]);
});

test('Iliad Heroes (view third): the gods choose after RESPITE.padWait', () => {
  assert.ok(RESPITE.padWait > 0 && RESPITE.padWait < RESPITE.wait);
  const r = storyRun({ view: 'third' });
  r.story.start(RETURNS);
  r.until(() => r.count('respite') > 0);
  r.step(RESPITE.padWait - 1);
  assert.deepEqual(r.picks, []);
  r.step(1.5);
  assert.deepEqual(r.picks, [0]);
});

test('no respite with a hostile alive; Hector starts at the third tier; non-combat chapters send no dayStart', () => {
  const live = storyRun({ liveFoe: true });
  live.story.start(RETURNS);
  live.until(() => live.count('phase') > 0);
  live.step(2);
  assert.equal(live.count('respite'), 0, 'an archer still shoots: no gifts');
  const h = storyRun();
  h.story.start(CHAPTERS.findIndex((c) => c.id === 'hector') + 1);
  assert.equal(h.log[0][1].day, 3);
  for (const c of CHAPTERS.filter((x) => !x.combat)) {
    const n = storyRun();
    n.story.start(CHAPTERS.indexOf(c) + 1);
    assert.equal(n.count('dayStart'), 0, c.id);
  }
});
