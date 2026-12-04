// Voice lines in the campaign (§13). The Odyssey has no recorded clips: every line goes out as
// English for text-to-speech with its Homeric Greek, timed by the English; the battle barks belong
// to the leader of each part; every other respite Odysseus speaks to his heart; endLines close an
// entry before its card. audio.js still speaks a clip's English through TTS when it can't play it.
// node --test odyssey/tests/unit/voice-waves.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { DAYS, VOICE, LEONIDAS_BATTLE_LINES, LEADERS } from '../../src/main/assets/game/js/game/campaign.js';
import { createWaves, lineSeconds, voiceSeconds } from '../../src/main/assets/game/js/game/waves.js';
import { createAudio, SPEAKERS } from '../../src/main/assets/game/js/audio/audio.js';
import { EventBus } from '../../src/main/assets/game/js/core/events.js';
import { createRng } from '../../src/main/assets/game/js/core/math.js';

const GAP = 0.35; // waves' breath after a recorded line
const DT = 0.05;

/** A fake world around createWaves (as in ai-waves): melee enemies die `killAfter` s after they spawn. */
function harness({ killAfter = 3, readyAfter = null } = {}) {
  const events = new EventBus();
  const log = [];
  const t = { gnow: 0 };
  const actors = [];
  const calls = { preload: [], banner: [] };
  const ctx = {
    events, rng: createRng(7), time: t, actors,
    settings: { control: 'touch' },
    player: { maxHp: 100, hp: 100, kills: 0, score: 0, heal() {}, refillSpears() {} },
    combat: { volley() {} },
    world: { setTimeOfDay() {} },
    audio: { setMusic() {}, preloadVoice: (files) => calls.preload.push({ t: t.gnow, files }) },
    hud: { banner: (text) => calls.banner.push({ t: t.gnow, text }) },
    ai: {
      spawnEnemy(kind, x, z) {
        const a = { kind, role: kind === 'archer' ? 'archer' : 'melee', alive: true, born: t.gnow, pos: { x, z } };
        actors.push(a);
        return a;
      },
      get enemiesAlive() { return actors.filter((a) => a.alive && a.role === 'melee').length; },
      playerAttackers: [],
      ensureAllies() {}, spawnHelot() {}, killAlly() {}, clearCorpses() {},
      retreatArchers() { for (const a of actors) if (a.role === 'archer') a.alive = false; },
    },
  };
  for (const n of ['dayStart', 'waveStart', 'waveCleared', 'respite', 'phase', 'voice']) events.on(n, (e) => log.push({ n, t: +t.gnow.toFixed(3), ...e }));
  const waves = createWaves(ctx);
  ctx.waves = waves;
  const step = () => {
    t.gnow += DT;
    for (const a of actors) if (a.alive && a.role === 'melee' && t.gnow - a.born > killAfter) a.alive = false;
    ctx.ai.playerAttackers.length = actors.some((a) => a.alive && a.role === 'melee') ? 1 : 0;
    if (readyAfter !== null && waves.inRespite) {
      const r = log.filter((e) => e.n === 'respite').pop();
      if (r && t.gnow - r.t >= readyAfter) waves.ready();
    }
    waves.update(DT);
  };
  const until = (f, max = 3000) => {
    for (let i = 0; i < max / DT && !f(); i++) step();
    assert.ok(f(), 'condition reached');
  };
  const voices = () => log.filter((e) => e.n === 'voice');
  return { ctx, waves, log, calls, step, until, t, voices };
}

test('lineSeconds: a clip holds the queue for its length and a breath; without one, the TTS estimate', () => {
  assert.equal(lineSeconds({ text: 'Alalai!', clip: { file: 'a.ogg', dur: 1.25 } }), 1.25 + GAP);
  assert.equal(lineSeconds({ text: 'Alalai!', clip: null }), voiceSeconds('Alalai!'));
  assert.equal(lineSeconds({ text: 'Alalai!', clip: { file: 'a.ogg', dur: NaN } }), voiceSeconds('Alalai!'));
});

test('Ismarus intro: the Muse, then Odysseus, in English with the Greek, no clip, timed by the English', () => {
  const h = harness({ killAfter: 1e9 });
  h.waves.start(1);
  h.until(() => h.voices().length >= 2);
  const [a, b] = h.voices();
  assert.deepEqual([a.key, a.speaker, b.key, b.speaker], ['muse', 'Narrator', 'ismarus', 'Odysseus']);
  for (const v of [a, b]) {
    assert.equal(v.text, VOICE[v.key].text);
    assert.equal(v.greek, VOICE[v.key].greek);
    assert.equal(v.clip, undefined);
  }
  assert.ok(Math.abs(b.t - a.t - voiceSeconds(a.text)) < DT + 1e-6, `${(b.t - a.t).toFixed(2)} s`);
  assert.deepEqual(DAYS[0].intro, ['muse', 'ismarus']);
});

