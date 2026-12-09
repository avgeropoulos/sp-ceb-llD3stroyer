/* Mouth Band instruments: real recorded instruments (sounds/*.json, loaded on demand) with Web Audio
   fallbacks: drum kits, plucked strings (Karplus-Strong), subtractive synths, FM, additive, and effects buses. */
(function (root) {
  'use strict';
  const S = {};
  const per = new WeakMap();
  const cache = ctx => { if (!per.has(ctx)) per.set(ctx, { ks: new Map(), noise: null, curves: {}, ir: null }); return per.get(ctx); };
  const hz = m => 440 * Math.pow(2, (m - 69) / 12);
  S.hz = hz;

  /* ---------- helpers ---------- */
  function noiseBuf(ctx) {
    const c = cache(ctx);
    if (!c.noise) {
      const b = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate), d = b.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      c.noise = b;
    }
    return c.noise;
  }
  function noise(ctx, t, dur) {
    const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx);
    s.start(t, Math.random()); s.stop(t + dur); return s;
  }
  function perc(g, t, peak, a, d) { // quick attack, exponential decay
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(Math.max(0.0002, peak), t + a);
    g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
  }
  // ADSR on a gain param; returns when the sound has died away.
  function adsr(g, t, dur, e, peak) {
    const p = g.gain, a = e.a || 0.005, d = e.d || 0.2, s = e.s == null ? 1 : e.s, r = e.r || 0.08;
    p.setValueAtTime(0, t);
    p.linearRampToValueAtTime(peak, t + a);
    p.setTargetAtTime(peak * s, t + a, d / 3);
    const off = t + Math.max(dur, a);
    p.setTargetAtTime(0, off, r / 4);
    return off + r * 1.3;
  }
  function curve(ctx, k, hard) {
    const c = cache(ctx), key = k + (hard ? 'h' : '');
    if (!c.curves[key]) {
      const n = 2048, a = new Float32Array(n);
      for (let i = 0; i < n; i++) {
        const x = i / (n - 1) * 2 - 1;
        a[i] = hard ? Math.max(-1, Math.min(1, x * k)) * 0.9 : Math.tanh(k * x) / Math.tanh(k);
      }
      c.curves[key] = a;
    }
    return c.curves[key];
  }
  const filt = (ctx, type, f, q) => { const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; if (q != null) b.Q.value = q; return b; };

  /* ---------- drum kits ---------- */
  // Each kit has a kick, snare and hat recipe; a few kits swap them for other drums.
  const KITS = {
    studio: { label: 'Studio kit', k: { f0: 160, f1: 48, sw: 0.11, d: 0.32, click: 0.3 }, s: { f: 1200, d: 0.22, tone: 190, type: 'highpass' }, h: { f: 7500, d: 0.05 } },
    rock: { label: 'Rock kit', k: { f0: 140, f1: 50, sw: 0.09, d: 0.38, click: 0.5, dist: 2 }, s: { f: 900, d: 0.3, tone: 200, type: 'highpass', loud: 1.2 }, h: { f: 6500, d: 0.09 } },
    e808: { label: '808', k: { f0: 110, f1: 42, sw: 0.18, d: 0.75 }, s: { f: 1800, d: 0.14, tone: 240, type: 'highpass', quiet: 0.7 }, h: { f: 7500, d: 0.07, metal: true } },
    trap: { label: 'Trap', k: { f0: 120, f1: 38, sw: 0.25, d: 1.1, dist: 1.5 }, s: { clap: true, f: 1400, d: 0.2 }, h: { f: 9000, d: 0.035, metal: true } },
    house: { label: 'House', k: { f0: 150, f1: 50, sw: 0.07, d: 0.42, click: 0.2 }, s: { clap: true, f: 1100, d: 0.25 }, h: { f: 8000, d: 0.12, metal: true } },
    lofi: { label: 'Lo-fi', k: { f0: 130, f1: 50, sw: 0.1, d: 0.3 }, s: { f: 1500, d: 0.18, tone: 180, type: 'bandpass' }, h: { f: 5000, d: 0.05 }, fx: 'lofi' },
    jazz: { label: 'Jazz brushes', k: { f0: 100, f1: 60, sw: 0.08, d: 0.25 }, s: { brush: true, f: 2500, d: 0.35 }, h: { ride: true, f: 5000, d: 0.5 } },
    hand: { label: 'Hand drums', k: { conga: 110 }, s: { conga: 330 }, h: { shaker: true, f: 6000, d: 0.09 } },
    chip: { label: '8-bit drums', k: { chip: true }, s: { chipn: true, d: 0.12 }, h: { chipn: true, d: 0.03, hi: true }, fx: 'none' },
    beat: { label: 'Beatbox boost', k: { f0: 100, f1: 45, sw: 0.12, d: 0.5, dist: 3 }, s: { f: 2000, d: 0.16, tone: 160, type: 'bandpass' }, h: { f: 6000, d: 0.04 }, fx: 'radio' },
  };

  function drum(ctx, out, type, t, vel, kitId) {
    const kit = KITS[kitId] || KITS.studio;
    vel = Math.max(0.15, vel);
    if (type === 'kick') {
      const k = kit.k;
      if (k.conga) return tone(ctx, out, t, k.conga, k.conga * 0.85, 0.25, vel * 0.9, 'sine');
      if (k.chip) {
        const o = ctx.createOscillator(), g = ctx.createGain(); o.type = 'square';
        o.frequency.setValueAtTime(180, t); o.frequency.exponentialRampToValueAtTime(40, t + 0.12);
        perc(g, t, vel * 0.4, 0.002, 0.15); o.connect(g).connect(out); o.start(t); o.stop(t + 0.2); return;
      }
      // body: a sine that drops in pitch, plus a sub that holds the low note, through a little drive
      const o = ctx.createOscillator(), g = ctx.createGain(), sh = ctx.createWaveShaper();
      o.frequency.setValueAtTime(k.f0 * 1.6, t); o.frequency.exponentialRampToValueAtTime(k.f0, t + 0.012);
      o.frequency.exponentialRampToValueAtTime(k.f1, t + k.sw);
      sh.curve = curve(ctx, k.dist || 1.4);
      perc(g, t, vel, 0.002, k.d);
      o.connect(sh).connect(g).connect(out); o.start(t); o.stop(t + k.d + 0.1);
      const sub = ctx.createOscillator(), sg = ctx.createGain(); sub.frequency.value = k.f1;
      perc(sg, t + 0.01, vel * 0.5, 0.01, k.d * 0.9); sub.connect(sg).connect(out); sub.start(t); sub.stop(t + k.d + 0.1);
      const n = noise(ctx, t, 0.02), f = filt(ctx, 'highpass', 3000), ng = ctx.createGain();
      perc(ng, t, vel * (k.click == null ? 0.25 : k.click), 0.0005, 0.008); n.connect(f).connect(ng).connect(out);
    } else if (type === 'snare') {
      const s = kit.s;
      if (s.conga) { tone(ctx, out, t, s.conga, s.conga * 0.9, 0.15, vel * 0.8, 'sine'); return; }
      if (s.chipn) { chipNoise(ctx, out, t, s.d, vel * 0.35); return; }
      if (s.clap) {
        for (let i = 0; i < 4; i++) {
          const tt = t + i * 0.009, n = noise(ctx, tt, 0.06), f = filt(ctx, 'bandpass', s.f, 1.4), g = ctx.createGain();
          perc(g, tt, vel * (i === 3 ? 0.9 : 0.6), 0.001, i === 3 ? s.d : 0.012); n.connect(f).connect(g).connect(out);
        }
        return;
      }
      if (s.brush) { const n = noise(ctx, t, s.d + 0.1), f = filt(ctx, 'bandpass', s.f, 0.7), g = ctx.createGain(); perc(g, t, vel * 0.45, 0.03, s.d); n.connect(f).connect(g).connect(out); return; }
      const lv = (s.loud || 1) * (s.quiet || 1);
      // the snares: band-passed noise; the drum head: two modes that drop a little; the crack: a bright burst
      const n = noise(ctx, t, s.d + 0.1), f = filt(ctx, s.type === 'bandpass' ? 'bandpass' : 'highpass', s.f, 0.8), f2 = filt(ctx, 'peaking', 5000, 1), g = ctx.createGain();
      f2.gain.value = 5; perc(g, t, vel * 0.65 * lv, 0.001, s.d);
      n.connect(f).connect(f2).connect(g).connect(out);
      for (const [fr, lvl] of [[s.tone || 190, 0.5], [(s.tone || 190) * 1.75, 0.25]]) tone(ctx, out, t, fr * 1.15, fr, 0.09, vel * lvl * lv, 'triangle');
      const c = noise(ctx, t, 0.02), cf = filt(ctx, 'highpass', 7000), cg = ctx.createGain();
      perc(cg, t, vel * 0.35 * lv, 0.0005, 0.012); c.connect(cf).connect(cg).connect(out);
    } else {
      const h = kit.h;
      if (h.chipn) { chipNoise(ctx, out, t, h.d, vel * 0.2, true); return; }
      if (h.shaker) { const n = noise(ctx, t, 0.2), f = filt(ctx, 'bandpass', h.f, 1.2), g = ctx.createGain(); perc(g, t, vel * 0.4, 0.025, h.d); n.connect(f).connect(g).connect(out); return; }
      // a metallic cymbal: six square waves at inharmonic ratios, band-passed high
      const g = ctx.createGain(), bp = filt(ctx, 'bandpass', 10000, 0.7), hp = filt(ctx, 'highpass', h.f), mix = ctx.createGain(); mix.gain.value = 0.3;
      for (const r of [2, 3, 4.16, 5.43, 6.79, 8.21]) { const o = ctx.createOscillator(); o.type = 'square'; o.frequency.value = 40 * r * (h.ride ? 2 : 1); o.connect(mix); o.start(t); o.stop(t + h.d + 0.1); }
      perc(g, t, vel * (h.ride ? 0.2 : 0.4), 0.0008, h.d); mix.connect(bp).connect(hp).connect(g).connect(out);
      const n = noise(ctx, t, h.d + 0.05), nf = filt(ctx, 'highpass', 8000), ng = ctx.createGain();
      perc(ng, t, vel * 0.12, 0.0008, h.d * 0.7); n.connect(nf).connect(ng).connect(out);
    }
  }
  function tone(ctx, out, t, f0, f1, d, vel, type) {
    const o = ctx.createOscillator(), g = ctx.createGain(); o.type = type;
    o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(f1, t + d * 0.6);
    perc(g, t, vel, 0.002, d); o.connect(g).connect(out); o.start(t); o.stop(t + d + 0.05);
  }
  function chipNoise(ctx, out, t, d, vel, hi) {
    const n = noise(ctx, t, d + 0.05), f = filt(ctx, hi ? 'highpass' : 'lowpass', hi ? 6000 : 3000), sh = ctx.createWaveShaper(), g = ctx.createGain();
    sh.curve = curve(ctx, 20, true); perc(g, t, vel, 0.001, d); n.connect(f).connect(sh).connect(g).connect(out);
  }

  /* ---------- pitched voices ---------- */
  function pluckBuf(ctx, midi, o) {
    const key = midi + '|' + o.bright + '|' + o.decay + '|' + o.len, c = cache(ctx);
    if (c.ks.has(key)) return c.ks.get(key);
    const sr = ctx.sampleRate, len = Math.round(sr * o.len), b = ctx.createBuffer(1, len, sr), y = b.getChannelData(0);
    const P = Math.max(2, sr / hz(midi) - 0.5), Pi = Math.floor(P), fr = P - Pi;
    let lp = 0;
    for (let i = 0; i <= Pi + 1 && i < len; i++) { lp += (Math.random() * 2 - 1 - lp) * o.bright; y[i] = lp; }
    for (let i = Pi + 2; i < len; i++) {
      const a = y[i - Pi] * (1 - fr) + y[i - Pi - 1] * fr, bb = y[i - Pi - 1] * (1 - fr) + y[i - Pi - 2] * fr;
      y[i] = o.decay * 0.5 * (a + bb);
    }
    let pk = 0; for (let i = 0; i < len; i++) pk = Math.max(pk, Math.abs(y[i]));
    for (let i = 0; i < len; i++) y[i] /= pk || 1;
    c.ks.set(key, b);
    return b;
  }
  function ks(ctx, out, v, t, dur, midi, vel) {
    const d = v.mute ? Math.min(dur, v.mute) : dur;
    for (const iv of v.voices || [0]) {
      const s = ctx.createBufferSource(), g = ctx.createGain(), buf = pluckBuf(ctx, midi + iv, v);
      s.buffer = buf; if (v.det && iv) s.detune.value = v.det;
      const end = Math.min(t + d, t + buf.duration), lv = vel * (iv ? 0.7 : 1) * (v.gain || 0.6);
      g.gain.setValueAtTime(lv, t); g.gain.setValueAtTime(lv, end); g.gain.exponentialRampToValueAtTime(0.0001, end + (v.rel || 0.08));
      s.connect(g).connect(out); s.start(t + (iv ? 0.002 * (1 + (iv % 5)) : 0)); s.stop(end + (v.rel || 0.08) + 0.05);
    }
  }
  function sub(ctx, out, v, t, dur, midi, vel) {
    const f = hz(midi), amp = ctx.createGain(), oscs = [];
    let head = amp;
    if (v.filter) {
      const F = v.filter, fl = filt(ctx, F.type || 'lowpass', 1000, F.q || 1);
      const base = F.track ? f * F.f : F.f;
      if (F.env) { fl.frequency.setValueAtTime(Math.min(18000, base * (1 + F.env)), t); fl.frequency.setTargetAtTime(base, t, (F.d || 0.2) / 3); }
      else fl.frequency.value = Math.min(18000, base);
      if (F.lfo) { const l = ctx.createOscillator(), lg = ctx.createGain(); l.frequency.value = F.lfo; lg.gain.value = base * 0.8; l.connect(lg).connect(fl.frequency); oscs.push(l); }
      fl.connect(amp); head = fl;
    }
    if (v.formants) { // a vowel: parallel band-passes
      const mix = ctx.createGain();
      for (const [ff, gq] of v.formants) { const b = filt(ctx, 'bandpass', ff, 8); const g = ctx.createGain(); g.gain.value = gq * 3; mix.connect(b).connect(g).connect(head); }
      head = mix;
    }
    let vib = null;
    if (v.vib) {
      const l = ctx.createOscillator(); vib = ctx.createGain(); l.frequency.value = v.vib[0];
      vib.gain.setValueAtTime(0, t); vib.gain.linearRampToValueAtTime(v.vib[1], t + (v.vib[2] || 0.25));
      l.connect(vib); oscs.push(l);
    }
    const n = v.osc.length;
    for (const o of v.osc) {
      const x = ctx.createOscillator(), g = ctx.createGain();
      x.type = o.type || 'sawtooth'; x.frequency.value = f * Math.pow(2, o.oct || 0); x.detune.value = o.det || 0;
      if (v.drop) { x.frequency.setValueAtTime(f * Math.pow(2, o.oct || 0) * v.drop, t); x.frequency.exponentialRampToValueAtTime(f * Math.pow(2, o.oct || 0), t + 0.05); }
      if (vib) vib.connect(x.detune);
      g.gain.value = (o.g == null ? 1 : o.g) / Math.sqrt(n);
      x.connect(g).connect(head); oscs.push(x);
    }
    if (v.breath) { const nz = noise(ctx, t, dur + 0.5), bf = filt(ctx, 'bandpass', f * 2, 1), bg = ctx.createGain(); bg.gain.value = v.breath; nz.connect(bf).connect(bg).connect(head); }
    let out2 = amp;
    if (v.shape) { const sh = ctx.createWaveShaper(); sh.curve = curve(ctx, v.shape); amp.connect(sh); out2 = sh; }
    out2.connect(out);
    const end = adsr(amp, t, dur, v.amp || {}, vel * (v.gain || 0.4));
    for (const x of oscs) { x.start(t); x.stop(end + 0.05); }
  }
  function fm(ctx, out, v, t, dur, midi, vel) {
    const f = hz(midi), c = ctx.createOscillator(), m = ctx.createOscillator(), mg = ctx.createGain(), amp = ctx.createGain();
    c.type = v.ctype || 'sine'; c.frequency.value = f * (v.cr || 1); m.frequency.value = f * v.ratio;
    mg.gain.setValueAtTime(f * v.index, t); mg.gain.setTargetAtTime(f * v.index * (v.sus || 0.1), t, (v.idec || 0.3) / 3);
    m.connect(mg).connect(c.frequency); c.connect(amp).connect(out);
    if (v.trem) { const l = ctx.createOscillator(), lg = ctx.createGain(), tg = ctx.createGain(); l.frequency.value = v.trem; lg.gain.value = 0.3; tg.gain.value = 0.7; l.connect(lg).connect(tg.gain); amp.disconnect(); amp.connect(tg).connect(out); l.start(t); l.stop(t + dur + 4); }
    const end = adsr(amp, t, dur, v.amp || {}, vel * (v.gain || 0.4));
    for (const x of [c, m]) { x.start(t); x.stop(end + 0.05); }
  }
  function add(ctx, out, v, t, dur, midi, vel) {
    const f = hz(midi), amp = ctx.createGain(), oscs = [];
    for (const [r, g0, dec] of v.partials) {
      if (f * r > 16000) continue;
      const o = ctx.createOscillator(), g = ctx.createGain(); o.frequency.value = f * r;
      if (dec) { g.gain.setValueAtTime(g0, t); g.gain.setTargetAtTime(0, t + 0.005, dec / 3); } else g.gain.value = g0;
      o.connect(g).connect(amp); oscs.push(o);
    }
    if (v.hammer) { const n = noise(ctx, t, 0.03), hf = filt(ctx, 'bandpass', f * 4, 2), hg = ctx.createGain(); perc(hg, t, v.hammer, 0.001, 0.02); n.connect(hf).connect(hg).connect(amp); }
    amp.connect(out);
    const end = adsr(amp, t, dur, v.amp || {}, vel * (v.gain || 0.3));
    for (const o of oscs) { o.start(t); o.stop(end + 0.05); }
  }
  const ENGINES = { ks, sub, fm, add };

  /* ---------- the instrument list ---------- */
  const saw = (det, g, oct) => ({ type: 'sawtooth', det, g, oct });
  const sq = (det, g, oct) => ({ type: 'square', det, g, oct });
  const sn = (det, g, oct) => ({ type: 'sine', det, g, oct });
  const tri = (det, g, oct) => ({ type: 'triangle', det, g, oct });
  const I = [
    // Bass (hum low; centre is where the hummed line is moved to)
    ['bass-finger', 'Finger bass', 'Bass', 40, '', { e: 'ks', bright: 0.25, decay: 0.997, len: 2.5, gain: 0.85 }],
    ['bass-pick', 'Picked bass', 'Bass', 40, '', { e: 'ks', bright: 0.55, decay: 0.996, len: 2.2, gain: 0.8 }],
    ['bass-upright', 'Upright bass', 'Bass', 40, '', { e: 'ks', bright: 0.18, decay: 0.993, len: 1.5, gain: 0.9, rel: 0.15 }],
    ['bass-slap', 'Slap bass', 'Bass', 40, 'crunchlite', { e: 'ks', bright: 0.95, decay: 0.995, len: 1.5, gain: 0.8 }],
    ['bass-synth', 'Synth bass', 'Bass', 40, '', { e: 'sub', osc: [saw(0), sq(-1200 + 5, 0.6)], filter: { track: true, f: 1.5, env: 6, d: 0.25, q: 6 }, amp: { a: 0.005, d: 0.3, s: 0.8, r: 0.06 }, gain: 0.5 }],
    ['bass-acid', 'Acid bass', 'Bass', 40, 'crunchlite', { e: 'sub', osc: [saw(0)], filter: { track: true, f: 2, env: 10, d: 0.18, q: 16 }, amp: { a: 0.003, d: 0.2, s: 0.7, r: 0.05 }, gain: 0.45 }],
    ['bass-sub', '808 sub', 'Bass', 40, '', { e: 'sub', osc: [sn(0)], drop: 1.5, shape: 2, amp: { a: 0.004, d: 1, s: 0.8, r: 0.15 }, gain: 0.8 }],
    ['bass-reese', 'Reese bass', 'Bass', 40, 'chorus', { e: 'sub', osc: [saw(-14), saw(14), sn(0, 0.8, -1)], filter: { f: 700, q: 2 }, amp: { a: 0.01, d: 0.3, s: 0.9, r: 0.1 }, gain: 0.5 }],
    ['bass-wobble', 'Wobble bass', 'Bass', 40, 'crunchlite', { e: 'sub', osc: [saw(-8), saw(8)], filter: { f: 600, q: 8, lfo: 3 }, amp: { a: 0.01, d: 0.3, s: 1, r: 0.08 }, gain: 0.5 }],
    // Guitars
    ['gtr-clean', 'Clean electric', 'Guitars', 54, 'chorus', { e: 'ks', bright: 0.7, decay: 0.998, len: 3 }],
    ['gtr-jazz', 'Jazz guitar', 'Guitars', 55, '', { e: 'ks', bright: 0.3, decay: 0.997, len: 2.5 }],
    ['gtr-crunch', 'Crunch', 'Guitars', 54, 'crunchlite', { e: 'ks', bright: 0.7, decay: 0.998, len: 3 }],
    ['gtr-power', 'Power chords', 'Guitars', 47, 'crunchlite', { e: 'ks', bright: 0.7, decay: 0.998, len: 3, voices: [0, 7, 12] }],
    ['gtr-metal', 'Metal', 'Guitars', 45, 'crunch', { e: 'ks', bright: 0.8, decay: 0.998, len: 3, voices: [0, 7, 12] }],
    ['gtr-fuzz', 'Fuzz lead', 'Guitars', 62, 'fuzz', { e: 'ks', bright: 0.8, decay: 0.999, len: 4 }],
    ['gtr-acoustic', 'Acoustic', 'Guitars', 55, '', { e: 'ks', bright: 0.6, decay: 0.997, len: 3, voices: [0, 12], gain: 0.55 }],
    ['gtr-nylon', 'Nylon', 'Guitars', 55, '', { e: 'ks', bright: 0.35, decay: 0.996, len: 2.5 }],
    ['gtr-12', '12-string', 'Guitars', 55, 'chorus', { e: 'ks', bright: 0.75, decay: 0.998, len: 3, voices: [0, 12], det: 8 }],
    ['gtr-funk', 'Funk muted', 'Guitars', 57, 'chorus', { e: 'ks', bright: 0.9, decay: 0.99, len: 0.6, mute: 0.12 }],
    ['gtr-banjo', 'Banjo', 'Guitars', 62, '', { e: 'ks', bright: 0.95, decay: 0.993, len: 1.2, gain: 0.55 }],
    ['gtr-sitar', 'Sitar', 'Guitars', 60, 'sitar', { e: 'ks', bright: 0.9, decay: 0.999, len: 4 }],
    // Keys
    ['key-piano', 'Grand piano', 'Keys', 60, '', { e: 'add', partials: [[1, 1, 3], [2, 0.5, 1.8], [3, 0.3, 1.2], [4, 0.15, 0.8], [5.01, 0.1, 0.5], [6.02, 0.06, 0.4]], hammer: 0.3, amp: { a: 0.002, d: 2.5, s: 0.15, r: 0.3 }, gain: 0.35 }],
    ['key-epiano', 'Electric piano', 'Keys', 60, 'chorus', { e: 'fm', ratio: 1, index: 1.8, idec: 0.6, sus: 0.15, trem: 4.5, amp: { a: 0.003, d: 1.6, s: 0.3, r: 0.3 }, gain: 0.45 }],
    ['key-organ', 'Rock organ', 'Keys', 60, 'leslie', { e: 'add', partials: [[0.5, 0.6], [1, 1], [1.5, 0.5], [2, 0.6], [3, 0.3], [4, 0.25]], amp: { a: 0.01, d: 0.1, s: 1, r: 0.05 }, gain: 0.22 }],
    ['key-church', 'Church organ', 'Keys', 60, '', { e: 'add', partials: [[0.5, 0.8], [1, 1], [2, 0.8], [3, 0.4], [4, 0.6], [6, 0.3], [8, 0.3]], amp: { a: 0.06, d: 0.1, s: 1, r: 0.3 }, gain: 0.18 }],
    ['key-harpsi', 'Harpsichord', 'Keys', 60, '', { e: 'ks', bright: 0.98, decay: 0.996, len: 2, voices: [0, 12], gain: 0.45 }],
    ['key-clav', 'Clav', 'Keys', 60, 'wah', { e: 'ks', bright: 0.95, decay: 0.994, len: 1, mute: 0.25, gain: 0.6 }],
    ['key-accordion', 'Accordion', 'Keys', 62, '', { e: 'sub', osc: [saw(-6), sq(6, 0.6)], filter: { type: 'bandpass', f: 1400, q: 0.7 }, vib: [5.5, 8, 0.1], amp: { a: 0.04, d: 0.1, s: 1, r: 0.08 }, gain: 0.45 }],
    ['key-musicbox', 'Music box', 'Keys', 79, '', { e: 'fm', ratio: 4.0, index: 0.8, idec: 0.4, amp: { a: 0.001, d: 1.2, s: 0, r: 0.4 }, gain: 0.35 }],
    // Synths
    ['syn-lead', 'Saw lead', 'Synths', 67, '', { e: 'sub', osc: [saw(-5), saw(5)], filter: { track: true, f: 6, q: 1 }, vib: [5.5, 12, 0.3], amp: { a: 0.01, d: 0.2, s: 0.85, r: 0.1 }, gain: 0.35 }],
    ['syn-square', 'Square lead', 'Synths', 67, '', { e: 'sub', osc: [sq(0)], filter: { track: true, f: 5, q: 1 }, vib: [6, 10, 0.25], amp: { a: 0.005, d: 0.2, s: 0.9, r: 0.08 }, gain: 0.3 }],
    ['syn-super', 'Supersaw', 'Synths', 64, 'chorus', { e: 'sub', osc: [saw(-25), saw(-12), saw(0), saw(12), saw(25)], filter: { f: 5000, q: 0.7 }, amp: { a: 0.02, d: 0.3, s: 0.8, r: 0.3 }, gain: 0.4 }],
    ['syn-pad', 'Warm pad', 'Synths', 60, 'chorus', { e: 'sub', osc: [saw(-10), saw(10), tri(0, 0.8, -1)], filter: { f: 1400, q: 0.8 }, amp: { a: 0.6, d: 0.5, s: 0.9, r: 1.2 }, gain: 0.35 }],
    ['syn-glass', 'Glass pad', 'Synths', 64, 'chorus', { e: 'fm', ratio: 3.01, index: 0.6, idec: 2, sus: 0.6, amp: { a: 0.4, d: 1, s: 0.8, r: 1.2 }, gain: 0.35 }],
    ['syn-pluck', 'Pluck', 'Synths', 64, '', { e: 'sub', osc: [saw(-6), saw(6)], filter: { track: true, f: 1.2, env: 14, d: 0.15, q: 3 }, amp: { a: 0.002, d: 0.35, s: 0, r: 0.1 }, gain: 0.45 }],
    ['syn-chip', '8-bit', 'Synths', 67, '', { e: 'sub', osc: [sq(0)], amp: { a: 0.001, d: 0.1, s: 0.7, r: 0.02 }, gain: 0.22 }],
    ['syn-scifi', 'Sci-fi', 'Synths', 64, 'echo', { e: 'sub', osc: [sn(0), tri(7, 0.5, 1)], vib: [7, 60, 0.05], amp: { a: 0.02, d: 0.3, s: 0.8, r: 0.4 }, gain: 0.4 }],
    // Strings
    ['str-ensemble', 'String section', 'Strings', 62, 'chorus', { e: 'sub', osc: [saw(-9), saw(0), saw(9)], filter: { f: 3000, q: 0.5 }, vib: [5.2, 10, 0.4], amp: { a: 0.25, d: 0.4, s: 0.9, r: 0.5 }, gain: 0.35 }],
    ['str-violin', 'Violin', 'Strings', 69, '', { e: 'sub', osc: [saw(0)], filter: { type: 'bandpass', f: 2200, q: 0.6 }, vib: [5.8, 18, 0.35], amp: { a: 0.08, d: 0.3, s: 0.9, r: 0.2 }, gain: 0.5 }],
    ['str-cello', 'Cello', 'Strings', 48, '', { e: 'sub', osc: [saw(0), saw(4)], filter: { f: 1600, q: 0.7 }, vib: [5, 14, 0.35], amp: { a: 0.1, d: 0.3, s: 0.9, r: 0.25 }, gain: 0.5 }],
    ['str-pizz', 'Pizzicato', 'Strings', 62, '', { e: 'ks', bright: 0.45, decay: 0.99, len: 0.8, mute: 0.3, gain: 0.7 }],
    ['str-harp', 'Harp', 'Strings', 62, '', { e: 'ks', bright: 0.3, decay: 0.998, len: 4, gain: 0.6 }],
    // Brass and wind
    ['brs-trumpet', 'Trumpet', 'Brass & wind', 67, '', { e: 'sub', osc: [saw(0)], filter: { track: true, f: 3, env: 3, d: 0.15, q: 2 }, vib: [5.5, 12, 0.3], amp: { a: 0.03, d: 0.2, s: 0.85, r: 0.08 }, gain: 0.4 }],
    ['brs-section', 'Brass section', 'Brass & wind', 62, 'chorus', { e: 'sub', osc: [saw(-8), saw(8), saw(0, 0.6, -1)], filter: { track: true, f: 3, env: 4, d: 0.2, q: 1.5 }, amp: { a: 0.04, d: 0.25, s: 0.85, r: 0.15 }, gain: 0.4 }],
    ['brs-trombone', 'Trombone', 'Brass & wind', 50, '', { e: 'sub', osc: [saw(0)], filter: { track: true, f: 2.5, env: 2, d: 0.2, q: 1.5 }, vib: [5, 10, 0.3], amp: { a: 0.05, d: 0.2, s: 0.9, r: 0.1 }, gain: 0.45 }],
    ['wnd-sax', 'Sax', 'Brass & wind', 62, '', { e: 'sub', osc: [saw(0), sq(3, 0.5)], formants: [[600, 1], [1200, 0.6], [2700, 0.3]], vib: [5.2, 16, 0.3], breath: 0.15, amp: { a: 0.04, d: 0.2, s: 0.9, r: 0.08 }, gain: 0.5 }],
    ['wnd-flute', 'Flute', 'Brass & wind', 72, '', { e: 'sub', osc: [sn(0), tri(0, 0.3, 1)], vib: [5, 10, 0.3], breath: 0.3, amp: { a: 0.06, d: 0.2, s: 0.9, r: 0.1 }, gain: 0.5 }],
    ['wnd-clarinet', 'Clarinet', 'Brass & wind', 62, '', { e: 'sub', osc: [sq(0)], filter: { track: true, f: 4, q: 0.7 }, amp: { a: 0.04, d: 0.2, s: 0.9, r: 0.08 }, gain: 0.35 }],
    ['wnd-pan', 'Pan flute', 'Brass & wind', 72, 'echo', { e: 'sub', osc: [sn(0)], breath: 0.6, amp: { a: 0.08, d: 0.3, s: 0.7, r: 0.2 }, gain: 0.5 }],
    ['wnd-harmonica', 'Harmonica', 'Brass & wind', 67, '', { e: 'sub', osc: [sq(0), saw(5, 0.6)], filter: { type: 'bandpass', f: 1600, q: 1.2 }, vib: [7, 14, 0.2], amp: { a: 0.03, d: 0.2, s: 0.9, r: 0.06 }, gain: 0.5 }],
    // Mallets and world
    ['mal-marimba', 'Marimba', 'Mallets & world', 64, '', { e: 'add', partials: [[1, 1, 0.5], [3.9, 0.35, 0.08], [9.2, 0.1, 0.03]], amp: { a: 0.002, d: 0.6, s: 0, r: 0.2 }, gain: 0.55 }],
    ['mal-vibes', 'Vibraphone', 'Mallets & world', 67, '', { e: 'fm', ratio: 4, index: 0.25, idec: 0.2, trem: 5.5, amp: { a: 0.002, d: 2.5, s: 0.2, r: 0.6 }, gain: 0.45 }],
    ['mal-glock', 'Glockenspiel', 'Mallets & world', 79, '', { e: 'add', partials: [[1, 1, 1.2], [2.76, 0.4, 0.4], [5.4, 0.2, 0.15]], amp: { a: 0.001, d: 1.5, s: 0, r: 0.4 }, gain: 0.4 }],
    ['mal-bells', 'Bells', 'Mallets & world', 72, '', { e: 'fm', ratio: 3.5, index: 2, idec: 1.5, sus: 0.2, amp: { a: 0.001, d: 3, s: 0, r: 1 }, gain: 0.3 }],
    ['mal-steel', 'Steel drum', 'Mallets & world', 67, '', { e: 'add', partials: [[1, 1, 0.8], [2, 0.5, 0.4], [3.01, 0.25, 0.2], [4.2, 0.12, 0.1]], amp: { a: 0.002, d: 1, s: 0, r: 0.2 }, gain: 0.45 }],
    ['mal-kalimba', 'Kalimba', 'Mallets & world', 69, '', { e: 'add', partials: [[1, 1, 0.9], [5.4, 0.25, 0.06]], amp: { a: 0.001, d: 1.2, s: 0, r: 0.3 }, gain: 0.5 }],
    ['wld-koto', 'Koto', 'Mallets & world', 64, '', { e: 'ks', bright: 0.85, decay: 0.997, len: 2.5, gain: 0.6 }],
    // Voices (played by notes)
    ['vox-ooh', 'Choir ooh', 'Choir & voice', 62, 'chorus', { e: 'sub', osc: [saw(-7), saw(7)], formants: [[350, 1], [800, 0.4], [2700, 0.08]], vib: [5, 12, 0.4], amp: { a: 0.25, d: 0.3, s: 0.9, r: 0.4 }, gain: 0.6 }],
    ['vox-aah', 'Choir aah', 'Choir & voice', 62, 'chorus', { e: 'sub', osc: [saw(-7), saw(7)], formants: [[730, 1], [1100, 0.6], [2450, 0.15]], vib: [5, 12, 0.4], amp: { a: 0.25, d: 0.3, s: 0.9, r: 0.4 }, gain: 0.55 }],
    ['vox-whistle', 'Whistle', 'Choir & voice', 79, '', { e: 'sub', osc: [sn(0)], vib: [5.5, 15, 0.2], breath: 0.08, amp: { a: 0.03, d: 0.2, s: 0.9, r: 0.08 }, gain: 0.4 }],
    ['vox-robot', 'Robot singer', 'Choir & voice', 60, 'robot', { e: 'sub', osc: [saw(0), sq(0, 0.5)], formants: [[500, 1], [1500, 0.5]], amp: { a: 0.02, d: 0.2, s: 0.9, r: 0.08 }, gain: 0.55 }],
  ];
  S.INST = {};
  for (const [id, label, cat, centre, fx, v] of I) S.INST[id] = { id, label, cat, kind: 'pitch', centre, fx, v };
  for (const [id, k] of Object.entries(KITS)) S.INST['kit-' + id] = { id: 'kit-' + id, label: k.label, cat: 'Drums', kind: 'drum', fx: k.fx || '', kit: id };
  // Your own voice, kept as audio, through an effect.
  for (const [id, label, fx] of [['natural', 'My voice', ''], ['hall', 'Voice in a hall', 'hall'], ['radio', 'Old radio', 'radio'], ['phone', 'Telephone', 'phone'], ['robot', 'Robot voice', 'robot'], ['echo', 'Echo voice', 'echo'], ['mega', 'Megaphone', 'mega']])
    S.INST['aud-' + id] = { id: 'aud-' + id, label, cat: 'Your voice', kind: 'audio', fx };
  // Instruments that also have real recorded notes (FluidR3 GM soundfont, CC BY 3.0) in sounds/<id>.json.
  // sus: holds while the note is held (the sample loops); otherwise it rings out like the real thing.
  const SMP = {
    'bass-finger': 'electric_bass_finger', 'bass-pick': 'electric_bass_pick', 'bass-upright': 'acoustic_bass', 'bass-slap': 'slap_bass_1', 'bass-synth': 'synth_bass_1',
    'gtr-clean': 'electric_guitar_clean', 'gtr-jazz': 'electric_guitar_jazz', 'gtr-crunch': 'overdriven_guitar', 'gtr-power': 'distortion_guitar', 'gtr-metal': 'distortion_guitar',
    'gtr-acoustic': 'acoustic_guitar_steel', 'gtr-nylon': 'acoustic_guitar_nylon', 'gtr-12': 'acoustic_guitar_steel', 'gtr-funk': 'electric_guitar_muted',
    'gtr-banjo': 'banjo', 'gtr-sitar': 'sitar',
    'key-piano': 'acoustic_grand_piano', 'key-epiano': 'electric_piano_1', 'key-organ': 'rock_organ', 'key-church': 'church_organ', 'key-harpsi': 'harpsichord',
    'key-clav': 'clavinet', 'key-accordion': 'accordion', 'key-musicbox': 'music_box',
    'str-ensemble': 'string_ensemble_1', 'str-violin': 'violin', 'str-cello': 'cello', 'str-pizz': 'pizzicato_strings', 'str-harp': 'orchestral_harp',
    'brs-trumpet': 'trumpet', 'brs-section': 'brass_section', 'brs-trombone': 'trombone', 'wnd-sax': 'alto_sax', 'wnd-flute': 'flute', 'wnd-clarinet': 'clarinet',
    'wnd-pan': 'pan_flute', 'wnd-harmonica': 'harmonica',
    'mal-marimba': 'marimba', 'mal-vibes': 'vibraphone', 'mal-glock': 'glockenspiel', 'mal-bells': 'tubular_bells', 'mal-steel': 'steel_drums',
    'mal-kalimba': 'kalimba', 'wld-koto': 'koto', 'vox-ooh': 'voice_oohs', 'vox-aah': 'choir_aahs', 'vox-whistle': 'whistle',
  };
  const SUS = ['key-organ', 'key-church', 'key-accordion', 'str-ensemble', 'str-violin', 'str-cello', 'brs-trumpet', 'brs-section', 'brs-trombone',
    'wnd-sax', 'wnd-flute', 'wnd-clarinet', 'wnd-pan', 'wnd-harmonica', 'vox-ooh', 'vox-aah', 'vox-whistle'];
  for (const [id, smp] of Object.entries(SMP)) if (S.INST[id]) { S.INST[id].smp = smp; S.INST[id].sus = SUS.includes(id); }

  S.SAMPLES = {};
  // Loads an instrument's recorded notes (once); resolves true when they're ready.
  S.loadSamples = function (ctx, id, url) {
    const ins = S.INST[id];
    if (!ins || !ins.smp) return Promise.resolve(false);
    if (S.SAMPLES[id]) return S.SAMPLES[id].ready;
    const rec = S.SAMPLES[id] = { notes: [], ok: false };
    rec.ready = (async () => {
      const r = await fetch(url);
      if (!r.ok) throw new Error('missing');
      const j = await r.json();
      for (const [m, b64] of Object.entries(j.notes)) {
        const bin = Uint8Array.from(atob(b64), ch => ch.charCodeAt(0));
        const buf = await ctx.decodeAudioData(bin.buffer);
        const d = buf.getChannelData(0);
        let peak = 0, off = 0;
        for (let i = 0; i < d.length; i++) peak = Math.max(peak, Math.abs(d[i]));
        while (off < Math.min(d.length, buf.sampleRate * 0.15) && Math.abs(d[off]) < peak * 0.01) off++; // skip encoder padding
        rec.notes.push({ midi: +m, buf, off: off / buf.sampleRate, norm: 0.75 / (peak || 1) });
      }
      rec.notes.sort((a, b) => a.midi - b.midi);
      rec.ok = rec.notes.length > 0;
      return rec.ok;
    })().catch(() => { delete S.SAMPLES[id]; return false; });
    return rec.ready;
  };
  S.hasSamples = id => !!(S.SAMPLES[id] && S.SAMPLES[id].ok);

  function sampler(ctx, out, ins, t, dur, midi, vel) {
    const rec = S.SAMPLES[ins.id], v = ins.v || {};
    const voices = v.voices || [0], d = v.mute ? Math.min(dur, v.mute) : dur;
    for (const iv of voices) {
      const m = midi + iv;
      let n = rec.notes[0];
      for (const x of rec.notes) if (Math.abs(x.midi - m) < Math.abs(n.midi - m)) n = x;
      const s = ctx.createBufferSource(), g = ctx.createGain(), rate = Math.pow(2, (m - n.midi) / 12);
      s.buffer = n.buf; s.playbackRate.value = rate;
      if (v.det && iv) s.detune.value = v.det;
      const len = (n.buf.duration - n.off) / rate;
      if (ins.sus) { s.loop = true; s.loopStart = n.off + (n.buf.duration - n.off) * 0.45; s.loopEnd = n.buf.duration - 0.4; }
      const lv = vel * n.norm * (iv ? 0.7 : 1) * (ins.sg || 1);
      const end = ins.sus ? t + Math.max(d, 0.05) : Math.min(t + d, t + len), rel = ins.sus ? 0.25 : (v.rel || 0.12);
      g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(lv, t + 0.004);
      g.gain.setValueAtTime(lv, end); g.gain.setTargetAtTime(0, end, rel / 4);
      const st = t + (iv ? 0.003 * (1 + (iv % 5)) : 0);
      s.connect(g).connect(out); s.start(st, n.off); s.stop(end + rel * 1.6 + 0.05);
    }
  }

  S.CATS = ['Drums', 'Bass', 'Guitars', 'Keys', 'Synths', 'Strings', 'Brass & wind', 'Mallets & world', 'Choir & voice', 'Your voice'];

  S.play = function (ctx, out, instId, t, dur, midi, vel) {
    const ins = S.INST[instId]; if (!ins || ins.kind !== 'pitch') return;
    if (S.hasSamples(instId)) sampler(ctx, out, ins, t, dur, midi, vel);
    else ENGINES[ins.v.e](ctx, out, ins.v, t, dur, midi, vel);
  };
  S.drum = (ctx, out, type, t, vel, instId) => drum(ctx, out, type, t, vel, (S.INST[instId] || {}).kit || 'studio');

  /* ---------- effect buses ---------- */
  S.bus = function (ctx, dest, fx) {
    const input = ctx.createGain();
    const chain = (...nodes) => { let n = input; for (const x of nodes) n = n.connect(x); n.connect(dest); };
    const shaper = (k, hard) => { const s = ctx.createWaveShaper(); s.curve = curve(ctx, k, hard); s.oversample = '4x'; return s; };
    const gain = v => { const g = ctx.createGain(); g.gain.value = v; return g; };
    const mod = (rate, depth, delay, wet) => { // chorus / leslie
      const d = ctx.createDelay(0.1), l = ctx.createOscillator(), lg = ctx.createGain(), w = gain(wet);
      d.delayTime.value = delay; l.frequency.value = rate; lg.gain.value = depth; l.connect(lg).connect(d.delayTime); l.start();
      input.connect(dest); input.connect(d).connect(w).connect(dest);
    };
    switch (fx) {
      case 'crunchlite': chain(gain(2), shaper(2), gain(0.55)); break;
      case 'crunch': chain(gain(4), shaper(3), filt(ctx, 'lowpass', 4200), filt(ctx, 'peaking', 1600, 1), gain(0.32)); break;
      case 'crunchhot': chain(gain(9), shaper(3), filt(ctx, 'lowpass', 4200), gain(0.3)); break;
      case 'metal': { const scoop = filt(ctx, 'peaking', 750, 1); scoop.gain.value = -8; chain(filt(ctx, 'highpass', 90), gain(25), shaper(6), scoop, filt(ctx, 'lowpass', 3800), gain(0.22)); break; }
      case 'fuzz': chain(gain(20), shaper(12, true), filt(ctx, 'lowpass', 3000), gain(0.25)); break;
      case 'sitar': chain(gain(2.5), shaper(2.5), filt(ctx, 'peaking', 2500, 3), gain(0.5)); break;
      case 'wah': { const w = filt(ctx, 'bandpass', 1000, 4), l = ctx.createOscillator(), lg = ctx.createGain(); l.frequency.value = 2; lg.gain.value = 700; l.connect(lg).connect(w.frequency); l.start(); chain(w, gain(2)); break; }
      case 'chorus': mod(0.8, 0.003, 0.018, 0.6); break;
      case 'leslie': mod(5.5, 0.0015, 0.006, 0.7); break;
      case 'lofi': chain(shaper(2), filt(ctx, 'lowpass', 3200)); break;
      case 'radio': chain(filt(ctx, 'highpass', 450), filt(ctx, 'lowpass', 3200), gain(2), shaper(3), gain(0.6)); break;
      case 'phone': chain(filt(ctx, 'highpass', 900), filt(ctx, 'lowpass', 2600), gain(3), shaper(2), gain(0.5)); break;
      case 'mega': chain(filt(ctx, 'highpass', 600), filt(ctx, 'peaking', 1800, 1.5), gain(6), shaper(5), filt(ctx, 'lowpass', 4000), gain(0.3)); break;
      case 'robot': { const rm = ctx.createGain(), l = ctx.createOscillator(); rm.gain.value = 0; l.frequency.value = 55; l.connect(rm.gain); l.start(); chain(rm, gain(1.6)); break; }
      case 'echo': { const d = ctx.createDelay(1), fb = gain(0.38), w = gain(0.45); d.delayTime.value = 0.33; input.connect(dest); input.connect(d); d.connect(fb).connect(d); d.connect(w).connect(dest); break; }
      case 'hall': input.connect(dest); break; // the hall comes from a big reverb send
      default: input.connect(dest);
    }
    return input;
  };

  // A plate-ish reverb: decaying stereo noise as the impulse response.
  S.reverb = function (ctx) {
    const c = cache(ctx);
    if (!c.ir) {
      const sr = ctx.sampleRate, len = Math.round(sr * 2.6), b = ctx.createBuffer(2, len, sr);
      for (let ch = 0; ch < 2; ch++) { const d = b.getChannelData(ch); for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 3.2); }
      c.ir = b;
    }
    const conv = ctx.createConvolver(); conv.buffer = c.ir;
    const pre = ctx.createBiquadFilter(); pre.type = 'lowpass'; pre.frequency.value = 6000;
    pre.connect(conv); const out = ctx.createGain(); out.gain.value = 0.6; conv.connect(out);
    return { input: pre, output: out };
  };

  S.click = function (ctx, out, t, accent) {
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.frequency.value = accent ? 1760 : 1175;
    perc(g, t, accent ? 0.35 : 0.2, 0.001, 0.04);
    o.connect(g).connect(out); o.start(t); o.stop(t + 0.06);
  };

  if (typeof module !== 'undefined' && module.exports) module.exports = S;
  else root.MouthSynth = S;
})(this);
