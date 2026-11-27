import { scrub, TYPE_LABELS } from '/deid-rules.js';

const root = document.getElementById('app');
const toastEl = document.getElementById('toast');
let session = null;

// ---------- tiny DOM helpers (no innerHTML with data, ever) ----------
const SVG_NS = 'http://www.w3.org/2000/svg';
function build(ns, tag, attrs, children) {
  const el = ns ? document.createElementNS(ns, tag) : document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === null || v === undefined || v === false) continue;
    if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (k === 'class') el.setAttribute('class', v);
    else if (k === 'value' && !ns) el.value = v;
    else el.setAttribute(k, v === true ? '' : v);
  }
  for (const c of children.flat(Infinity)) {
    if (c === null || c === undefined || c === false) continue;
    el.append(c instanceof Node ? c : document.createTextNode(String(c)));
  }
  return el;
}
const h = (tag, attrs, ...children) => build(null, tag, attrs, children);
const s = (tag, attrs, ...children) => build(SVG_NS, tag, attrs, children);

const ICONS = {
  plus: 'M12 5v14M5 12h14',
  list: 'M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01',
  chart: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  shield: 'M12 3l7 3v6c0 4.5-3 7.6-7 9-4-1.4-7-4.5-7-9V6l7-3z',
  check: 'M5 12.5l4.5 4.5L19 7.5',
  x: 'M6 6l12 12M18 6L6 18',
  clock: 'M12 7v5l3 2M12 21a9 9 0 100-18 9 9 0 000 18z',
  redo: 'M4 12a8 8 0 0114-5.3L20 9M20 4v5h-5M20 12a8 8 0 01-14 5.3L4 15M4 20v-5h5',
  alert: 'M12 9v4M12 17h.01M10.3 4.3L2.6 18a2 2 0 001.7 3h15.4a2 2 0 001.7-3L13.7 4.3a2 2 0 00-3.4 0z',
  back: 'M15 6l-6 6 6 6',
};
const icon = (name) =>
  s('svg', { viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', 'stroke-width': 2, 'stroke-linecap': 'round', 'stroke-linejoin': 'round', 'aria-hidden': 'true' },
    s('path', { d: ICONS[name] }));

const STATUS = {
  pending: { label: 'Pending', icon: 'clock' },
  approved: { label: 'Approved', icon: 'check' },
  denied: { label: 'Denied', icon: 'x' },
  appealed: { label: 'Appealed', icon: 'redo' },
};
const pill = (status) => h('span', { class: `pill ${status}` }, icon(STATUS[status].icon), STATUS[status].label);

const fmtDate = (iso) => new Date(iso).toLocaleDateString(undefined, { month: 'short', day: 'numeric', year: 'numeric' });
const fmtShort = (iso) => new Date(iso + 'T00:00:00Z').toLocaleDateString(undefined, { month: 'short', day: 'numeric', timeZone: 'UTC' });
const fmtDateTime = (iso) => new Date(iso).toLocaleString(undefined, { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit' });
function ago(iso) {
  const days = Math.floor((Date.now() - Date.parse(iso)) / 86_400_000);
  if (days <= 0) return 'today';
  if (days === 1) return 'yesterday';
  return days < 60 ? `${days} days ago` : fmtDate(iso);
}

let toastTimer;
function toast(message) {
  toastEl.textContent = message;
  toastEl.hidden = false;
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => (toastEl.hidden = true), 3500);
}

// ---------- API ----------
class ApiError extends Error {
  constructor(status, body) {
    super(body?.error || 'Request failed');
    this.status = status;
    this.fields = body?.fields;
  }
}
async function api(method, path, body) {
  let res;
  try {
    res = await fetch(path, {
      method,
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app' },
      body: body ? JSON.stringify(body) : undefined,
      credentials: 'same-origin',
    });
  } catch {
    throw new ApiError(0, { error: 'Could not reach the server. Check your connection.' });
  }
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && path !== '/api/login') {
    session = null;
    renderLogin('Your session ended. Please sign in again.');
    throw new ApiError(401, { error: 'Signed out' });
  }
  if (!res.ok) throw new ApiError(res.status, data);
  return data;
}

// ---------- shell ----------
function shell(active, ...content) {
  const link = (href, key, label, ic) =>
    h('a', { href, 'aria-current': active === key ? 'page' : null }, icon(ic), label);
  root.replaceChildren(
    h('header', { class: 'topbar' },
      h('div', { class: 'brand' }, h('span', { class: 'brand-mark', 'aria-hidden': 'true' }, 'PA'), 'Prior Auth Desk'),
      h('span', { class: 'spacer' }),
      h('nav', { class: 'nav', 'aria-label': 'Main' },
        link('#/new', 'new', 'New request', 'plus'),
        link('#/tracker', 'tracker', 'Tracker', 'list'),
        link('#/dashboard', 'dashboard', 'Dashboard', 'chart')),
      h('a', { class: 'btn ghost', href: '#/account', 'aria-current': active === 'account' ? 'page' : null }, 'Account')),
    h('main', {}, content));
  window.scrollTo(0, 0);
}
const loading = (text = 'Loading…') => h('div', { class: 'loading' }, h('span', { class: 'spinner' }), text);

async function logout() {
  await api('POST', '/api/logout').catch(() => {});
  session = null;
  renderLogin();
}

// ---------- login ----------
function renderLogin(message) {
  const error = h('p', { class: 'field-error', role: 'alert' }, message || '');
  const user = h('input', { type: 'text', name: 'username', autocomplete: 'username', autocapitalize: 'none', required: true });
  const pass = h('input', { type: 'password', name: 'password', autocomplete: 'current-password', required: true });
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Sign in');
  const form = h('form', { class: 'stack', onsubmit: async (e) => {
    e.preventDefault();
    button.disabled = true;
    error.textContent = '';
    try {
      await api('POST', '/api/login', { username: user.value, password: pass.value });
      await start();
    } catch (err) {
      error.textContent = err.message;
      button.disabled = false;
    }
  } },
    h('label', { class: 'field' }, h('span', {}, 'Username'), user),
    h('label', { class: 'field' }, h('span', {}, 'Password'), pass),
    error, button);
  root.replaceChildren(h('div', { class: 'login' }, h('div', { class: 'card' },
    h('div', { class: 'brand' }, h('span', { class: 'brand-mark', 'aria-hidden': 'true' }, 'PA'), 'Prior Auth Desk'),
    form)));
  user.focus();
}

// ---------- new request ----------
function renderScrubbed(text) {
  // Split on [TOKEN] markers so they can be styled.
  return text.split(/(\[[A-Z0-9]+\])/g).map((part) =>
    /^\[[A-Z0-9]+\]$/.test(part) && TYPE_LABELS[part.slice(1, -1)] ? h('span', { class: 'token' }, part) : part);
}
function describeCounts(counts) {
  return Object.entries(counts).map(([type, n]) => `${n} ${TYPE_LABELS[type] || type.toLowerCase()}${n > 1 && !/s$/.test(TYPE_LABELS[type] || '') ? 's' : ''}`).join(', ');
}

function viewNew() {
  const errors = {};
  const errEl = (name) => (errors[name] = h('p', { class: 'field-error', role: 'alert' }));
  const cpt = h('input', { type: 'text', name: 'cpt_code', inputmode: 'text', autocapitalize: 'characters', maxlength: 5, placeholder: 'e.g. 72148', required: true, autocomplete: 'off' });
  const payer = h('select', { name: 'payer', required: true }, h('option', { value: '' }, 'Select insurer'), session.payers.map((p) => h('option', { value: p }, p)));
  const payerOther = h('input', { type: 'text', name: 'payer_other', maxlength: 60, placeholder: 'Insurer name', autocomplete: 'off' });
  const payerOtherWrap = h('label', { class: 'field', hidden: true }, h('span', {}, 'Insurer name'), payerOther);
  payer.addEventListener('change', () => (payerOtherWrap.hidden = payer.value !== 'Other'));
  const plan = h('select', { name: 'plan_type', required: true }, session.planTypes.map((p) => h('option', { value: p }, p)));
  const icd = h('input', { type: 'text', name: 'icd10', maxlength: 80, placeholder: 'e.g. M54.16', autocapitalize: 'characters', autocomplete: 'off' });
  const service = h('input', { type: 'text', name: 'service', maxlength: 80, placeholder: 'e.g. MRI lumbar spine without contrast', autocomplete: 'off' });
  const text = h('textarea', { name: 'justification', maxlength: 2000, required: true, placeholder: 'Symptoms and duration, treatments already tried, relevant findings, and why this service is needed now.' });
  const counter = h('div', { class: 'counter' }, '0 / 2000');

  let urgency = 'standard';
  const urgencyBtns = ['standard', 'expedited'].map((u) =>
    h('button', { type: 'button', 'aria-pressed': String(u === urgency), onclick: () => {
      urgency = u;
      urgencyBtns.forEach((b, i) => b.setAttribute('aria-pressed', String(['standard', 'expedited'][i] === u)));
    } }, u[0].toUpperCase() + u.slice(1)));

  const check = h('div', {});
  function updateCheck() {
    counter.textContent = `${text.value.length} / 2000`;
    const combined = [text.value, service.value, payer.value === 'Other' ? payerOther.value : ''];
    const results = combined.map((v) => scrub(v));
    const total = results.reduce((a, r) => a + r.total, 0);
    if (!text.value.trim()) return check.replaceChildren();
    if (total === 0) {
      return check.replaceChildren(h('div', { class: 'notice ok' }, icon('check'), h('div', {}, 'No identifiers detected. This check runs again on the server before anything is saved or sent.')));
    }
    const counts = {};
    for (const r of results) for (const [k, v] of Object.entries(r.counts)) counts[k] = (counts[k] || 0) + v;
    check.replaceChildren(h('div', { class: 'notice warn' }, icon('alert'),
      h('div', {},
        h('strong', {}, `${total} identifier${total > 1 ? 's' : ''} will be removed: `), describeCounts(counts), '.',
        h('div', { class: 'small muted' }, 'This is what will be saved and sent for drafting:'),
        h('div', { class: 'preview' }, renderScrubbed(results[0].text)))));
  }
  let debounce;
  for (const el of [text, service, payerOther]) el.addEventListener('input', () => { clearTimeout(debounce); debounce = setTimeout(updateCheck, 200); });

  const formError = h('p', { class: 'field-error', role: 'alert' });
  const submit = h('button', { class: 'btn primary', type: 'submit' }, 'Create request');
  const inputs = { cpt_code: cpt, payer, plan_type: plan, icd10: icd, justification: text };

  const form = h('form', { class: 'card stack', novalidate: true, onsubmit: async (e) => {
    e.preventDefault();
    for (const [name, el] of Object.entries(errors)) { el.textContent = ''; inputs[name]?.classList.remove('invalid'); }
    formError.textContent = '';
    submit.disabled = true;
    try {
      const created = await api('POST', '/api/requests', {
        cpt_code: cpt.value, payer: payer.value, payer_other: payerOther.value, plan_type: plan.value,
        icd10: icd.value, service: service.value, urgency, justification: text.value,
      });
      location.hash = `#/request/${created.id}`;
    } catch (err) {
      submit.disabled = false;
      if (err.status === 401) return;
      formError.textContent = err.message;
      let first;
      for (const [name, message] of Object.entries(err.fields || {})) {
        if (errors[name]) errors[name].textContent = message;
        inputs[name]?.classList.add('invalid');
        first ??= inputs[name];
      }
      first?.focus();
    }
  } },
    h('div', { class: 'notice' }, icon('shield'),
      h('div', {}, h('strong', {}, 'Do not enter the patient’s name, date of birth, or member ID. '),
        'Each request gets a reference number to note in the chart. Anything that looks like an identifier is removed automatically before the request is saved or sent for drafting.')),
    h('div', { class: 'form-grid' },
      h('label', { class: 'field' }, h('span', {}, 'CPT / HCPCS code'), cpt, errEl('cpt_code')),
      h('label', { class: 'field' }, h('span', {}, 'ICD-10 codes ', h('span', { class: 'hint' }, '(optional)')), icd, errEl('icd10')),
      h('label', { class: 'field' }, h('span', {}, 'Insurer'), payer, errEl('payer')),
      h('label', { class: 'field' }, h('span', {}, 'Plan type'), plan, errEl('plan_type')),
      payerOtherWrap,
      h('label', { class: 'field wide' }, h('span', {}, 'Service description ', h('span', { class: 'hint' }, '(optional)')), service),
      h('div', { class: 'field wide' }, h('span', { class: 'label', id: 'urgency-label' }, 'Review type'),
        h('div', { class: 'segmented', role: 'group', 'aria-labelledby': 'urgency-label' }, urgencyBtns)),
      h('label', { class: 'field wide' }, h('span', {}, 'Clinical justification'), text, counter, errEl('justification')),
      h('div', { class: 'wide' }, check)),
    formError,
    h('div', { class: 'btn-row fill' }, submit));

  shell('new',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'New prior authorization'), h('p', { class: 'muted' }, 'Enter the service, the insurer and why it is needed.'))),
    form);
  cpt.focus();
}

