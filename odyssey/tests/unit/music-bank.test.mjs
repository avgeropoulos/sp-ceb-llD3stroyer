// The pre-rendered music: the generated bank (js/audio/musicbank.js) against the Ogg Opus loops on disk
// (audio/music/*.ogg) and the briefs in spartan/tools/music/cues.json. Guards against a cue re-rendered
// without regenerating the bank (or the reverse), a hand-edited bank, a loop that no longer lands on whole
// 20 ms Opus frames, a cue over the true-peak ceiling, and the music's memory and download budgets.
// node --test odyssey/tests/unit/music-bank.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';
import { MUSICBANK } from '../../src/main/assets/game/js/audio/musicbank.js';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const GAME = path.resolve(HERE, '../../src/main/assets/game');
const MUSIC_DIR = path.join(GAME, 'audio/music');
const CUES = JSON.parse(fs.readFileSync(path.resolve(HERE, '../../../spartan/tools/music/cues.json') /* the Odyssey shares Thermopylae's soundtrack */, 'utf8'));
const CUE_NAMES = Object.keys(CUES).filter((k) => !k.startsWith('_'));
const SR = 48000;

// Budgets (spartan/tools/music/README.md, "Notes for the game"). A cue decodes to a 48 kHz float32
// AudioBuffer of samples x channels x 4 bytes; the game holds the playing cue and, during a crossfade, a
// 10 s copy of the one fading out, never two whole cues. It plays the mono variants (`file`); the stereo
// renders they were derived from (`fallback`) are only decoded if a mono file fails.
const CEILING_DBTP = -1.5;
const MAX_FILES_BYTES = 4 * 1048576; // the three .ogg files the game plays
const MAX_APK_BYTES = 6.5 * 1048576; // everything in audio/music (mono + stereo fallbacks)
const MAX_MONO_DECODED_BYTES = 24e6; // one decoded mono cue (battle, 120 s: 23 040 000 B)
const MAX_DECODED_BYTES = 48e6; // one decoded cue (battle, 120 s: 46 080 000 B)
const MAX_CROSSFADE_BYTES = 90e6; // the two largest cues at once (battle + lastStand: 87 859 200 B)

// Ogg's CRC-32 (polynomial 0x04C11DB7, not reflected, initial value 0).
const CRC = new Uint32Array(256);
for (let i = 0; i < 256; i++) {
  let r = i << 24;
  for (let k = 0; k < 8; k++) r = r & 0x80000000 ? (r << 1) ^ 0x04c11db7 : r << 1;
  CRC[i] = r >>> 0;
}
function oggCrc(page) {
  let c = 0;
  for (let i = 0; i < page.length; i++) c = ((c << 8) ^ CRC[((c >>> 24) ^ page[i]) & 255]) >>> 0;
  return c;
}

