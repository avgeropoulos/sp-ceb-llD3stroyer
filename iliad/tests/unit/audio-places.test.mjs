// Places in js/audio/audio.js (AMBIENCE presets, rooms, emitters, the Sirens' song) against a fake
// WebAudio (tests/unit/fake-webaudio.mjs), and the chapter scripts' places in game/story.js.
// node --test odyssey/tests/unit/audio-places.test.mjs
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

const { installFakes, settle, FakeAudioContext, FakeWorker } = await import('./fake-webaudio.mjs');
const { createAudio, AMBIENCE, AMBIENCE_ALIASES, resolveAmbience, lureAmount, ROOM_VOICE } = await import('../../src/main/assets/game/js/audio/audio.js');
const { LOOPS, ROOMS, ROOM_CAP, BOOT_BEDS, AMBIENCE_LAYERS, roomImpulse, renderImpulse, loopLength } = await import('../../src/main/assets/game/js/audio/loops.js');
const { SFX } = await import('../../src/main/assets/game/js/audio/sfx.js');
const { PLACES } = await import('../../src/main/assets/game/js/game/story.js');
const { CHAPTERS } = await import('../../src/main/assets/game/js/game/chapters.js');
const { EventBus } = await import('../../src/main/assets/game/js/core/events.js');

const fakes = installFakes();
const SR = 48000;
const STORY = readFileSync(new URL('../../src/main/assets/game/js/game/story.js', import.meta.url), 'utf8');

/** A script's head (`    *id() {` or `    *id(from) {`): its offset in STORY, or -1. */
const scriptAt = (id, from = 0) => {
  const m = new RegExp(`\\n    \\*${id}\\([a-z]*\\) \\{`).exec(STORY.slice(from));
  return m ? from + m.index + 1 : -1;
};
/** The body of a part a script runs with `yield* name(...)` (`  function* name(...) {` up to its `  }`). */
function partBody(name) {
  const a = STORY.indexOf(`\n  function* ${name}(`);
  assert.ok(a > 0, `part ${name}`);
  return STORY.slice(a, STORY.indexOf('\n  }\n', a));
}

/**
 * The ambience names each chapter script passes to ambience(), by chapter id, in order: its own
 * body's, then those of the parts it hands over to (`yield* name(`).
 */
function scriptPlaces() {
  const out = {};
  const ids = CHAPTERS.map((c) => c.id);
  for (let i = 0; i < ids.length; i++) {
    const a = scriptAt(ids[i]);
    assert.ok(a > 0, `script for ${ids[i]}`);
    const ends = ids.map((id) => scriptAt(id, a + 1)).filter((k) => k > 0);
    let body = STORY.slice(a, ends.length ? Math.min(...ends) : undefined);
    for (const m of new Set([...body.matchAll(/yield\* ([A-Za-z]+)\(/g)].map((x) => x[1]))) body += partBody(m);
    out[ids[i]] = [...body.matchAll(/ambience\('([A-Za-z]+)'\)/g)].map((m) => m[1]);
  }
  return out;
}

function harness({ quality = 'medium', realLoops = false } = {}) {
  FakeAudioContext.rate = SR;
  FakeAudioContext.initialState = 'running';
  FakeWorker.requests.length = 0;
  FakeWorker.held.length = 0;
  FakeWorker.holdLoops = false;
  FakeWorker.realLoops = realLoops;
  const events = new EventBus();
  const ctx = {
    settings: { master: 0.9, music: 0.55, sfx: 1, voice: true }, events, mode: 'battle', quality, time: { scale: 1 },
    camera: null, player: null, world: null, platform: { voice: { say() {}, stop() {} } },
  };
  const audio = createAudio(ctx);
  const ac = FakeAudioContext.last;
  return {
    audio, ac, ctx, events,
    place: () => audio.stats().place,
    /** Lets the fake worker finish everything queued so far. */
    async drain() {
      for (let i = 0; i < 400 && audio.stats().pending; i++) await settle(2);
    },
    async step(seconds, dt = 0.05) {
      for (let t = 0; t < seconds - 1e-9; t += dt) {
        fakes.state.clock += dt * 1000;
        ac.advance(dt);
        audio.update(dt);
        await settle(2);
      }
    },
  };
}

test('places: every chapter script names a place that resolves to a preset', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  const byScript = scriptPlaces();
  for (const c of CHAPTERS) {
    assert.ok(AMBIENCE[PLACES[c.id]], `${c.id}: PLACES names a preset (${PLACES[c.id]})`);
    const names = byScript[c.id];
    assert.ok(names.length > 0, `${c.id} sets its ambience`);
    for (const n of names) {
      assert.equal(resolveAmbience(n), n, `${c.id}: '${n}' is a preset, not an alias`);
      assert.notEqual(n, 'none', `${c.id} is not silent`);
    }
    // The script's first place is the one chapterStart already set.
    assert.equal(names[0], PLACES[c.id], `${c.id}: script opens in its PLACES place`);
  }
  // The scene each place is heard in matches the chapter's set.
  const base = Object.fromEntries(CHAPTERS.map((c) => [c.id, c.scene.base]));
  for (const id of ['sirens', 'scylla']) assert.equal(base[id], 'sea');
  for (const id of ['cyclops', 'bow']) assert.equal(base[id], 'interior');
  assert.deepEqual(byScript.bow, ['hall', 'hallSilent'], 'the Bow: the feast, then only the hearth');
  // The Cattle of the Sun: the pasture, then the storm at sea (from its own part, thrinStorm);
  // a retry from its checkpoint opens in the checkpoint's place.
  assert.deepEqual(byScript.thrinacia.slice(-2), ['seaCalm', 'storm']);
  const cp = CHAPTERS.find((c) => c.id === 'thrinacia').checkpoints.storm;
  assert.equal(resolveAmbience(cp.place), cp.place);
  assert.equal(cp.place, byScript.thrinacia.at(-2), 'the storm part opens where the checkpoint is');
});