// ---------- tracker ----------
const trackerState = { status: '', q: '' };
async function viewTracker() {
  const listWrap = h('div', {}, loading());
  const filterRow = h('div', { class: 'segmented', role: 'group', 'aria-label': 'Filter requests' });
  const search = h('input', { type: 'search', placeholder: 'Search reference, CPT or insurer', value: trackerState.q, 'aria-label': 'Search requests' });
  const exportLink = h('a', { class: 'btn', download: true }, 'Export CSV');
  let debounce;
  search.addEventListener('input', () => { clearTimeout(debounce); debounce = setTimeout(() => { trackerState.q = search.value; load(); }, 250); });

  shell('tracker',
    h('div', { class: 'page-head' },
      h('div', {}, h('h1', {}, 'Request tracker'), h('p', { class: 'muted' }, 'Every request and where it stands with the payer.')),
      h('div', { class: 'btn-row' }, exportLink, h('a', { class: 'btn primary hide-mobile', href: '#/new' }, icon('plus'), 'New request'))),
    h('div', { class: 'card' }, h('div', { class: 'toolbar' }, filterRow, search), listWrap));

  async function load() {
    const params = new URLSearchParams();
    if (trackerState.status === 'followup') params.set('followup', '1');
    else if (trackerState.status) params.set('status', trackerState.status);
    if (trackerState.q) params.set('q', trackerState.q);
    exportLink.href = `/api/requests.csv?${params}`;
    let data;
    try {
      data = await api('GET', `/api/requests?${params}`);
    } catch (err) {
      if (err.status !== 401) listWrap.replaceChildren(h('div', { class: 'notice error' }, err.message));
      return;
    }
    const total = Object.values(data.counts).reduce((a, b) => a + b, 0);
    const filters = [['', 'All', total], ['followup', 'Needs follow-up', data.followUpCount], ...session.statuses.map((st) => [st, STATUS[st].label, data.counts[st]])];
    filterRow.replaceChildren(...filters.map(([value, label, n]) =>
      h('button', { type: 'button', 'aria-pressed': String(trackerState.status === value), onclick: () => { trackerState.status = value; load(); } }, `${label} ${n}`)));

    if (!data.requests.length) {
      const message = !total ? 'No requests yet. Create the first one to get started.'
        : trackerState.status === 'followup' && !trackerState.q ? 'Nothing is overdue for follow-up.' : 'No requests match this filter.';
      return listWrap.replaceChildren(h('div', { class: 'empty' }, message));
    }
    listWrap.replaceChildren(h('ul', { class: 'req-list' }, data.requests.map((r) =>
      h('li', {}, h('a', { class: 'req-row', href: `#/request/${r.id}` },
        h('span', { class: 'title' }, `CPT ${r.cpt_code}`, r.service ? ` · ${r.service}` : ''),
        pill(r.status),
        h('span', { class: 'meta' }, h('span', { class: 'mono' }, r.ref), ` · ${r.payer} · ${ago(r.created_at)}`, r.urgency === 'expedited' ? ' · Expedited' : ''),
        r.followUp ? h('span', { class: 'flag' }, icon('alert'), `Follow up · waiting ${r.daysWaiting} days`) : null)))));
  }
  load();
}

