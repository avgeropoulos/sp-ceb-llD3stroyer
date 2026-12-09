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