test('places: aliases, presets and the events each place makes', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, () => {
  assert.equal(resolveAmbience('battle'), 'coastBattle');
  assert.equal(resolveAmbience('calm'), 'coastCalm');
  assert.equal(resolveAmbience('none'), 'none');
  assert.equal(resolveAmbience('nowhere'), 'none');
  assert.equal(resolveAmbience('toString'), 'none');
  assert.equal(resolveAmbience('battle', 'cave'), 'cave', "'battle' is the chapter's own place");
  assert.equal(resolveAmbience('calm', 'cave'), 'coastCalm');
  for (const k of Object.keys(AMBIENCE_ALIASES)) assert.ok(!AMBIENCE[k], `${k} is only an alias`);
  for (const [name, p] of Object.entries(AMBIENCE)) {
    for (const bed of Object.keys(p.layers)) assert.ok(AMBIENCE_LAYERS.includes(bed) && LOOPS[bed], `${name}: bed ${bed}`);
    assert.ok(ROOMS[p.room], `${name}: room ${p.room}`);
    for (const s of p.sfx || []) assert.ok(SFX[s] && SFX[s].lazy, `${name}: lazy sound ${s}`);
    // The host's drums and horns belong to the coast battles alone.
    const war = p.events.includes('drums') || p.events.includes('horns');
    assert.equal(war, name === 'coastBattle', `${name}: drums/horns`);
  }
  for (const c of CHAPTERS) {
    const names = scriptPlaces()[c.id];
    const drums = names.some((n) => AMBIENCE[n].events.includes('drums'));
    assert.equal(drums, ['ismarus', 'laestrygonians'].includes(c.id), `${c.id}: drums`);
  }
  assert.ok(AMBIENCE.cave.events.includes('drips') && AMBIENCE.underworld.events.includes('moans'));
});

test('rooms: impulse presets render the expected lengths per quality', () => {
  const want = { pass: 1.3, cave: 2.4, hall: 1.3, sea: 0.45, underworld: 3.2 };
  for (const [name, sec] of Object.entries(want)) {
    assert.equal(ROOMS[name].seconds, sec);
    for (const q of ['low', 'medium', 'high']) {
      const o = roomImpulse(name, q);
      assert.equal(o.seconds, Math.min(sec, ROOM_CAP[q]), `${name}@${q}`);
    }
  }
  assert.equal(roomImpulse('nowhere', 'medium').seconds, 1.3, 'unknown rooms are the pass');
  const sr = 16000;
  for (const name of Object.keys(ROOMS)) {
    const [l, r] = renderImpulse(sr, roomImpulse(name, 'high'));
    assert.equal(l.length, Math.round(ROOMS[name].seconds * sr), name);
    let e = 0, early = 0, nan = 0;
    const pre = Math.round(ROOMS[name].predelay * sr);
    for (let i = 0; i < l.length; i++) {
      if (!Number.isFinite(l[i]) || !Number.isFinite(r[i])) nan++;
      e += l[i] * l[i];
      if (i < pre - 2) early += l[i] * l[i];
    }
    assert.equal(nan, 0, name);
    assert.ok(Math.abs(e - 1) < 1e-3, `${name} energy-normalized`);
    if (name === 'underworld') assert.ok(early < 1e-6, 'the underworld answers late (60 ms predelay)');
  }
  // The cave is darker than the hall: less of its tail above 2 kHz.
  const hf = (name) => {
    const [l] = renderImpulse(SR, roomImpulse(name, 'high'));
    let d = 0, e = 0;
    for (let i = 1; i < l.length; i++) {
      d += (l[i] - l[i - 1]) ** 2;
      e += l[i] * l[i];
    }
    return d / e;
  };
  assert.ok(hf('cave') < hf('hall'), 'the cave is dark');
  assert.ok(ROOM_VOICE.cave === 1.6 && ROOM_VOICE.sea === 0.5);
  // A number still means the pass at that length (the boot IR).
  assert.equal(renderImpulse(sr, 0.8)[0].length, Math.round(0.8 * sr));
});