// ---------- request detail ----------
async function viewRequest(id) {
  shell('tracker', loading());
  let r;
  try {
    r = await api('GET', `/api/requests/${id}`);
  } catch (err) {
    if (err.status !== 401) shell('tracker', h('a', { class: 'back', href: '#/tracker' }, icon('back'), 'Tracker'), h('div', { class: 'notice error' }, err.message));
    return;
  }
  renderRequest(r);
  if (r.draft === null) generateDraft(r, 'letter');
}

const KINDS = {
  letter: { path: 'draft', slot: 'draft-slot', text: 'draft', source: 'draft_source', note: 'draft_note', title: 'Medical necessity letter', noun: 'letter' },
  appeal: { path: 'appeal-draft', slot: 'appeal-slot', text: 'appeal_draft', source: 'appeal_source', note: 'appeal_note', title: 'Appeal letter', noun: 'appeal' },
};

async function generateDraft(r, kind) {
  const k = KINDS[kind];
  const slot = document.getElementById(k.slot);
  slot?.replaceChildren(loading(session.ai.enabled ? `Drafting the ${k.noun} from the de-identified request…` : 'Preparing a template draft…'));
  try {
    renderRequest(await api('POST', `/api/requests/${r.id}/${k.path}`));
  } catch (err) {
    if (err.status !== 401) slot?.replaceChildren(h('div', { class: 'notice error' }, err.message),
      h('div', { class: 'btn-row' }, h('button', { class: 'btn', type: 'button', onclick: () => generateDraft(r, kind) }, 'Try again')));
  }
}

