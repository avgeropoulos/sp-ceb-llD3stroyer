// The voice lines: the pure picker (audio/voicelines.js), the (empty) bank (audio/voicebank.js)
// and the campaign's VOICE table (§13). The Odyssey has no recorded lines yet: every line is
// spoken in English by text-to-speech, under its Homeric Greek.
// node --test odyssey/tests/unit/voice-bank.test.mjs
import { LINES } from '../../src/main/assets/game/js/game/chapters.js';
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pickVoiceLine, variantCount, clipFiles } from '../../src/main/assets/game/js/audio/voicelines.js';
import { VOICEBANK } from '../../src/main/assets/game/js/audio/voicebank.js';
import { VOICE, LEONIDAS_BATTLE_LINES, LEADERS } from '../../src/main/assets/game/js/game/campaign.js';
import { SPEAKERS, VOICE_PLACES } from '../../src/main/assets/game/js/audio/audio.js';

const GAME = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../src/main/assets/game');

test('pickVoiceLine cycles through the variants a speaker has a clip for', () => {
  const bank = {
    k: [
      { greek: 'Α', en: 'a', clips: { X: { file: 'a-x.ogg', dur: 1 }, Y: { file: 'a-y.ogg', dur: 1.5 } } },
      { greek: 'Β', en: 'b', clips: { X: { file: 'b-x.ogg', dur: 2 } } },
    ],
  };
  assert.equal(variantCount(bank, 'k', 'X'), 2);
  assert.equal(variantCount(bank, 'k', 'Y'), 1);
  assert.equal(variantCount(bank, 'k', 'Z'), 0);
  assert.equal(variantCount(bank, 'nope', 'X'), 0);
  assert.deepEqual([0, 1, 2].map((n) => pickVoiceLine(bank, 'k', 'X', n).file), ['a-x.ogg', 'b-x.ogg', 'a-x.ogg']);
  assert.deepEqual(pickVoiceLine(bank, 'k', 'Y', 5), { greek: 'Α', en: 'a', file: 'a-y.ogg', dur: 1.5 });
  assert.equal(pickVoiceLine(bank, 'k', 'Z', 0), null);
  assert.deepEqual(clipFiles(bank, ['k'], ['X', 'Y']), ['a-x.ogg', 'a-y.ogg', 'b-x.ogg']);
});

test('the old battle bank is empty and frozen; only the story clips ship', () => {
  assert.ok(Object.isFrozen(VOICEBANK));
  assert.deepEqual(Object.keys(VOICEBANK), []);
  for (const key of Object.keys(VOICE)) assert.equal(pickVoiceLine(VOICEBANK, key, VOICE[key].speaker, 0), null);
  // (the Iliad ships no recorded lines yet: the phone's text-to-speech says them, and git keeps no empty folder)
  const voiceDir = path.join(GAME, 'audio/voice');
  for (const f of fs.existsSync(voiceDir) ? fs.readdirSync(voiceDir) : []) {
    assert.ok(LINES[f.replace(/\.ogg$/, '')], 'clip of a story line: ' + f);
  }
});

test('every line has a known speaker with a voice and a place; battle barks belong to the leaders', () => {
  for (const [key, v] of Object.entries(VOICE)) {
    assert.ok(SPEAKERS[v.speaker], `${key}: speaker ${v.speaker}`);
    assert.ok(typeof v.text === 'string' && v.text.length > 0, key);
  }
  for (const sp of Object.keys(SPEAKERS)) if (sp !== 'Narrator') assert.ok(VOICE_PLACES[sp], `${sp} has a place`);
  assert.deepEqual(LEADERS, { 1: 'Eurylochus', 2: 'Eurylochus', 3: 'Telemachus' });
  for (const k of LEONIDAS_BATTLE_LINES) assert.ok(VOICE[k], k);
  for (const l of Object.values(LEADERS)) assert.ok(SPEAKERS[l], l);
});

test('Greek subtitles are in capitals without diacritics', () => {
  const withGreek = Object.entries(VOICE).filter(([, v]) => v.greek);
  assert.ok(withGreek.length >= 15);
  for (const [key, v] of withGreek) {
    assert.match(v.greek, /^[Α-Ω ,·;’]+$/u, key);
    assert.equal(v.greek, v.greek.normalize('NFD').replace(/\p{M}/gu, ''), `${key}: no diacritics`);
  }
  assert.equal(VOICE.nobody.greek, 'ΟΥΤΙΣ ΕΜΟΙ Γ’ ΟΝΟΜΑ· ΟΥΤΙΝ ΔΕ ΜΕ ΚΙΚΛΗΣΚΟΥΣΙ');
  assert.equal(VOICE.muse.greek, 'ΑΝΔΡΑ ΜΟΙ ΕΝΝΕΠΕ, ΜΟΥΣΑ, ΠΟΛΥΤΡΟΠΟΝ');
});
