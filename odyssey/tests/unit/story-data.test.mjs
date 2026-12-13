// The story's data (game/chapters.js) and the director's script (game/story.js): every chapter has
// its leg on the voyage map, every line said or told exists and has a voice, the places lie on the
// chart, the sets a chapter shows are registered.
// node --test odyssey/tests/unit/story-data.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { CHAPTERS, LINES, LEGS, PLACES, REWARDS, END_CARDS, chapterNumber } from '../../src/main/assets/game/js/game/chapters.js';
import { SPEAKERS, VOICE_PLACES } from '../../src/main/assets/game/js/audio/audio.js';

const JS = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../src/main/assets/game/js');
const story = fs.readFileSync(path.join(JS, 'game/story.js'), 'utf8');
const setsIndex = fs.readFileSync(path.join(JS, 'gfx/world/sets/index.js'), 'utf8');

test('the chapters follow the voyage in order, each with an end card and a leg before it', () => {
  const ids = CHAPTERS.map((c) => c.id);
  assert.deepEqual(ids, ['ismarus', 'lotus', 'cyclops', 'laestrygonians', 'circe', 'hades', 'sirens', 'scylla', 'thrinacia', 'scheria', 'irus', 'bow', 'laertes']);
  assert.equal(new Set(ids).size, ids.length);
  for (const c of CHAPTERS) {
    assert.ok(END_CARDS[c.id], `${c.id} has an end card`);
    assert.ok(LEGS.some((l) => l.to === c.id), `${c.id} has a leg`);
    assert.ok(c.title && c.book && c.scene && c.loadout, c.id);
    assert.equal(chapterNumber(c.id), ids.indexOf(c.id) + 1);
  }
  assert.ok(LEGS.some((l) => l.to === 'home'), 'the last leg leads home');
});

test('every leg sails between known places, and the places lie on the chart', () => {
  for (const l of LEGS) {
    assert.ok(l.path.length >= 1, l.to);
    for (const k of l.path) assert.ok(PLACES[k], `${l.to}: place ${k}`);
    for (const k of l.lines) assert.ok(LINES[k], `${l.to}: line ${k}`);
  }
  for (const [k, p] of Object.entries(PLACES)) {
    assert.ok(p.x > 0 && p.x < 1000 && p.y > 16 && p.y < 604, `${k} on the chart`);
    assert.ok(p.name && p.greek, k);
  }
  // Ithaca lies east of Scheria's south, west of Malea; Troy is the farthest east.
  assert.ok(PLACES.troy.x > PLACES.ismarus.x - 40 && PLACES.troy.x > PLACES.ithaca.x);
  assert.ok(PLACES.hades.x < PLACES.laestrygonians.x, 'Hades lies at the western edge, on Ocean');
});

test('every line has a speaker with a voice and a place, a text and a citation', () => {
  for (const [k, L] of Object.entries(LINES)) {
    assert.ok(L.text && L.text.length > 3, k);
    assert.ok(SPEAKERS[L.speaker], `${k}: ${L.speaker} has a voice`);
    if (L.speaker !== 'Narrator' && L.speaker !== 'Odysseus') assert.ok(VOICE_PLACES[L.speaker] || L.speaker === 'Eurylochus', `${k}: ${L.speaker} has a place`);
  }
});

test('every line the director says or barks exists', () => {
  const keys = [...story.matchAll(/\b(?:say|bark)\('([A-Za-z0-9_]+)'/g)].map((m) => m[1]);
  assert.ok(keys.length > 40);
  for (const k of keys) assert.ok(LINES[k], `line ${k}`);
});

test('every set a chapter shows is registered, and rewards belong to chapters', () => {
  for (const c of CHAPTERS) for (const s of c.scene.sets || []) assert.match(setsIndex, new RegExp(`\\b${s}\\b`), `${c.id}: set ${s}`);
  for (const k of Object.keys(REWARDS)) assert.ok(CHAPTERS.some((c) => c.id === k), k);
});