/** An Ogg Opus file's pages: { head, tags, preSkip, channels, version, rate, lastGranule, eos, pages }. */
function oggOpus(buf, where) {
  const out = { pages: 0, lastGranule: -1n, eos: false, head: null, tags: null };
  let pos = 0, cur = [];
  const packets = [];
  while (pos < buf.length) {
    assert.equal(buf.toString('latin1', pos, pos + 4), 'OggS', `${where}: Ogg page magic at byte ${pos}`);
    const flags = buf[pos + 5];
    const granule = buf.readBigInt64LE(pos + 6);
    const crc = buf.readUInt32LE(pos + 22);
    const segs = buf[pos + 26];
    let body = 0;
    for (let i = 0; i < segs; i++) body += buf[pos + 27 + i];
    const end = pos + 27 + segs + body;
    const page = Buffer.from(buf.subarray(pos, end));
    page.writeUInt32LE(0, 22);
    assert.equal(oggCrc(page), crc, `${where}: CRC of Ogg page ${out.pages}`);
    let d = pos + 27 + segs;
    for (let i = 0; i < segs && packets.length < 2; i++) {
      const len = buf[pos + 27 + i];
      cur.push(buf.subarray(d, d + len));
      d += len;
      if (len < 255) { packets.push(Buffer.concat(cur)); cur = []; }
    }
    if (granule >= 0n) out.lastGranule = granule;
    out.eos = !!(flags & 4);
    out.pages++;
    pos = end;
  }
  assert.equal(pos, buf.length, `${where}: the last page ends at the end of the file`);
  const [head, tags] = packets;
  assert.equal(head.toString('latin1', 0, 8), 'OpusHead', `${where}: OpusHead`);
  out.version = head[8];
  out.channels = head[9];
  out.preSkip = head.readUInt16LE(10);
  out.rate = head.readUInt32LE(12);
  assert.equal(tags.toString('latin1', 0, 8), 'OpusTags', `${where}: OpusTags`);
  out.tags = {};
  let p = 8;
  p += 4 + tags.readUInt32LE(p);
  const count = tags.readUInt32LE(p);
  p += 4;
  for (let i = 0; i < count; i++) {
    const len = tags.readUInt32LE(p);
    const s = tags.toString('utf8', p + 4, p + 4 + len);
    const eq = s.indexOf('=');
    out.tags[s.slice(0, eq).toUpperCase()] = s.slice(eq + 1);
    p += 4 + len;
  }
  return out;
}

/** Quarter notes in a loop from its METER map ('4/4' or e.g. '4/4,5/4@21,4/4@29') and BARS. */
function quarterNotes(meter, bars) {
  const sigs = meter.split(',').map((part, i) => {
    const [sig, at] = part.split('@');
    const [num, den] = sig.split('/').map(Number);
    return { bar: at ? Number(at) : 1, num, den, i };
  });
  assert.equal(sigs[0].bar, 1, `meter map ${meter} starts at bar 1`);
  let q = 0;
  for (let b = 1; b <= bars; b++) {
    const s = sigs.filter((x) => x.bar <= b).pop();
    q += (4 * s.num) / s.den;
  }
  return q;
}

test('the bank is frozen generated data covering exactly the cues of cues.json', () => {
  const src = fs.readFileSync(path.join(GAME, 'js/audio/musicbank.js'), 'utf8');
  assert.ok(src.startsWith('// GENERATED by spartan/tools/music/render.mjs. Do not edit by hand.\n'));
  // The mono variants are derived by hand: the header records how.
  assert.ok(src.includes('ffmpeg -i title.ogg -af "pan=mono|c0=0.5*c0+0.5*c1" -c:a libopus'), 'the derivation command');
  assert.ok(Object.isFrozen(MUSICBANK));
  assert.deepEqual(Object.keys(MUSICBANK).sort(), [...CUE_NAMES].sort());
  for (const e of Object.values(MUSICBANK)) {
    assert.ok(Object.isFrozen(e));
    assert.deepEqual(Object.keys(e), ['file', 'dur', 'samples', 'bpm', 'lufs', 'channels', 'fallback']);
  }
  // Nothing in audio/music that the bank does not play or fall back to (it would only bloat the APK).
  const used = new Set(Object.values(MUSICBANK).flatMap((e) => [e.file, e.fallback]).map((f) => path.basename(f)));
  assert.deepEqual(fs.readdirSync(MUSIC_DIR).filter((f) => !used.has(f)), [], 'unused files in audio/music');
});

