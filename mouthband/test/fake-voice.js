// Fake "mouth" recordings for testing: beatbox sounds and humming.
const SR = 44100;
function noise(){return Math.random()*2-1}
function bp(x, sr, lo, hi){ // crude: highpass then lowpass one-pole cascades
  const y=new Float32Array(x.length); let a=Math.exp(-2*Math.PI*hi/sr), l=0, h=0, px=0, b=Math.exp(-2*Math.PI*lo/sr);
  for(let i=0;i<x.length;i++){ h=b*(h+x[i]-px); px=x[i]; l=(1-a)*h+a*l; y[i]=l;} return y; }
function beatbox(pattern, bpm, bars){ // pattern: string of 16 chars per bar: k s h .
  const step=60/bpm/4, len=Math.ceil((bars*16*step+0.5)*SR), x=new Float32Array(len);
  for(let b=0;b<bars;b++) for(let i=0;i<16;i++){
    const c=pattern[i%pattern.length]; if(c==='.')continue;
    const t0=Math.round(((b*16+i)*step + (Math.random()-.5)*0.03)*SR);
    const n=Math.round(0.15*SR); let buf=new Float32Array(n);
    for(let j=0;j<n;j++){const t=j/SR;
      if(c==='k'){ buf[j]= Math.sin(2*Math.PI*(70*t+ 60*(1-Math.exp(-t*30))/30))*Math.exp(-t*18)*0.8 + noise()*0.05*Math.exp(-t*80);}
      else if(c==='s'){ buf[j]= noise()*Math.exp(-t*25)*0.6; }
      else { buf[j]= noise()*Math.exp(-t*40)*0.4; }
    }
    if(c==='s') buf=bp(buf,SR,700,3000); if(c==='h') buf=bp(buf,SR,5000,16000);
    for(let j=0;j<n;j++) if(t0+j<len) x[t0+j]+=buf[j]*(c==='s'?2.5:c==='h'?2:1);
  }
  for(let i=0;i<len;i++) x[i]+=noise()*0.002;
  return x;
}
function hum(notes, bpm){ // notes: [[midi, startStep, lenSteps]]
  const step=60/bpm/4; const end=Math.max(...notes.map(n=>n[1]+n[2]))*step+0.5;
  const x=new Float32Array(Math.ceil(end*SR)); 
  for(const [m,s,l] of notes){ const f=440*2**((m-69)/12); const t0=s*step+(Math.random()-.5)*0.03, dur=l*step*0.85;
    let ph=0; for(let j=0;j<dur*SR;j++){ const t=j/SR; const ff=f*(1+0.006*Math.sin(2*Math.PI*5.5*t))*(t<0.03? 0.97+t: 1);
      ph+=2*Math.PI*ff/SR; let v=0; for(let h=1;h<=8;h++) v+=Math.sin(h*ph)/(h*h**0.3);
      const env=Math.min(1,t/0.02)*Math.min(1,(dur-t)/0.03); const i=Math.round(t0*SR)+j; if(i<x.length) x[i]+=v*env*0.25; } }
  for(let i=0;i<x.length;i++) x[i]+=noise()*0.003;
  return x;
}
function wav(x){const b=Buffer.alloc(44+x.length*2);b.write('RIFF',0);b.writeUInt32LE(36+x.length*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);for(let i=0;i<x.length;i++)b.writeInt16LE(Math.max(-32767,Math.min(32767,Math.round(x[i]*32767))),44+i*2);return b;}
module.exports={SR,beatbox,hum,wav};