test('boot: no place sound or place bed is rendered behind the title', async () => {
  const h = harness();
  await h.drain();
  const loops = FakeWorker.requests.filter((r) => r.kind === 'loop').map((r) => r.name).sort();
  assert.deepEqual(loops, [...BOOT_BEDS].sort());
  const sfx = FakeWorker.requests.filter((r) => r.kind === 'sfx').map((r) => r.name);
  for (const n of sfx) assert.ok(!SFX[n].lazy, `${n} rendered at boot`);
  assert.equal(FakeWorker.requests.filter((r) => r.kind === 'ir').length, 0);
  assert.equal(h.place().convolvers, 1);
  h.audio.dispose();
});

test('places: the cave renders its bed, sounds and room on entry; LOW keeps one short convolver', async () => {
  for (const quality of ['low', 'medium', 'high']) {
    const h = harness({ quality });
    await h.drain();
    FakeWorker.requests.length = 0;
    h.events.emit('chapterStart', { chapter: 3, id: 'cyclops', place: 'cave' });
    // main.js then asks for 'battle': the chapter's place stands.
    h.audio.setAmbience('battle');
    let maxConv = 0;
    for (let i = 0; i < 40; i++) {
      await h.step(0.05);
      maxConv = Math.max(maxConv, h.place().convolvers);
    }
    const p = h.place();
    assert.equal(p.preset, 'cave', quality);
    assert.equal(p.room, 'cave');
    assert.deepEqual(p.layers, ['cave']);
    const ir = FakeWorker.requests.find((r) => r.kind === 'ir');
    assert.ok(ir && ir.name === 'cave', 'the IR renders in the worker');
    assert.equal(ir.opts.seconds, Math.min(2.4, ROOM_CAP[quality]));
    assert.ok(Math.abs(p.irSeconds - ir.opts.seconds) < 1e-3, `${quality}: IR ${p.irSeconds}`);
    const lazy = FakeWorker.requests.filter((r) => r.kind === 'sfx').map((r) => r.name).sort();
    assert.deepEqual(lazy, ['bleat', 'crackle', 'drip', 'snore']);
    if (quality === 'low') {
      assert.equal(maxConv, 1, 'LOW: never two convolvers');
      assert.ok(p.irSeconds <= 0.8);
    } else {
      assert.equal(maxConv, 2, 'a crossfade through a second convolver');
      assert.equal(p.convolvers, 1, 'then the old one is dropped');
    }
    h.audio.dispose();
  }
});

test('rooms: back on the coast, the boot convolver is reused (no new IR, no FFT on the main thread)', async () => {
  for (const quality of ['low', 'medium']) {
    const h = harness({ quality });
    await h.drain();
    let made = 0;
    const mk = h.ac.createConvolver.bind(h.ac);
    h.ac.createConvolver = () => {
      made++;
      return mk();
    };
    h.audio.setAmbience('cave');
    await h.step(2, 0.05);
    assert.equal(made, 1, `${quality}: one convolver for the cave`);
    assert.equal(h.place().dormant, 1, 'the pass waits, detached');
    FakeWorker.requests.length = 0;
    h.audio.setAmbience('coastBattle');
    await h.step(2, 0.05);
    assert.equal(made, 1, `${quality}: none for the pass`);
    assert.equal(FakeWorker.requests.filter((r) => r.kind === 'ir').length, 0);
    const p = h.place();
    assert.equal(p.room, 'pass');
    assert.equal(p.convolvers, 1);
    assert.equal(p.dormant, 0);
    assert.ok(Math.abs(p.irSeconds - (quality === 'low' ? 0.8 : 1.3)) < 1e-3);
    // Behind the chart: the next place's room is built ahead, so its chapter builds nothing.
    h.audio.preparePlace('underworld');
    await h.step(0.5, 0.05);
    assert.equal(made, 2, 'built ahead');
    assert.equal(h.place().dormant, 1);
    assert.equal(h.place().convolvers, 1, 'not in the path yet');
    h.audio.setAmbience('underworld');
    await h.step(2, 0.05);
    assert.equal(made, 2, `${quality}: nothing built at the chapter's start`);
    assert.equal(h.place().room, 'underworld');
    assert.equal(h.place().convolvers, 1);
    assert.ok(Math.abs(h.place().irSeconds - Math.min(3.2, ROOM_CAP[quality])) < 1e-3);
    h.audio.dispose();
  }
});

