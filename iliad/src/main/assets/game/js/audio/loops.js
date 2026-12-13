/**
 * PURE music and ambience loops. Every loop is periodic by construction: oscillators complete
 * a whole number of cycles per loop, modulators are periodic, events wrap around the end, and
 * every filter or reverb runs circularly (warmed up on the loop's tail). So the loops repeat
 * without a seam or a crossfade.
 *
 * Music: 'title' and 'battle' are a Dorian aulos theme over a low sung paean drone (no drum);
 * 'lastStand' is a darker drone with a sparse lament. The game now plays the recorded cues of
 * musicbank.js (audio/music/*.ogg) under these names; audio.js renders one of these music loops
 * only when its recording can't be fetched or decoded, or is late (DESIGN.md §11 audio/audio.js),
 * and trims each recording to the loudness of the loop it replaces. Ambience layers: 'wind',
 * 'sea', 'din' (the distant army), 'cicadas' (rendered at boot), and the places' beds 'swell' (the
 * open sea), 'wash' (the hull), 'cave', 'murmur' (the suitors' hall), 'hearth', 'shades' and the
 * Sirens' song, rendered only when a place wants them; these are always procedural. ROOMS are the
 * convolution reverb's impulse responses (renderImpulse).
 */
import { createRng } from '../core/math.js';
import {
  TAU, Biquad, OnePole, Reson, createNoise, createPink, glottal, VOWELS, periodicWobble, loopFreq, noteFreq,
  addHarmonic, addModes, addVoice, addNoiseBurst, vowelAt, Reverb, processCircular, processCircularGen, wrapAdd, removeDC, normalize,
  smooth01, adEnv,
} from './dsp.js';

/** name → { kind: 'music'|'ambience', sr, dur (s), loud (target max 50 ms RMS), gen } */
export const LOOPS = {};

/** Music stem levels (exported so tests can solo a stem). */
export const MIX = { choir: 0.2, aulos: 2 };

/** Samples in loop `name`. */
export const loopLength = (name) => Math.round(LOOPS[name].dur * LOOPS[name].sr);

/** Renders loop `name` into `out` (zeroed, loopLength samples). A generator that yields often. */
export function* renderLoopGen(name, out) {
  const L = LOOPS[name];
  const rng = createRng(hash(name));
  yield* L.gen(out, L.sr, L.dur, rng, createNoise(hash(name) * 13 + 5));
  removeDC(out, L.sr, true);
  normalize(out, L.sr, { momentary: L.loud, peak: 0.89 });
}

/** Synchronous convenience (tests). */
export function renderLoop(name) {
  const out = new Float32Array(loopLength(name));
  const it = renderLoopGen(name, out);
  while (!it.next().done);
  return out;
}

function hash(s) {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) h = Math.imul(h ^ s.charCodeAt(i), 16777619);
  return (h >>> 0) % 1000003 + 1;
}

// ---------------------------------------------------------------------------------------------
// Instruments

const CENT = Math.LN2 / 1200; // linearized cents → frequency ratio (keeps loop phase exact)
const CR = 32; // control-rate block (loop lengths are multiples of it)

/** Differentiated Rosenberg pulse table (one period), for the choir. */
function glottalTable(oq, size = 2048) {
  const t = new Float32Array(size + 1);
  let prev = glottal(0, oq), mx = 0;
  for (let i = 1; i <= size; i++) {
    const g = glottal(i / size, oq);
    t[i] = g - prev;
    prev = g;
    mx = Math.max(mx, Math.abs(t[i]));
  }
  t[0] = t[size];
  for (let i = 0; i <= size; i++) t[i] /= mx;
  return t;
}

/**
 * A low male choir sustaining a drone (the paean). Voices are summed glottal sources with
 * their own detune, vibrato, drift and breathing swells; one shared formant filter morphs
 * through `vowels` `vowelCycles` times per loop.
 * voices: [{ note, amp, cents }]
 */
function* choir(out, sr, Lfull, rng, noise, { voices, vowels, vowelCycles = 2, bw = [110, 130, 180, 250], swell = 0.35, oq = 0.6, tilt = 1800, presence = 6, breath = 0.04, pulse = null, gain = 1, tile = 1 }) {
  // With tile > 1 the drone repeats `tile` times per loop (it is rendered once, shorter).
  const n = out.length / tile, L = Lfull / tile;
  const src = new Float32Array(n);
  const table = glottalTable(oq);
  const TS = table.length - 1;
  for (const v of voices) {
    const f = loopFreq(noteFreq(v.note) * Math.pow(2, (v.cents || 0) / 1200), L);
    const vr = loopFreq(4.4 + rng.next() * 1.2, L), vp = rng.next() * TAU, vd = 7 + rng.next() * 7;
    const drift = periodicWobble(rng, L, 3, 1, 5);
    const sw = periodicWobble(rng, L, 3, 1, 4);
    // Modulators run at a 32-sample control rate. Sampled periodic sinusoids still sum to zero
    // over the loop, so the phase returns exactly to its start.
    const ampAt = (t) => v.amp * (1 - swell + swell * (0.5 + 0.5 * sw(t))) * (pulse ? pulse(t) : 1);
    let ph = rng.next();
    let aPrev = ampAt((n - CR) / sr);
    for (let b = 0; b < n; b += CR) {
      const t = b / sr;
      const cents = vd * Math.sin(TAU * vr * t + vp) * (0.7 + 0.3 * sw(t)) + 5 * drift(t);
      const inc = f * (1 + CENT * cents) / sr;
      const a = ampAt(t);
      const end = Math.min(n, b + CR);
      for (let i = b; i < end; i++) {
        ph += inc;
        ph -= Math.floor(ph);
        const x = ph * TS, xi = x | 0;
        src[i] += (table[xi] + (table[xi + 1] - table[xi]) * (x - xi)) * (aPrev + (a - aPrev) * (i - b) / CR);
      }
      aPrev = a;
    }
    yield;
  }
  // Breath noise rides on the same formants.
  const pink = createPink(noise);
  for (let i = 0; i < n; i++) src[i] += pink() * breath;
  // Shared vocal tract: tilt, then a formant cascade morphing through the vowel cycle.
  const rs = [new Reson(), new Reson(), new Reson(), new Reson()];
  const tl = new OnePole(sr, tilt);
  const pres = new Biquad().highshelf(sr, 1600, presence);
  const fm = [0, 0, 0, 0];
  const nv = vowels.length;
  const per = L / vowelCycles;
  yield* processCircularGen(src, Math.round(sr * 0.5), (x, i) => {
    if ((i & 63) === 0) {
      const u = ((i / sr) % per) / per * nv;
      const k = Math.floor(u), fr = smooth01(u - k);
      const A = VOWELS[vowels[k % nv]], B = VOWELS[vowels[(k + 1) % nv]];
      for (let j = 0; j < 4; j++) {
        fm[j] = A[j] + (B[j] - A[j]) * fr;
        rs[j].set(sr, fm[j], bw[j]);
      }
    }
    return pres.process(rs[3].process(rs[2].process(rs[1].process(rs[0].process(tl.process(x))))));
  });
  for (let k = 0; k < tile; k++) for (let i = 0; i < n; i++) out[k * n + i] += src[i] * gain;
}

