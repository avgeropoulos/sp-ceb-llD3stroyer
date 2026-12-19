/**
 * The "Update available" banner (DESIGN.md §2.2). The Android host checks the GitHub release for a
 * newer APK at launch; when there is one, this offers it on the title screen (never mid-fight).
 * Update downloads it and opens Android's installer, where the player confirms; saved progress is
 * kept because every build is signed with the same key. On the web it stays hidden.
 * Settings › Display also has an Updates row: the version installed and a button to check now.
 * A build without an updater (the Google Play flavor, local builds) reports the state 'disabled':
 * neither the banner nor the row shows.
 */

/** True when the host has a working updater (not the web, not a 'disabled' build). */
const hasUpdater = (st) => !!st && !!st.enabled && st.state !== 'disabled';

/**
 * What the banner says for an updater state, or null to hide it.
 * @param {{state:string, name?:string, progress?:number, error?:string}} st
 * @returns {{title:string, text:string, action:string|null, progress:number|null}|null}
 */
export function updateView(st) {
  if (!hasUpdater(st)) return null;
  const name = st.name ? ` ${st.name}` : '';
  switch (st.state) {
    case 'available':
      return { title: 'Update available', text: `Version${name} is ready. Your progress is kept.`, action: 'Update', progress: null };
    case 'downloading': {
      const p = Math.max(0, Math.min(1, Number(st.progress) || 0));
      return { title: 'Downloading update…', text: `${Math.round(p * 100)}%`, action: null, progress: p };
    }
    case 'ready':
      return { title: 'Update downloaded', text: 'Tap Install, then confirm in Android’s installer.', action: 'Install', progress: null };
    case 'permission':
      return {
        title: 'One more step',
        text: 'Android asks once: turn on “Allow from this source” for this game, then come back.',
        action: 'Try again',
        progress: null,
      };
    case 'error':
      return { title: 'Update failed', text: st.error || 'Something went wrong.', action: 'Retry', progress: null };
    default:
      return null;
  }
}

/**
 * What the Settings row says for an updater state, or null to leave the row out (no updater, or 'disabled').
 * @param {{state:string, enabled?:boolean, installedName?:string, name?:string, progress?:number, error?:string}} st
 * @returns {{text:string, action:string|null, busy:boolean}|null}
 */
export function settingsView(st) {
  if (!hasUpdater(st)) return null;
  const mine = st.installedName ? `Version ${st.installedName}` : 'This version';
  const next = st.name ? ` ${st.name}` : '';
  switch (st.state) {
    case 'checking':
      return { text: 'Looking for a newer version…', action: null, busy: true };
    case 'current':
      return { text: `${mine} · You have the latest version`, action: 'Check', busy: false };
    case 'available':
      return { text: `Version${next} is ready to download`, action: 'Update', busy: false };
    case 'downloading':
      return { text: `Downloading${next}… ${Math.round(Math.max(0, Math.min(1, Number(st.progress) || 0)) * 100)}%`, action: null, busy: true };
    case 'ready':
      return { text: `Version${next} downloaded`, action: 'Install', busy: false };
    case 'permission':
      return { text: 'Allow installs from this game in Android, then come back', action: 'Try again', busy: false };
    case 'offline':
      return { text: st.error || 'Couldn’t reach the update server', action: 'Check', busy: false };
    case 'error':
      return { text: st.error || 'The update failed', action: 'Retry', busy: false };
    default:
      return { text: mine, action: 'Check', busy: false };
  }
}

/**
 * Creates the banner.
 * @param {object} ctx shared context (§4)
 */
export function createUpdates(ctx) {
  const updates = ctx.platform && ctx.platform.updates;
  if (!updates) return { refresh() {} };

  const root = document.createElement('div');
  root.id = 'app-update';
  root.setAttribute('role', 'status');
  root.setAttribute('aria-live', 'polite');
  root.innerHTML =
    '<div class="upd-body"><div class="upd-h"></div><div class="upd-t"></div>' +
    '<div class="upd-bar"><i></i></div></div>' +
    '<div class="upd-btns"><button type="button" class="upd-btn upd-later">Later</button>' +
    '<button type="button" class="upd-btn upd-go"></button></div>';
  // It lives in the title screen, between the logo and the buttons, so it shows and fades with it.
  const title = ctx.overlay.querySelector('#menus [data-screen="title"]');
  const bar = title && title.querySelector('.mn-title-bar');
  if (bar) title.insertBefore(root, bar);
  else ctx.overlay.appendChild(root);
  const h = root.querySelector('.upd-h');
  const t = root.querySelector('.upd-t');
  const meter = root.querySelector('.upd-bar');
  const fill = meter.querySelector('i');
  const go = root.querySelector('.upd-go');
  const later = root.querySelector('.upd-later');

  let st = updates.state();
  let dismissed = '';

  const key = () => `${st.state}:${st.available}`;

  function render() {
    const view = updateView(st);
    const show = !!view && dismissed !== key();
    root.classList.toggle('is-on', show);
    // The title compacts around it on a short screen (style.css, .mn-title.has-update).
    if (title) title.classList.toggle('has-update', show);
    if (!view) return;
    // textContent only: the notes and error text come from outside the game.
    h.textContent = view.title;
    t.textContent = view.text;
    meter.style.display = view.progress === null ? 'none' : '';
    fill.style.width = `${Math.round((view.progress || 0) * 100)}%`;
    go.style.display = view.action ? '' : 'none';
    go.textContent = view.action || '';
  }

  const press = (e) => {
    e.preventDefault();
    e.stopPropagation();
  };
  go.addEventListener('click', (e) => {
    press(e);
    dismissed = '';
    if (st.state === 'error' || st.state === 'available' || st.state === 'ready' || st.state === 'permission') updates.install();
  });
  later.addEventListener('click', (e) => {
    press(e);
    dismissed = key();
    render();
  });

  // ---- Settings › Display: "Updates" row ----
  const settingsPage = ctx.overlay.querySelector('#menus [data-screen="settings"] [data-page="display"]');
  let row = null;
  let rowText = null;
  let rowBtn = null;
  if (settingsPage) {
    row = document.createElement('div');
    row.className = 'mn-field mn-field-act mn-updates';
    row.innerHTML = '<div class="mn-fl"><b>Updates</b><small></small></div><div class="mn-fc"><button type="button" class="mn-btn mn-small"></button></div>';
    rowText = row.querySelector('small');
    rowBtn = row.querySelector('button');
    settingsPage.appendChild(row);
    rowBtn.addEventListener('click', (e) => {
      press(e);
      dismissed = '';
      if (st.state === 'available' || st.state === 'ready' || st.state === 'permission' || st.state === 'error') updates.install();
      else updates.check();
    });
  }

  function renderRow() {
    if (!row) return;
    const view = settingsView(st);
    row.style.display = view ? '' : 'none';
    if (!view) return;
    rowText.textContent = view.text;
    rowBtn.style.display = view.action ? '' : 'none';
    rowBtn.textContent = view.action || '';
  }

  updates.onChange((next) => {
    st = next;
    render();
    renderRow();
  });
  render();
  renderRow();

  return {
    /** Re-reads the state from the host (e.g. after a test changes it). */
    refresh() {
      st = updates.state();
      render();
      renderRow();
    },
  };
}