test('places: drums only on the coast battles; cave drips and bleats; the Hades moans (not at LOW)', async () => {
  const played = (h) => h.audio.log.map((e) => e.name);
  for (const [place, yes, no] of [
    ['coastBattle', ['drum'], ['drip', 'moan']],
    ['cave', ['drip', 'bleat'], ['drum', 'horn', 'moan']],
    ['underworld', ['moan'], ['drum', 'horn']],
    ['sea', [], ['drum', 'horn']],
    ['hall', [], ['drum', 'horn', 'gull']],
  ]) {
    const h = harness();
    await h.drain();
    h.audio.setAmbience(place);
    await h.step(60, 0.1);
    const names = new Set(played(h));
    for (const n of yes) assert.ok(names.has(n), `${place}: ${n} heard`);
    for (const n of no) assert.ok(!names.has(n), `${place}: no ${n}`);
    h.audio.dispose();
  }
  const h = harness({ quality: 'low' });
  await h.drain();
  h.audio.setAmbience('underworld');
  await h.step(40, 0.1);
  assert.ok(!played(h).includes('moan'), 'LOW: no moans');
  h.audio.dispose();
});

test('places: each place keeps its beds under 6 MB, releasing the ones no place wants', { skip: 'Odyssey content (the Iliad has its own: iliad-story.test.mjs)' }, async () => {
  const h = harness({ realLoops: true });
  await h.drain();
  const seen = {};
  for (const c of CHAPTERS) {
    h.events.emit('chapterStart', { chapter: 1, id: c.id, place: PLACES[c.id] });
    if (c.id === 'sirens') h.audio.setLure(0.5, [60, 2, -10]);
    await h.step(4, 0.2);
    const p = h.place();
    seen[c.id] = p.bedBytes;
    assert.ok(p.bedBytes <= 6 * 1048576, `${c.id}: ${(p.bedBytes / 1048576).toFixed(2)} MB of beds (${p.beds})`);
    for (const bed of Object.keys(AMBIENCE[PLACES[c.id]].layers)) assert.ok(p.beds.includes(bed), `${c.id}: ${bed} held`);
    h.audio.setLure(0);
  }
  assert.ok(h.audio.stats().bedsReleased > 0, 'beds were released along the voyage');
  // Back on the chart: the coast's beds come back.
  h.events.emit('modeChanged', { mode: 'voyage', prev: 'battle' });
  h.audio.setAmbience('calm');
  await h.step(4, 0.2);
  assert.deepEqual(h.place().layers.sort(), ['cicadas', 'sea', 'wind']);
  h.audio.dispose();
  assert.ok(loopLength('sirensLow') < loopLength('sirens'));
});

test('sirens: setLure clamps, opens the low-pass, pans to the island and ducks the music', async () => {
  for (const v of [-1, 0, 0.3, 1, 7, NaN, undefined, '1']) {
    const a = lureAmount(v);
    assert.ok(a >= 0 && a <= 1, `${v} → ${a}`);
  }
  assert.equal(lureAmount(7), 1);
  assert.equal(lureAmount(-1), 0);
  assert.equal(lureAmount(NaN), 0);
  const h = harness();
  await h.drain();
  // The camera at the mast looking −Z: the island off to the right (+X).
  h.ctx.camera = { matrixWorld: { elements: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 1.6, 0, 1] } };
  h.audio.setLure(5, [60, 2, -10]);
  await h.step(3, 0.1);
  let p = h.place();
  assert.equal(p.lure, 1, 'clamped to 1');
  assert.ok(p.sirens, 'the song plays');
  const src = h.ac.sources.find((s) => s.loop && s.firstBuffer && s.firstBuffer.length === 16 && [...s.outs][0].kind === 'filter');
  assert.ok(src, 'its own source → low-pass');
  const lp = [...src.outs][0];
  const g = [...lp.outs][0];
  const pan = [...g.outs][0];
  assert.ok(lp.frequency.value > 5000, `open at full lure (${lp.frequency.value})`);
  assert.ok(g.gain.value > 0.8 && g.gain.value <= 0.9 + 1e-6, `level ${g.gain.value}`);
  assert.ok(pan.pan.value > 0.5, `panned right toward the island (${pan.pan.value})`);
  assert.ok(Math.abs(h.audio.stats().cues.duckGain - 0.5) < 0.05, `music −6 dB (${h.audio.stats().cues.duckGain})`);
  h.audio.setLure(0.0001);
  await h.step(3, 0.1);
  assert.ok(lp.frequency.value < 1000, `muffled when the lure is faint (${lp.frequency.value})`);
  assert.ok(g.gain.value < 0.3);
  h.audio.setLure(0);
  await h.step(4, 0.1);
  p = h.place();
  assert.equal(p.sirens, false, 'stopped once silent');
  assert.ok(Math.abs(h.audio.stats().cues.duckGain - 1) < 0.05, 'the music comes back');
  h.audio.dispose();
});

