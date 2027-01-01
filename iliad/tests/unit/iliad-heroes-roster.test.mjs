// The hero roster (game/chapters.js HEROES): every hero has a body and stats, rewards stay with the
// hero who earned them, the boot builds only the heroes the player can meet next, the chapter's own
// hero speaks centred and dry, and the Chapters screen can number a chapter for each book.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { register } from 'node:module';
import { dirname, join, resolve, sep } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const gameDir = resolve(here, '../../src/main/assets/game');
const threeBase = pathToFileURL(join(gameDir, 'lib/three') + sep).href;
const hooks = `
const base = ${JSON.stringify(threeBase)};
export async function resolve(specifier, context, next) {
  if (specifier === 'three') return next(base + 'three.module.js', context);
  if (specifier.startsWith('three/addons/')) return next(base + 'addons/' + specifier.slice('three/addons/'.length), context);
  return next(specifier, context);
}
`;
register('data:text/javascript,' + encodeURIComponent(hooks));

const JS = pathToFileURL(join(gameDir, 'js') + sep).href;
const { CHAPTERS, LINES, HEROES, REWARDS, heroOf, earnedGear, prebuildHeroes, chapterNumber } = await import(JS + 'game/chapters.js');
const { ENEMIES } = await import(JS + 'game/rules.js');
const { KINDS, HERO_LOOKS, variantFor } = await import(JS + 'gfx/characters/kinds.js');
const { HERO_SHIELD_FACES, METAL_TILES, CLOTH_TILES } = await import(JS + 'gfx/characters/atlas.js');
const { SPEAKERS, VOICE_PLACES, HERO_PLACE, SHADE_PLACE, voicePlace } = await import(JS + 'audio/audio.js');
const { ROMAN } = await import(JS + 'ui/menus.js');

test('every hero has a name, epithet and Greek name, a body (KINDS) and stats (ENEMIES)', () => {
  for (const [id, h] of Object.entries(HEROES)) {
    assert.ok(h.name && h.epithet && h.greek, `${id}: name, epithet, greek`);
    assert.match(h.greek, /^[Α-Ω]+$/, `${id}: Greek capitals`);
    assert.ok(KINDS[id], `${id}: a KINDS entry`);
    assert.ok(ENEMIES[id], `${id}: an ENEMIES entry`);
    assert.ok(SPEAKERS[h.name] && VOICE_PLACES[h.name], `${id}: a voice and a place`);
    assert.doesNotThrow(() => variantFor(id, {}, 1), `${id}: builds`);
  }
  for (const id of ['menelaus', 'diomedes', 'ajax', 'patroclus', 'hector', 'priam']) assert.ok(HEROES[id], id);
});

test('Patroclus fights as Achilles does; Priam is an old king with nothing in his hands', () => {
  assert.deepEqual(ENEMIES.patroclus, ENEMIES.achilles);
  const p = variantFor('patroclus', {}, 1);
  const a = variantFor('achilles', {}, 1);
  assert.notEqual(p.key, a.key);
  assert.equal(variantFor('priam', { variant: 'unarmed' }, 1).spec.kind, 'priam');
  const king = variantFor('priam', { variant: 'unarmed' }, 1).spec;
  assert.equal(king.right, null);
  assert.equal(king.left, null);
});

test('rewards stay with the hero who earned them; unmarked rewards are everyone\'s', () => {
  assert.equal(REWARDS.trench.hero, 'achilles');
  assert.equal(REWARDS.returns.hero, 'achilles');
  assert.equal(REWARDS.dolon.hero, 'odysseus');
  assert.equal(REWARDS.alone.hero, undefined);
  for (const [id, r] of Object.entries(REWARDS)) if (r.hero) assert.ok(HEROES[r.hero], `${id}: hero ${r.hero}`);
  const names = (i, h) => earnedGear(i, h).map((r) => r.name);
  const games = chapterNumber('games') - 1;
  // Odysseus at the games keeps his helmet and Athena's care, not the arms of Hephaestus
  assert.deepEqual(names(games, 'odysseus'), [REWARDS.dolon.name, REWARDS.alone.name]);
  // Achilles at Hector's death has his arms and spear and the shared care, not Odysseus' helmet
  const hector = chapterNumber('hector') - 1;
  assert.deepEqual(names(hector, 'achilles'), [REWARDS.alone.name, REWARDS.trench.name, REWARDS.returns.name]);
  // nothing before the first chapter; a hero with no rewards of his own gets only the shared ones
  assert.deepEqual(earnedGear(0, 'achilles'), []);
  assert.deepEqual(names(CHAPTERS.length, 'ajax'), [REWARDS.alone.name]);
  // earlier chapters only: a chapter's own reward comes after it
  assert.ok(!names(chapterNumber('trench') - 1, 'achilles').includes(REWARDS.trench.name));
});