/**
 * One aulos note (double reed): odd harmonics strong, evens weak, brighter when louder, a
 * scoop up into the pitch, delayed vibrato, and breath noise with a chiff on tongued attacks.
 * Wraps around the loop end.
 */
function aulosNote(out, sr, t0, dur, f, noise, { amp = 1, legato = false, scoop = 0.7, vib = 16, bright = 1, breath = 0.05, seed = 1 } = {}) {
  const rel = 0.11;
  const total = dur + rel;
  const att = legato ? 0.03 : 0.055;
  const scoopR = 1 - Math.pow(2, -(legato ? scoop * 0.5 : scoop) / 12);
  const vr = 5.1 + ((seed * 0.37) % 1) * 0.6, vp = seed;
  // The spectral shape is cached per note: odd/even balance and the reed's resonance.
  const KMAX = Math.min(24, Math.floor(6500 / f));
  const shape = new Float64Array(KMAX + 1), lnk = new Float64Array(KMAX + 1);
  for (let k = 1; k <= KMAX; k++) {
    shape[k] = (k & 1 ? 1 : 0.3) * (1 + 0.9 * Math.exp(-Math.pow(Math.log2(k * f / 1500), 2) / 0.5));
    lnk[k] = Math.log(k);
  }
  const env = (t) => {
    const a = t < att ? smooth01(t / att) : 1;
    const sus = 1 + 0.08 * Math.sin(Math.PI * Math.min(1, t / Math.max(0.2, dur))) - 0.06 * Math.min(1, t / 2);
    const r = t > dur ? Math.exp(-(t - dur) / 0.035) : 1;
    return a * sus * r;
  };
  addHarmonic(out, sr, Math.round(t0 * sr), {
    dur: total, maxK: KMAX, wrap: true, gain: amp * 0.22,
    f0: (t) => f * (1 - scoopR * Math.exp(-t / 0.05)) * (1 + CENT * vib * Math.sin(TAU * vr * t + vp) * smooth01((t - 0.18) / 0.4)),
    amp: env,
    weights: (t, ff, w) => {
      const b = (0.45 + 0.55 * Math.min(1, env(t))) * bright;
      const slope = 1.75 - 0.75 * b;
      for (let k = 1; k <= KMAX; k++) w[k] = Math.exp(-slope * lnk[k]) * shape[k];
    },
  });
  // Breath through the reed, and the tongued "chiff".
  const len = out.length;
  const bp = new Biquad().bandpass(sr, 2300, 0.9);
  const ns = Math.ceil(total * sr);
  let j = ((Math.round(t0 * sr) % len) + len) % len;
  for (let i = 0; i < ns; i++) {
    const t = i / sr;
    const ch = legato ? 0 : 0.5 * Math.exp(-t / 0.02) * Math.min(1, t / 0.004);
    out[j] += bp.process(noise()) * amp * (breath * env(t) + ch * breath * 3);
    if (++j === len) j = 0;
  }
}

/**
 * Plays a melody of [note | 'r', beats] (optionally [note, beats, 'g'] for a grace note from
 * the step above) on the aulos, plus a sustained drone pipe under each phrase.
 */
function* aulosPart(out, sr, bpm, melody, noise, { amp = 1, drone = null, droneAmp = 0.25, vib = 16, bright = 1, transpose = 0 } = {}) {
  const beat = 60 / bpm;
  let t = 0, phraseStart = -1, seed = 1;
  const spans = [];
  for (let i = 0; i < melody.length; i++) {
    const [note, beats, orn] = melody[i];
    const d = beats * beat;
    if (note === 'r') {
      if (phraseStart >= 0) spans.push([phraseStart, t]);
      phraseStart = -1;
    } else {
      const prev = melody[i - 1];
      const legato = !!prev && prev[0] !== 'r';
      if (phraseStart < 0) phraseStart = t;
      const f = noteFreq(note) * Math.pow(2, transpose / 12);
      if (orn === 'g') aulosNote(out, sr, t - 0.075, 0.06, f * Math.pow(2, 2 / 12), noise, { amp: amp * 0.8, legato: true, scoop: 0, vib: 0, bright, seed: seed++ });
      aulosNote(out, sr, t, d - (legato ? 0 : 0.02), f, noise, { amp, legato: legato || orn === 'g', vib, bright, seed: seed++ });
      yield;
    }
    t += d;
  }
  if (phraseStart >= 0) spans.push([phraseStart, t]);
  if (drone) {
    for (const [a, b] of spans) {
      aulosNote(out, sr, a - 0.05, b - a + 0.1, noteFreq(drone) * Math.pow(2, transpose / 12), noise, { amp: amp * droneAmp, scoop: 0.3, vib: 6, bright: 0.6, breath: 0.03, seed: seed++ });
      yield;
    }
  }
}

/** Circular reverb send and a gentle top roll-off: out = dry + wet. */
function* space(out, sr, { room = 0.86, damp = 0.35, wet = 0.3, lp = 7000, warm = 4 } = {}) {
  const rv = new Reverb(sr, { room, damp });
  const lpf = new Biquad().lowpass(sr, lp, 0.6);
  yield* processCircularGen(out, Math.round(sr * warm), (x) => lpf.process(x + rv.process(x) * wet));
}

const M = (s) => s.trim().split(/\s+/).map((tok) => {
  const [n, b, o] = tok.split(':');
  return [n, Number(b), o];
});

// ---------------------------------------------------------------------------------------------
// Music

// Title: a slow, lyrical Dorian theme (72 BPM, 40 beats).
const TITLE_BPM = 72;
const TITLE = M(`
  r:2 A4:1.5:g G4:0.5 A4:1 C5:1 B4:0.5 A4:0.5 G4:1 A4:3
  r:1 D5:1.5:g E5:0.5 D5:1 C5:1 B4:1 A4:2
  G4:1 F4:0.5 E4:0.5 F4:1 G4:1 A4:3
  r:1 C5:1 A4:1 G4:1 F4:0.5 E4:0.5 D4:4:g r:5`);

