// Checks the listening engine on made-up beatbox and humming: node mouthband/test/engine.test.js
const assert = require('assert');
const ME = require('../engine.js');
const { SR, beatbox, hum } = require('./fake-voice.js');

const bpm = 100, step = 60 / bpm / 4, pat = 'k.h.s.h.k.k.s.hh';
const hits = ME.transcribeDrums(beatbox(pat, bpm, 2), SR).map(h => Math.round(h.t / step) + h.type[0]);
const want = [];
for (let b = 0; b < 2; b++) for (let i = 0; i < 16; i++) if (pat[i] !== '.') want.push(b * 16 + i + pat[i]);
assert.deepStrictEqual(hits, want);
console.log('drums ok:', hits.join(' '));

const line = [[57, 0, 2], [57, 2, 2], [60, 4, 4], [62, 8, 2], [64, 10, 2], [62, 12, 4], [57, 16, 6], [55, 24, 4], [52, 28, 4]];
const notes = ME.transcribeNotes(hum(line, bpm), SR);
assert.deepStrictEqual(notes.map(n => [Math.round(n.midi), Math.round(n.t / step)]), line.map(([m, s]) => [m, s]));
assert.deepStrictEqual(ME.detectKey(notes), { root: 9, minor: true });
assert.strictEqual(ME.autoOctave(notes, 40), -1);
console.log('notes ok:', notes.map(n => Math.round(n.midi)).join(' '));

// Quiet, uneven hits over a noisy room still come through.
{
  const x = beatbox(pat, bpm, 2);
  for (let i = 0; i < x.length; i++) x[i] = x[i] * (0.5 + 0.3 * Math.sin(i / SR * 3)) + (Math.random() * 2 - 1) * 0.006;
  const got = ME.transcribeDrums(x, SR).map(h => Math.round(h.t / step) + h.type[0]);
  const hit = want.filter(w => got.includes(w)).length;
  assert(hit >= want.length - 1 && got.length <= want.length + 1, 'noisy drums: ' + got.join(' '));
  console.log('noisy drums ok:', hit + '/' + want.length);
}

// "Teach my sounds" (k-NN) learns someone whose kick is unusually bright.
{
  const take = c => { const x = beatbox(c + '...', 100, 1); return ME.detectOnsets(x, SR).map(o => ME.featVec(ME.drumFeatures(x, SR, o.t))); };
  const samples = { kick: [], snare: [], hat: [] };
  for (let r = 0; r < 4; r++) { samples.kick.push(...take('s')); samples.snare.push(...take('h')); samples.hat.push(...take('k')); }
  const calib = { v: 2, samples }; // deliberately swapped: their "kick" sounds like our snare, etc.
  const got = ME.transcribeDrums(beatbox(pat, bpm, 1), SR, calib).map(h => h.type[0]).join('');
  const map = { k: 'h', s: 'k', h: 's' };
  assert.strictEqual(got, pat.replace(/\./g, '').split('').map(c => map[c]).join(''));
  console.log('teach ok:', got);
}

// An octave glitch in the middle of a note gets pulled back.
{
  const frames = [];
  for (let i = 0; i < 60; i++) frames.push({ t: i * 0.01, f0: i >= 25 && i < 28 ? 440 : 220, conf: 0.9, rms: 0.1 });
  const n = ME.segmentNotes(frames);
  assert.strictEqual(n.length, 1); assert.strictEqual(Math.round(n[0].midi), 57);
  console.log('octave fix ok');
}

// A take that sits 50 ms late on the grid is lined back up; a loose one is left alone.
{
  const step = 0.25, on = [0, 1, 2, 3, 4, 6, 8, 9].map(k => k * step + 0.05 * 1.6);
  assert(Math.abs(ME.gridOffset(on, step) - 0.08) < 0.01);
  assert.strictEqual(ME.gridOffset([0, 0.13, 0.31, 0.52, 0.66, 0.9], step), 0);
  console.log('grid offset ok');
}
