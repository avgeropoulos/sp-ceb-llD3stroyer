/* Mouth Band instruments: drum kits, basses and guitars built from Web Audio, no samples. */
(function (root) {
  'use strict';
  const S = {};
  const per = new WeakMap(); // per-AudioContext caches
  const cache = ctx => { if (!per.has(ctx)) per.set(ctx, { ks: new Map(), noise: null, curves: {} }); return per.get(ctx); };
  const hz = m => 440 * Math.pow(2, (m - 69) / 12);

  function noiseBuf(ctx) {
    const c = cache(ctx);
    if (!c.noise) {
      const b = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate), d = b.getChannelData(0);
      for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      c.noise = b;
    }
    return c.noise;
  }
  function env(ctx, g, t, peak, a, d) {
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(peak, t + a);
    g.gain.exponentialRampToValueAtTime(0.0001, t + a + d);
  }
  function noise(ctx, t, dur) {
    const s = ctx.createBufferSource(); s.buffer = noiseBuf(ctx);
    s.start(t, Math.random() * 0.5); s.stop(t + dur); return s;
  }
  function curve(ctx, k) {
    const c = cache(ctx);
    if (!c.curves[k]) {
      const n = 1024, a = new Float32Array(n);
      for (let i = 0; i < n; i++) { const x = i / (n - 1) * 2 - 1; a[i] = Math.tanh(k * x) / Math.tanh(k); }
      c.curves[k] = a;
    }
    return c.curves[k];
  }

  /* ---------- drums ---------- */
  S.KITS = {
    studio: { label: 'Studio kit' },
    e808: { label: '808' },
    lofi: { label: 'Lo-fi' },
  };

  S.drum = function (ctx, out, type, t, vel, kit) {
    vel = Math.max(0.15, vel);
    if (type === 'kick') {
      const o = ctx.createOscillator(), g = ctx.createGain();
      const long = kit === 'e808';
      o.frequency.setValueAtTime(long ? 110 : 160, t);
      o.frequency.exponentialRampToValueAtTime(long ? 42 : 48, t + (long ? 0.18 : 0.11));
      env(ctx, g, t, vel, 0.003, long ? 0.75 : 0.32);
      o.connect(g).connect(out); o.start(t); o.stop(t + 0.9);
      if (!long) { // beater click
        const n = noise(ctx, t, 0.02), f = ctx.createBiquadFilter(), ng = ctx.createGain();
        f.type = 'highpass'; f.frequency.value = 2500; env(ctx, ng, t, vel * 0.3, 0.001, 0.015);
        n.connect(f).connect(ng).connect(out);
      }
    } else if (type === 'snare') {
      const n = noise(ctx, t, 0.35), f = ctx.createBiquadFilter(), g = ctx.createGain();
      f.type = kit === 'lofi' ? 'bandpass' : 'highpass'; f.frequency.value = kit === 'e808' ? 1800 : 1200;
      env(ctx, g, t, vel * (kit === 'e808' ? 0.5 : 0.7), 0.002, kit === 'e808' ? 0.14 : 0.22);
      n.connect(f).connect(g).connect(out);
      const o = ctx.createOscillator(), og = ctx.createGain();
      o.type = 'triangle'; o.frequency.setValueAtTime(kit === 'e808' ? 240 : 190, t);
      o.frequency.exponentialRampToValueAtTime(140, t + 0.08);
      env(ctx, og, t, vel * 0.55, 0.002, 0.1);
      o.connect(og).connect(out); o.start(t); o.stop(t + 0.2);
    } else {
      const n = noise(ctx, t, 0.12), f = ctx.createBiquadFilter(), g = ctx.createGain();
      f.type = 'highpass'; f.frequency.value = kit === 'lofi' ? 5000 : 7500;
      env(ctx, g, t, vel * 0.35, 0.001, kit === 'e808' ? 0.07 : 0.05);
      n.connect(f).connect(g).connect(out);
    }
  };

  /* ---------- plucked strings (Karplus-Strong, rendered once per pitch) ---------- */
  function pluck(ctx, midi, opt) {
    const key = midi + '|' + opt.id, c = cache(ctx);
    if (c.ks.has(key)) return c.ks.get(key);
    const sr = ctx.sampleRate, len = Math.round(sr * opt.len), b = ctx.createBuffer(1, len, sr), y = b.getChannelData(0);
    const P = sr / hz(midi) - 0.5, Pi = Math.floor(P), fr = P - Pi;
    let lp = 0;
    for (let i = 0; i <= Pi + 1 && i < len; i++) { // filtered noise excitation, softer for low tone
      lp += (Math.random() * 2 - 1 - lp) * opt.bright; y[i] = lp;
    }
    for (let i = Pi + 2; i < len; i++) {
      const a = y[i - Pi] * (1 - fr) + y[i - Pi - 1] * fr, bb = y[i - Pi - 1] * (1 - fr) + y[i - Pi - 2] * fr;
      y[i] = opt.decay * 0.5 * (a + bb);
    }
    let pk = 0; for (let i = 0; i < len; i++) pk = Math.max(pk, Math.abs(y[i]));
    for (let i = 0; i < len; i++) y[i] /= pk || 1;
    c.ks.set(key, b);
    return b;
  }
  function playBuf(ctx, out, buf, t, dur, vel, rel) {
    const s = ctx.createBufferSource(), g = ctx.createGain();
    s.buffer = buf;
    const end = Math.min(t + dur, t + buf.duration);
    g.gain.setValueAtTime(vel, t);
    g.gain.setValueAtTime(vel, end);
    g.gain.exponentialRampToValueAtTime(0.0001, end + rel);
    s.connect(g).connect(out); s.start(t); s.stop(end + rel + 0.02);
  }

  /* ---------- bass ---------- */
  S.BASSES = {
    finger: { label: 'Finger bass' },
    synth: { label: 'Synth bass' },
    sub: { label: '808 sub' },
  };
  S.bass = function (ctx, out, sound, t, dur, midi, vel) {
    if (sound === 'finger') {
      playBuf(ctx, out, pluck(ctx, midi, { id: 'fb', len: 2.5, bright: 0.25, decay: 0.997 }), t, dur, vel * 0.9, 0.06);
    } else if (sound === 'synth') {
      const o = ctx.createOscillator(), f = ctx.createBiquadFilter(), g = ctx.createGain();
      o.type = 'sawtooth'; o.frequency.value = hz(midi);
      f.type = 'lowpass'; f.Q.value = 7;
      f.frequency.setValueAtTime(hz(midi) * 10, t); f.frequency.exponentialRampToValueAtTime(hz(midi) * 1.5, t + 0.25);
      g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vel * 0.45, t + 0.005);
      g.gain.setValueAtTime(vel * 0.45, t + dur); g.gain.exponentialRampToValueAtTime(0.0001, t + dur + 0.05);
      o.connect(f).connect(g).connect(out); o.start(t); o.stop(t + dur + 0.08);
    } else {
      const o = ctx.createOscillator(), g = ctx.createGain(), sh = ctx.createWaveShaper();
      o.frequency.setValueAtTime(hz(midi) * 1.5, t); o.frequency.exponentialRampToValueAtTime(hz(midi), t + 0.04);
      sh.curve = curve(ctx, 2);
      g.gain.setValueAtTime(0.0001, t); g.gain.exponentialRampToValueAtTime(vel * 0.8, t + 0.004);
      g.gain.setValueAtTime(vel * 0.8, t + dur); g.gain.exponentialRampToValueAtTime(0.0001, t + dur + 0.12);
      o.connect(sh).connect(g).connect(out); o.start(t); o.stop(t + dur + 0.15);
    }
  };

  /* ---------- guitar ---------- */
  S.GUITARS = {
    clean: { label: 'Clean' },
    crunch: { label: 'Crunch' },
    power: { label: 'Power chords' },
    nylon: { label: 'Nylon' },
  };
  // Distortion and cabinet live on the track bus, so build them once per track input.
  S.guitarBus = function (ctx, dest, sound) {
    const input = ctx.createGain();
    if (sound === 'crunch' || sound === 'power') {
      const pre = ctx.createGain(), sh = ctx.createWaveShaper(), cab = ctx.createBiquadFilter(), cab2 = ctx.createBiquadFilter(), post = ctx.createGain();
      pre.gain.value = sound === 'power' ? 9 : 4; sh.curve = curve(ctx, 3); sh.oversample = '4x';
      cab.type = 'lowpass'; cab.frequency.value = 4200; cab2.type = 'peaking'; cab2.frequency.value = 1600; cab2.gain.value = 4;
      post.gain.value = 0.32;
      input.connect(pre).connect(sh).connect(cab).connect(cab2).connect(post).connect(dest);
    } else input.connect(dest);
    return input;
  };
  S.guitar = function (ctx, out, sound, t, dur, midi, vel) {
    const opt = sound === 'nylon' ? { id: 'ny', len: 2.5, bright: 0.35, decay: 0.996 }
      : { id: 'eg', len: 3, bright: 0.7, decay: 0.998 };
    const voices = sound === 'power' ? [0, 7, 12] : [0];
    for (const v of voices) playBuf(ctx, out, pluck(ctx, midi + v, opt), t + v * 0.0015, dur, vel * (v ? 0.7 : 1) * 0.6, 0.08);
  };

  S.click = function (ctx, out, t, accent) {
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.frequency.value = accent ? 1760 : 1175;
    env(ctx, g, t, accent ? 0.35 : 0.2, 0.001, 0.04);
    o.connect(g).connect(out); o.start(t); o.stop(t + 0.06);
  };

  if (typeof module !== 'undefined' && module.exports) module.exports = S;
  else root.MouthSynth = S;
})(this);