// Battle: the marching aulos of the embateria in anapaests (short-short-long), 96 BPM, 48 beats.
const BATTLE_BPM = 96;
const BATTLE = M(`
  D4:0.5 D4:0.5 A4:1 D4:0.5 D4:0.5 A4:1 C5:0.5 B4:0.5 A4:1 G4:1 A4:1 r:1
  A4:0.5 A4:0.5 D5:1 D5:0.5 C5:0.5 B4:1 A4:0.5 G4:0.5 F4:1 E4:1 D4:1 r:1
  A4:0.5 C5:0.5 D5:2:g E5:0.5 D5:0.5 C5:1 B4:1 A4:3 r:2
  D5:0.5 C5:0.5 A4:1 C5:0.5 B4:0.5 G4:1 A4:0.5 G4:0.5 F4:1 G4:0.5 F4:0.5 E4:1 D4:3 r:8`);

// Last stand: a lament falling through the Phrygian tetrachord, 54 BPM, 24 beats.
const LAST_BPM = 54;
const LAST = M(`r:6 A3:2:g G3:1 F3:1 Eb3:2 D3:4 r:8`);

const beatsOf = (mel) => mel.reduce((s, m) => s + m[1], 0);

LOOPS.title = {
  kind: 'music', sr: 24000, dur: beatsOf(TITLE) * 60 / TITLE_BPM, loud: 0.17,
  *gen(out, sr, L, rng, noise) {
    yield* choir(out, sr, L, rng, noise, {
      voices: [{ note: 'D3', amp: 1, cents: -6 }, { note: 'D3', amp: 0.85, cents: 7 }, { note: 'D3', amp: 0.7, cents: 1 },
        { note: 'A2', amp: 0.8, cents: 4 }, { note: 'A2', amp: 0.6, cents: -9 }, { note: 'D2', amp: 0.65, cents: 0 }],
      vowels: ['o', 'a'], vowelCycles: 1, gain: 0.9, tile: 2,
    });
    const mel = new Float32Array(out.length);
    yield* aulosPart(mel, sr, TITLE_BPM, TITLE, noise, { amp: 1, drone: 'D4', droneAmp: 0.22 });
    for (let i = 0; i < out.length; i++) out[i] = out[i] * MIX.choir + mel[i] * MIX.aulos;
    yield* space(out, sr, { wet: 0.34 });
  },
};

LOOPS.battle = {
  kind: 'music', sr: 24000, dur: beatsOf(BATTLE) * 60 / BATTLE_BPM, loud: 0.17,
  *gen(out, sr, L, rng, noise) {
    const bar = 4 * 60 / BATTLE_BPM;
    yield* choir(out, sr, L, rng, noise, {
      voices: [{ note: 'D3', amp: 1, cents: -3 }, { note: 'D3', amp: 0.9, cents: 6 }, { note: 'A2', amp: 0.9, cents: 2 },
        { note: 'A2', amp: 0.8, cents: -6 }, { note: 'D2', amp: 0.7, cents: 0 }, { note: 'A3', amp: 0.35, cents: 3 }],
      vowels: ['a', 'o'], vowelCycles: 1, gain: 0.95, tile: 2,
      // The singers lean into each bar of the march.
      pulse: (t) => 0.78 + 0.22 * Math.pow(0.5 + 0.5 * Math.cos(TAU * (t % bar) / bar), 3),
    });
    const mel = new Float32Array(out.length);
    yield* aulosPart(mel, sr, BATTLE_BPM, BATTLE, noise, { amp: 1, drone: 'A3', droneAmp: 0.24, vib: 14, bright: 1.1 });
    for (let i = 0; i < out.length; i++) out[i] = out[i] * MIX.choir + mel[i] * MIX.aulos;
    yield* space(out, sr, { wet: 0.28 });
  },
};

LOOPS.lastStand = {
  kind: 'music', sr: 24000, dur: beatsOf(LAST) * 60 / LAST_BPM, loud: 0.15,
  *gen(out, sr, L, rng, noise) {
    yield* choir(out, sr, L, rng, noise, {
      voices: [{ note: 'D2', amp: 1, cents: -5 }, { note: 'D2', amp: 0.6, cents: 10 }, { note: 'A1', amp: 0.8, cents: 0 },
        { note: 'D3', amp: 0.45, cents: 2 }, { note: 'A2', amp: 0.6, cents: -4 }],
      vowels: ['u', 'o', 'u', 'm'], vowelCycles: 1, swell: 0.5, tilt: 1200, presence: 3, gain: 1,
    });
    // A minor second that swells in and out of the drone.
    yield* choir(out, sr, L, rng, noise, {
      voices: [{ note: 'Eb3', amp: 0.5, cents: 0 }], vowels: ['u', 'o'], vowelCycles: 1, swell: 0.9, tilt: 1200, presence: 2, gain: 0.35,
      pulse: (t) => Math.pow(0.5 - 0.5 * Math.cos(TAU * t / L), 2),
    });
    // A deep, slow rumble under everything.
    const lp = new Biquad().lowpass(sr, 90, 0.7);
    const sw = periodicWobble(rng, L, 2, 1, 2);
    const rum = new Float32Array(out.length);
    for (let i = 0; i < rum.length; i++) rum[i] = noise();
    processCircular(rum, sr * 2, (x, i) => lp.process(x) * (0.6 + 0.4 * sw(i / sr)));
    const mel = new Float32Array(out.length);
    yield* aulosPart(mel, sr, LAST_BPM, LAST, noise, { amp: 0.75, vib: 22, bright: 0.75 });
    for (let i = 0; i < out.length; i++) out[i] = out[i] * MIX.choir * 2.5 + mel[i] * MIX.aulos * 1.2 + rum[i] * 1.6;
    yield* space(out, sr, { wet: 0.5, room: 0.9, damp: 0.45, lp: 5000, warm: 5 });
  },
};

// ---------------------------------------------------------------------------------------------
// Ambience

