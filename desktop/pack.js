/* Builds the update channel's files for the computer apps:
 *   node pack.js <build number> <out dir>
 * writes <out>/mouthband-web.json (the studio: every file with its SHA-256), <out>/mouthband-desktop.json
 * (what the apps compare against), mouthband-sounds.json (the instrument recordings), and build-info.json (baked into the app). */
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const [build, out] = [parseInt(process.argv[2], 10), process.argv[3] || 'out'];
if (!build) throw new Error('usage: node pack.js <build number> <out dir>');
const shell = require('./package.json').mouthband.shell;
const src = path.join(__dirname, '..', 'mouthband');
fs.mkdirSync(out, { recursive: true });

const files = {};
for (const name of ['index.html', 'engine.js', 'synth.js']) {
  const data = fs.readFileSync(path.join(src, name));
  files[name] = { b64: data.toString('base64'), sha256: crypto.createHash('sha256').update(data).digest('hex') };
}
fs.writeFileSync(path.join(out, 'mouthband-web.json'), JSON.stringify({ version: build, needsShell: shell, files }));

// The instrument recordings: one pack, named by a hash of everything in it, so apps fetch it only when it changes.
const sdir = path.join(src, 'sounds'), sfiles = {}, all = crypto.createHash('sha256');
for (const name of fs.readdirSync(sdir).filter(n => n.endsWith('.json')).sort()) {
  const data = fs.readFileSync(path.join(sdir, name)), sha256 = crypto.createHash('sha256').update(data).digest('hex');
  sfiles[name] = { b64: data.toString('base64'), sha256 };
  all.update(name + sha256);
}
const sounds = all.digest('hex').slice(0, 16);
fs.writeFileSync(path.join(out, 'mouthband-sounds.json'), JSON.stringify({ hash: sounds, files: sfiles }));
fs.writeFileSync(path.join(out, 'mouthband-desktop.json'), JSON.stringify({
  web: build, shell, needsShell: shell, sounds,
  assets: { win: 'MouthBand-windows-setup.exe', macArm: 'MouthBand-mac-arm64.dmg', macIntel: 'MouthBand-mac-x64.dmg', linux: 'MouthBand-linux.AppImage' },
}, null, 1));
fs.writeFileSync(path.join(__dirname, 'build-info.json'), JSON.stringify({ web: build, shell, sounds }));
console.log('Mouth Band web pack', build, 'for app shell', shell);