test('a line without Greek (Telemachus at the storeroom) goes out as English alone', () => {
  const h = harness({ killAfter: 1 });
  h.waves.start(3);
  h.until(() => h.voices().some((v) => v.key === 'storeroom'));
  const v = h.voices().find((x) => x.key === 'storeroom');
  assert.equal(v.speaker, 'Telemachus');
  assert.equal(v.text, VOICE.storeroom.text);
  assert.equal(v.greek, undefined);
  assert.equal(v.clip, undefined);
});

test('battle barks are said by the leader of each part: Eurylochus, then Telemachus on Ithaca', () => {
  for (const day of [1, 2, 3]) {
    const h = harness({ killAfter: 4 });
    h.waves.start(day);
    h.until(() => h.voices().filter((v) => LEONIDAS_BATTLE_LINES.includes(v.key)).length >= 2);
    const barks = h.voices().filter((v) => LEONIDAS_BATTLE_LINES.includes(v.key));
    assert.ok(barks.every((v) => v.speaker === LEADERS[day]), `part ${day}: ${barks.map((v) => v.speaker)}`);
  }
});

test('every other respite gets a word from Odysseus to his own heart', () => {
  const h = harness({ killAfter: 1, readyAfter: 6 });
  h.waves.start(1);
  h.until(() => h.log.filter((e) => e.n === 'respite').length >= 4, 4000);
  const rs = h.log.filter((e) => e.n === 'respite');
  const words = h.voices().filter((v) => v.key === 'respite');
  assert.ok(words.every((v) => v.speaker === 'Odysseus' && v.greek === VOICE.respite.greek));
  // The first and the third respite, from a second into each (after any line still being said).
  assert.ok(words.length >= 2);
  assert.ok(words[0].t >= rs[0].t + 1 - 1e-6 && words[0].t < rs[1].t, `${words[0].t} vs ${rs[0].t}`);
  assert.ok(words[1].t >= rs[2].t + 1 - 1e-6 && words[1].t < rs[3].t, `${words[1].t} vs ${rs[2].t}`);
});

test("the Cyclops' cry closes his entry before the end card", () => {
  const h = harness({ killAfter: 1 });
  h.waves.start(2);
  h.until(() => h.calls.banner.length >= 1);
  const cry = h.voices().find((v) => v.key === 'nobodyKills');
  assert.ok(cry, 'Polyphemus cries out');
  assert.equal(cry.speaker, 'Polyphemus');
  assert.ok(cry.t < h.calls.banner[0].t);
  assert.ok(h.calls.banner[0].t - cry.t >= voiceSeconds(cry.text) - DT);
  assert.equal(h.calls.banner[0].text, DAYS[2].endCard);
});

test('with no recorded lines, every part preloads nothing', () => {
  for (const day of [1, 2, 3]) {
    const h = harness({ killAfter: 1e9 });
    h.waves.start(day);
    assert.equal(h.calls.preload.length, 1);
    assert.deepEqual(h.calls.preload[0].files, []);
  }
});

test('audio.js without WebAudio speaks a recorded line in English through TTS and never throws', () => {
  const events = new EventBus();
  const said = [];
  const ctx = { settings: { voice: true }, events, platform: { voice: { say: (text, o) => said.push({ text, ...o }), stop() {} } } };
  const audio = createAudio(ctx);
  assert.equal(typeof audio.preloadVoice, 'function');
  audio.preloadVoice(['audio/voice/nobody-1-odysseus.ogg']);
  events.emit('voice', { key: 'nobody', speaker: 'Odysseus', text: VOICE.nobody.text, greek: VOICE.nobody.greek, clip: { file: 'audio/voice/nobody-1-odysseus.ogg', dur: 2 } });
  events.emit('voice', { speaker: 'Narrator', text: 'Raise your shield.' });
  for (const odd of [{ clip: { file: 7 }, text: 'Odd.' }, { clip: 'x', speaker: 'Odysseus' }, { clip: null }, {}, { text: 5, speaker: {} }]) {
    events.emit('voice', odd);
  }
  assert.deepEqual(said.slice(0, 2), [
    { text: VOICE.nobody.text, ...SPEAKERS.Odysseus },
    { text: 'Raise your shield.', ...SPEAKERS.Narrator },
  ]);
  assert.equal(audio.stats().voice.started, 0);
  audio.dispose();
});

test('a recorded line that has to be spoken in English instead holds the queue for the English', () => {
  const line = { text: VOICE.rocks.text, clip: { file: 'a.ogg', dur: 3.1 } };
  assert.equal(lineSeconds(line, true), 3.1 + GAP);
  assert.equal(lineSeconds(line, false), Math.max(3.1 + GAP, voiceSeconds(line.text)));
  assert.ok(lineSeconds(line, false) > 3.1 + GAP, 'the English is longer than the Greek here');
  assert.equal(lineSeconds({ text: 'Alalai!', clip: { file: 'a.ogg', dur: 1.9 } }, false), 1.9 + GAP, 'never shorter than the clip');
});

test('audio reports whether recorded lines can play (no WebAudio: no)', () => {
  const audio = createAudio({ settings: { voice: true }, events: new EventBus() });
  assert.equal(audio.canPlayClips(), false);
  audio.dispose();
});