LOOPS.wind = {
  kind: 'ambience', sr: 16000, dur: 16, loud: 0.2,
  *gen(out, sr, L, rng, noise) {
    // Gusting wind through the pass: pink noise in a wandering band, a faint whistle off the
    // rocks in the strongest gusts, and a low rumble.
    for (let i = 0; i < out.length; i++) out[i] = noise();
    const gust = periodicWobble(rng, L, 4, 1, 5);
    const g2 = periodicWobble(rng, L, 3, 2, 7);
    let b0 = 0, b1 = 0, b2 = 0, br = 0;
    const bp = new Biquad(), wh = new Biquad(), lp = new Biquad().lowpass(sr, 140, 0.7);
    yield* processCircularGen(out, sr * 2, (w, i) => {
      const t = i / sr;
      const g = 0.5 + 0.5 * gust(t);
      if ((i & 31) === 0) {
        bp.bandpass(sr, 280 + 520 * g, 0.55);
        wh.bandpass(sr, 640 + 380 * (0.5 + 0.5 * g2(t)), 16);
      }
      b0 = 0.99765 * b0 + w * 0.099046;
      b1 = 0.963 * b1 + w * 0.2965164;
      b2 = 0.57 * b2 + w * 1.0526913;
      const pink = (b0 + b1 + b2 + w * 0.1848) * 0.2;
      br = br * 0.996 + w * 0.06;
      return bp.process(pink) * (0.2 + 0.8 * Math.pow(g, 1.5)) * 2.2 + wh.process(w) * 0.16 * g * g * g + lp.process(br) * (0.5 + 0.5 * g) * 0.55;
    });
  },
};

LOOPS.sea = {
  kind: 'ambience', sr: 22050, dur: 24, loud: 0.2,
  *gen(out, sr, L, rng, noise) {
    const n = out.length;
    // The open water: a low, slowly heaving surge.
    const heave = periodicWobble(rng, L, 3, 3, 5);
    const lp = new Biquad().lowpass(sr, 380, 0.7);
    let br = 0;
    for (let i = 0; i < n; i++) out[i] = noise();
    processCircular(out, sr * 2, (w, i) => {
      br = br * 0.995 + w * 0.08;
      return lp.process(br) * (0.65 + 0.35 * heave(i / sr)) * 0.55;
    });
    yield;
    // Waves breaking on the rocks below the pass, then dragging the shingle back.
    const waves = 4;
    for (let k = 0; k < waves; k++) {
      const t0 = (k + (rng.next() - 0.5) * 0.35) * L / waves;
      const big = 0.7 + rng.next() * 0.5;
      const len = Math.round(6 * sr);
      const ev = new Float32Array(len);
      const lpf = new Biquad(), crash = new Biquad().bandpass(sr, 1100, 0.6), hp = new Biquad().highpass(sr, 1600, 0.7);
      const tc = 0.9 + rng.next() * 0.3;
      for (let i = 0; i < len; i++) {
        const t = i / sr;
        if ((i & 31) === 0) lpf.lowpass(sr, 280 + 2400 * smooth01(t / tc) * Math.exp(-Math.max(0, t - tc) / 1.6), 0.7);
        const x = noise();
        const roar = lpf.process(x) * (t < tc ? Math.pow(t / tc, 2) : Math.exp(-(t - tc) / 1.3));
        const cr = crash.process(x) * adEnv(t - tc, 0.04, 0.28);
        const foam = hp.process(x) * adEnv(t - tc - 0.1, 0.25, 1.5);
        ev[i] = big * (roar * 1.1 + cr * 0.9 + foam * 0.45);
      }
      // Shingle: stones rattling in the backwash.
      for (let c = 0; c < 260; c++) {
        const tt = tc + 0.6 + Math.pow(rng.next(), 0.8) * 3.6;
        const s = Math.round(tt * sr);
        const f = 1800 + rng.next() * 4200;
        const bq = new Biquad().bandpass(sr, f, 3);
        const a = big * 0.18 * (0.3 + rng.next()) * Math.exp(-Math.abs(tt - tc - 1.8) / 1.1);
        for (let i = 0; i < 0.006 * sr && s + i < len; i++) ev[s + i] += a * bq.process(noise()) * Math.exp(-i / (0.0012 * sr)) * 4;
      }
      wrapAdd(out, ev, Math.round(t0 * sr));
      yield;
    }
  },
};

/**
 * A crowd bed: formant babble, separate voices (shouts or talk), laughs, cups or bronze
 * knocking, whispers and a drone, then distance. One recipe for the host far down the pass
 * ('din'), the suitors at table ('murmur') and the dead at the trench ('shades').
 *   babble: gain of the formant babble (0: none); f1/f1w/q1, f2/f2w/q2, f3/g3: its bands; syl: [kMin,
 *     kMax] syllable cycles per loop and sylDepth; rumble: the crowd's low body.
 *   voices: { count, f0: [lo, hi], dur: [lo, hi], gain, vowels, ... addVoice options }.
 *   laughs: { count, gain }. knocks: { count, f: [lo, hi], t60: [lo, hi], gain }.
 *   whispers: { count, gain }. drone: { f, gain }. lp: low-pass on the voices; space: space() opts.
 */