test('every cue is a seamless mono Ogg Opus loop, with its stereo original as the fallback, whose length, tempo and loudness match the bank', () => {
  for (const [name, e] of Object.entries(MUSICBANK)) {
    assert.equal(e.channels, 1, `${name}: the bank's file is mono`);
    for (const [file, channels, cue] of [[e.file, 1, `${name} (mono)`], [e.fallback, 2, `${name} (stereo fallback)`]]) {
      assert.equal(file, `audio/music/${name}${channels === 1 ? '.mono' : ''}.ogg`, `${cue}: file`);
      const full = path.join(GAME, file);
      assert.ok(fs.existsSync(full), `${cue}: ${file} is missing`);
      const o = oggOpus(fs.readFileSync(full), cue);
      assert.equal(o.version, 1, `${cue}: OpusHead version`);
      assert.equal(o.channels, channels, `${cue}: ${channels} channel(s) (OpusHead byte 9)`);
      assert.equal(o.rate, SR, `${cue}: encoded from 48 kHz`);
      assert.ok(o.eos, `${cue}: the last page carries EOS`);
      const len = Number(o.lastGranule - BigInt(o.preSkip));
      assert.equal(len, e.samples, `${cue}: the file decodes to ${len} samples, the bank says ${e.samples}`);
      assert.equal(Math.round(e.dur * SR), e.samples, `${cue}: dur ${e.dur} s vs samples ${e.samples}`);
      assert.equal(Number(o.tags.LOOPLENGTH), e.samples, `${cue}: LOOPLENGTH tag`);
      assert.equal(Number(o.tags.LOOPSTART), 0, `${cue}: LOOPSTART tag`);
      assert.equal(e.samples % 960, 0, `${cue}: the loop is whole 20 ms Opus frames (a packet loop)`);
      assert.equal(o.tags.LOOPMODE, 'packet-loop', `${cue}: LOOPMODE`);
      const [lo, hi] = CUES[name].loopSeconds;
      assert.ok(e.dur >= lo && e.dur <= hi, `${cue}: ${e.dur} s outside the brief's ${lo}-${hi} s`);
      if (CUES[name].bpm) assert.ok(e.bpm >= CUES[name].bpm[0] && e.bpm <= CUES[name].bpm[1], `${cue}: bpm ${e.bpm}`);
      assert.equal(Number(o.tags.BPM), e.bpm, `${cue}: BPM tag`);
      // The bar grid (METER map, BARS, BEATS at BPM) adds up to the loop.
      const q = quarterNotes(o.tags.METER, Number(o.tags.BARS));
      assert.equal(q, Number(o.tags.BEATS), `${cue}: BEATS tag vs METER ${o.tags.METER} x BARS ${o.tags.BARS}`);
      assert.equal(Math.round((q * 60 / e.bpm) * SR), e.samples, `${cue}: ${q} quarter notes at ${e.bpm} bpm vs ${e.samples} samples`);
      assert.ok(Math.abs(Number(o.tags.LUFS) - e.lufs) <= 0.05, `${cue}: LUFS tag ${o.tags.LUFS} vs bank ${e.lufs}`);
      // TRUEPEAK_DBTP is the decoded file's true peak (master.py measures it after encoding). The mono
      // file inherits its original's tags: an equal-gain down-mix peaks no higher, |L+R|/2 <= max(|L|,|R|).
      assert.ok(Number.isFinite(Number(o.tags.TRUEPEAK_DBTP)), `${cue}: TRUEPEAK_DBTP tag`);
      assert.ok(Number(o.tags.TRUEPEAK_DBTP) <= CEILING_DBTP, `${cue}: true peak ${o.tags.TRUEPEAK_DBTP} dBTP over ${CEILING_DBTP}`);
    }
    // The mono variant costs no more download than the stereo it came from.
    const [m, st] = [e.file, e.fallback].map((f) => fs.statSync(path.join(GAME, f)).size);
    assert.ok(m <= st, `${name}: mono ${m} B vs stereo ${st} B`);
  }
  // One common level, so a crossfade does not jump.
  const lufs = Object.values(MUSICBANK).map((e) => e.lufs);
  assert.ok(Math.max(...lufs) - Math.min(...lufs) <= 0.5, `loudness spread ${lufs.join(', ')}`);
});

