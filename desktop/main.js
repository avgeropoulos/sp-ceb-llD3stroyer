/* Mouth Band for Windows, Mac and Linux: the Mouth Band web app in its own window, served at
 * app://mouthband/ (a fixed, secure address, so the microphone works and songs saved in the
 * page survive updates), with in-app updates from GitHub (see updater.js). */
'use strict';
const { app, BrowserWindow, protocol, session, ipcMain, shell, net, systemPreferences } = require('electron');
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawn } = require('child_process');
const { Updater, PAGE } = require('./updater');

let info = { web: 0, shell: require('./package.json').mouthband.shell };
try { info = Object.assign(info, require('./build-info.json')); } catch (e) { /* a local run */ }

protocol.registerSchemesAsPrivileged([
  { scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true, stream: true, corsEnabled: true } },
]);

const MIME = { '.html': 'text/html', '.js': 'application/javascript', '.css': 'text/css', '.json': 'application/json', '.png': 'image/png', '.svg': 'image/svg+xml' };
let win = null, updater = null, justUpdated = 0;

function bundledDir() {
  return app.isPackaged ? path.join(process.resourcesPath, 'web') : path.join(__dirname, '..', 'mouthband');
}

function createWindow() {
  win = new BrowserWindow({
    width: 1100, height: 900, minWidth: 380, minHeight: 500,
    title: 'Mouth Band', backgroundColor: '#121318', autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true, sandbox: false,
    },
  });
  win.loadURL('app://mouthband/index.html');
  win.webContents.setWindowOpenHandler(({ url }) => { if (/^https:/.test(url)) shell.openExternal(url); return { action: 'deny' }; });
  win.webContents.on('will-navigate', (e, url) => { if (!url.startsWith('app://')) { e.preventDefault(); if (/^https:/.test(url)) shell.openExternal(url); } });
  win.on('closed', () => { win = null; });
}

const send = (...a) => { if (win) win.webContents.send('mb-update', ...a); };

app.whenReady().then(() => {
  updater = new Updater({ dataDir: app.getPath('userData'), bundledDir: bundledDir(), info, fetch: (u, o) => net.fetch(u, o) });

  protocol.handle('app', async req => {
    let p = decodeURIComponent(new URL(req.url).pathname);
    if (!p || p === '/') p = '/index.html';
    let root = updater.current().dir;
    if (p.startsWith('/sounds/')) { root = updater.soundsDir().dir; p = p.slice('/sounds'.length); }
    const file = path.normalize(path.join(root, p));
    if (!file.startsWith(path.normalize(root))) return new Response('Not allowed', { status: 403 });
    try {
      return new Response(await fs.promises.readFile(file), { headers: { 'content-type': MIME[path.extname(file)] || 'application/octet-stream', 'cache-control': 'no-cache' } });
    } catch (e) { return new Response('Not found', { status: 404 }); }
  });

  // The microphone: allowed for the app's own page; on a Mac, macOS asks the first time.
  session.defaultSession.setPermissionRequestHandler(async (wc, perm, done) => {
    if (perm !== 'media' || !wc.getURL().startsWith('app://')) return done(false);
    if (process.platform === 'darwin') {
      try { return done(await systemPreferences.askForMediaAccess('microphone')); } catch (e) { return done(false); }
    }
    done(true);
  });
  session.defaultSession.setPermissionCheckHandler((wc, perm) => perm === 'media' || perm === 'clipboard-sanitized-write');

  createWindow();
  app.on('activate', () => { if (!win) createWindow(); });
});
app.on('window-all-closed', () => app.quit());

/* ---------- what the page can ask for (see preload.js) ---------- */
ipcMain.on('mb-info', e => { e.returnValue = { web: updater.current().version, updated: justUpdated }; });
ipcMain.handle('mb-check', async () => {
  try {
    const c = await updater.check();
    if (c.shellUpdate) send('shell', c.remote.shell, c.shell);
    else send('checked', c.webUpdate ? c.remote.web : c.web, c.web);
  } catch (e) { send('checked', -1, updater.current().version); }
});

ipcMain.handle('mb-install', async () => {
  try {
    send('progress', 0);
    const c = await updater.check();
    // Recordings first (they are most of the download), then the studio itself.
    await updater.installSounds(c.remote, p => send('progress', Math.floor(p * 0.9)));
    const v = await updater.installWeb(p => send('progress', 90 + Math.floor(p / 10)));
    justUpdated = v;
    send('installed', v);
    setTimeout(() => { if (win) win.webContents.reloadIgnoringCache(); }, 700);
  } catch (e) { send('error', e.message || String(e)); }
});

ipcMain.handle('mb-install-app', async () => {
  try {
    const c = await updater.check();
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'mouthband-'));
    send('progress', 0);
    const file = await updater.downloadShell(c.remote, process.platform, process.arch, dir, p => send('progress', p));
    if (process.platform === 'win32') {
      // The one-click installer replaces this app and opens the new one when it is done.
      spawn(file, [], { detached: true, stdio: 'ignore' }).unref();
      setTimeout(() => app.quit(), 500);
    } else if (process.platform === 'linux' && process.env.APPIMAGE) {
      const target = process.env.APPIMAGE;
      fs.chmodSync(file, 0o755);
      fs.copyFileSync(file, target + '.new'); fs.chmodSync(target + '.new', 0o755);
      fs.renameSync(target + '.new', target);
      app.relaunch({ execPath: target }); app.exit(0);
    } else if (process.platform === 'darwin') {
      const dmg = path.join(app.getPath('downloads'), path.basename(file));
      fs.copyFileSync(file, dmg);
      await shell.openPath(dmg);
      send('mac-dmg');
    } else {
      shell.openExternal(PAGE); send('error', 'download the new app from the page that just opened');
    }
  } catch (e) { send('error', e.message || String(e)); }
});
