// The Iliad's story data (game/chapters.js) and the two apps' views (gfx/thirdperson.js, ui/gamepad.js).
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { CHAPTERS, LINES, LEGS, PLACES, REWARDS, END_CARDS, HEROES, heroOf, chapterNumber, progressChapter, progressRecord } from '../../src/main/assets/game/js/game/chapters.js';
import { SPEAKERS } from '../../src/main/assets/game/js/audio/audio.js';

// the set registry, read as text (its modules need three.js)
const SET_INDEX = fs.readFileSync(new URL('../../src/main/assets/game/js/gfx/world/sets/index.js', import.meta.url), 'utf8');
const SETS = Object.fromEntries(SET_INDEX.match(/export const SETS = \{([^}]*)\}/)[1].split(',').map((x) => [x.trim(), true]).filter(([k]) => k));
const STORY = fs.readFileSync(new URL('../../src/main/assets/game/js/game/story.js', import.meta.url), 'utf8');

test('every chapter has a hero, a scene of known sets, a loadout, an end card and a script', () => {
  const ids = new Set();
  for (const c of CHAPTERS) {
    assert.ok(!ids.has(c.id), `${c.id} is unique`);
    ids.add(c.id);
    assert.ok(HEROES[heroOf(c)], `${c.id}: hero ${c.hero}`);
    assert.ok(c.scene && c.scene.base, `${c.id}: scene`);
    for (const s of c.scene.sets) assert.ok(SETS[s], `${c.id}: set ${s}`);
    assert.ok(c.loadout && c.loadout.weapon, `${c.id}: loadout`);
    assert.ok(END_CARDS[c.id], `${c.id}: end card`);
    assert.match(STORY, new RegExp(`\\*${c.id}\\(`), `${c.id}: a script in story.js`);
    for (const [part, cp] of Object.entries(c.checkpoints || {})) {
      assert.ok(cp.scene && cp.scene.sets.every((s) => SETS[s]), `${c.id}.${part}: checkpoint scene`);
      assert.match(STORY, new RegExp(`resume === '${part}'`), `${c.id}: the script picks up '${part}'`);
    }
  }
  assert.ok(CHAPTERS.some((c) => heroOf(c) === 'odysseus') && CHAPTERS.some((c) => heroOf(c) === 'achilles'), 'both heroes play');
});

test('a leg of the war map comes before each chapter, and one after the last', () => {
  assert.deepEqual(LEGS.map((l) => l.to), [...CHAPTERS.map((c) => c.id), 'home']);
  for (const l of LEGS) {
    for (const p of l.path) assert.ok(PLACES[p], `${l.to}: place ${p}`);
    for (const k of l.lines) assert.ok(LINES[k], `${l.to}: line ${k}`);
  }
  for (const [k, p] of Object.entries(PLACES)) assert.ok(p.x >= 0 && p.x <= 1000 && p.y >= 0 && p.y <= 620, `${k} on the map`);
});

test('every line has a text and a speaker with a voice; every line a script names exists', () => {
  for (const [k, l] of Object.entries(LINES)) {
    assert.ok(l.text && l.text.length > 2, `${k}: text`);
    assert.ok(SPEAKERS[l.speaker], `${k}: ${l.speaker} has a voice`);
  }
  // say('a', 'b') / bark('c') in the scripts
  for (const m of STORY.matchAll(/\b(?:say|bark)\(([^)]*)\)/g)) {
    for (const q of m[1].matchAll(/'([A-Za-z0-9_]+)'/g)) assert.ok(LINES[q[1]], `line ${q[1]} exists`);
  }
});

test('rewards belong to chapters; progress saves by id', () => {
  for (const id of Object.keys(REWARDS)) assert.ok(chapterNumber(id) > 0, id);
  assert.equal(progressChapter(progressRecord(3)), 3);
  assert.equal(progressRecord(CHAPTERS.length + 1).done, true);
  assert.equal(progressChapter({ id: 'hector' }), chapterNumber('hector'));
});

test('the two apps differ only in their build file: view mode, name, id and update manifest', () => {
  const a = fs.readFileSync(new URL('../../build.gradle.kts', import.meta.url), 'utf8');
  const b = fs.readFileSync(new URL('../../../iliad-heroes/build.gradle.kts', import.meta.url), 'utf8');
  assert.match(a, /"view_mode", "first"/);
  assert.match(b, /"view_mode", "third"/);
  assert.match(b, /assets\.srcDirs\("\.\.\/iliad\/src\/main\/assets"\)/);
  assert.notEqual(a.match(/applicationId = "([^"]+)"/)[1], b.match(/applicationId = "([^"]+)"/)[1]);
  const main = fs.readFileSync(new URL('../../src/main/java/com/iliad/MainActivity.kt', import.meta.url), 'utf8');
  assert.match(main, /view_mode/);
  assert.match(main, /__padButton/);
  assert.match(main, /__padAxes/);
});

test('every line is a recorded clip (tools/voice/render_en.py) of a plausible length', async () => {
  const { CLIP_SECONDS } = await import('../../src/main/assets/game/js/game/voiceclips.js');
  for (const [k, l] of Object.entries(LINES)) {
    const sec = CLIP_SECONDS[k];
    assert.ok(sec > 0.4, `${k}: has a clip`);
    assert.ok(fs.existsSync(new URL(`../../src/main/assets/game/audio/voice/${k}.ogg`, import.meta.url)), `${k}.ogg`);
    // about 2-4.5 words a second, spoken
    const words = l.text.split(/\s+/).length;
    assert.ok(sec < words / 1.2 + 3 && sec > words / 6, `${k}: ${sec}s for ${words} words`);
  }
  for (const k of Object.keys(CLIP_SECONDS)) assert.ok(LINES[k], `clip ${k} belongs to a line`);
});

test('every speaker has a studio-voice recipe (tools/voice/voices_google_en.json)', () => {
  const v = JSON.parse(fs.readFileSync(new URL('../../tools/voice/voices_google_en.json', import.meta.url), 'utf8'));
  for (const kind of ['speech', 'command', 'shout', 'cry']) assert.ok(v.defaults.direction_by_delivery[kind] && v.defaults.delivery[kind], kind);
  for (const [k, l] of Object.entries(LINES)) {
    const s = v.speakers[l.speaker];
    assert.ok(s && s.voice && s.direction, `${k}: ${l.speaker} has a voice and a direction`);
  }
});
