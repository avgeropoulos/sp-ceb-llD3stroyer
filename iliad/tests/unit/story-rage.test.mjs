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
const { RESPITE } = await import(GAME + 'game/story.js');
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
  assert.match(storySrc, /ev\.emit\('dayStart', \{ day: c\.tier/);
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
  for (const id of ['dolon', 'alone', 'hector']) assert.match(scriptBody(id), /yield\* respite\(\)/, id);
  for (const h of ['riverFlood', 'returnsHector']) assert.match(helperBody(h), /escalate\(\);\s*yield\* respite\(\)/, h);
});

test('the combat chapters are flagged; the others never offer gifts', () => {
  const combat = CHAPTERS.filter((c) => c.combat === true).map((c) => c.id);
  assert.deepEqual(combat.sort(), ['alone', 'dolon', 'hector', 'returns', 'river']);
  for (const id of combat) assert.ok(CHAPTERS.find((c) => c.id === id));
  for (const id of ['quarrel', 'thersites', 'trench', 'games']) {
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
