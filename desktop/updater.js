/* Mouth Band desktop updates, from the "mouth-band" GitHub release.
 *
 * Two kinds of update:
 * - The studio itself (the web app: index.html, engine.js, synth.js) is published as one JSON
 *   pack. The app downloads it, checks every file's SHA-256, keeps it under its own data folder
 *   and loads it from there: an update takes a second and needs no reinstall.
 * - The real instrument recordings (sounds/*.json, about 15 MB) are a separate pack that is
 *   downloaded only when they change, and kept next to the studio.
 * - The app around it (this Electron shell) changes rarely. When it does, the app downloads the
 *   new installer for this computer and starts it (Windows), replaces itself (Linux AppImage),
 *   or opens the new disk image to drag into Applications (Mac).
 *
 * No Electron imports here, so tests can run it under plain Node.
 */
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const RELEASE = 'https://github.com/avgeropoulos/sp-ceb-llD3stroyer/releases';
const CHANNEL = process.env.MOUTHBAND_UPDATE_URL || `${RELEASE}/download/mouth-band`;
const PAGE = `${RELEASE}/tag/mouth-band`;

class Updater {
  /** @param {{dataDir:string, bundledDir:string, info:{web:number, shell:number, sounds?:string}, fetch:Function}} o */
  constructor(o) {
    this.dataDir = path.join(o.dataDir, 'web');
    this.soundRoot = path.join(o.dataDir, 'sounds');
    this.bundledDir = o.bundledDir;
    this.info = o.info;
    this.fetch = o.fetch;
  }

  /** The studio pack in use: a downloaded one if it is newer than the one inside the app. */
  current() {
    try {
      const cur = JSON.parse(fs.readFileSync(path.join(this.dataDir, 'current.json'), 'utf8'));
      const dir = path.join(this.dataDir, 'v' + cur.version);
      if (cur.version > this.info.web && fs.existsSync(path.join(dir, 'index.html'))) return { version: cur.version, dir };
    } catch (e) { /* none downloaded yet */ }
    return { version: this.info.web, dir: this.bundledDir };
  }

  /** Where the instrument recordings are: downloaded ones if they came with a newer studio than this app's. */
  soundsDir() {
    try {
      const cur = JSON.parse(fs.readFileSync(path.join(this.soundRoot, 'current.json'), 'utf8'));
      const dir = path.join(this.soundRoot, cur.hash);
      if (cur.web > this.info.web && cur.hash !== this.info.sounds && fs.existsSync(dir)) return { hash: cur.hash, dir };
    } catch (e) { /* none downloaded */ }
    return { hash: this.info.sounds || '', dir: path.join(this.bundledDir, 'sounds') };
  }

  /** Downloads the recordings if the channel has different ones. */
  async installSounds(remote, progress) {
    if (!remote.sounds || remote.sounds === this.soundsDir().hash) return false;
    const pack = JSON.parse((await this.download(`${CHANNEL}/mouthband-sounds.json`, progress)).toString('utf8'));
    if (pack.hash !== remote.sounds || !pack.files) throw new Error('the sound update is damaged');
    const dir = path.join(this.soundRoot, pack.hash), tmp = dir + '.part';
    fs.rmSync(tmp, { recursive: true, force: true });
    fs.mkdirSync(tmp, { recursive: true });
    for (const [name, f] of Object.entries(pack.files)) {
      if (!/^[\w.-]+\.json$/.test(name)) throw new Error('the sound update has a bad file name');
      const data = Buffer.from(f.b64, 'base64');
      if (crypto.createHash('sha256').update(data).digest('hex') !== f.sha256) throw new Error('the sound update is damaged');
      fs.writeFileSync(path.join(tmp, name), data);
    }
    fs.rmSync(dir, { recursive: true, force: true });
    fs.renameSync(tmp, dir);
    fs.writeFileSync(path.join(this.soundRoot, 'current.json'), JSON.stringify({ hash: pack.hash, web: remote.web }));
    for (const d of fs.readdirSync(this.soundRoot)) {
      if (d !== pack.hash && d !== 'current.json') fs.rmSync(path.join(this.soundRoot, d), { recursive: true, force: true });
    }
    return true;
  }

  async json(url) {
    const r = await this.fetch(url + '?t=' + Date.now(), { cache: 'no-store' });
    if (!r.ok) throw new Error('GitHub answered ' + r.status);
    return r.json();
  }

  /** What the update channel offers, compared with what is installed. */
  async check() {
    const remote = await this.json(`${CHANNEL}/mouthband-desktop.json`);
    const web = this.current().version;
    return {
      remote,
      web,
      shell: this.info.shell,
      shellUpdate: remote.shell > this.info.shell,
      webUpdate: remote.web > web && (remote.needsShell || 0) <= this.info.shell,
    };
  }

  /** Downloads a file into memory, reporting 0..100. */
  async download(url, progress) {
    const r = await this.fetch(url, { cache: 'no-store' });
    if (!r.ok) throw new Error('GitHub answered ' + r.status);
    const total = +r.headers.get('content-length') || 0, chunks = [];
    let got = 0, last = -1;
    const reader = r.body.getReader();
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      chunks.push(Buffer.from(value)); got += value.length;
      const pct = total ? Math.floor(got * 100 / total) : 0;
      if (pct !== last) { last = pct; progress(pct); }
    }
    if (total && got !== total) throw new Error('the download is incomplete');
    return Buffer.concat(chunks);
  }

  /** Downloads, checks and switches to the newest studio pack. Returns its version. */
  async installWeb(progress) {
    const pack = JSON.parse((await this.download(`${CHANNEL}/mouthband-web.json`, progress)).toString('utf8'));
    if (!pack.files || !pack.files['index.html']) throw new Error('the update is damaged');
    if ((pack.needsShell || 0) > this.info.shell) throw new Error('this update needs the new app');
    const dir = path.join(this.dataDir, 'v' + pack.version), tmp = dir + '.part';
    fs.rmSync(tmp, { recursive: true, force: true });
    fs.mkdirSync(tmp, { recursive: true });
    for (const [name, f] of Object.entries(pack.files)) {
      if (!/^[\w.-]+$/.test(name)) throw new Error('the update has a bad file name');
      const data = Buffer.from(f.b64, 'base64');
      if (crypto.createHash('sha256').update(data).digest('hex') !== f.sha256) throw new Error('the update is damaged');
      fs.writeFileSync(path.join(tmp, name), data);
    }
    fs.rmSync(dir, { recursive: true, force: true });
    fs.renameSync(tmp, dir);
    fs.writeFileSync(path.join(this.dataDir, 'current.json'), JSON.stringify({ version: pack.version }));
    for (const d of fs.readdirSync(this.dataDir)) { // keep only the pack in use
      if (d.startsWith('v') && d !== 'v' + pack.version) fs.rmSync(path.join(this.dataDir, d), { recursive: true, force: true });
    }
    return pack.version;
  }

  /** The new app for this computer: downloads it next to `tmpDir` and returns where it is. */
  async downloadShell(remote, platform, arch, tmpDir, progress) {
    const a = remote.assets || {};
    const name = platform === 'win32' ? a.win : platform === 'darwin' ? (arch === 'arm64' ? a.macArm : a.macIntel) : a.linux;
    if (!name) throw new Error('there is no app for this computer yet');
    const file = path.join(tmpDir, name);
    fs.writeFileSync(file, await this.download(`${CHANNEL}/${name}`, progress));
    return file;
  }
}

module.exports = { Updater, CHANNEL, PAGE };
