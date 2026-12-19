// The chapter checkpoint: "Fight again" after a death in Zeus' storm (The Cattle of the Sun) starts
// aboard the ship, not a month back on the island; any other start of the chapter starts it fresh.
// Run: node --test odyssey/tests/unit/story-checkpoint.test.mjs
import { register } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';

const LIB = new URL('../../src/main/assets/game/lib/three/', import.meta.url).href;
const hook = `
const LIB = ${JSON.stringify(LIB)};
export async function resolve(spec, context, next) {
  if (spec === 'three') return { url: LIB + 'three.module.js', shortCircuit: true };
  if (spec.startsWith('three/addons/')) return { url: LIB + 'addons/' + spec.slice(13), shortCircuit: true };
  return next(spec, context);
}`;
register(`data:text/javascript,${encodeURIComponent(hook)}`, import.meta.url);

const { EventBus } = await import('../../src/main/assets/game/js/core/events.js');
const { createStory } = await import('../../src/main/assets/game/js/game/story.js');
const { CHAPTERS, chapterNumber } = await import('../../src/main/assets/game/js/game/chapters.js');

function harness() {
  const events = new EventBus();
  const scenes = [];
  const starts = [];
  const cards = [];
  events.on('chapterStart', (e) => starts.push(e));
  events.on('storyCard', (e) => cards.push(e));
  const player = { gear: {}, maxHp: 100, hp: 100, alive: true, pos: { x: 0, y: 0, z: 0, set() {} }, setLoadout() {} };
  const world = { setScene: (cfg) => (scenes.push(cfg), {}) };
  const preloads = []; // the files of each preloadVoice call (a call replaces the last one's plan)
  const audio = { preloadVoice: (files) => preloads.push(files.map((f) => f.file)) };
  const ctx = { events, player, actors: [], world, platform: null, audio };
  return { story: createStory(ctx), scenes, starts, cards, preloads };
}

const N = chapterNumber('thrinacia');

test('the cattle of the Sun has a storm checkpoint aboard the ship', () => {
  const c = CHAPTERS[N - 1];
  assert.ok(c.checkpoints && c.checkpoints.storm, 'checkpoints.storm');
  assert.equal(c.checkpoints.storm.scene.base, 'sea');
  assert.deepEqual(c.checkpoints.storm.scene.sets, ['ship']);
  assert.ok((c.prewarm || []).includes('ship'), 'the ship is built behind the chart');
});

test('"Fight again" past the checkpoint starts at the storm; a fresh start does not', () => {
  const { story, scenes, starts } = harness();
  story.start(N);
  assert.equal(starts.at(-1).resume, null);
  assert.equal(starts.at(-1).place, 'pasture');
  assert.equal(scenes.at(-1).base, 'coast');
  // The script reached the ship (checkpoint('storm')), then Odysseus fell.
  story._S.checkpoint = { index: N - 1, part: 'storm' };
  story.start(N, { retry: true });
  assert.equal(starts.at(-1).resume, 'storm');
  assert.equal(starts.at(-1).place, 'seaCalm', 'the retry is heard at sea from its first frame');
  assert.equal(scenes.at(-1).base, 'sea', 'the retry opens on the ship');
  // Fall again in the storm: the checkpoint still holds.
  story.start(N, { retry: true });
  assert.equal(starts.at(-1).resume, 'storm');
  // The Chapters screen (no retry) starts it from the beginning, and forgets the checkpoint.
  story.start(N);
  assert.equal(starts.at(-1).resume, null);
  assert.equal(scenes.at(-1).base, 'coast');
  story.start(N, { retry: true });
  assert.equal(starts.at(-1).resume, null, 'a retry after a fresh start begins fresh');
});

test("a checkpoint never carries into another chapter, and main.js' entry number is not a retry", () => {
  const { story, starts } = harness();
  story._S.checkpoint = { index: N - 1, part: 'storm' };
  story.start(N + 1, { retry: true });
  assert.equal(starts.at(-1).resume, null);
  story._S.checkpoint = { index: N - 1, part: 'storm' };
  story.start(N, 0);
  assert.equal(starts.at(-1).resume, null);
  // A checkpoint the chapter does not have is ignored.
  story._S.checkpoint = { index: N - 1, part: 'nowhere' };
  story.start(N, { retry: true });
  assert.equal(starts.at(-1).resume, null);
});

test("the storm's lines are fetched with the chapter's, though the storm is a part of its own", () => {
  const { story, preloads } = harness();
  const STORM = ['thrinCloud', 'thrinWest', 'mastWarn', 'thrinHelmsman', 'zeusBoltShip', 'thrinAlone', 'stormStrike'];
  const at = (files, key) => files.findIndex((f) => f.endsWith('/' + key + '.ogg'));
  story.start(N);
  assert.equal(preloads.length, 1, 'one plan per start');
  let files = preloads.at(-1);
  for (const key of STORM) assert.ok(at(files, key) >= 0, `${key} is fetched at the chapter's start`);
  assert.ok(at(files, 'thrinLand') >= 0 && at(files, 'thrinLand') < at(files, 'thrinCloud'), "the island's lines first");
  // A retry from the checkpoint wants the storm's lines first, and none of the island's.
  story._S.checkpoint = { index: N - 1, part: 'storm' };
  story.start(N, { retry: true });
  files = preloads.at(-1);
  assert.equal(at(files, 'thrinCloud'), 0, 'the storm opens the plan');
  for (const key of STORM) assert.ok(at(files, key) >= 0, key);
  assert.equal(at(files, 'thrinLand'), -1);
});

test('a stroke gathering out of view: its bearing and its warning arc', async () => {
  const { threatBearing, warnOpacity } = await import('../../src/main/assets/game/js/ui/hud.js');
  const near = (a, b) => Math.abs(a - b) < 1e-9;
  // Camera space: −z ahead, +x right. The hurt arcs' convention: 0 ahead, +π/2 left, π behind.
  assert.ok(near(threatBearing(0, -5), 0));
  assert.ok(near(threatBearing(-5, 0), Math.PI / 2), 'left');
  assert.ok(near(threatBearing(5, 0), -Math.PI / 2), 'right');
  assert.ok(near(Math.abs(threatBearing(0, 5)), Math.PI), 'behind');
  // Brighter as the strike nears; nothing once it has fallen.
  const avg = (left) => {
    let s = 0;
    for (let i = 0; i < 400; i++) s += warnOpacity(left, 1.3, i * 0.01);
    return s / 400;
  };
  assert.ok(avg(0.2) > avg(1.2) + 0.15);
  assert.ok(avg(1.2) > 0.55, 'plain from the first moment');
  assert.equal(warnOpacity(0, 1.3, 1), 0);
  assert.equal(warnOpacity(-0.1, 1.3, 1), 0);
  for (let t = 0; t < 3; t += 0.07) {
    const o = warnOpacity(0.6, 1.3, t);
    assert.ok(o > 0.3 && o <= 1, `in range at ${t}: ${o}`);
  }
});
