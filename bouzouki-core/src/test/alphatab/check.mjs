// Parses an alphaTex file with alphaTab and prints, as JSON, each bar's length (in whole notes), every struck note
// (string, fret, hammer/pull, slide, tremolo, pick stroke: 0 none, 1 up, 2 down), the metre, key signature, staves,
// chord symbols ([bar, name]) and how many beats are triplets'.
import * as alphaTab from '@coderline/alphatab';
import fs from 'node:fs';
const imp = new alphaTab.importer.AlphaTexImporter();
imp.initFromString(fs.readFileSync(process.argv[2], 'utf8'), new alphaTab.Settings());
const score = imp.readScore();
const st = score.tracks[0].staves[0];
// A triplet's beat (tuplet 3:2) lasts two thirds of its written length.
const len = be => (1 / be.duration) * (be.dots === 1 ? 1.5 : 1) * (be.hasTuplet ? be.tupletDenominator / be.tupletNumerator : 1);
const bars = st.bars.map(b => b.voices[0].beats.reduce((s, be) => s + len(be), 0));
const triplets = st.bars.reduce((s, b) => s + b.voices[0].beats.filter(be => be.hasTuplet).length, 0);
const notes = [];
// A tied note's hammer-on or slide (its chain's last piece leads on) counts for the note struck at its start.
for (const b of st.bars) for (const be of b.voices[0].beats) for (const n of be.notes) {
  if (!n.isTieDestination) notes.push([n.string, n.fret, n.isHammerPullOrigin ? 1 : 0, n.slideOutType, be.tremoloSpeed ? 1 : 0, be.pickStroke]);
  else if (notes.length) { const last = notes[notes.length - 1]; if (n.isHammerPullOrigin) last[2] = 1; if (n.slideOutType) last[3] = n.slideOutType; }
}
const chords = [];
for (const b of st.bars) for (const be of b.voices[0].beats) if (be.chordId) chords.push([b.index, be.chord.name]);
const mb = score.masterBars[0];
console.log(JSON.stringify({ tuning: st.tuning, tempo: score.tempo, bars, notes, ts: [mb.timeSignatureNumerator, mb.timeSignatureDenominator],
  ks: mb.keySignature, std: st.showStandardNotation ? 1 : 0, tab: st.showTablature ? 1 : 0, chords, triplets }));