export function makeCrowd({ sr = 16000, dur = 16, loud = 0.2, babble = 2.2, f1 = 600, f1w = 160, q1 = 2.2, f2 = 1350, f2w = 350, q2 = 2.6,
  f3 = 2400, g3 = 0.25, syl = [30, 70], sylDepth = 0.15, rumble = 0.7, voices = null, laughs = null, knocks = null, whispers = null,
  drone = null, lp = 1800, space: sp = null }) {
  return {
    kind: 'ambience', sr, dur, loud,
    *gen(out, sr, L, rng, noise) {
      const n = out.length;
      for (let i = 0; i < n; i++) out[i] = noise();
      const w1 = periodicWobble(rng, L, 3, 3, 9), w2 = periodicWobble(rng, L, 3, 3, 9), sy = periodicWobble(rng, L, 4, syl[0], syl[1]);
      if (babble > 0) {
        const pink = { b0: 0, b1: 0, b2: 0 };
        const r1 = new Biquad(), r2 = new Biquad(), r3 = new Biquad().bandpass(sr, f3, 2), lpR = new Biquad().lowpass(sr, 160, 0.7);
        let br = 0;
        yield* processCircularGen(out, sr * 2, (w, i) => {
          const t = i / sr;
          if ((i & 31) === 0) {
            r1.bandpass(sr, f1 + f1w * w1(t), q1);
            r2.bandpass(sr, f2 + f2w * w2(t), q2);
          }
          pink.b0 = 0.99765 * pink.b0 + w * 0.099046;
          pink.b1 = 0.963 * pink.b1 + w * 0.2965164;
          pink.b2 = 0.57 * pink.b2 + w * 1.0526913;
          const p = (pink.b0 + pink.b1 + pink.b2 + w * 0.1848) * 0.2;
          br = br * 0.995 + w * 0.07;
          const b = (r1.process(p) * 1.4 + r2.process(p) * 0.8 + r3.process(p) * g3) * (1 - sylDepth + sylDepth * sy(t));
          return b * babble + lpR.process(br) * rumble;
        });
      } else {
        out.fill(0);
      }
      const tmp = new Float32Array(n);
      const fm = [0, 0, 0, 0];
      if (voices) {
        // Separate voices: shouts carried on the wind, or the talk at the next table.
        const vs = voices.vowels || ['a', 'o', 'e', 'ae', 'uh'];
        for (let s = 0; s < voices.count; s++) {
          const d = voices.dur[0] + rng.next() * (voices.dur[1] - voices.dur[0]);
          const f = voices.f0[0] + rng.next() * (voices.f0[1] - voices.f0[0]);
          const path = [0, rng.pick(vs), d * 0.6, rng.pick(vs)];
          const ev = new Float32Array(Math.ceil(d * sr) + 8);
          const rise = voices.rise == null ? 0.12 : voices.rise;
          addVoice(ev, sr, 0, {
            dur: d, seed: 900 + s, breath: voices.breath ?? 0.3, jitter: 0.05, shimmer: 0.15, rough: voices.rough ?? 0.4, oq: voices.oq ?? 0.45,
            tilt: voices.tilt ?? 2500, presence: voices.presence ?? 4, air: voices.air ?? 0.3,
            f0: (t) => f * (1 + rise * Math.sin(Math.PI * t / d)),
            amp: (t) => Math.sin(Math.PI * Math.min(1, t / d)),
            vowel: (t) => vowelAt(path, t, fm),
          });
          wrapAdd(tmp, ev, Math.round(rng.next() * n), (0.4 + rng.next() * 0.6) * voices.gain);
        }
        yield;
      }
      if (laughs) {
        // Laughter: a falling run of breathy "ha"s.
        for (let s = 0; s < laughs.count; s++) {
          const d = 0.7 + rng.next() * 0.7;
          const rate = 4.5 + rng.next() * 1.5;
          const f = 170 + rng.next() * 110;
          const v = rng.pick(['a', 'ae', 'uh']);
          const ev = new Float32Array(Math.ceil(d * sr) + 8);
          addVoice(ev, sr, 0, {
            dur: d, seed: 700 + s, breath: 0.6, jitter: 0.06, shimmer: 0.2, rough: 0.3, oq: 0.5, tilt: 2800, presence: 5, air: 0.5,
            f0: (t) => f * (1.15 - 0.3 * t / d),
            amp: (t) => Math.pow(Math.max(0, Math.sin(Math.PI * rate * t)), 2) * Math.min(1, (d - t) / 0.2),
            vowel: () => VOWELS[v],
          });
          wrapAdd(tmp, ev, Math.round(rng.next() * n), laughs.gain * (0.5 + rng.next() * 0.5));
        }
        yield;
      }
      if (knocks) {
        // Bronze and iron knocking together in the host, or cups set down on the tables.
        for (let c = 0; c < knocks.count; c++) {
          const ev = new Float32Array(Math.round(0.25 * sr));
          const f = knocks.f[0] + rng.next() * (knocks.f[1] - knocks.f[0]);
          addModes(ev, sr, 0, [{ f, amp: 1, t60: knocks.t60[0] + rng.next() * (knocks.t60[1] - knocks.t60[0]), phase: 0 }, { f: f * (1.5 + rng.next()), amp: 0.5, t60: 0.05, phase: 0 }], { attack: 0.0005 });
          wrapAdd(tmp, ev, Math.round(rng.next() * n), knocks.gain * (0.2 + rng.next()));
        }
        yield;
      }
      if (whispers) {
        // The dead: unvoiced breath through a mouth that shapes no words, rising and falling.
        const rs = [new Reson(), new Reson()], hp = new Biquad();
        const names = ['a', 'o', 'u', 'e', 'i', 'uh'];
        for (let s = 0; s < whispers.count; s++) {
          const d = 0.6 + rng.next() * 1.4;
          const A = VOWELS[rng.pick(names)], B = VOWELS[rng.pick(names)];
          const rate = 2.5 + rng.next() * 3;
          const ev = new Float32Array(Math.ceil(d * sr));
          hp.highpass(sr, 500, 0.7);
          rs[0].y1 = rs[0].y2 = rs[1].y1 = rs[1].y2 = 0;
          for (let i = 0; i < ev.length; i++) {
            const t = i / sr;
            if ((i & 31) === 0) {
              const u = smooth01(t / d);
              rs[0].set(sr, A[0] + (B[0] - A[0]) * u, 160);
              rs[1].set(sr, A[1] + (B[1] - A[1]) * u, 200);
            }
            const x = hp.process(noise());
            const env = Math.sin(Math.PI * t / d) * (0.4 + 0.6 * Math.pow(Math.abs(Math.sin(Math.PI * rate * t)), 1.5));
            ev[i] = (rs[0].process(x) * 0.7 + rs[1].process(x)) * env;
          }
          wrapAdd(tmp, ev, Math.round(rng.next() * n), whispers.gain * (0.4 + rng.next() * 0.6));
        }
        yield;
      }
      const lpS = new Biquad().lowpass(sr, lp, 0.7);
      processCircular(tmp, sr, (x) => lpS.process(x));
      for (let i = 0; i < n; i++) out[i] += tmp[i];
      if (drone) {
        // A drone under the ground, too low to place: it swells and ebbs.
        const f = loopFreq(drone.f, L);
        const sw = periodicWobble(rng, L, 3, 1, 4);
        for (let i = 0; i < n; i++) {
          const t = i / sr;
          const a = drone.gain * (0.65 + 0.35 * sw(t));
          out[i] += a * (Math.sin(TAU * f * t) + 0.45 * Math.sin(TAU * 2 * f * t + 0.7) + 0.18 * Math.sin(TAU * 3 * f * t + 1.9));
        }
      }
      if (sp) yield* space(out, sr, sp);
    },
  };
}

// Tens of thousands of men a few hundred metres away: babble, feet, shouts, metal; a soft top
// and a wash of reverb from the valley walls.
LOOPS.din = makeCrowd({
  voices: { count: 14, f0: [140, 270], dur: [0.35, 0.95], gain: 0.035 },
  knocks: { count: 90, f: [900, 3500], t60: [0.06, 0.18], gain: 0.04 },
  space: { room: 0.85, damp: 0.5, wet: 0.45, lp: 2400, warm: 3 },
});