function draftEditor(r, kind) {
  const k = KINDS[kind];
  const area = h('textarea', { class: 'draft', maxlength: 12000, 'aria-label': `${k.title} draft`, value: r[k.text] });
  const save = h('button', { class: 'btn primary', type: 'button', onclick: async () => {
    save.disabled = true;
    try {
      const updated = await api('PUT', `/api/requests/${r.id}/${k.path}`, { draft: area.value });
      renderRequest(updated);
      toast(updated.removedFromEdit ? `Saved. ${updated.removedFromEdit} identifier(s) were removed from your edit.` : 'Draft saved');
    } catch (err) {
      save.disabled = false;
      if (err.status !== 401) toast(err.message);
    }
  } }, 'Save edits');
  const source = r[k.source] === 'ai' ? 'AI draft' : r[k.source] === 'edited' ? 'Edited by staff' : 'Template draft';
  return [
    r[k.source] === 'template' && r[k.note] && r[k.note] !== 'Demo data'
      ? h('div', { class: 'notice warn' }, icon('alert'), h('div', {}, `${r[k.note]}, so this is a basic template. Review it carefully or try again.`)) : null,
    h('p', { class: 'small muted' }, `${source}. Review before sending. Keep the [BRACKETED] placeholders here; use “Fill in & print” to complete them on this device only.`),
    area,
    h('div', { class: 'btn-row fill' }, save,
      h('button', { class: 'btn', type: 'button', onclick: () => openFinalize(area.value, `${k.title} · ${r.ref}`) }, 'Fill in & print'),
      h('button', { class: 'btn', type: 'button', onclick: async () => {
        try { await navigator.clipboard.writeText(area.value); toast('Copied to clipboard'); }
        catch { area.select(); toast('Press Ctrl/Cmd+C to copy'); }
      } }, 'Copy'),
      h('button', { class: 'btn', type: 'button', onclick: () => { if (confirm('Replace the current draft with a new one?')) generateDraft(r, kind); } }, 'Regenerate')),
  ];
}

// Fill-in happens entirely in this browser tab: nothing typed here is saved or sent anywhere.
const REMEMBERED = ['PROVIDER NAME', 'NPI', 'CLINIC NAME']; // clinic details, not patient details
function openFinalize(text, title) {
  const slot = document.getElementById('finalize-slot');
  const tokens = [...new Set([...text.matchAll(/\[([A-Z][A-Z0-9 +]{1,40})\]/g)].map((m) => m[1]))];
  const values = {};
  for (const t of tokens) {
    values[t] = '';
    if (REMEMBERED.includes(t)) try { values[t] = localStorage.getItem(`pa.fill.${t}`) || ''; } catch { /* storage unavailable */ }
  }
  if (tokens.includes('LETTER DATE')) values['LETTER DATE'] = new Date().toLocaleDateString(undefined, { year: 'numeric', month: 'long', day: 'numeric' });
  const merged = () => text.replace(/\[([A-Z][A-Z0-9 +]{1,40})\]/g, (whole, t) => values[t]?.trim() || whole);
  const preview = h('div', { class: 'preview letter-preview' }, merged());
  const titleCase = (t) => (TYPE_LABELS[t] ? `Removed ${TYPE_LABELS[t]} (optional)` : t === 'NPI' ? 'NPI' : (t[0] + t.slice(1).toLowerCase()).replace(/\bid\b/, 'ID'));
  const fields = tokens.map((t) => {
    const input = h('input', { type: 'text', autocomplete: 'off', autocorrect: 'off', spellcheck: 'false', maxlength: 120, value: values[t] });
    input.addEventListener('input', () => {
      values[t] = input.value;
      preview.textContent = merged();
      if (REMEMBERED.includes(t)) try { localStorage.setItem(`pa.fill.${t}`, input.value); } catch { /* storage unavailable */ }
    });
    return h('label', { class: 'field' }, h('span', {}, titleCase(t)), input);
  });
  const close = () => slot.replaceChildren();

  slot.replaceChildren(h('div', { class: 'card stack' },
    h('div', { class: 'card-head' }, h('h2', {}, `Fill in & print · ${title}`), h('button', { class: 'btn ghost', type: 'button', onclick: close }, 'Close')),
    h('div', { class: 'notice ok' }, icon('shield'), h('div', {}, h('strong', {}, 'These details stay on this device. '),
      'They are merged into the letter in your browser only. Nothing typed here is saved or sent, and it is cleared when you close this panel or leave the page.')),
    tokens.length ? h('div', { class: 'form-grid' }, fields) : h('p', { class: 'muted' }, 'This letter has no placeholders to fill in.'),
    preview,
    h('div', { class: 'btn-row fill' },
      h('button', { class: 'btn primary', type: 'button', onclick: () => {
        const sheet = h('div', { id: 'print-sheet' }, merged());
        document.body.append(sheet);
        window.addEventListener('afterprint', () => sheet.remove(), { once: true });
        window.print();
      } }, 'Print or save as PDF'),
      h('button', { class: 'btn', type: 'button', onclick: async () => {
        try { await navigator.clipboard.writeText(merged()); toast('Completed letter copied'); } catch { toast('Copy is not available in this browser'); }
      } }, 'Copy completed letter'))));
  slot.scrollIntoView({ behavior: 'smooth', block: 'start' });
  fields[0]?.querySelector('input').focus({ preventScroll: true });
}

