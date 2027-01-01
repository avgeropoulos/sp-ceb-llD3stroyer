// The checkpoints of the long chapters (game/chapters.js `checkpoints`, game/story.js): the Night
// Raid picks up at the Thracian camp, Odysseus Alone at the second band, the Trench at Patroclus.
// "Fight again" (story.start(n, { retry: true })) after a fall past one starts the chapter there.
// node --test iliad/tests/unit/iliad-checkpoints.test.mjs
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
const { CHAPTERS, LINES } = await import(GAME + 'game/chapters.js');
const { createStory } = await import(GAME + 'game/story.js');
const THREE = await import('three');
const { EventBus } = await import(GAME + 'core/events.js');
const { createRng } = await import(GAME + 'core/math.js');

const STORY = readFileSync(new URL(GAME + 'game/story.js', import.meta.url), 'utf8');
const PARTS = { duel: ['truce', 'duelTruce'], farewell: ['duelAjax', 'farewellAjax'], dolon: ['camp', 'dolonCamp'], alone: ['ajax', 'aloneAjax'], trench: ['carry', 'trenchCarry'], priam: ['hut', 'priamHut'] };

/** The body of a part helper (`function* name(` up to its closing brace), as text. */
function helperBody(name) {
  const at = STORY.indexOf(`  function* ${name}(`);
  assert.ok(at >= 0, `helper ${name}`);
  return STORY.slice(at, STORY.indexOf('\n  }\n', at));
}

test('the long chapters have a checkpoint, a resume branch and a registered part', () => {
  const registry = STORY.slice(STORY.indexOf('const SCRIPT_PARTS = {'), STORY.indexOf('\n  };', STORY.indexOf('const SCRIPT_PARTS = {')));
  for (const [id, [part, fn]] of Object.entries(PARTS)) {
    const c = CHAPTERS.find((x) => x.id === id);
    const cp = c.checkpoints && c.checkpoints[part];
    assert.ok(cp, `${id}.checkpoints.${part}`);
    assert.ok(cp.scene && cp.scene.base && cp.scene.sets.length, `${id}.${part}: scene`);
    // the Farewell goes out from the walls to the plain, the Ransom from the plain to the camp; the
    // script sets that scene, prewarmed
    if (id === 'farewell' || id === 'priam') assert.deepEqual(cp.scene.sets, c.prewarm, `${id}.${part}: the set is prewarmed`);
    else assert.deepEqual(cp.scene, c.scene, `${id}.${part}: the chapter's own scene`);
    assert.ok(cp.kicker && cp.place, `${id}.${part}: kicker and place`);
    assert.ok(STORY.includes(`resume === '${part}'`), `${id}: the script picks up '${part}'`);
    assert.equal(STORY.split(`checkpoint('${part}');`).length - 1, 2, `${id}: checkpoint('${part}') on the way through and on resume`);
    assert.match(registry, new RegExp(`\\b${id}: \\{ ${part}: ${fn} \\}`), `${id}: SCRIPT_PARTS registers ${fn}`);
    // The part's lines are quoted literals the prefetch finds, and all exist.
    const body = helperBody(fn);
    assert.match(body, /\bcomplete\(\);/, `${fn} ends the chapter`);
    for (const m of body.matchAll(/\b(?:say|bark)\(([^)]*)\)/g)) {
      for (const q of m[1].matchAll(/'([A-Za-z0-9_]+)'/g)) assert.ok(LINES[q[1]], `${fn}: line ${q[1]}`);
    }
  }
});

/**
 * The real story with stand-ins: foes spawn dead (every fight is won at once), the player answers
 * 'respite' with three gifts; npcs stand where they are put and fall to one blow.
 */
function storyRun() {
  const events = new EventBus();
  const starts = [];
  const npcs = [];
  const foes = [];
  const player = {
    pos: new THREE.Vector3(),
    yaw: 0,
    rage: 0,
    alive: true,
    gear: { swordMul: 1, bowMul: 1, bowPierce: false, armor: 0, maxHpBonus: 0 },
    boonOffer: null,
    setLoadout() {},
    pickBoon() {
      this.boonOffer = null;
      return true;
    },
  };
  const dead = (kind, x, z) => ({ kind, alive: false, team: 'persian', role: 'melee', hp: 0, maxHp: 100, pos: new THREE.Vector3(x, 0, z) });
  const ai = {
    spawnEnemy: (kind, x, z) => {
      const a = dead(kind, x, z);
      foes.push(a);
      return a;
    },
    spawnAlly: (x) => ({ alive: true, team: 'greek', role: 'ally', pos: new THREE.Vector3(x, 0, 0) }),
    spawnNpc: (kind, x, z) => {
      const a = {
        kind, alive: true, team: 'neutral', role: 'npc', pos: new THREE.Vector3(x, 0, z),
        takeHit() {
          this.alive = false;
        },
      };
      npcs.push(a);
      return a;
    },
    ensureAllies() {},
    playClip() {},
  };
  const ctx = { events, player, actors: [], ai, rng: createRng(7), world: { setScene: () => ({}) }, platform: null, audio: null, time: { now: 0 } };
  events.on('chapterStart', (e) => starts.push(e));
  events.on('respite', () => {
    player.boonOffer = ['a', 'b', 'c'];
  });
  const story = createStory(ctx);
  const DT = 1 / 30;
  const until = (pred, max = 600, each = null) => {
    for (let t = 0; !pred() && t < max; t += DT) {
      if (each) each();
      story.update(DT);
    }
    assert.ok(pred(), `within ${max} s`);
  };
  const fall = () => {
    player.alive = false;
    events.emit('playerDeath', {});
    player.alive = true;
  };
  return { story, player, starts, events, npcs, foes, until, fall };
}