test('the music stays inside its download and memory budgets', () => {
  const entries = Object.values(MUSICBANK);
  const size = (f) => fs.statSync(path.join(GAME, f)).size;
  const played = entries.reduce((s, e) => s + size(e.file), 0);
  assert.ok(played <= MAX_FILES_BYTES, `the played music is ${played} bytes`);
  const all = entries.reduce((s, e) => s + size(e.file) + size(e.fallback), 0);
  assert.ok(all <= MAX_APK_BYTES, `audio/music is ${all} bytes`);
  const mono = entries.map((e) => e.samples * e.channels * 4).sort((a, b) => b - a);
  assert.ok(mono[0] <= MAX_MONO_DECODED_BYTES, `the largest cue decodes to ${mono[0]} bytes`);
  // A stereo fallback, should it be needed, still fits the old budgets.
  const decoded = entries.map((e) => e.samples * 2 * 4).sort((a, b) => b - a);
  assert.ok(decoded[0] <= MAX_DECODED_BYTES, `the largest stereo fallback decodes to ${decoded[0]} bytes`);
  assert.ok(decoded[0] + (decoded[1] || 0) <= MAX_CROSSFADE_BYTES, `a crossfade holds ${decoded[0] + decoded[1]} bytes`);
});

/** A file decoded by ffmpeg to interleaved float32 at 48 kHz, or null without ffmpeg. */
function ffDecode(file) {
  const r = spawnSync('ffmpeg', ['-v', 'error', '-i', path.join(GAME, file), '-f', 'f32le', '-acodec', 'pcm_f32le', '-ar', String(SR), '-'], { maxBuffer: 64e6 });
  if (r.error || r.status !== 0) return null;
  return new Float32Array(r.stdout.buffer, r.stdout.byteOffset, r.stdout.length / 4);
}

/** Largest sample step across `n` samples either side of the wrap (x[N-1] → x[0]). */
function wrapStep(x, n) {
  let max = 0;
  const N = x.length;
  for (let i = N - n; i < N + n - 1; i++) max = Math.max(max, Math.abs(x[(i + 1) % N] - x[i % N]));
  return max;
}

const hasFfmpeg = !spawnSync('ffmpeg', ['-version']).error;
test('each mono file decodes to exactly its loop, as seamless as the down-mix of its stereo original', { skip: !hasFfmpeg && 'no ffmpeg' }, () => {
  for (const [name, e] of Object.entries(MUSICBANK)) {
    const m = ffDecode(e.file), st = ffDecode(e.fallback);
    assert.ok(m && st, `${name}: decoded`);
    assert.ok(m.length >= e.samples && m.length < e.samples + 960, `${name}: ${m.length} samples, the bank says ${e.samples}`);
    assert.equal(st.length, 2 * m.length, `${name}: the same length as the stereo`);
    const d = new Float32Array(m.length);
    for (let i = 0; i < d.length; i++) d[i] = 0.5 * (st[2 * i] + st[2 * i + 1]);
    // No click at the wrap (encoder pre-roll at the file start would make one): the largest step in the
    // 256 samples across the seam, and in the 2 s after it, at most twice the down-mix's own.
    for (const n of [128, SR]) {
      const a = wrapStep(m.subarray(0, e.samples), n), b = wrapStep(d.subarray(0, e.samples), n);
      assert.ok(a <= 2 * b, `${name}: step at the wrap ${a.toFixed(5)} vs the down-mix's ${b.toFixed(5)} (±${n} samples)`);
    }
    // An equal-gain down-mix: the same level as (L+R)/2, not 3 dB over it.
    let em = 0, ed = 0;
    for (let i = 0; i < d.length; i += 7) {
      em += m[i] * m[i];
      ed += d[i] * d[i];
    }
    const db = 10 * Math.log10(em / ed);
    assert.ok(Math.abs(db) < 0.5, `${name}: ${db.toFixed(2)} dB against the down-mix`);
  }
});