function renderRequest(r) {
  const removed = Object.values(r.redactions).reduce((a, b) => a + b, 0);

  // status actions
  const note = h('input', { type: 'text', maxlength: 300, placeholder: 'Optional note, e.g. payer asked for therapy notes', 'aria-label': 'Status note' });
  const reason = h('select', { 'aria-label': 'Denial reason' }, h('option', { value: '' }, 'Reason given by the payer'), session.denialReasons.map((d) => h('option', { value: d }, d)));
  const reasonWrap = h('label', { class: 'field', hidden: true }, h('span', {}, 'Denial reason'), reason, h('p', { class: 'field-error', role: 'alert' }));
  const ACTION = { approved: 'Mark approved', denied: 'Mark denied', appealed: 'Mark appealed' };
  async function changeStatus(to, button) {
    if (to === 'denied' && !reason.value) {
      reasonWrap.hidden = false;
      reasonWrap.querySelector('.field-error').textContent = reasonWrap.dataset.asked ? 'Choose a reason to record the denial.' : '';
      reasonWrap.dataset.asked = '1';
      button.textContent = 'Confirm denial';
      return reason.focus();
    }
    button.disabled = true;
    try {
      renderRequest(await api('POST', `/api/requests/${r.id}/status`, { status: to, note: note.value, reason: reason.value }));
      toast(`Marked ${STATUS[to].label.toLowerCase()}`);
    } catch (err) {
      button.disabled = false;
      if (err.status !== 401) toast(err.message);
    }
  }
  const actions = r.nextStatuses.length
    ? h('div', { class: 'stack' },
        h('label', { class: 'field' }, h('span', {}, 'Update status ', h('span', { class: 'hint' }, '(do not include patient identifiers in notes)')), note),
        reasonWrap,
        h('div', { class: 'btn-row fill' }, r.nextStatuses.map((to) =>
          h('button', { class: `btn ${to === 'approved' ? 'primary' : ''}`, type: 'button', onclick: (e) => changeStatus(to, e.currentTarget) }, ACTION[to]))))
    : h('p', { class: 'muted small' }, 'This request is approved. No further status changes.');

  const limit = r.status === 'appealed' ? session.followUpDays.appealed : r.urgency === 'expedited' ? session.followUpDays.expedited : session.followUpDays.standard;

  shell('tracker',
    h('a', { class: 'back', href: '#/tracker' }, icon('back'), 'Tracker'),
    h('div', { class: 'page-head' },
      h('div', {}, h('h1', {}, `CPT ${r.cpt_code}`, r.service ? ` · ${r.service}` : ''),
        h('p', { class: 'muted' }, 'Reference ', h('span', { class: 'mono' }, r.ref), ' · note this in the patient’s chart')),
      pill(r.status)),
    r.followUp ? h('div', { class: 'notice warn gap' }, icon('alert'), h('div', {}, h('strong', {}, `Follow up with ${r.payer}. `),
      `This request has been ${r.status === 'appealed' ? 'under appeal' : 'pending'} for ${r.daysWaiting} days (your threshold is ${limit}).`)) : null,
    h('div', { class: 'grid-2' },
      h('div', { class: 'card' },
        h('div', { class: 'card-head' }, h('h2', {}, 'Request')),
        h('dl', { class: 'kv' },
          h('dt', {}, 'Insurer'), h('dd', {}, `${r.payer} (${r.plan_type})`),
          h('dt', {}, 'Diagnosis'), h('dd', {}, r.icd10 || '—'),
          h('dt', {}, 'Review'), h('dd', {}, r.urgency === 'expedited' ? 'Expedited' : 'Standard'),
          h('dt', {}, 'Created'), h('dd', {}, `${fmtDateTime(r.created_at)} by ${r.created_by}`),
          r.denial_reason ? [h('dt', {}, r.status === 'approved' ? 'Earlier denial' : 'Denial reason'), h('dd', {}, r.denial_reason)] : null),
        h('p', { class: 'label' }, 'Clinical justification (de-identified)'),
        h('p', { class: 'justification' }, renderScrubbed(r.justification)),
        removed ? h('p', { class: 'small muted' }, `${removed} identifier${removed > 1 ? 's were' : ' was'} removed at intake: ${describeCounts(r.redactions)}.`) : null),
      h('div', { class: 'card' },
        h('div', { class: 'card-head' }, h('h2', {}, 'Status')),
        h('div', { class: 'stack' },
          h('ol', { class: 'timeline' }, r.events.map((e) =>
            h('li', {}, h('strong', {}, e.from_status ? STATUS[e.to_status].label : 'Submitted as pending'),
              h('span', { class: 'muted' }, ` · ${fmtDateTime(e.at)} · ${e.actor}`),
              e.note ? h('div', { class: 'muted' }, e.note) : null))),
          actions))),
    r.canAppeal || r.appeal_draft ? h('div', { class: 'card' },
      h('div', { class: 'card-head' }, h('h2', {}, KINDS.appeal.title)),
      h('div', { class: 'stack', id: 'appeal-slot' }, r.appeal_draft
        ? draftEditor(r, 'appeal')
        : [h('p', { class: 'muted' }, `Draft an appeal that answers the denial reason${r.denial_reason ? ` (“${r.denial_reason}”)` : ''} using the de-identified request.`),
           h('div', { class: 'btn-row' }, h('button', { class: 'btn primary', type: 'button', onclick: () => generateDraft(r, 'appeal') }, 'Draft appeal letter'))])) : null,
    h('div', { class: 'card' },
      h('div', { class: 'card-head' }, h('h2', {}, KINDS.letter.title)),
      h('div', { class: 'stack', id: 'draft-slot' }, r.draft === null ? loading() : draftEditor(r, 'letter'))),
    h('div', { id: 'finalize-slot' }));
}