test('the boot builds the heroes of the chapters reached and the next, Achilles always', () => {
  const firstTwo = [...new Set(['achilles', heroOf(CHAPTERS[0]), heroOf(CHAPTERS[1])])];
  // a new player: no more than the two heroes the boot always built
  assert.deepEqual(prebuildHeroes(1), firstTwo);
  assert.deepEqual(prebuildHeroes(undefined), firstTwo);
  assert.deepEqual(prebuildHeroes(0), firstTwo);
  assert.ok(prebuildHeroes(1).length <= 2);
  // later: every hero met so far and the next, each once, Achilles first
  for (let n = 1; n <= CHAPTERS.length; n++) {
    const got = prebuildHeroes(n);
    assert.equal(got[0], 'achilles');
    assert.equal(new Set(got).size, got.length, `${n}: no repeats`);
    for (let i = 0; i < Math.min(CHAPTERS.length, n + 1); i++) assert.ok(got.includes(heroOf(CHAPTERS[i])), `${n}: ${CHAPTERS[i].id}`);
    for (const h of got) if (h !== 'achilles') assert.ok(CHAPTERS.slice(0, n + 1).some((c) => heroOf(c) === h), `${n}: ${h} not yet met`);
  }
  assert.deepEqual(prebuildHeroes(99), prebuildHeroes(CHAPTERS.length));
});

test('the chapter\'s own hero speaks centred and dry; the others from their places', () => {
  assert.deepEqual({ ...HERO_PLACE }, { x: 0, z: 0, pan: 0, gain: 1, wet: 0.05 });
  const achillesCh = CHAPTERS.find((c) => heroOf(c) === 'achilles');
  const odysseusCh = CHAPTERS.find((c) => heroOf(c) === 'odysseus');
  assert.equal(voicePlace('Achilles', achillesCh), HERO_PLACE);
  assert.equal(voicePlace('Achilles', odysseusCh), VOICE_PLACES.Achilles);
  assert.equal(voicePlace('Odysseus', odysseusCh), HERO_PLACE);
  assert.equal(voicePlace('Nestor', achillesCh), VOICE_PLACES.Nestor);
  assert.equal(voicePlace('Odysseus', null), HERO_PLACE); // no chapter (training): Odysseus, as before
  // Achilles and Patroclus speak as living men; Patroclus' ghost at the pyre (LINES.ghost) as a shade
  for (const sp of ['Achilles', 'Patroclus']) assert.ok(VOICE_PLACES[sp].wet <= 0.2, `${sp}: wet ${VOICE_PLACES[sp].wet}`);
  assert.equal(LINES.ghost.shade, true);
  assert.equal(voicePlace(LINES.ghost.speaker, achillesCh, LINES.ghost.shade), SHADE_PLACE);
  assert.ok(SHADE_PLACE.wet >= 0.45);
  for (const sp of ['Menelaus', 'Diomedes', 'Ajax', 'Patroclus', 'Hector', 'Priam', 'Paris', 'Helen', 'Pandarus', 'Aphrodite', 'Ares', 'Apollo',
    'Andromache', 'Idaeus', 'Teucer', 'Sarpedon', 'Glaucus', 'Euphorbus', 'Hermes', 'Automedon']) {
    assert.ok(SPEAKERS[sp] && VOICE_PLACES[sp], `${sp}: a voice and a place`);
  }
});

test('the first-person shield faces use tiles the atlas already paints', () => {
  assert.equal(METAL_TILES.length, 24, 'the metal atlas is unchanged');
  assert.equal(HERO_SHIELD_FACES.patroclus, 'achillesShield');
  for (const [hero, tile] of Object.entries(HERO_SHIELD_FACES)) {
    assert.ok(HEROES[hero], hero);
    assert.ok(METAL_TILES.includes(tile) || CLOTH_TILES.includes(tile), `${hero}: ${tile}`);
    // the same shield as his body carries in third person (kinds.js heroShield)
    const L = HERO_LOOKS[hero];
    assert.equal(tile, L.shield === 'achilles' ? 'achillesShield' : L.shieldTile || 'oxhide', hero);
  }
});

test('ROMAN numbers every chapter, up to a chapter for each of the 24 books', () => {
  assert.equal(ROMAN.length, 25);
  assert.equal(ROMAN[24], 'XXIV');
  assert.ok(CHAPTERS.length <= 24);
  for (let n = 1; n <= CHAPTERS.length; n++) assert.ok(ROMAN[n], `chapter ${n}`);
  const toInt = (r) => {
    const v = { I: 1, V: 5, X: 10 };
    let t = 0;
    for (let i = 0; i < r.length; i++) t += v[r[i]] < (v[r[i + 1]] || 0) ? -v[r[i]] : v[r[i]];
    return t;
  };
  for (let n = 1; n <= 24; n++) assert.equal(toInt(ROMAN[n]), n, ROMAN[n]);
});