const number = (id) => CHAPTERS.findIndex((c) => c.id === id) + 1;

test('The Night Raid: once Dolon is dead, "Fight again" starts at the Thracian camp with Diomedes', () => {
  const r = storyRun();
  r.story.start(number('dolon'));
  const obj = () => (r.story.objective ? r.story.objective.text : '');
  // Lie in wait; Dolon comes down the path (the stand-ins never walk: put him there), then run him down.
  r.until(() => /Thracians' camp/.test(obj()), 300, () => {
    const dolon = r.npcs.find((a) => a.kind === 'dolon');
    if (/Lie in wait/.test(obj())) r.player.pos.set(-2.2, 0, -6);
    if (dolon && dolon.alive && dolon.pos.z < -7) dolon.pos.z = -6;
    if (dolon && /Run Dolon down/.test(obj())) r.player.pos.copy(dolon.pos);
  });
  r.fall();
  r.until(() => r.story.state !== 'playing' && r.story.state !== 'failing', 30);
  r.npcs.length = 0;
  r.story.start(number('dolon'), { retry: true });
  assert.equal(r.starts[1].resume, 'camp');
  assert.equal(r.starts[1].place, 'coastCalm');
  r.until(() => /Thracians' camp/.test(obj()), 30);
  assert.deepEqual(r.npcs.map((a) => a.kind), ['diomedes', 'thracian', 'thracian', 'thracian', 'thracian', 'thracian', 'thracian', 'rhesus']);
  assert.ok(!r.npcs.some((a) => a.kind === 'dolon'), 'Dolon is not met again');
});

test('Odysseus Alone: a fall after the first band and "Fight again" starts at the second', () => {
  const r = storyRun();
  r.story.start(number('alone'));
  assert.equal(r.starts[0].resume, null);
  // Past the first band and its respite, Socus comes.
  r.until(() => r.story.objective && r.story.objective.text === 'Hold until help comes', 300);
  r.fall();
  r.until(() => r.story.state !== 'playing' && r.story.state !== 'failing', 30);
  r.story.start(number('alone'), { retry: true });
  assert.equal(r.starts[1].resume, 'ajax');
  assert.equal(r.starts[1].place, 'coastBattle');
  // The resumed run skips the jackals and the first band: the first foes are the second band
  // (five and an archer), then Socus and Charops, then the band of the three calls.
  const from = r.foes.length;
  r.until(() => r.story.objective && r.story.objective.text === 'Hold until help comes', 300);
  const kinds = r.foes.slice(from).map((a) => a.name || a.kind);
  assert.deepEqual(kinds.slice(0, 8), ['trojan', 'trojan', 'trojan', 'trojan', 'trojan', 'trojanSkirmisher', 'Socus', 'Charops']);
  assert.ok(kinds.slice(8).every((k) => k === 'trojan'), 'then the third band');
  // A fresh start from the menu (no retry) begins at the beginning again.
  r.story.start(number('alone'));
  assert.equal(r.starts[2].resume, null);
});

test('The Trench: past the three shouts, "Fight again" starts at Patroclus', () => {
  const r = storyRun();
  r.story.start(number('trench'));
  // Stand at the ditch and shout (a swing) until the host breaks.
  const at = new THREE.Vector3(1, 0, -24);
  r.until(() => r.story.objective && /Patroclus/.test(r.story.objective.text), 300, () => {
    r.player.pos.copy(at);
    r.events.emit('swing', {});
  });
  r.fall();
  r.until(() => r.story.state !== 'playing' && r.story.state !== 'failing', 30);
  r.story.start(number('trench'), { retry: true });
  assert.equal(r.starts[1].resume, 'carry');
  // On resume the part runs at once: the objective is the carry, and reaching him completes it.
  r.until(() => r.story.objective && /Patroclus/.test(r.story.objective.text), 30);
  r.player.pos.set(-3.6, 0, -22.6);
  r.until(() => r.story.state !== 'playing', 60);
  assert.equal(r.story.state, 'complete');
});

test('a retry before any checkpoint starts the chapter from the beginning', () => {
  const r = storyRun();
  r.story.start(number('dolon'));
  r.fall();
  r.until(() => r.story.state !== 'playing' && r.story.state !== 'failing', 30);
  r.story.start(number('dolon'), { retry: true });
  assert.equal(r.starts[1].resume, null);
});