// ---------- dashboard ----------
let dashRange = 90;
const RANGE_LABELS = { 30: '30 days', 90: '90 days', 180: '6 months', 365: '12 months' };

function volumeChart(stats) {
  const wrap = h('div', { class: 'chart' });
  const tip = h('div', { class: 'tooltip', hidden: true });
  const label = (b) => (stats.bucket === 'week' ? `Week of ${fmtShort(b.start)}` : fmtShort(b.start));

  function draw() {
    const W = Math.max(280, wrap.clientWidth);
    const H = 220, m = { top: 12, right: 8, bottom: 26, left: 30 };
    const pw = W - m.left - m.right, ph = H - m.top - m.bottom;
    const n = stats.series.length;
    const maxCount = Math.max(1, ...stats.series.map((b) => b.count));
    const step = Math.max(1, Math.ceil(maxCount / 4));
    const yMax = Math.ceil(maxCount / step) * step;
    const band = pw / n;
    const bw = Math.max(2, Math.min(24, band - 2));
    const y = (v) => m.top + ph - (v / yMax) * ph;
    const svg = s('svg', { width: W, height: H, viewBox: `0 0 ${W} ${H}`, role: 'img', 'aria-label': `Requests per ${stats.bucket} over the last ${RANGE_LABELS[stats.rangeDays]}. Total ${stats.total}.` });

    for (let v = 0; v <= yMax; v += step) {
      svg.append(s('line', { class: 'gridline', x1: m.left, x2: W - m.right, y1: y(v), y2: y(v) }),
        s('text', { class: 'axis-text', x: m.left - 6, y: y(v) + 4, 'text-anchor': 'end' }, v));
    }
    const every = Math.ceil(n / Math.max(2, Math.floor(pw / 64)));
    stats.series.forEach((b, i) => {
      const cx = m.left + band * i + band / 2;
      if ((n - 1 - i) % every === 0) svg.append(s('text', { class: 'axis-text', x: cx, y: H - 6, 'text-anchor': 'middle' }, fmtShort(b.start)));
      const top = y(b.count), base = y(0), r = Math.min(4, bw / 2, base - top);
      const hit = s('rect', { class: 'band', x: m.left + band * i, y: m.top, width: band, height: ph, tabindex: 0, 'aria-label': `${label(b)}: ${b.count} requests` });
      const show = () => {
        tip.replaceChildren(h('strong', {}, b.count), ` request${b.count === 1 ? '' : 's'} · ${label(b)}`);
        tip.hidden = false;
        const half = tip.offsetWidth / 2;
        tip.style.left = `${Math.min(W - half, Math.max(half, cx))}px`;
        tip.style.top = `${top - 8}px`;
      };
      const hide = () => (tip.hidden = true);
      hit.addEventListener('pointerenter', show);
      hit.addEventListener('pointerleave', hide);
      hit.addEventListener('focus', show);
      hit.addEventListener('blur', hide);
      svg.append(hit);
      svg.append(b.count
        ? s('path', { class: 'bar', d: `M${cx - bw / 2},${base} V${top + r} Q${cx - bw / 2},${top} ${cx - bw / 2 + r},${top} H${cx + bw / 2 - r} Q${cx + bw / 2},${top} ${cx + bw / 2},${top + r} V${base} Z` })
        : s('path', { class: 'bar', d: '' }));
    });
    wrap.replaceChildren(svg, tip);
  }
  const observer = new ResizeObserver(() => (wrap.isConnected ? draw() : observer.disconnect()));
  queueMicrotask(() => { draw(); observer.observe(wrap); });
  return wrap;
}

const barRow = ({ name, value, max, sub, cls, iconName }) =>
  h('div', { class: 'bar-row' },
    h('span', { class: 'name' }, iconName ? icon(iconName) : null, name),
    h('span', { class: 'num' }, value),
    h('span', { class: 'track' }, (() => { const f = h('span', { class: `fill ${cls || ''}` }); f.style.width = `${max ? (parseFloat(value) / max) * 100 : 0}%`; return f; })()),
    sub ? h('span', { class: 'sub' }, sub) : null);

