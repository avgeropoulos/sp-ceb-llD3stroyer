// Builds every character variant in Node (geometry needs no DOM) and checks the §11 contract:
// rigid skinning, at most two material groups, the triangle budgets per quality, valid bone
// indices, and the pose/clip tables (channel widths, finite values, CLIPS timing fields).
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

const G = pathToFileURL(join(gameDir, 'js/gfx/characters') + sep).href;
const { buildModel } = await import(G + 'models.js');
const { variantFor, KINDS } = await import(G + 'kinds.js');
const { atlasRects } = await import(G + 'atlas.js');
const { BONES } = await import(G + 'rig.js');
const { CH, N, STYLES, CLIPS, clipKeys } = await import(G + 'poses.js');

const VARIANTS = [
  ['spartan', {}], ['spartan', { weapon: 'xiphos' }], ['spartan', { blazon: 'lion' }],
  ['levy', { variant: 'mede' }], ['levy', { variant: 'kissian' }], ['sparabara', {}],
  ['immortal', {}], ['immortal', { variant: 'gold' }], ['archer', {}], ['captain', {}], ['dummy', {}], ['helot', {}],
  // the Odyssey
  ['spartan', { variant: 'rower' }], ['spartan', { blazon: 'octopus' }],
  ['cicone', {}], ['chieftain', {}], ['cyclops', {}], ['giant', {}], ['shade', {}], ['suitor', {}], ['lord', {}],
  ['telemachus', {}], ['telemachus', { variant: 'armed' }], ['herdsman', { variant: 'eumaeus' }], ['herdsman', { variant: 'philoetius' }],
  ['laertes', {}], ['laertes', { variant: 'armed' }], ['circe', {}], ['hermes', {}], ['athena', {}], ['tiresias', {}],
  ['lotophage', {}], ['irus', {}], ['phaeacian', { variant: 'chiton' }], ['phaeacian', { variant: 'loincloth' }],
  ['kinsman', {}], ['eupeithes', {}],
];
// the Iliad
const ILIAD_HEROES = ['achilles', 'odysseus', 'ajax', 'menelaus', 'diomedes', 'antilochus', 'agamemnon', 'hector'];
for (const hero of ILIAD_HEROES) {
  for (const opts of [{}, { weapon: 'xiphos' }, { variant: 'unarmed' }, { variant: 'runner' }]) VARIANTS.push([hero, opts]);
}
VARIANTS.push(['achaean', { variant: 'runner' }], ['thracian', {}], ['rhesus', {}], ['dolon', {}], ['lycaon', {}], ['thersites', {}], ['thetis', {}]);
// the roster's new heroes: Patroclus in Achilles' arms, Priam unarmed
for (const opts of [{}, { weapon: 'xiphos' }, { variant: 'unarmed' }, { variant: 'runner' }]) VARIANTS.push(['patroclus', opts]);
VARIANTS.push(['priam', {}], ['priam', { variant: 'unarmed' }]);
// the Farewell: Hector without his helmet, his wife, the nurse, the two heralds
VARIANTS.push(['hector', { variant: 'bareHead' }], ['andromache', {}], ['nurse', {}], ['herald', {}], ['herald', { variant: 'achaean' }]);
// Diomedes' day: the two gods he wounds
VARIANTS.push(['ares', {}], ['aphrodite', {}]);
// kinds whose look varies per seed: the factory prebuilds seeds 1-96 of each at boot
const SEEDED = [['achaean', {}], ['myrmidon', {}], ['trojan', {}], ['trojanLord', {}], ['trojanArcher', {}], ['spartan', {}]];
SEEDED.push(['trojanShield', {}], ['trojanSkirmisher', {}]);
const ODYSSEY_KINDS = ['telemachus', 'herdsman', 'laertes', 'circe', 'hermes', 'athena', 'tiresias', 'lotophage', 'irus', 'phaeacian', 'kinsman', 'eupeithes'];
const BUDGET = { high: 2500, medium: 2500, low: 1200 };