/* ---- harder, more human voices: consonant + vowel beatbox, scooped wobbly humming ---- */
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const nz = () => rnd() * 2 - 1;
function reson(x, f, bw) { // two-pole resonator (formant)
  const r = Math.exp(-Math.PI * bw / SR), c = 2 * r * Math.cos(2 * Math.PI * f / SR), y = new Float32Array(x.length);
  for (let i = 0; i < x.length; i++) y[i] = x[i] + c * (y[i - 1] || 0) - r * r * (y[i - 2] || 0);
  let m = 0; for (const v of y) m = Math.max(m, Math.abs(v)); for (let i = 0; i < y.length; i++) y[i] /= m || 1; return y;
}
function band(x, lo, hi) { return bp(x, SR, lo, hi); }
function glottal(n, f0, glide) { // pulse train with a pitch glide
  const y = new Float32Array(n); let ph = 0;
  for (let i = 0; i < n; i++) { const f = f0 * (glide ? glide(i / SR) : 1); ph += f / SR; if (ph >= 1) { ph -= 1; y[i] = 1; } }
  return y;
}
function vowel(n, f0, F, glide) { const g = glottal(n, f0, glide); let out = new Float32Array(n); for (const [f, bw, a] of F) { const r = reson(g, f, bw); for (let i = 0; i < n; i++) out[i] += r[i] * a; } return out; }
function env(n, att, dec) { const e = new Float32Array(n); for (let i = 0; i < n; i++) { const t = i / SR; e[i] = Math.min(1, t / att) * Math.exp(-t * dec); } return e; }
function sound(c, f0) {
  const n = Math.round(0.2 * SR), out = new Float32Array(n), add = (x, at, g) => { const o = Math.round(at * SR); for (let i = 0; i < x.length && o + i < n; i++) out[o + i] += x[i] * g; };
  const noise = m => Float32Array.from({ length: Math.round(m * SR) }, nz);
  const mul = (a, b) => a.map((v, i) => v * (b[i] || 0));
  if (c === 'k') { // "boom": lip burst then a hummed "oom"
    add(mul(band(noise(0.012), 40, 900), env(Math.round(0.012 * SR), 0.001, 200)), 0, 0.9);
    const v = vowel(Math.round(0.17 * SR), f0 * 0.75, [[300, 80, 1], [800, 120, 0.2]], t => 1 - 0.15 * t);
    add(mul(v, env(v.length, 0.006, 14)), 0.004, 0.8);
  } else if (c === 's') { // "ka": velar burst then the vowel "a"
    add(mul(band(noise(0.02), 1200, 4500), env(Math.round(0.02 * SR), 0.001, 120)), 0, 1);
    const v = vowel(Math.round(0.12 * SR), f0, [[800, 90, 1], [1200, 110, 0.7], [2600, 160, 0.25]]);
    add(mul(v, env(v.length, 0.01, 22)), 0.028, 0.55);
  } else if (c === 'p') { // "psh"
    add(mul(band(noise(0.18), 1500, 6000), env(Math.round(0.18 * SR), 0.004, 16)), 0, 0.9);
  } else { // "ts": t burst then hiss
    add(mul(band(noise(0.006), 3000, 9000), env(Math.round(0.006 * SR), 0.0005, 400)), 0, 1);
    add(mul(band(noise(0.1), 5500, 11000), env(Math.round(0.1 * SR), 0.002, 35)), 0.004, 0.8);
  }
  return out;
}
// pattern chars: k (boom), s (ka), p (psh), h (ts), . rest
function beatboxReal(pattern, bpm, bars, o = {}) {
  const step = 60 / bpm / 4, len = Math.ceil((bars * 16 * step + 0.6) * SR), x = new Float32Array(len), f0 = o.f0 || 140;
  for (let b = 0; b < bars; b++) for (let i = 0; i < 16; i++) {
    const c = pattern[i % pattern.length]; if (c === '.') continue;
    const t0 = Math.round(((b * 16 + i) * step + (rnd() - 0.5) * 0.04) * SR), g = Math.pow(10, (rnd() - 0.5) * (o.db || 10) / 20);
    const s = sound(c, f0 * (0.9 + rnd() * 0.2));
    for (let j = 0; j < s.length && t0 + j < len; j++) x[t0 + j] += s[j] * g * 0.5;
  }
  for (let i = 0; i < len; i++) x[i] += nz() * (o.noise || 0.004);
  if (o.muffled) { // a Bluetooth headset or a covered mic: nothing above about 3.5 kHz
    let y = x; for (let k = 0; k < 4; k++) y = bp(y, SR, 60, 3500); return y;
  }
  return o.phone ? bp(x, SR, 120, 7500) : x;
}
function humReal(notes, bpm, o = {}) { // "doo" per note, with a scoop up, vibrato and breath
  const step = 60 / bpm / 4, end = Math.max(...notes.map(n => n[1] + n[2])) * step + 0.6, x = new Float32Array(Math.ceil(end * SR));
  for (const [m, s, l] of notes) {
    const f = 440 * 2 ** ((m - 69) / 12), t0 = s * step + (rnd() - 0.5) * 0.05, dur = l * step * (0.7 + rnd() * 0.2), n = Math.round(dur * SR);
    const sc = 1 + rnd(), vib = 0.3 + rnd() * 0.3;
    const glide = t => 2 ** ((-sc * Math.exp(-t / 0.035) + vib * Math.sin(2 * Math.PI * 5.5 * t) * Math.min(1, t / 0.15)) / 12);
    const v = vowel(n, f, [[320, 80, 1], [900, 120, 0.25]], glide);
    const g = Math.pow(10, (rnd() - 0.5) * 8 / 20) * 0.6, o0 = Math.round(t0 * SR);
    for (let i = 0; i < n; i++) { const t = i / SR, e = Math.min(1, t / 0.025) * Math.min(1, (dur - t) / 0.05); if (o0 + i < x.length) x[o0 + i] += (v[i] + nz() * 0.04) * e * g; }
  }
  for (let i = 0; i < x.length; i++) x[i] += nz() * (o.noise || 0.003);
  return x;
}
module.exports.beatboxReal = beatboxReal; module.exports.humReal = humReal; module.exports.reseed = s => { seed = s; };