async function viewDashboard() {
  const body = h('div', { class: 'stack' }, loading());
  const ranges = h('div', { class: 'segmented', role: 'group', 'aria-label': 'Date range' });
  shell('dashboard',
    h('div', { class: 'page-head' },
      h('div', {}, h('h1', {}, 'Dashboard'), h('p', { class: 'muted' }, 'Request volume and outcomes.')), ranges),
    body);

  async function load() {
    ranges.replaceChildren(...Object.entries(RANGE_LABELS).map(([days, label]) =>
      h('button', { type: 'button', 'aria-pressed': String(dashRange === Number(days)), onclick: () => { dashRange = Number(days); load(); } }, label)));
    let st;
    try {
      st = await api('GET', `/api/stats?range=${dashRange}`);
    } catch (err) {
      if (err.status !== 401) body.replaceChildren(h('div', { class: 'notice error' }, err.message));
      return;
    }
    const tile = (label, value, sub) => h('div', { class: 'tile' }, h('p', { class: 'label small' }, label), h('div', { class: 'value' }, value), h('div', { class: 'sub' }, sub));
    const outcome = (e) => {
      const decided = e.approved + e.denied;
      return decided ? `${Math.round((e.approved / decided) * 100)}% approved of ${decided} decided` : 'No decisions yet';
    };
    const maxPayer = Math.max(1, ...st.topPayers.map((p) => p.total));
    const maxCpt = Math.max(1, ...st.topCpt.map((p) => p.total));
    const maxDenial = Math.max(1, ...st.denialReasons.map((p) => p.total));

    body.replaceChildren(
      h('div', { class: 'tiles' },
        tile('Requests', st.total, `last ${RANGE_LABELS[st.rangeDays]}`),
        tile('Approval rate', st.approvalRate === null ? '—' : `${Math.round(st.approvalRate * 100)}%`, `of ${st.decided} decided`),
        tile('Open now', st.openNow, st.needFollowUp ? `${st.needFollowUp} need follow-up` : 'none overdue for follow-up'),
        tile('Median decision time', st.medianDaysToDecision === null ? '—' : `${st.medianDaysToDecision.toFixed(1)} d`, 'submission to decision')),
      h('div', { class: 'card' },
        h('div', { class: 'card-head' }, h('h2', {}, `Requests per ${st.bucket}`), h('span', { class: 'muted small' }, `${st.total} total`)),
        st.total ? volumeChart(st) : h('div', { class: 'empty' }, 'No requests in this period.'),
        h('details', {}, h('summary', {}, 'View as table'),
          h('table', { class: 'data' }, h('thead', {}, h('tr', {}, h('th', {}, st.bucket === 'week' ? 'Week starting' : 'Day'), h('th', {}, 'Requests'))),
            h('tbody', {}, st.series.map((b) => h('tr', {}, h('td', {}, fmtShort(b.start)), h('td', {}, b.count))))))),
      h('div', { class: 'grid-2' },
        h('div', { class: 'card' },
          h('div', { class: 'card-head' }, h('h2', {}, 'Current status')),
          h('div', { class: 'bars' }, session.statuses.map((key) => barRow({
            name: STATUS[key].label, iconName: STATUS[key].icon, value: st.byStatus[key], max: Math.max(1, st.total), cls: key,
            sub: st.total ? `${Math.round((st.byStatus[key] / st.total) * 100)}% of requests` : null })))),
        h('div', { class: 'card' },
          h('div', { class: 'card-head' }, h('h2', {}, 'Top insurers')),
          st.topPayers.length ? h('div', { class: 'bars' }, st.topPayers.map((p) => barRow({ name: p.label, value: p.total, max: maxPayer, sub: outcome(p) }))) : h('div', { class: 'empty' }, 'Nothing yet.'))),
      h('div', { class: 'grid-2' },
        h('div', { class: 'card' },
          h('div', { class: 'card-head' }, h('h2', {}, 'Most requested codes')),
          st.topCpt.length ? h('div', { class: 'bars' }, st.topCpt.map((p) => barRow({ name: `CPT ${p.label}`, value: p.total, max: maxCpt, sub: outcome(p) }))) : h('div', { class: 'empty' }, 'Nothing yet.')),
        h('div', { class: 'card' },
          h('div', { class: 'card-head' }, h('h2', {}, 'Denial reasons'), h('span', { class: 'muted small' }, 'requests ever denied')),
          st.denialReasons.length
            ? h('div', { class: 'bars' }, st.denialReasons.map((p) => barRow({ name: p.label, value: p.total, max: maxDenial, sub: p.approved ? `${p.approved} later approved on appeal` : null })))
            : h('div', { class: 'empty' }, 'No denials in this period.'))));
  }
  load();
}