// The suitors at their tables: nearer and brighter, faster syllables, talk at the next table,
// laughter and cups set down. LOW renders the talk alone (no laughs, no cups) and fewer voices.
const MURMUR = {
  dur: 12, loud: 0.18, babble: 1.6, f1: 650, f1w: 200, q1: 1.6, f2: 1600, f2w: 420, q2: 2, f3: 2800, g3: 0.4, syl: [48, 84], sylDepth: 0.35, rumble: 0.35,
  lp: 5000, space: { room: 0.7, damp: 0.45, wet: 0.22, lp: 6500, warm: 2 },
};
LOOPS.murmur = makeCrowd({
  ...MURMUR,
  voices: { count: 40, f0: [100, 210], dur: [0.3, 0.9], gain: 0.03, rough: 0.2, tilt: 2800, presence: 6, air: 0.5, breath: 0.2, oq: 0.55, rise: 0.08 },
  laughs: { count: 6, gain: 0.05 },
  knocks: { count: 26, f: [1900, 4800], t60: [0.05, 0.16], gain: 0.03 },
});
LOOPS.murmurLow = makeCrowd({
  ...MURMUR,
  voices: { count: 16, f0: [100, 210], dur: [0.3, 0.9], gain: 0.03, rough: 0.2, tilt: 2800, presence: 6, air: 0.5, breath: 0.2, oq: 0.55, rise: 0.08 },
});

// The shades at the trench: whispers without words over a 40 Hz drone, far and wet.
LOOPS.shades = makeCrowd({
  dur: 16, loud: 0.16, babble: 0, rumble: 0, lp: 3200,
  whispers: { count: 34, gain: 0.5 },
  drone: { f: 40, gain: 0.22 },
  space: { room: 0.92, damp: 0.5, wet: 0.6, lp: 3800, warm: 4 },
});

LOOPS.cicadas = {
  kind: 'ambience', sr: 22050, dur: 12, loud: 0.16,
  *gen(out, sr, L, rng, noise) {
    const n = out.length;
    // Cicadas in the scrub of the cliff: each sings phrases of tymbal pulses on a narrow band.
    for (let c = 0; c < 8; c++) {
      const fc = 4200 + rng.next() * 2600;
      const rate = 90 + rng.next() * 90;
      const near = 0.25 + rng.next() * 0.75;
      const echeme = rng.chance(0.5) ? 5 + rng.next() * 4 : 0;
      const phrase = 2 + rng.next() * 4;
      const start = rng.next() * L;
      const len = Math.round((phrase + 1.2) * sr);
      const ev = new Float32Array(len);
      const bp = new Biquad().bandpass(sr, fc, 3 + rng.next() * 3);
      const bp2 = new Biquad().bandpass(sr, fc * 1.9, 4);
      let ph = 0;
      for (let i = 0; i < len; i++) {
        const t = i / sr;
        ph += rate / sr;
        ph -= Math.floor(ph);
        const pulse = Math.exp(-ph * 7);
        const gate = echeme ? 0.5 + 0.5 * Math.tanh(4 * Math.sin(TAU * echeme * t)) : 1;
        const env = smooth01(t / 0.7) * smooth01((phrase + 1.2 - t) / 0.5);
        const x = noise() * pulse;
        ev[i] = (bp.process(x) + 0.3 * bp2.process(x)) * gate * env * near * 3;
      }
      wrapAdd(out, ev, Math.round(start * sr));
      yield;
    }
    // The chorus of the whole hillside behind them.
    const bp = new Biquad().bandpass(sr, 5200, 1.4);
    const sw = periodicWobble(rng, L, 2, 1, 3);
    const am = loopFreq(118, L);
    const bed = new Float32Array(n);
    for (let i = 0; i < n; i++) bed[i] = noise();
    processCircular(bed, sr, (x, i) => {
      const t = i / sr;
      return bp.process(x) * (0.55 + 0.45 * Math.sin(TAU * am * t)) * (0.6 + 0.4 * sw(t)) * 0.5;
    });
    for (let i = 0; i < n; i++) out[i] += bed[i];
  },
};

// The beds below render only when a place asks for them (audio.js AMBIENCE), never at boot.

LOOPS.cave = {
  kind: 'ambience', sr: 16000, dur: 12, loud: 0.13,
  *gen(out, sr, L, rng, noise) {
    const n = out.length;
    // The cave's room tone: still air in a closed rock room, a low pressure that never settles,
    // the hollow "shell" ring of its resonances (what a phone speaker actually carries), and far
    // drips from the back of the cave lost in their own reverb.
    const sw = periodicWobble(rng, L, 3, 1, 4), sw2 = periodicWobble(rng, L, 3, 1, 5);
    const lp = new Biquad().lowpass(sr, 180, 0.7);
    const modes = [[190, 7, 1], [330, 9, 0.8], [540, 10, 0.55], [870, 12, 0.3]].map(([f, q, a]) => [new Biquad().bandpass(sr, f, q), a]);
    let br = 0;
    for (let i = 0; i < n; i++) out[i] = noise();
    processCircular(out, sr * 2, (w, i) => {
      br = br * 0.996 + w * 0.06;
      const t = i / sr;
      let h = 0;
      for (const [bq, a] of modes) h += bq.process(w) * a;
      return lp.process(br) * (0.75 + 0.25 * sw(t)) * 0.45 + h * 1.4 * (0.7 + 0.3 * sw2(t));
    });
    yield;
    const far = new Float32Array(n);
    for (let c = 0; c < 9; c++) {
      const ev = new Float32Array(Math.round(0.08 * sr));
      const f = 900 + rng.next() * 900;
      addModes(ev, sr, 0, [{ f, amp: 1, t60: 0.05, phase: 0 }], { attack: 0.0004 });
      wrapAdd(far, ev, Math.round(rng.next() * n), 0.05 * (0.4 + rng.next()));
    }
    const lpF = new Biquad().lowpass(sr, 2500, 0.7);
    processCircular(far, sr, (x) => lpF.process(x));
    yield* space(far, sr, { room: 0.9, damp: 0.55, wet: 1.2, lp: 2200, warm: 4 });
    for (let i = 0; i < n; i++) out[i] += far[i];
  },
};

