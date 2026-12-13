// Regression tests for the story/audio review fixes: earned gear rebuilt from nothing on every
// chapter start (no +25 health per retry, no bow buffs leaking into later chapters or the
// Palaestra); the voice queue holding a line for its English when it falls back to TTS; TTS stopped
// in the pause menu; and the voice cache dropping the chapter's latest-wanted lines, not its first.
// Run: node --test odyssey/tests/unit/story-audio-fixes.test.mjs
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
const { createStory, lineSeconds, ttsHold, voiceLine } = await import('../../src/main/assets/game/js/game/story.js');
const { CHAPTERS } = await import('../../src/main/assets/game/js/game/chapters.js');
const { createAudio, evictsBefore, SPEAKERS } = await import('../../src/main/assets/game/js/audio/audio.js');

const GAP = 0.35;
const DEFAULT_GEAR = { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 };

/** A story with a stand-in player whose setLoadout sets maxHp from the gear, as player.js does. */
function storyHarness() {
  const events = new EventBus();
  const player = {
    gear: { ...DEFAULT_GEAR },
    maxHp: 100,
    hp: 100,
    alive: true,
    pos: { x: 0, y: 0, z: 0 },
    setLoadout() {
      this.maxHp = 100 + this.gear.maxHpBonus;
      this.hp = this.maxHp;
    },
  };
  const ctx = { events, player, actors: [], world: { setScene: () => ({}) }, platform: null, audio: null };
  return { story: createStory(ctx), player };
}

test('a chapter start rebuilds the earned gear from nothing: retries add no health', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const { story, player } = storyHarness();
  const n = CHAPTERS.findIndex((c) => c.id === 'circe') + 2; // the first chapter after Circe's table
  for (let i = 0; i < 3; i++) {
    story.start(n);
    assert.equal(player.gear.maxHpBonus, 25, `start ${i + 1}`);
    assert.equal(player.maxHp, 125, `start ${i + 1}`);
    assert.equal(player.hp, 125);
  }
  story.start(CHAPTERS.length);
  assert.equal(player.maxHp, 125, 'one +25 for the whole run');
  assert.equal(player.gear.swordMul, 1.3);
  assert.equal(player.gear.armor, 0.2);
});

test("a chapter's own buffs and later rewards do not leak into a replay, the Palaestra or the title", () => {
  const { story, player } = storyHarness();
  story.start(CHAPTERS.length - 1);
  Object.assign(player.gear, { bowMul: 1.5, bowPierce: true, armor: 0.2 }); // the bow script's gear()
  story.start(1);
  assert.deepEqual(player.gear, DEFAULT_GEAR, 'a replay of Ismarus starts bare');
  assert.equal(player.maxHp, 100);
  story.start(CHAPTERS.length - 1);
  story.stop(); // main.js resetAll stops the story before every mode's player.reset()
  assert.deepEqual(player.gear, DEFAULT_GEAR, 'stop() clears it for training and the title');
});

test('lineSeconds: with clips a line holds for its clip; without, for at least its English', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const l = voiceLine('prophecy');
  assert.ok(l && l.clip, 'prophecy has a clip');
  assert.equal(lineSeconds(l), l.clip.dur + GAP);
  assert.equal(lineSeconds(l, true), l.clip.dur + GAP);
  assert.ok(lineSeconds(l, false) >= lineSeconds(l, true));
  const short = { text: 'Hm.', clip: { file: 'a.ogg', dur: 2 } };
  assert.equal(lineSeconds(short, false), 2 + GAP, 'never shorter than the clip');
});

test('ttsHold: a line audio fell back to TTS for holds the queue until its English ends', () => {
  assert.equal(ttsHold({ text: 'x' }, 0), 0, 'no fallback: no change');
  assert.equal(ttsHold(null, 0), 0);
  assert.equal(ttsHold({ ttsSeconds: 10 }, 0), 10 + GAP);
  assert.equal(ttsHold({ ttsSeconds: 10 }, 4), 6 + GAP);
  assert.ok(ttsHold({ ttsSeconds: 10 }, 11) <= 0, 'over');
});

test('audio stamps ttsSeconds on a line it speaks by TTS, and stops TTS in the pause menu', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const events = new EventBus();
  const calls = [];
  const ctx = { settings: { voice: true }, events, platform: { voice: { say: (t) => calls.push('say'), stop: () => calls.push('stop') } } };
  const audio = createAudio(ctx);
  const v = voiceLine('prophecy');
  events.emit('voice', v);
  const sp = SPEAKERS[v.speaker];
  assert.ok(Math.abs(v.ttsSeconds - (0.5 + v.text.length / (14 * sp.rate))) < 1e-9, 'the English length');
  assert.ok(v.ttsSeconds > v.clip.dur, "Tiresias' English outlasts his clip");
  events.emit('modeChanged', { mode: 'paused', prev: 'battle' });
  assert.deepEqual(calls, ['say', 'stop'], 'paused: the TTS line stops (no AudioContext here)');
  events.emit('modeChanged', { mode: 'battle', prev: 'paused', resume: true });
  assert.deepEqual(calls, ['say', 'stop'], 'not said again on Resume');
  audio.dispose();
});

test('the voice cache drops said lines first, then older preloads, then the latest-wanted line', () => {
  const said = { plays: 1, used: 5, gen: 2, idx: 1 };
  const old = { plays: 0, used: 1, gen: 1, idx: 1 };
  const first = { plays: 0, used: 9, gen: 2, idx: 1 };
  const later = { plays: 0, used: 9, gen: 2, idx: 7 };
  const pick = (list) => list.reduce((v, e) => (!v || evictsBefore(e, v, 2) ? e : v), null);
  assert.equal(pick([first, later, old, said]), said);
  assert.equal(pick([first, later, old]), old);
  assert.equal(pick([first, later]), later, "the chapter's opening line stays");
  assert.equal(pick([later, first]), later);
});