for (const quality of ['high', 'low']) {
  test(`every variant meets the ${quality} budget with rigid skinning and ≤ 2 groups`, () => {
    const rects = atlasRects(quality);
    const rectMap = { ...rects.cloth, ...rects.metal };
    const seen = new Set();
    const runs = [...VARIANTS.map(([kind, opts]) => [kind, opts, 16]), ...SEEDED.map(([kind, opts]) => [kind, opts, 96])];
    for (const [kind, opts, seeds] of runs) {
      for (let seed = 1; seed <= seeds; seed++) {
        const { key, spec } = variantFor(kind, opts, seed);
        if (seen.has(key)) continue;
        seen.add(key);
        const { geometry: g, info } = buildModel(spec, rectMap, quality);
        const label = `${quality} ${key}`;
        assert.ok(info.triangles <= BUDGET[quality], `${label}: ${info.triangles} triangles`);
        assert.ok(g.groups.length >= 1 && g.groups.length <= 2, `${label}: ${g.groups.length} groups`);
        g.groups.forEach((gr) => assert.ok(gr.materialIndex === 0 || gr.materialIndex === 1, `${label}: material ${gr.materialIndex}`));
        for (const a of ['position', 'normal', 'uv', 'skinIndex', 'skinWeight']) assert.ok(g.attributes[a], `${label}: missing ${a}`);
        assert.ok(g.index && g.index.count === info.triangles * 3, `${label}: indexed`);
        const si = g.attributes.skinIndex, sw = g.attributes.skinWeight, pos = g.attributes.position, uv = g.attributes.uv;
        for (let i = 0; i < si.count; i++) {
          const b = si.getX(i);
          assert.ok(b >= 0 && b < BONES.length, `${label}: bone ${b}`);
          assert.equal(sw.getX(i), 1);
          assert.equal(sw.getY(i) + sw.getZ(i) + sw.getW(i), 0);
          assert.ok(Number.isFinite(pos.getX(i) + pos.getY(i) + pos.getZ(i)), `${label}: position`);
          assert.ok(uv.getX(i) >= 0 && uv.getX(i) <= 1 && uv.getY(i) >= 0 && uv.getY(i) <= 1, `${label}: uv in atlas`);
        }
        // the body (not the hand-held items, which the animator places) stands on y = 0
        const items = new Set(['itemL', 'weaponR', 'nock'].map((n) => BONES.findIndex((b) => b[0] === n)));
        let minY = Infinity, maxY = -Infinity;
        for (let i = 0; i < pos.count; i++) {
          if (items.has(si.getX(i))) continue;
          minY = Math.min(minY, pos.getY(i));
          maxY = Math.max(maxY, pos.getY(i));
        }
        assert.ok(minY > -0.01 && minY < 0.02, `${label}: soles at ${minY}`);
        assert.ok(maxY < 2.45 * Math.max(1, spec.H / 1.95), `${label}: top at ${maxY}`);
      }
    }
  });
}

test('KINDS carries the public facts for every kind', () => {
  for (const kind of ['spartan', 'levy', 'sparabara', 'immortal', 'archer', 'captain', 'dummy', 'helot']) {
    const k = KINDS[kind];
    assert.ok(k, kind);
    assert.ok(k.height >= 1.6 && k.height <= 2.0, `${kind} height`);
    assert.ok('weapon' in k && 'shield' in k && 'attackClip' in k, `${kind} fields`);
  }
  assert.equal(KINDS.captain.height, 1.95);
  for (const kind of ODYSSEY_KINDS) {
    const k = KINDS[kind];
    assert.ok(k, kind);
    assert.ok(k.height >= 1.6 && k.height <= 2.0, `${kind} height`);
    assert.ok('weapon' in k && 'shield' in k && 'attackClip' in k && k.style in STYLES, `${kind} fields`);
    if (k.attackClip) assert.ok(CLIPS[k.attackClip], `${kind} attack clip ${k.attackClip}`);
  }
  assert.ok(KINDS.scyllaHead && KINDS.scyllaHead.height === 1.2 && KINDS.scyllaHead.fly);
  for (const kind of ILIAD_HEROES) {
    const k = KINDS[kind];
    assert.ok(k, kind);
    assert.ok(k.height >= 1.6 && k.height <= 2.0, `${kind} height`);
    assert.equal(k.style, 'hoplite', `${kind} style`);
    assert.ok(k.weapon, `${kind} weapon`);
    assert.ok(CLIPS[k.attackClip], `${kind} attack clip ${k.attackClip}`);
  }
});

test('companions: Homeric looks vary per seed in a bounded set of variants', () => {
  const keys = new Set(), heads = new Set();
  for (let seed = 1; seed <= 96; seed++) {
    const { key, spec } = variantFor('spartan', { blazon: 'blazonGorgon' }, seed);
    keys.add(key);
    heads.add(spec.look);
  }
  assert.ok(keys.size >= 8 && keys.size <= 16, `${keys.size} companion variants`);
  assert.ok(heads.size >= 8, `${heads.size} looks`);
  // a classical blazon from the engine is replaced by a Homeric device; a Homeric one is kept
  assert.match(variantFor('spartan', { blazon: 'blazonScorpion' }, 3).key, /blazon(Octopus|Dolphin|Bird|Spiral|Boar|Gorgon|Lion)/);
  assert.match(variantFor('spartan', { blazon: 'dolphin' }, 3).key, /blazonDolphin/);
  // rowers carry nothing
  const rower = variantFor('spartan', { variant: 'rower' }, 5).spec;
  assert.equal(rower.right, null);
  assert.equal(rower.left, null);
});