test('emitters: fires crackle within range, the sleeper snores, the ship rows only with a stroke', async () => {
  const h = harness();
  await h.drain();
  h.ctx.camera = { matrixWorld: { elements: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 1.6, 0, 1] } };
  const fire = { intensity: 2, position: { x: 3, y: 0.5, z: -2 } };
  const far = { intensity: 2, position: { x: 40, y: 0.5, z: 0 } };
  h.ctx.world = { fireLights: [fire, far], scene: 'interior', set: () => null };
  await h.step(4, 0.05);
  const crackles = h.audio.log.filter((e) => e.name === 'crackle');
  assert.ok(crackles.length >= 6, `crackles (${crackles.length})`);
  assert.ok(crackles.every((e) => e.at), 'placed at the fire');
  fire.intensity = 0;
  h.audio.log.length = 0;
  await h.step(2, 0.05);
  assert.equal(h.audio.log.filter((e) => e.name === 'crackle').length, 0, 'a dark fire and a far one are silent');
  // The sleeper.
  h.audio.setSleeper({ x: -3, y: 0, z: 0.6 });
  await h.step(9, 0.1);
  assert.ok(h.audio.log.filter((e) => e.name === 'snore').length >= 2, 'snores every ~4 s');
  h.audio.setSleeper(null);
  h.audio.log.length = 0;
  await h.step(6, 0.1);
  assert.equal(h.audio.log.filter((e) => e.name === 'snore').length, 0);
  // The ship without the stroke getter: nothing (the sea-and-sky chain may not have landed).
  const ship = { };
  h.ctx.world = { fireLights: [], scene: 'sea', set: (n) => (n === 'ship' ? ship : null) };
  h.audio.setAmbience('sea');
  await h.step(4, 0.1);
  assert.equal(h.audio.log.filter((e) => e.name === 'oar').length, 0);
  // With it: two oars per catch at MEDIUM, scaled by rowing.
  let t = 0;
  Object.defineProperty(ship, 'stroke', { get: () => ({ phase: t * 2.1, rowing: 1 }) });
  h.audio.log.length = 0;
  for (let i = 0; i < 120; i++) {
    t += 0.05;
    await h.step(0.05);
  }
  const strokes = Math.floor(t * 2.1 / (2 * Math.PI));
  const oars = h.audio.log.filter((e) => e.name === 'oar');
  assert.ok(oars.length >= 2 * (strokes - 1) && oars.length <= 2 * strokes, `${oars.length} oars for ${strokes} strokes`);
  assert.ok(oars.some((e) => e.pan < 0) && oars.some((e) => e.pan > 0), 'port and starboard');
  h.audio.dispose();
});

test('crowds: crowdSwell lifts the crowd beds briefly by up to +6 dB', async () => {
  const h = harness();
  await h.drain();
  h.audio.setAmbience('hall');
  await h.step(1, 0.1);
  // A bed: source → panner → level → (a crowd's swell gain) → the ambience bus.
  const hop = (n) => [...n.outs][0];
  const third = h.ac.sources.filter((s) => s.loop && s.when !== null).map((s) => hop(hop(hop(s)))).filter(Boolean);
  const sw = third.find((g) => g.kind === 'gain' && Math.abs(g.gain.value - 1) < 1e-9);
  assert.ok(sw, 'the murmur has a swell gain');
  h.audio.crowdSwell(1);
  await h.step(0.3, 0.05);
  assert.ok(sw.gain.value > 1.9 && sw.gain.value <= 2 + 1e-6, `swell ${sw.gain.value}`);
  await h.step(4, 0.1);
  assert.ok(Math.abs(sw.gain.value - 1) < 0.05, 'and back');
  h.audio.dispose();
});
