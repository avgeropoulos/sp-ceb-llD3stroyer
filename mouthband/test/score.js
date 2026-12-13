// Scores the listening engine on many human-like takes: node mouthband/test/score.js
const ME = require('../engine.js');
const F = require('./fake-voice.js');
const SR = F.SR, bpm = 100, step = 60 / bpm / 4;
const pats = ['k.h.s.h.k.k.s.h.', 'k.hhp.hhk.hhp.hh', 'k..k s..h k.k.s.h.'.replace(/ /g, ''), 'khshkhshkkshkhsh', 'k.p.k.p.hhk.p.hh'];
const type = { k: 'kick', s: 'snare', p: 'snare', h: 'hat' };
function drums(opts, calibFor) {
  let tp = 0, fp = 0, fn = 0, right = 0, N = 0;
  const conf = {};
  for (let r = 0; r < 12; r++) {
    F.reseed(100 + r); const pat = pats[r % pats.length].padEnd(16, '.').slice(0, 16);
    const x = F.beatboxReal(pat, bpm, 2, Object.assign({}, opts, { f0: (opts.f0 || 110) + r * 12 }));
    const got = ME.transcribeDrums(x, SR, calibFor ? calibFor(r) : null);
    const want = []; for (let b = 0; b < 2; b++) for (let i = 0; i < 16; i++) if (pat[i] !== '.') want.push({ t: (b * 16 + i) * step, type: type[pat[i]] });
    const used = new Set();
    for (const w of want) {
      N++;
      const g = got.findIndex((h, k) => !used.has(k) && Math.abs(h.t - w.t) < 0.06);
      if (g < 0) { fn++; continue; }
      used.add(g); tp++;
      if (got[g].type === w.type) right++; else conf[w.type + '→' + got[g].type] = (conf[w.type + '→' + got[g].type] || 0) + 1;
    }
    fp += got.length - used.size;
  }
  return { found: (tp / N * 100).toFixed(0) + '%', extra: fp, rightType: (right / N * 100).toFixed(0) + '%', mixups: conf };
}
function notes() {
  let ok = 0, N = 0, extra = 0, missed = 0;
  const lines = [[[57, 0, 2], [57, 2, 2], [60, 4, 4], [62, 8, 2], [64, 10, 2], [62, 12, 4], [57, 16, 6], [55, 24, 4], [52, 28, 4]],
    [[48, 0, 4], [52, 4, 4], [55, 8, 4], [60, 12, 4], [59, 16, 2], [57, 18, 2], [55, 20, 4], [53, 24, 8]],
    [[64, 0, 3], [64, 3, 3], [62, 6, 2], [60, 8, 8], [67, 16, 2], [65, 18, 2], [64, 20, 4], [60, 24, 8]]];
  for (let r = 0; r < 9; r++) {
    F.reseed(300 + r); const line = lines[r % 3].map(([m, s, l]) => [m - (r > 5 ? 12 : 0), s, l]);
    const got = ME.transcribeNotes(F.humReal(line, bpm), SR);
    const used = new Set();
    for (const [m, s] of line) {
      N++;
      const g = got.findIndex((n, k) => !used.has(k) && Math.abs(n.t - s * step) < 0.09);
      if (g < 0) { missed++; continue; }
      used.add(g); if (Math.round(n2(got[g].midi)) === m) ok++;
    }
    extra += got.length - used.size;
  }
  function n2(v) { return v; }
  return { rightNote: (ok / N * 100).toFixed(0) + '%', missed, extra };
}
const teach = (r, o) => { // examples of each sound, as "Teach my sounds" collects them
  const s = { kick: [], snare: [], hat: [] };
  for (const [c, k] of [['k', 'kick'], ['s', 'snare'], ['p', 'snare'], ['h', 'hat']]) {
    F.reseed(900 + r); const x = F.beatboxReal(c + '...', bpm, 1, Object.assign({ f0: 110 + r * 12 }, o));
    for (const o of ME.detectOnsets(x, SR)) s[k].push(ME.featVec(ME.drumFeatures(x, SR, o.t)));
  }
  return { v: 2, samples: s };
};
const res = {
  quiet: drums({}), phone: drums({ noise: 0.012, phone: true, db: 14 }),
  taught: drums({ noise: 0.012, phone: true, db: 14 }, teach), muffled: drums({ muffled: true, noise: 0.006 }), muffledTaught: drums({ muffled: true, noise: 0.006 }, r => teach(r, { muffled: true })), deep: drums({ f0: 85 }), hum: notes(),
};
for (const [k, v] of Object.entries(res)) console.log(k.padEnd(7), JSON.stringify(v));
// The bar the engine must keep clearing (CI fails below it).
const pct = v => parseInt(v, 10);
for (const k of ['quiet', 'phone', 'taught']) {
  if (pct(res[k].found) < 95 || pct(res[k].rightType) < 93 || res[k].extra > 3) { console.error('drum accuracy dropped: ' + k); process.exit(1); }
}
if (pct(res.hum.rightNote) < 95 || res.hum.extra > 4) { console.error('humming accuracy dropped'); process.exit(1); }
console.log('accuracy ok');