test('Odyssey kinds: unarmed kinds carry nothing, women are built as women', () => {
  for (const kind of ['lotophage', 'irus', 'phaeacian']) {
    const { spec } = variantFor(kind, {}, 1);
    assert.equal(spec.right, null, `${kind} right`);
    assert.equal(spec.left, null, `${kind} left`);
  }
  for (const kind of ['circe', 'athena']) {
    const { spec } = variantFor(kind, {}, 1);
    assert.equal(spec.female, true, kind);
    assert.ok(spec.shoulders < 1, `${kind} shoulders`);
  }
  assert.equal(variantFor('telemachus', { variant: 'armed' }, 1).spec.left, 'aspis');
  assert.equal(variantFor('telemachus', {}, 1).spec.left, null);
});

test('CLIPS: the Odyssey clips (loops, upper-body overlays) and getup from the ground', () => {
  for (const n of ['sit', 'row', 'sleep', 'weep', 'grope']) assert.equal(CLIPS[n].loop, true, `${n} loops`);
  for (const n of ['drink', 'cast', 'punch', 'snatch', 'recoil']) assert.equal(CLIPS[n].loop, false, `${n} one-shot`);
  for (const n of ['drink', 'cast', 'grope']) assert.equal(CLIPS[n].layer, 'upper', `${n} upper`);
  for (const n of ['sit', 'row', 'sleep', 'weep']) assert.equal(CLIPS[n].layer, 'full', `${n} full`);
  for (const style of Object.keys(STYLES)) {
    for (const clip of ['getup@sit', 'getup@sleep', 'getup@bench']) {
      const keys = clipKeys(style, clip);
      assert.equal(keys[0].t, 0);
      assert.equal(keys[keys.length - 1].t, 1);
      for (const k of keys) for (let c = 0; c < N; c++) assert.ok(Number.isFinite(k.pose[c]), `${style}:${clip}`);
    }
    // loops close on themselves
    for (const clip of ['sit', 'row', 'sleep', 'weep', 'grope']) {
      const keys = clipKeys(style, clip);
      const a = keys[0].pose, b = keys[keys.length - 1].pose;
      for (let c = 0; c < N; c++) assert.ok(Math.abs(a[c] - b[c]) < 1e-6, `${style}:${clip} channel ${c} does not loop`);
    }
  }
});

test('CLIPS: every clip has strikeAt, duration, layer and loop:false', () => {
  const names = ['thrust', 'overhead', 'slash', 'axe', 'bash', 'shoot', 'throw', 'hit', 'stagger', 'knockdown', 'getup',
    'block_hit', 'cheer', 'die_back', 'die_forward', 'die_crumple', 'die_spear', 'fall_sea'];
  for (const n of names) {
    const c = CLIPS[n];
    assert.ok(c, n);
    assert.ok(c.strikeAt >= 0 && c.strikeAt <= 1, `${n} strikeAt`);
    assert.ok(c.duration > 0, `${n} duration`);
    assert.ok(c.layer === 'full' || c.layer === 'upper', `${n} layer`);
    assert.equal(c.loop, false);
  }
});

test('poses: keyframes are finite, ordered, and keep item scales intact', () => {
  for (const style of Object.keys(STYLES)) {
    for (const clip of Object.keys(CLIPS)) {
      const keys = clipKeys(style, clip);
      assert.equal(keys[0].t, 0);
      assert.equal(keys[keys.length - 1].t, 1);
      for (let i = 0; i < keys.length; i++) {
        const p = keys[i].pose;
        assert.equal(p.length, N);
        if (i) assert.ok(keys[i].t >= keys[i - 1].t, `${style}:${clip} order`);
        for (let c = 0; c < N; c++) assert.ok(Number.isFinite(p[c]), `${style}:${clip} key ${i} channel ${c}`);
        // only the throw and the archer's draw hide the weapon; nothing hides the shield
        assert.equal(p[CH.lscale], 1, `${style}:${clip} key ${i} lscale`);
        if (clip !== 'throw' && clip !== 'shoot' && style !== 'archer') assert.equal(p[CH.wscale], 1, `${style}:${clip} key ${i} wscale`);
      }
    }
  }
});
