/* Mouth Band analysis engine: turns a mono voice recording into drum hits or notes.
   Pure JS, no DOM, so it runs in the browser and in Node tests. */
(function (root) {
  'use strict';
  const ME = {};

  /* ---------- FFT (radix-2, in place) ---------- */
  function fft(re, im) {
    const n = re.length;
    for (let i = 1, j = 0; i < n; i++) {
      let bit = n >> 1;
      for (; j & bit; bit >>= 1) j ^= bit;
      j ^= bit;
      if (i < j) { let t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; }
    }
    for (let len = 2; len <= n; len <<= 1) {
      const ang = -2 * Math.PI / len, wr = Math.cos(ang), wi = Math.sin(ang);
      for (let i = 0; i < n; i += len) {
        let cr = 1, ci = 0;
        for (let k = 0; k < len / 2; k++) {
          const a = i + k, b = a + len / 2;
          const tr = re[b] * cr - im[b] * ci, ti = re[b] * ci + im[b] * cr;
          re[b] = re[a] - tr; im[b] = im[a] - ti; re[a] += tr; im[a] += ti;
          const nr = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = nr;
        }
      }
    }
  }
  ME.fft = fft;

  const hannCache = {};
  function hann(n) {
    if (!hannCache[n]) {
      const w = new Float32Array(n);
      for (let i = 0; i < n; i++) w[i] = 0.5 - 0.5 * Math.cos(2 * Math.PI * i / (n - 1));
      hannCache[n] = w;
    }
    return hannCache[n];
  }

  function magSpectrum(x, start, n) {
    const re = new Float64Array(n), im = new Float64Array(n), w = hann(n);
    for (let i = 0; i < n; i++) { const s = x[start + i]; re[i] = (s === undefined ? 0 : s) * w[i]; }
    fft(re, im);
    const m = new Float64Array(n / 2);
    for (let i = 0; i < n / 2; i++) m[i] = Math.hypot(re[i], im[i]);
    return m;
  }

  /* ---------- simple biquad low-pass + resampler ---------- */
  function lowpass(x, sr, fc) {
    const w0 = 2 * Math.PI * fc / sr, q = Math.SQRT1_2, al = Math.sin(w0) / (2 * q), c = Math.cos(w0);
    const a0 = 1 + al, b0 = (1 - c) / 2 / a0, b1 = (1 - c) / a0, b2 = b0, a1 = -2 * c / a0, a2 = (1 - al) / a0;
    const y = new Float32Array(x.length);
    let x1 = 0, x2 = 0, y1 = 0, y2 = 0;
    for (let i = 0; i < x.length; i++) {
      const v = b0 * x[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
      x2 = x1; x1 = x[i]; y2 = y1; y1 = v; y[i] = v;
    }
    return y;
  }
  ME.resample = function (x, sr, target) {
    if (sr === target) return x;
    let y = lowpass(lowpass(x, sr, target * 0.42), sr, target * 0.42);
    const ratio = sr / target, n = Math.floor(x.length / ratio), out = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      const p = i * ratio, k = Math.floor(p), f = p - k;
      out[i] = y[k] * (1 - f) + (y[k + 1] || 0) * f;
    }
    return out;
  };

  function percentile(a, q) {
    if (!a.length) return 0;
    const s = Array.from(a).sort((p, r) => p - r);
    return s[Math.min(s.length - 1, Math.floor(q * s.length))];
  }

  function rmsFrames(x, hop, win) {
    const n = Math.max(0, Math.floor((x.length - win) / hop) + 1), r = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      let s = 0;
      for (let j = 0; j < win; j++) { const v = x[i * hop + j]; s += v * v; }
      r[i] = Math.sqrt(s / win);
    }
    return r;
  }

  /* ---------- onset detection (spectral flux) ---------- */
  ME.detectOnsets = function (x, sr) {
    const N = 1024, hop = 256;
    const frames = Math.max(0, Math.floor((x.length - N) / hop) + 1);
    const flux = new Float32Array(frames), rms = rmsFrames(x, hop, N);
    const B = N / 2, spec = new Float32Array(frames * B);
    for (let f = 0; f < frames; f++) spec.set(magSpectrum(x, f * hop, N), f * B);
    // Background hiss per frequency (a quiet-ish percentile over the take), so room noise doesn't drown soft hits.
    const nf = new Float32Array(B), every = Math.max(1, Math.floor(frames / 400));
    for (let i = 0; i < B; i++) {
      const col = []; for (let f = 0; f < frames; f += every) col.push(spec[f * B + i]);
      nf[i] = percentile(col, 0.3);
    }
    const band = new Uint8Array(B), bf = new Float32Array(3 * frames);
    for (let i = 0; i < B; i++) { const hz = i * sr / N; band[i] = hz < 300 ? 0 : hz < 3000 ? 1 : 2; }
    let prev = new Float64Array(B); // silence before the take, so a hit right at the start counts
    for (let f = 0; f < frames; f++) {
      const m = new Float64Array(B);
      for (let i = 0; i < B; i++) m[i] = Math.log1p(100 * Math.max(0, spec[f * B + i] - 2 * nf[i]));
      for (let i = 1; i < B; i++) {
        // compare with the loudest neighbouring bin a frame ago, so a sliding pitch isn't a new hit
        const p = Math.max(prev[i - 1], prev[i], i + 1 < B ? prev[i + 1] : 0), d = m[i] - p;
        if (d > 0) bf[band[i] * frames + f] += d;
      }
      prev = m;
    }
    // Each band (low "boom", middle, high "ts") counts equally, so a few low bins aren't outvoted by a hiss.
    // Loudness per band and frame, so a quiet "ts" over a still-ringing "boom" counts as getting louder.
    const be = new Float32Array(3 * frames), bemax = [1e-12, 1e-12, 1e-12];
    for (let f = 0; f < frames; f++) for (let i = 1; i < B; i++) { const v = spec[f * B + i]; be[band[i] * frames + f] += v * v; }
    for (let b = 0; b < 3; b++) for (let f = 0; f < frames; f++) bemax[b] = Math.max(bemax[b], be[b * frames + f]);
    const bandRises = f => {
      for (let b = 0; b < 3; b++) {
        let after = 0, before = Infinity;
        for (let k = f; k <= Math.min(frames - 1, f + 2); k++) after = Math.max(after, be[b * frames + k]);
        for (let k = Math.max(0, f - 3); k < f; k++) before = Math.min(before, be[b * frames + k]);
        if (after > before * 2.5 && after > bemax[b] * 0.03) return true;
      }
      return false;
    };
    const bmax = [0, 0, 0];
    for (let b = 0; b < 3; b++) for (let f = 0; f < frames; f++) bmax[b] = Math.max(bmax[b], bf[b * frames + f]);
    const top = Math.max(1e-9, ...bmax);
    for (let b = 0; b < 3; b++) {
      const mx = Math.max(bmax[b], top * 0.3); // don't blow up a band that only ever holds hiss
      for (let f = 0; f < frames; f++) flux[f] += bf[b * frames + f] / mx;
    }
    let maxRms = 0; for (const v of rms) maxRms = Math.max(maxRms, v);
    // Adaptive gate: well above the room's background hiss, but low enough for soft hits.
    const floor = percentile(rms, 0.2);
    const gate = Math.max(0.003, floor * 3, maxRms * 0.04);
    let maxF = 0; for (const v of flux) maxF = Math.max(maxF, v);
    const out = [], minGap = Math.round(0.075 * sr / hop);
    let last = -1e9;
    for (let f = 0; f < frames - 1; f++) {
      const lo = Math.max(0, f - 12), hi = Math.min(frames - 1, f + 12);
      let sum = 0; for (let k = lo; k <= hi; k++) sum += flux[k];
      const thr = sum / (hi - lo + 1) * 1.4 + maxF * 0.05;
      const peakRms = Math.max(rms[f], rms[f + 1] || 0, rms[f + 2] || 0);
      let before = Infinity; for (let k = Math.max(0, f - 3); k < f; k++) before = Math.min(before, rms[k]);
      const rises = f < 3 || peakRms > before * 1.3 || bandRises(f); // a hit gets louder (at least in its own band); a fading tail doesn't
      if (rises && flux[f] > thr && (f === 0 || flux[f] >= flux[f - 1]) && flux[f] >= flux[f + 1] && peakRms > gate && f - last >= minGap) {
        out.push({ t: refineOnset(x, sr, f * hop + N / 2), strength: flux[f] / maxF, peak: peakRms / maxRms });
        last = f;
      }
    }
    return out;
  };

  // Walk back to where the envelope first rises above 25% of the local peak.
  function refineOnset(x, sr, centre) {
    const a = Math.max(0, centre - Math.round(0.035 * sr)), b = Math.min(x.length, centre + Math.round(0.03 * sr));
    const env = [], blk = Math.max(1, Math.round(sr / 2000));
    let peak = 0;
    for (let i = a; i < b; i += blk) {
      let m = 0; for (let j = i; j < Math.min(b, i + blk); j++) m = Math.max(m, Math.abs(x[j]));
      env.push(m); peak = Math.max(peak, m);
    }
    for (let k = 0; k < env.length; k++) if (env[k] >= peak * 0.25) return (a + k * blk) / sr;
    return centre / sr;
  }

  /* ---------- drums ---------- */
  // What a hit sounds like: where its energy sits (low "boom", mid "ka", high "ts"),
  // how noisy it is, and how quickly it dies away.
  ME.drumFeatures = function (x, sr, t) {
    const N = 2048, start = Math.max(0, Math.round(t * sr)), m = magSpectrum(x, start, N);
    // Only what is new: take away what was already sounding just before the hit (the "oom" of a
    // "boom" still ringing under the next "ts", say), so close hits don't blur into each other.
    const before = start >= N / 4 ? magSpectrum(x, Math.max(0, start - N / 2 - Math.round(0.004 * sr)), N / 2) : null;
    let tot = 0, cen = 0, low = 0, mid = 0, high = 0, lg = 0, n = 0;
    for (let i = 1; i < m.length; i++) {
      const f = i * sr / N, b = before ? before[Math.min(before.length - 1, i >> 1)] * 2 : 0, p = Math.max(0, m[i] * m[i] - b * b * 1.2);
      if (f > 11000) break;
      tot += p; cen += f * p;
      if (f < 250) low += p; else if (f < 1800) mid += p; else if (f > 4500) high += p;
      lg += Math.log(p + 1e-14); n++;
    }
    const seg = Math.min(x.length - start, Math.round(0.06 * sr));
    let z = 0; for (let i = start + 1; i < start + seg; i++) if ((x[i] >= 0) !== (x[i - 1] >= 0)) z++;
    const en = (a, b) => { let e = 0, c = 0; for (let i = start + Math.round(a * sr); i < Math.min(x.length, start + Math.round(b * sr)); i++) { e += x[i] * x[i]; c++; } return c ? Math.sqrt(e / c) : 0; };
    const head = en(0, 0.03), tail = en(0.05, 0.09); // short, so a quick next hit does not leak in
    tot = tot || 1e-12;
    return { cent: cen / tot, low: low / tot, mid: mid / tot, high: high / tot, zcr: z / Math.max(1, seg) * sr,
      flat: Math.exp(lg / Math.max(1, n)) / (tot / Math.max(1, n)), decay: head > 0 ? Math.min(2, tail / head) : 0 };
  };

  // Map features to a small vector the classifier and the "teach" data share.
  ME.featVec = f => [Math.log2(Math.max(f.cent, 50)), f.low * 4, f.high * 4, Math.log2(Math.max(f.zcr, 50)),
    (f.mid || 0) * 4, Math.sqrt(f.flat || 0) * 4, (f.decay || 0)];

  // calib is either the old {kick:[mean], ...} or {v:2, samples:{kick:[[vec], ...], ...}} from "Teach my sounds".
  ME.classifyDrum = function (f, calib) {
    const v = ME.featVec(f);
    if (calib && calib.v === 2 && calib.samples && ['kick', 'snare', 'hat'].every(k => (calib.samples[k] || []).length >= 2)) {
      const all = [];
      for (const k of ['kick', 'snare', 'hat']) for (const s of calib.samples[k] || []) if (s.length === v.length) all.push([k, s]);
      if (all.length >= 6) {
        const D = v.length, mu = new Array(D).fill(0), sd = new Array(D).fill(0);
        for (const [, s] of all) for (let i = 0; i < D; i++) mu[i] += s[i] / all.length;
        for (const [, s] of all) for (let i = 0; i < D; i++) sd[i] += (s[i] - mu[i]) ** 2 / all.length;
        for (let i = 0; i < D; i++) sd[i] = Math.sqrt(sd[i]) + 0.15;
        // Each sound's score is how close its two nearest examples are, so a sound with more
        // examples (a snare taught as both "ka" and "psh") doesn't win just by numbers.
        const W = [1, 1, 1, 1, 1, 1, 0.5]; // decay matters less: a hit right after can cut it short
        const per = {};
        for (const [k, s] of all) {
          let d = 0; for (let i = 0; i < D; i++) d += W[i] * ((v[i] - s[i]) / sd[i]) ** 2;
          (per[k] = per[k] || []).push(d);
        }
        let best = 'snare', bs = Infinity;
        for (const [k, ds] of Object.entries(per)) {
          ds.sort((a, b) => a - b);
          const sc = ds.length > 1 ? (ds[0] + ds[1]) / 2 : ds[0];
          if (sc < bs) { bs = sc; best = k; }
        }
        return best;
      }
    }
    if (calib && Array.isArray(calib.kick) && Array.isArray(calib.snare) && Array.isArray(calib.hat)) {
      let best = 'snare', bd = 1e9;
      for (const k of ['kick', 'snare', 'hat']) {
        const c = calib[k]; let d = 0;
        for (let i = 0; i < c.length; i++) d += (v[i] - c[i]) ** 2;
        if (d < bd) { bd = d; best = k; }
      }
      return best;
    }
    // No teaching yet: rules that fit most people's "boom", "ka"/"psh" and "ts".
    if (f.low > 0.25 || f.cent < 650) return 'kick';
    if (f.cent > 5800 || f.high > 0.66) return 'hat';
    return 'snare';
  };

  const taught = calib => !!(calib && (Array.isArray(calib.kick) || (calib.v === 2 && calib.samples && ['kick', 'snare', 'hat'].every(k => (calib.samples[k] || []).length >= 2))));

  ME.transcribeDrums = function (x, sr, calib) {
    const hits = ME.detectOnsets(x, sr).map(o => {
      const f = ME.drumFeatures(x, sr, o.t);
      return { t: o.t, type: ME.classifyDrum(f, calib), vel: Math.min(1, 0.45 + 0.6 * o.peak), f, fv: ME.featVec(f) };
    });
    if (!taught(calib)) relabelMuffled(hits);
    return hits;
  };

  // A muffled mic (Bluetooth headset, a finger over the mic, heavy noise filtering) loses the top of
  // the sound, so no "ts" ever looks bright enough to be a hi-hat. Then go by the take itself: if the
  // hits that aren't kicks fall into a darker and a brighter group, the brighter group is the hi-hat.
  function relabelMuffled(hits) {
    const rest = hits.filter(h => h.type !== 'kick');
    if (rest.length < 4 || rest.some(h => h.type === 'hat') || Math.max(...hits.map(h => h.f.high)) > 0.25) return;
    // Brightness alone can't tell a long "psh" from a short "ts" through such a mic, so length counts too:
    // a hi-hat is among the brightest sounds of the take and dies away quickly.
    const cents = rest.map(h => h.f.cent).sort((p, q) => p - q), top = cents[Math.floor(cents.length * 0.9)];
    if (top < 1500) return;
    rest.forEach(h => { if (h.f.cent > top * 0.8 && h.f.decay < 0.36) h.type = 'hat'; });
  }

  /* ---------- pitch (YIN) ---------- */
  ME.pitchTrack = function (x, sr) {
    const R = 11025, y = ME.resample(x, sr, R), hop = 110, W = 400, tauMin = 11, tauMax = 210;
    const frames = [], d = new Float32Array(tauMax + 1);
    for (let s = 0; s + W + tauMax < y.length; s += hop) {
      let e = 0; for (let j = 0; j < W; j++) e += y[s + j] * y[s + j];
      const rms = Math.sqrt(e / W);
      d[0] = 1;
      let run = 0;
      for (let tau = 1; tau <= tauMax; tau++) {
        let acc = 0;
        for (let j = 0; j < W; j++) { const v = y[s + j] - y[s + j + tau]; acc += v * v; }
        run += acc;
        d[tau] = run > 0 ? acc * tau / run : 1;
      }
      let tau = -1;
      for (let t = tauMin; t < tauMax; t++) {
        if (d[t] < 0.15) { while (t + 1 < tauMax && d[t + 1] < d[t]) t++; tau = t; break; }
      }
      if (tau < 0) { // no dip under threshold: take global min
        let bm = 1e9; for (let t = tauMin; t < tauMax; t++) if (d[t] < bm) { bm = d[t]; tau = t; }
      }
      const a = d[tau - 1], b = d[tau], c = d[tau + 1] !== undefined ? d[tau + 1] : b;
      const den = a + c - 2 * b, shift = den ? 0.5 * (a - c) / den : 0;
      const f0 = R / (tau + Math.max(-1, Math.min(1, shift)));
      frames.push({ t: (s + W / 2) / R, f0, conf: 1 - b, rms });
    }
    return frames;
  };

  const median = a => { const s = a.slice().sort((p, q) => p - q); return s.length ? s[s.length >> 1] : 0; };

  ME.segmentNotes = function (frames) {
    if (!frames.length) return [];
    const maxRms = Math.max(...frames.map(f => f.rms));
    const gate = Math.max(0.006, maxRms * 0.08), dt = frames.length > 1 ? frames[1].t - frames[0].t : 0.01;
    const midi = frames.map(f => 69 + 12 * Math.log2(f.f0 / 440));
    const voiced = frames.map(f => f.conf > 0.65 && f.rms > gate && f.f0 > 50 && f.f0 < 1000);
    // YIN sometimes jumps an octave up or down for a frame or two: pull those back next to their neighbours.
    for (let i = 0; i < midi.length; i++) {
      if (!voiced[i]) continue;
      const w = []; for (let k = i - 8; k <= i + 8; k++) if (k !== i && voiced[k]) w.push(midi[k]);
      if (w.length < 4) continue;
      const md = median(w);
      if (w.filter(m => Math.abs(m - midi[i]) < 1.5).length >= 3) continue; // a real leap, not a glitch
      if (Math.abs(midi[i] - md - 12) < 1.5) midi[i] -= 12;
      else if (Math.abs(midi[i] - md + 12) < 1.5) midi[i] += 12;
    }
    const sm = midi.map((m, i) => {
      if (!voiced[i]) return m;
      const w = []; for (let k = i - 2; k <= i + 2; k++) if (voiced[k]) w.push(midi[k]);
      return median(w);
    });
    const notes = [];
    let cur = null, gap = 0, dev = 0;
    const close = endIdx => {
      if (cur && cur.idx.length) {
        const core = cur.idx.length > 4 ? cur.idx.slice(2) : cur.idx;
        const t0 = frames[cur.idx[0]].t - dt / 2, t1 = frames[endIdx].t + dt / 2;
        if (t1 - t0 >= 0.06) notes.push({ t: t0, dur: t1 - t0, midi: median(core.map(i => sm[i])), vel: Math.min(1, 0.4 + 0.7 * cur.peak / maxRms) });
      }
      cur = null; gap = 0; dev = 0;
    };
    for (let i = 0; i < frames.length; i++) {
      if (!voiced[i]) {
        if (cur && ++gap >= 2) close(cur.idx[cur.idx.length - 1]);
        continue;
      }
      gap = 0;
      if (!cur) { cur = { idx: [i], peak: frames[i].rms }; continue; }
      const ref = median(cur.idx.slice(-8).map(k => sm[k]));
      dev = Math.abs(sm[i] - ref) > 0.7 ? dev + 1 : 0;
      // re-articulation: loudness jumps up after a dip inside a voiced run
      let dip = Infinity; for (let k = Math.max(0, i - 4); k < i; k++) dip = Math.min(dip, frames[k].rms);
      const reart = frames[i].rms > dip * 1.9 && frames[i].rms > cur.peak * 0.4 && cur.idx.length * dt > 0.09;
      if (dev >= 3 || reart) {
        const back = reart ? 0 : 2, last = cur.idx[cur.idx.length - 1 - back];
        const carry = reart ? [] : cur.idx.slice(cur.idx.length - back);
        cur.idx = cur.idx.slice(0, cur.idx.length - back);
        close(last);
        cur = { idx: carry.concat([i]), peak: frames[i].rms };
        dev = 0;
        continue;
      }
      cur.idx.push(i); cur.peak = Math.max(cur.peak, frames[i].rms);
    }
    if (cur) close(cur.idx[cur.idx.length - 1]);
    return notes;
  };

  ME.transcribeNotes = (x, sr) => ME.segmentNotes(ME.pitchTrack(x, sr));

  /* ---------- music helpers ---------- */
  ME.NAMES = ['C', 'C♯', 'D', 'E♭', 'E', 'F', 'F♯', 'G', 'A♭', 'A', 'B♭', 'B'];
  const MAJ = [0, 2, 4, 5, 7, 9, 11], MIN = [0, 2, 3, 5, 7, 8, 10];
  ME.scaleOf = key => key ? (key.minor ? MIN : MAJ).map(s => (s + key.root) % 12) : null;

  ME.detectKey = function (notes) {
    if (notes.length < 3) return null;
    let best = null, bs = -1;
    for (let root = 0; root < 12; root++) for (const minor of [false, true]) {
      const sc = ME.scaleOf({ root, minor });
      let s = 0;
      for (const n of notes) {
        const pc = ((Math.round(n.midi) % 12) + 12) % 12;
        if (sc.includes(pc)) s += n.dur;
        if (pc === root) s += n.dur * 0.3;
      }
      if (s > bs) { bs = s; best = { root, minor }; }
    }
    return best;
  };

  ME.snapPitch = function (m, scale) {
    const r = Math.round(m);
    if (!scale) return r;
    const cands = [r, r - 1, r + 1, r - 2, r + 2].filter(c => scale.includes(((c % 12) + 12) % 12));
    cands.sort((a, b) => Math.abs(a - m) - Math.abs(b - m));
    return cands.length ? cands[0] : r;
  };

  // Octaves to move a hummed line so its middle sits near `centre`.
  ME.autoOctave = function (notes, centre) {
    if (!notes.length) return 0;
    return Math.round((centre - median(notes.map(n => n.midi))) / 12);
  };

  ME.quantizeTime = (t, step, amt) => t + (Math.round(t / step) * step - t) * amt;

  // How far a whole take sits off the grid (in the same units as `times`), when the hits agree on it:
  // a delay setting that is a little off makes everything land late, and snapping would then pull
  // hits onto the wrong step. Returns 0 when the hits don't agree (a loose or swung take).
  ME.gridOffset = function (times, step) {
    if (times.length < 4) return 0;
    let c = 0, s = 0;
    for (const t of times) { const a = 2 * Math.PI * t / step; c += Math.cos(a); s += Math.sin(a); }
    const R = Math.hypot(c, s) / times.length;
    if (R < 0.6) return 0;
    const off = Math.atan2(s, c) / (2 * Math.PI) * step;
    return Math.abs(off) < step * 0.45 ? off : 0;
  };

  if (typeof module !== 'undefined' && module.exports) module.exports = ME;
  else root.MouthEngine = ME;
})(this);