LOOPS.swell = {
  kind: 'ambience', sr: 16000, dur: 16, loud: 0.19,
  *gen(out, sr, L, rng, noise) {
    const n = out.length;
    // The open sea far from any shore: no breakers, only the heave, chop slapping on chop, and
    // the hiss of whitecaps far off.
    const heave = periodicWobble(rng, L, 3, 2, 5), chop = periodicWobble(rng, L, 5, 9, 30), hissW = periodicWobble(rng, L, 3, 2, 6);
    const lp = new Biquad().lowpass(sr, 320, 0.7), bp = new Biquad(), hp = new Biquad().highpass(sr, 2400, 0.7);
    let br = 0;
    for (let i = 0; i < n; i++) out[i] = noise();
    yield* processCircularGen(out, sr * 2, (w, i) => {
      const t = i / sr;
      if ((i & 31) === 0) bp.bandpass(sr, 520 + 260 * heave(t), 1.1);
      br = br * 0.995 + w * 0.08;
      const h = 0.5 + 0.5 * heave(t), c = Math.max(0, chop(t));
      return lp.process(br) * (0.55 + 0.45 * h) * 0.6 + bp.process(w) * c * c * 0.9 + hp.process(w) * (0.04 + 0.05 * (0.5 + 0.5 * hissW(t)));
    });
  },
};

LOOPS.wash = {
  kind: 'ambience', sr: 16000, dur: 8, loud: 0.16,
  *gen(out, sr, L, rng, noise) {
    // Water running along the hull and gurgling in the oar ports: a band of noise that rises and
    // falls with the boat's way, and small bubbles.
    const sw = periodicWobble(rng, L, 4, 2, 8);
    const bp = new Biquad(), lp = new Biquad().lowpass(sr, 260, 0.7);
    for (let i = 0; i < out.length; i++) out[i] = noise();
    yield* processCircularGen(out, sr, (w, i) => {
      const t = i / sr;
      const g = 0.5 + 0.5 * sw(t);
      if ((i & 31) === 0) bp.bandpass(sr, 900 + 700 * g, 0.8);
      return bp.process(w) * (0.35 + 0.65 * g) + lp.process(w) * 0.5;
    });
    for (let c = 0; c < 40; c++) {
      const ev = new Float32Array(Math.round(0.05 * sr));
      const f = 500 + rng.next() * 1200;
      // A bubble: a sine whose pitch rises as it closes.
      for (let i = 0, ph = 0; i < ev.length; i++) {
        const t = i / sr;
        ph += TAU * f * (1 + 2.5 * t) / sr;
        ev[i] = Math.sin(ph) * adEnv(t, 0.001, 0.012);
      }
      wrapAdd(out, ev, Math.round(rng.next() * out.length), 0.12 * (0.3 + rng.next()));
    }
  },
};

LOOPS.rain = {
  kind: 'ambience', sr: 16000, dur: 8, loud: 0.17,
  *gen(out, sr, L, rng, noise) {
    // Rain on the sea and the deck (Thrinacia's storm): a steady hiss of drops between 900 Hz and
    // 6 kHz surging with the squalls, a low roar of the downpour, and near drops on the planking.
    const sw = periodicWobble(rng, L, 3, 1, 4);
    const hp = new Biquad().highpass(sr, 900, 0.7), lp = new Biquad().lowpass(sr, 6000, 0.7), lo = new Biquad().lowpass(sr, 400, 0.7);
    for (let i = 0; i < out.length; i++) out[i] = noise();
    yield* processCircularGen(out, sr, (w, i) => {
      const g = 0.7 + 0.3 * sw(i / sr);
      return lp.process(hp.process(w)) * g * 0.8 + lo.process(w) * 0.25 * g;
    });
    for (let c = 0; c < 700; c++) {
      const len = Math.round((0.004 + rng.next() * 0.01) * sr);
      const ev = new Float32Array(len);
      const f = 1500 + rng.next() * 3500;
      for (let i = 0, ph = 0; i < len; i++) {
        const t = i / sr;
        ph += TAU * f / sr;
        ev[i] = (Math.sin(ph) * 0.5 + noise() * 0.5) * adEnv(t, 0.0005, 0.003);
      }
      wrapAdd(out, ev, Math.round(rng.next() * out.length), 0.06 * (0.2 + rng.next()));
    }
  },
};

LOOPS.hearth = {
  kind: 'ambience', sr: 22050, dur: 8, loud: 0.14,
  *gen(out, sr, L, rng, noise) {
    const n = out.length;
    // A wood fire on a hearth: the soft roar of the flames, breathing, and small sap pops.
    const sw = periodicWobble(rng, L, 4, 2, 9);
    const lp = new Biquad().lowpass(sr, 340, 0.7), bp = new Biquad().bandpass(sr, 900, 0.7);
    for (let i = 0; i < n; i++) out[i] = noise();
    processCircular(out, sr, (w, i) => {
      const g = 0.6 + 0.4 * sw(i / sr);
      return lp.process(w) * g * 0.7 + bp.process(w) * g * g * 0.22;
    });
    yield;
    for (let c = 0; c < 70; c++) {
      const ev = new Float32Array(Math.round(0.03 * sr));
      addNoiseBurst(ev, sr, 0, noise, { attack: 0.0002, tau: 0.002 + rng.next() * 0.004, amp: 1, filter: new Biquad().bandpass(sr, 1500 + rng.next() * 3500, 1.5) });
      wrapAdd(out, ev, Math.round(rng.next() * n), 0.25 * Math.pow(rng.next(), 2));
    }
  },
};

/**
 * The Sirens' song: three women's voices in close harmony without words, through a slow chain
 * of chords; each chord a breath-long phrase that swells and fades, so the loop has no seam.
 */
function sirensLoop(sr, nVoices) {
  const CHORDS = [['D4', 'F4', 'A4'], ['E4', 'G4', 'C5'], ['C4', 'F4', 'A4'], ['D4', 'G4', 'Bb4']];
  const PH = 5.5; // s per chord
  return {
    kind: 'ambience', sr, dur: CHORDS.length * PH, loud: 0.15,
    *gen(out, sr, L, rng) {
      const fm = [0, 0, 0, 0];
      const paths = [[0, 'a', 2.5, 'o', 5, 'a'], [0, 'o', 3, 'u', 5.5, 'o'], [0, 'e', 2, 'a', 5, 'o']];
      for (let c = 0; c < CHORDS.length; c++) {
        for (let v = 0; v < nVoices; v++) {
          const note = CHORDS[c][v === 1 && nVoices === 2 ? 2 : v];
          const d = PH + 1.2;
          const f = noteFreq(note) * (1 + (rng.next() - 0.5) * 0.004);
          const vr = 5 + rng.next() * 0.8, vp = rng.next() * TAU;
          const path = paths[(v + c) % paths.length];
          const ev = new Float32Array(Math.ceil(d * sr) + 8);
          addVoice(ev, sr, 0, {
            dur: d, seed: 4000 + c * 7 + v, breath: 0.18, jitter: 0.008, shimmer: 0.04, rough: 0, oq: 0.7, tilt: 3200, presence: 4, air: 0.6,
            bw: [80, 100, 140, 200],
            // A scoop up into each note, then a slow vibrato that opens as the phrase swells.
            f0: (t) => f * (1 - 0.03 * Math.exp(-t / 0.12)) * (1 + 0.006 * Math.sin(TAU * vr * t + vp) * smooth01((t - 0.6) / 1.5)),
            amp: (t) => smooth01(t / 1.1) * smooth01((d - t) / 1.2) * (0.85 + 0.15 * Math.sin(Math.PI * t / d)),
            // Women's formants: the men's vowels raised by about 17%.
            vowel: (t) => {
              const o = vowelAt(path, t, fm);
              for (let k = 0; k < 4; k++) o[k] *= 1.17;
              return o;
            },
          });
          wrapAdd(out, ev, Math.round((c * PH - 0.6) * sr), 0.5);
          yield;
        }
      }
      yield* space(out, sr, { room: 0.88, damp: 0.35, wet: 0.45, lp: 7000, warm: 4 });
    },
  };
}
LOOPS.sirens = sirensLoop(22050, 3);
// LOW: two voices at 16 kHz (half the memory and under half the render).
LOOPS.sirensLow = sirensLoop(16000, 2);