// ---------- account & admin ----------
async function viewAccount() {
  const isAdmin = session.user.role === 'admin';
  const current = h('input', { type: 'password', autocomplete: 'current-password', required: true });
  const next = h('input', { type: 'password', autocomplete: 'new-password', required: true, minlength: 12 });
  const pwError = h('p', { class: 'field-error', role: 'alert' });
  const pwForm = h('form', { class: 'stack', onsubmit: async (e) => {
    e.preventDefault();
    pwError.textContent = '';
    try {
      await api('POST', '/api/password', { current: current.value, next: next.value });
      current.value = next.value = '';
      toast('Password changed');
    } catch (err) {
      if (err.status !== 401) pwError.textContent = err.message;
    }
  } },
    h('div', { class: 'form-grid' },
      h('label', { class: 'field' }, h('span', {}, 'Current password'), current),
      h('label', { class: 'field' }, h('span', {}, 'New password ', h('span', { class: 'hint' }, '(12+ characters)')), next)),
    pwError, h('div', { class: 'btn-row' }, h('button', { class: 'btn primary', type: 'submit' }, 'Change password')));

  const usersSlot = h('div', {}, loading());
  const auditSlot = h('div', {}, loading());
  const secret = h('div', {});

  shell('account',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Account'),
      h('p', { class: 'muted' }, `Signed in as ${session.user.username} (${session.user.role}). You are signed out after ${session.idleMinutes} minutes of inactivity.`)),
      h('button', { class: 'btn', type: 'button', onclick: logout }, 'Sign out')),
    h('div', { class: 'card' }, h('div', { class: 'card-head' }, h('h2', {}, 'Password')), pwForm),
    isAdmin ? h('div', { class: 'card' }, h('div', { class: 'card-head' }, h('h2', {}, 'Staff accounts')), h('div', { class: 'stack' }, secret, usersSlot)) : null,
    isAdmin ? h('div', { class: 'card' }, h('div', { class: 'card-head' }, h('h2', {}, 'Audit log'), h('span', { class: 'muted small' }, 'Most recent 200 actions')), auditSlot) : null);
  if (!isAdmin) return;

  const showSecret = (username, password) => secret.replaceChildren(h('div', { class: 'notice warn' }, icon('alert'),
    h('div', {}, h('strong', {}, `Temporary password for ${username}: `), h('span', { class: 'mono' }, password),
      h('div', { class: 'small' }, 'It is shown once. Pass it on in person and ask them to change it after signing in.'))));

  async function loadUsers() {
    let data;
    try { data = await api('GET', '/api/users'); } catch (err) { if (err.status !== 401) usersSlot.replaceChildren(h('div', { class: 'notice error' }, err.message)); return; }
    const name = h('input', { type: 'text', placeholder: 'username', autocapitalize: 'none', autocomplete: 'off', maxlength: 32, 'aria-label': 'New username' });
    const role = h('select', { 'aria-label': 'Role' }, h('option', { value: 'staff' }, 'Staff'), h('option', { value: 'admin' }, 'Admin'));
    const act = async (fn) => { try { await fn(); } catch (err) { if (err.status !== 401) toast(err.message); } };
    usersSlot.replaceChildren(
      h('div', { class: 'table-scroll' }, h('table', { class: 'data plain' },
        h('thead', {}, h('tr', {}, h('th', {}, 'User'), h('th', {}, 'Role'), h('th', {}, 'Added'), h('th', {}, h('span', { class: 'sr-only' }, 'Actions')))),
        h('tbody', {}, data.users.map((u) => h('tr', {},
          h('td', {}, u.username), h('td', {}, u.role), h('td', {}, fmtDate(u.created_at)),
          h('td', {}, h('div', { class: 'btn-row end' },
            h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Reset the password for ${u.username}? They will be signed out.`) && act(async () => {
              const out = await api('POST', `/api/users/${encodeURIComponent(u.username)}/reset`);
              showSecret(out.username, out.password);
            }) }, 'Reset password'),
            u.username === session.user.username ? null : h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Remove ${u.username}? They will lose access immediately.`) && act(async () => {
              await api('DELETE', `/api/users/${encodeURIComponent(u.username)}`);
              toast(`${u.username} removed`);
              loadUsers();
            }) }, 'Remove')))))))),
      h('form', { class: 'toolbar gap', onsubmit: (e) => { e.preventDefault(); act(async () => {
        const out = await api('POST', '/api/users', { username: name.value, role: role.value });
        showSecret(out.username, out.password);
        loadUsers();
      }); } }, name, role, h('button', { class: 'btn', type: 'submit' }, 'Add user')));
  }
  async function loadAudit() {
    let data;
    try { data = await api('GET', '/api/audit'); } catch (err) { if (err.status !== 401) auditSlot.replaceChildren(h('div', { class: 'notice error' }, err.message)); return; }
    auditSlot.replaceChildren(h('div', { class: 'table-scroll tall' }, h('table', { class: 'data plain' },
      h('thead', {}, h('tr', {}, h('th', {}, 'When'), h('th', {}, 'User'), h('th', {}, 'Action'), h('th', {}, 'Request'), h('th', {}, 'Detail'))),
      h('tbody', {}, data.entries.map((e) => h('tr', {},
        h('td', {}, fmtDateTime(e.at)), h('td', {}, e.actor), h('td', {}, e.action.replace(/_/g, ' ')),
        h('td', { class: 'mono' }, e.ref || ''), h('td', {}, e.detail || '')))))));
  }
  loadUsers();
  loadAudit();
}

// ---------- router ----------
function route() {
  if (!session) return;
  const [, view, arg] = location.hash.split('/');
  if (view === 'tracker') return viewTracker();
  if (view === 'request' && /^\d+$/.test(arg || '')) return viewRequest(arg);
  if (view === 'dashboard') return viewDashboard();
  if (view === 'account') return viewAccount();
  if (view !== 'new') history.replaceState(null, '', '#/new');
  viewNew();
}
window.addEventListener('hashchange', route);

async function start() {
  try {
    const res = await fetch('/api/session', { credentials: 'same-origin' });
    if (!res.ok) return renderLogin();
    session = await res.json();
    route();
  } catch {
    renderLogin('Could not reach the server.');
  }
}
start();
