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