/** Loop names by kind. */
export const MUSIC_NAMES = ['title', 'battle', 'lastStand'];
export const AMBIENCE_LAYERS = ['wind', 'sea', 'din', 'cicadas', 'swell', 'wash', 'cave', 'murmur', 'hearth', 'shades', 'rain'];
/** Beds that render at boot (behind the title screen); every other bed renders when a place wants it. */
export const BOOT_BEDS = ['wind', 'sea', 'cicadas', 'din'];


/**
 * Rooms for the convolution reverb (audio.setRoom). seconds: the tail's length (60 dB); predelay:
 * when the diffuse tail starts; refl: early reflections [t (s), left, right]; hfStart/hfTau/
 * hfFloor: the tail's top falls from hfStart toward hfFloor with that time constant (a dark room
 * loses its highs fast); density: below 1 the tail is grainy (sparse echoes in a vast space).
 */
const PASS_REFL = [[0.011, 0.5, 0.25], [0.019, 0.42, 0.2], [0.031, 0.3, 0.12], [0.047, 0.22, 0.18], [0.063, 0.15, 0.1]];
export const ROOMS = {
  // The open pass between cliff and sea (the boot room): reflections off the cliff on the left.
  pass: { seconds: 1.3, predelay: 0.008, refl: PASS_REFL, hfStart: 9000, hfTau: 0.35, hfFloor: 900, density: 1 },
  // The Cyclops' cave: long, dark, many close reflections off the rock.
  cave: { seconds: 2.4, predelay: 0.01, hfStart: 4500, hfTau: 0.22, hfFloor: 380, density: 1,
    refl: [[0.009, 0.55, 0.45], [0.016, 0.42, 0.5], [0.024, 0.4, 0.34], [0.037, 0.3, 0.33], [0.052, 0.26, 0.2], [0.071, 0.18, 0.2]] },
  // A timbered hall: a first reflection off the floor and tables at ~18 ms, a warm, woody tail.
  hall: { seconds: 1.3, predelay: 0.006, hfStart: 6500, hfTau: 0.3, hfFloor: 1300, density: 1,
    refl: [[0.018, 0.6, 0.55], [0.025, 0.28, 0.34], [0.038, 0.26, 0.22], [0.054, 0.18, 0.2]] },
  // The open sea: nothing to reflect but the deck and the water; nearly dry.
  sea: { seconds: 0.45, predelay: 0.003, hfStart: 9000, hfTau: 0.15, hfFloor: 2500, density: 1, refl: [[0.005, 0.18, 0.15]] },
  // The edge of the world: a vast, sparse space, late to answer.
  underworld: { seconds: 3.2, predelay: 0.06, hfStart: 5000, hfTau: 0.7, hfFloor: 600, density: 0.35,
    refl: [[0.072, 0.3, 0.22], [0.097, 0.2, 0.28], [0.134, 0.16, 0.13]] },
};
/** The longest IR each quality renders (s): a convolver's cost grows with its IR. */
export const ROOM_CAP = { low: 0.8, medium: 1.6, high: Infinity };

/** The renderImpulse options for room `name` at `quality` (unknown rooms: the pass). */
export function roomImpulse(name, quality) {
  const r = ROOMS[name] || ROOMS.pass;
  const cap = ROOM_CAP[quality] || ROOM_CAP.medium;
  return { ...r, seconds: Math.min(r.seconds, cap) };
}

/**
 * A stereo impulse response for the convolution reverb: a pre-delay, a few early reflections,
 * then a decaying diffuse tail whose highs die away faster than its lows. Energy-normalized per
 * channel. `opts` is a number of seconds (the pass) or { seconds, predelay, refl, hfStart, hfTau,
 * hfFloor, density } (see ROOMS); missing fields are the pass's.
 */
export function renderImpulse(sr, opts = 1.3, seed = 5) {
  const o = typeof opts === 'number' ? { ...ROOMS.pass, seconds: opts } : { ...ROOMS.pass, ...opts };
  const { seconds, predelay, refl, hfStart, hfTau, hfFloor, density } = o;
  const n = Math.max(1, Math.round(seconds * sr));
  const chans = [new Float32Array(n), new Float32Array(n)];
  const rng = createRng(seed);
  for (let c = 0; c < 2; c++) {
    const out = chans[c];
    const noise = createNoise(seed * 17 + c * 101);
    const sparse = density < 1 ? createRng(seed * 31 + c) : null;
    const boost = sparse ? 1 / Math.sqrt(density) : 1;
    const lp = new OnePole(sr, hfStart);
    for (let i = 0; i < n; i++) {
      const t = i / sr;
      if ((i & 63) === 0) lp.set(sr, hfStart * Math.exp(-t / hfTau) + hfFloor);
      const env = smooth01((t - predelay) / 0.025) * Math.exp(-6.9 * t / seconds);
      let x = noise();
      if (sparse) x = sparse.next() < density ? x * boost : 0;
      out[i] = lp.process(x) * env;
    }
    for (const [t, l, r] of refl) {
      const j = Math.round((t + rng.next() * 0.002) * sr);
      if (j < n) out[j] += (c === 0 ? l : r) * (rng.next() < 0.5 ? -1 : 1);
    }
    let e = 0;
    for (let i = 0; i < n; i++) e += out[i] * out[i];
    const g = 1 / Math.sqrt(e || 1);
    for (let i = 0; i < n; i++) out[i] *= g;
  }
  return chans;
}
