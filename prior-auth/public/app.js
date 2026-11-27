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
  help: 'M9.1 9a3 3 0 015.8 1c0 2-3 3-3 3M12 17h.01M12 21a9 9 0 100-18 9 9 0 000 18z',
  card: 'M3 6h18v12H3zM3 10h18M7 15h3',
  user: 'M12 12a4 4 0 100-8 4 4 0 000 8zM4 21a8 8 0 0116 0',
  mail: 'M3 6h18v12H3zM3 7l9 6 9-6',
  download: 'M12 4v12M7 11l5 5 5-5M5 20h14',
  copy: 'M9 9h11v11H9zM5 15V4h11',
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
  // Long messages (usually errors) stay up long enough to read.
  toastTimer = setTimeout(() => (toastEl.hidden = true), Math.min(9000, Math.max(3500, message.length * 70)));
}

// ---------- activity: stay signed in while working; sign out cleanly when idle ----------
// The server signs a session out after a period without requests. Typing a long justification makes no
// requests, so activity here sends a light ping every few minutes. When nobody has touched the page for
// the idle period, the screen is cleared (it may show patient details typed into "Fill in & print").
let lastActivity = Date.now();
let lastPing = Date.now();
let idleWarning = null;
const PING_EVERY = 2 * 60_000;

// Activity in any tab counts for every tab, so an idle tracker tab cannot sign out a busy one.
const sharedActivity = () => {
  try { return Number(localStorage.getItem('pa.activity')) || 0; } catch { return 0; }
};
window.addEventListener('storage', (e) => { if (e.key === 'pa.activity') lastActivity = Math.max(lastActivity, Number(e.newValue) || 0); });

function noteActivity() {
  lastActivity = Date.now();
  try { localStorage.setItem('pa.activity', String(lastActivity)); } catch { /* storage unavailable */ }
  if (idleWarning) { idleWarning.remove(); idleWarning = null; }
  if (session && Date.now() - lastPing > PING_EVERY) api('POST', '/api/ping').catch(() => {});
}
for (const ev of ['keydown', 'pointerdown', 'input', 'wheel', 'touchstart']) window.addEventListener(ev, noteActivity, { capture: true, passive: true });

// Clears this tab. The server ends the session itself once no tab has been active, so another tab
// that is still in use keeps it alive with its pings.
async function idleSignOut() {
  if (idleWarning) { idleWarning.remove(); idleWarning = null; }
  unsaved.clear();
  document.getElementById('print-sheet')?.remove();
  root.replaceChildren();
  const minutes = session?.idleMinutes;
  session = null;
  history.replaceState(null, '', '#/new');
  renderLogin(`You were signed out after ${minutes} minutes without activity, to protect patient information. Unsaved changes were not kept.`);
}

setInterval(() => {
  if (!session) return;
  // Leave a margin before the server's own limit, since pings are only sent every few minutes.
  const limit = Math.max(60_000, session.idleMinutes * 60_000 - Math.min(PING_EVERY, session.idleMinutes * 30_000) - 30_000);
  lastActivity = Math.max(lastActivity, sharedActivity());
  const quiet = Date.now() - lastActivity;
  if (quiet >= limit) return idleSignOut();
  if (quiet >= limit - 60_000 && !idleWarning) {
    const stay = h('button', { class: 'btn primary', type: 'button', onclick: noteActivity }, 'Stay signed in');
    idleWarning = h('div', { class: 'idle-warning', role: 'alertdialog', 'aria-labelledby': 'idle-msg' },
      h('p', { id: 'idle-msg' }, h('strong', {}, 'Still there? '), 'You will be signed out in about a minute to protect patient information.'), stay);
    document.body.append(idleWarning);
    stay.focus();
  }
}, 5000);

// ---------- API ----------
class ApiError extends Error {
  constructor(status, body) {
    super(body?.error || 'Request failed');
    this.status = status;
    this.fields = body?.fields;
    this.data = body;
  }
}
async function api(method, path, body) {
  lastPing = Date.now();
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
  if (res.status === 401 && path !== '/api/login' && session) {
    session = null;
    renderLogin('Your session ended. Please sign in again.');
    throw new ApiError(401, { error: 'Signed out' });
  }
  if (res.status === 402 && data.readonly && session) {
    session.access = { ...session.access, mode: 'readonly', reason: data.readonly };
  }
  if (res.status === 403 && data.gate && session) {
    session.gate = data.gate;
    renderGate();
  }
  if (!res.ok) throw new ApiError(res.status, data);
  return data;
}

// ---------- shell ----------
const canWrite = () => session.access.mode === 'full';
const isAdmin = () => session.user.role === 'admin';

function banner() {
  const a = session.access;
  const admin = isAdmin();
  const link = (href, text) => h('a', { href }, text);
  if (a.mode === 'readonly') {
    const what = { trial_ended: 'Your free trial has ended.', canceled: 'Your subscription has ended.', suspended: 'This account is paused.' }[a.reason] || 'This account is read-only.';
    const next = a.reason === 'suspended'
      ? (session.supportEmail ? ['Contact ', h('a', { href: `mailto:${session.supportEmail}` }, session.supportEmail), ' to restore it.'] : 'Contact support to restore it.')
      : admin ? [link('#/billing', 'Choose a plan'), ' to keep creating requests.'] : 'Ask your clinic admin to choose a plan.';
    return h('div', { class: 'banner warn', role: 'status' }, icon('alert'), h('span', {}, h('strong', {}, what), ' You can still view and export everything. ', next));
  }
  if (session.seatsOver) {
    const { seats, limit } = session.seatsOver;
    return h('div', { class: 'banner warn', role: 'status' }, icon('user'), h('span', {}, h('strong', {}, `Your plan includes ${limit} staff accounts and your clinic has ${seats}. `),
      admin ? ['New requests are paused until ', link('#/account', `${seats - limit} ${seats - limit === 1 ? 'person is' : 'people are'} removed`), ' or you ', link('#/billing', 'upgrade'), '.'] : 'New requests are paused until your clinic admin removes someone or upgrades.'));
  }
  if (a.warning === 'past_due' && admin) {
    return h('div', { class: 'banner warn', role: 'status' }, icon('card'), h('span', {}, h('strong', {}, 'We could not take your last payment. '), link('#/billing', 'Update your card'), ' to avoid any interruption.'));
  }
  if (a.status === 'trialing' && admin) {
    const days = a.trialDaysLeft;
    return h('div', { class: `banner ${days <= 3 ? 'warn' : 'info'}`, role: 'status' }, icon('clock'),
      h('span', {}, h('strong', {}, days <= 1 ? 'Your free trial ends today. ' : `${days} days left in your free trial. `), link('#/billing', 'Choose a plan'), ' when you are ready.'));
  }
  if (session.features.mail && session.user.email && !session.user.emailVerified) {
    const resend = h('button', { class: 'linklike', type: 'button', onclick: async () => {
      resend.disabled = true;
      try { await api('POST', '/api/email/verify/resend'); toast(`Sent. Check ${session.user.email}.`); } catch (err) { if (err.status !== 401) toast(err.message); resend.disabled = false; }
    } }, 'Send the email again');
    return h('div', { class: 'banner info', role: 'status' }, icon('mail'), h('span', {}, `Please confirm your email address using the link we sent to ${session.user.email}. `, resend));
  }
  return null;
}

function shell(active, ...content) {
  const link = (href, key, label, ic) =>
    h('a', { href, 'aria-current': active === key ? 'page' : null }, icon(ic), label);
  root.replaceChildren(
    h('a', { class: 'skip', href: '#main' }, 'Skip to content'),
    h('header', { class: 'topbar' },
      brand(),
      h('span', { class: 'muted small clinic-name' }, session.clinic.name),
      h('span', { class: 'spacer' }),
      h('nav', { class: 'nav', 'aria-label': 'Main' },
        link('#/new', 'new', 'New request', 'plus'),
        link('#/tracker', 'tracker', 'Tracker', 'list'),
        link('#/dashboard', 'dashboard', 'Dashboard', 'chart')),
      session.user.isOperator ? h('a', { class: 'btn ghost hide-mobile', href: '#/operator', 'aria-current': active === 'operator' ? 'page' : null }, 'Operator') : null,
      h('a', { class: 'btn ghost icon-btn', href: '#/help', 'aria-current': active === 'help' ? 'page' : null, 'aria-label': 'Help' }, icon('help'), h('span', { class: 'hide-mobile' }, 'Help')),
      h('a', { class: 'btn ghost', href: '#/account', 'aria-current': active === 'account' || active === 'billing' ? 'page' : null }, 'Account')),
    banner() ?? '',
    h('main', { id: 'main', tabindex: '-1' }, content));
  // Re-rendering the same page (after a save) keeps your place; moving to a new page starts at the top.
  if (location.hash !== lastShellHash) window.scrollTo(0, 0);
  lastShellHash = location.hash;
}
let lastShellHash = null;
// What the AI is given decides what the page may say about it.
const codesOnly = () => Boolean(session?.ai.enabled) && session.ai.input === 'codes';
const textSentToAi = () => Boolean(session?.ai.enabled) && session.ai.input !== 'codes';
const loading = (text = 'Loading…') => h('div', { class: 'loading' }, h('span', { class: 'spinner' }), text);

async function logout() {
  await api('POST', '/api/logout').catch(() => {});
  session = null;
  history.replaceState(null, '', '#/new');
  renderLogin();
}

// ---------- sign-in and public pages ----------
const brand = () => h('a', { class: 'brand', href: '/' }, h('span', { class: 'brand-mark', 'aria-hidden': 'true' }, 'PA'), 'Prior Auth Desk');
let publicInfo = { signupEnabled: false, trialDays: 14, mailEnabled: false, legal: {}, plans: [] };

function publicCard(...children) {
  root.replaceChildren(h('main', { class: 'login', id: 'main' }, h('div', { class: 'card stack' }, brand(), ...children)));
}

/** A labelled input with an error line. Returns { wrap, input, error }. */
function field(label, attrs, hint) {
  const input = h('input', attrs);
  const error = h('p', { class: 'field-error', role: 'alert' });
  return { input, error, wrap: h('label', { class: 'field' }, h('span', {}, label, hint ? h('span', { class: 'hint' }, ` ${hint}`) : null), input, error) };
}

function passwordField(label = 'Password', autocomplete = 'new-password') {
  const f = field(label, { type: 'password', name: autocomplete === 'new-password' ? 'new-password' : 'password', autocomplete, required: true, minlength: autocomplete === 'new-password' ? 12 : null }, autocomplete === 'new-password' ? '(at least 12 characters)' : null);
  const toggle = h('button', { class: 'linklike small', type: 'button', 'aria-pressed': 'false', onclick: () => {
    const show = f.input.type === 'password';
    f.input.type = show ? 'text' : 'password';
    toggle.textContent = show ? 'Hide password' : 'Show password';
    toggle.setAttribute('aria-pressed', String(show));
  } }, 'Show password');
  f.wrap.append(toggle);
  return f;
}

function showFieldErrors(err, fields) {
  let first;
  for (const [name, f] of Object.entries(fields)) { f.error.textContent = ''; f.input.classList.remove('invalid'); f.input.removeAttribute('aria-invalid'); }
  for (const [name, message] of Object.entries(err.fields || {})) {
    if (!fields[name]) continue;
    fields[name].error.textContent = message;
    fields[name].input.classList.add('invalid');
    fields[name].input.setAttribute('aria-invalid', 'true');
    first ??= fields[name].input;
  }
  first?.focus();
}

function renderLogin(message) {
  let needCode = false;
  const error = h('p', { class: 'field-error', role: 'alert' }, message || '');
  const user = h('input', { type: 'text', name: 'username', autocomplete: 'username', autocapitalize: 'none', spellcheck: 'false', required: true });
  const pass = passwordField('Password', 'current-password');
  const code = h('input', { type: 'text', name: 'code', inputmode: 'numeric', autocomplete: 'one-time-code', maxlength: 6, placeholder: '6-digit code' });
  const codeWrap = h('label', { class: 'field', hidden: true }, h('span', {}, 'Code from your authenticator app'), code);
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Sign in');
  const form = h('form', { class: 'stack', onsubmit: async (e) => {
    e.preventDefault();
    button.disabled = true;
    error.textContent = '';
    try {
      await api('POST', '/api/login', { username: user.value, password: pass.input.value, code: needCode ? code.value : undefined });
      await start();
    } catch (err) {
      button.disabled = false;
      if (err.data?.mfaRequired && !needCode) {
        needCode = true;
        codeWrap.hidden = false;
        return code.focus();
      }
      error.textContent = err.message;
      if (needCode) { code.value = ''; code.focus(); }
    }
  } },
    h('h1', { class: 'h2' }, 'Sign in'),
    h('label', { class: 'field' }, h('span', {}, 'Email or username'), user),
    pass.wrap, codeWrap, error, button,
    h('p', { class: 'small center' }, h('a', { href: '#/forgot' }, 'Forgot your password?')));
  publicCard(form, publicInfo.signupEnabled
    ? h('p', { class: 'small center muted divider' }, 'New to Prior Auth Desk? ', h('a', { href: '#/signup' }, `Start a ${publicInfo.trialDays}-day free trial`))
    : null);
  user.focus();
}

function viewSignup() {
  if (!publicInfo.signupEnabled) return renderLogin();
  const fields = {
    clinicName: field('Clinic or practice name', { type: 'text', autocomplete: 'organization', maxlength: 80, required: true }),
    name: field('Your name', { type: 'text', autocomplete: 'name', maxlength: 80, required: true }),
    email: field('Work email', { type: 'email', autocomplete: 'email', autocapitalize: 'none', spellcheck: 'false', required: true }),
    password: passwordField(),
  };
  const accept = h('input', { type: 'checkbox', required: true });
  fields.acceptTerms = { input: accept, error: h('p', { class: 'field-error', role: 'alert' }) };
  const formError = h('p', { class: 'field-error', role: 'alert' });
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Start free trial');
  const legalLink = (href, text) => h('a', { href, target: '_blank', rel: 'noopener' }, text);
  publicCard(
    h('h1', { class: 'h2' }, `Start your ${publicInfo.trialDays}-day free trial`),
    h('p', { class: 'muted' }, 'Set up your clinic in a minute. No credit card needed.'),
    h('form', { class: 'stack', novalidate: true, onsubmit: async (e) => {
      e.preventDefault();
      button.disabled = true;
      formError.textContent = '';
      try {
        const out = await api('POST', '/api/signup', {
          clinicName: fields.clinicName.input.value, name: fields.name.input.value, email: fields.email.input.value,
          password: fields.password.input.value, acceptTerms: accept.checked,
        });
        if (out.pending) {
          return publicCard(h('h1', { class: 'h2' }, 'Check your email'),
            h('p', {}, 'We sent a link to ', h('strong', {}, out.email), '. Open it to create your clinic and start your free trial. It works for 24 hours.'),
            h('p', { class: 'small muted' }, 'Nothing arrived after a few minutes? Check your spam folder, or sign up again to get a new link.'),
            h('p', { class: 'small center divider' }, h('a', { href: '#/new' }, 'Back to sign in')));
        }
        history.replaceState(null, '', '#/welcome');
        await start();
      } catch (err) {
        button.disabled = false;
        formError.textContent = err.fields ? '' : err.message;
        showFieldErrors(err, fields);
      }
    } },
      fields.clinicName.wrap, fields.name.wrap, fields.email.wrap, fields.password.wrap,
      h('label', { class: 'check' }, accept, h('span', { class: 'small' }, 'I agree to the ', legalLink(publicInfo.legal.terms, 'Terms of Service'),
        ' and, on behalf of my clinic, the ', legalLink(publicInfo.legal.baa, 'Business Associate Agreement'), '.')),
      fields.acceptTerms.error, formError, button),
    h('p', { class: 'small center muted divider' }, 'Already have an account? ', h('a', { href: '#/new' }, 'Sign in')));
  fields.clinicName.input.focus();
}

function viewForgot() {
  const email = field('Your email address', { type: 'email', autocomplete: 'email', autocapitalize: 'none', required: true });
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Send reset link');
  const body = h('div', { class: 'stack' },
    h('h1', { class: 'h2' }, 'Reset your password'),
    publicInfo.mailEnabled
      ? h('form', { class: 'stack', onsubmit: async (e) => {
          e.preventDefault();
          button.disabled = true;
          try {
            await api('POST', '/api/password/forgot', { email: email.input.value });
            body.replaceChildren(h('h1', { class: 'h2' }, 'Check your email'),
              h('p', {}, `If there is an account for ${email.input.value}, we have sent a link to reset the password. It works for 1 hour.`),
              h('p', { class: 'small muted' }, 'Nothing arrived? Check your spam folder, or ask your clinic admin to reset your password from the Account page.'));
          } catch (err) {
            button.disabled = false;
            email.error.textContent = err.message;
          }
        } }, h('p', { class: 'muted' }, 'Enter the email you sign in with and we will send you a link.'), email.wrap, button)
      : h('p', {}, 'Ask your clinic admin to reset it. They can do this from the Account page, and you will choose a new password when you next sign in.'));
  publicCard(body, h('p', { class: 'small center divider' }, h('a', { href: '#/new' }, 'Back to sign in')));
  email.input.focus?.();
}

async function checkToken(kind, token) {
  try { return await api('POST', '/api/tokens/check', { kind, token }); } catch { return { valid: false }; }
}

async function viewReset(token) {
  publicCard(loading());
  const check = await checkToken('reset', token);
  if (!check.valid) {
    return publicCard(h('h1', { class: 'h2' }, 'This link has expired'), h('p', {}, 'Password reset links work for 1 hour and only once.'),
      h('a', { class: 'btn primary', href: '#/forgot' }, 'Send a new link'));
  }
  const pw = passwordField('New password');
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Set new password');
  publicCard(h('h1', { class: 'h2' }, 'Choose a new password'), h('p', { class: 'muted' }, `For ${check.username}`),
    h('form', { class: 'stack', onsubmit: async (e) => {
      e.preventDefault();
      button.disabled = true;
      try {
        await api('POST', '/api/password/reset', { token, password: pw.input.value });
        history.replaceState(null, '', '#/new');
        renderLogin();
        toast('Password changed. Sign in with your new password.');
      } catch (err) {
        button.disabled = false;
        pw.error.textContent = err.message;
      }
    } }, pw.wrap, button));
  pw.input.focus();
}

async function viewInvite(token) {
  publicCard(loading());
  const check = await checkToken('invite', token);
  if (!check.valid) {
    return publicCard(h('h1', { class: 'h2' }, 'This invitation has expired'),
      h('p', {}, 'Invitations work for 7 days and only once. Ask your clinic admin to send a new one, or sign in if you have already joined.'),
      h('a', { class: 'btn', href: '#/new' }, 'Go to sign in'));
  }
  const pw = passwordField('Choose a password');
  const button = h('button', { class: 'btn primary', type: 'submit' }, 'Join and sign in');
  publicCard(h('h1', { class: 'h2' }, `Join ${check.clinicName}`),
    h('p', { class: 'muted' }, `You will sign in as ${check.username}.`),
    h('form', { class: 'stack', onsubmit: async (e) => {
      e.preventDefault();
      button.disabled = true;
      try {
        await api('POST', '/api/invite/accept', { token, password: pw.input.value });
        history.replaceState(null, '', '#/new');
        await start();
        toast(`Welcome to ${check.clinicName}`);
      } catch (err) {
        button.disabled = false;
        pw.error.textContent = err.message;
      }
    } }, pw.wrap, button));
  pw.input.focus();
}

async function viewConfirmSignup(token) {
  publicCard(loading('Creating your clinic…'));
  try {
    await api('POST', '/api/signup/confirm', { token });
    history.replaceState(null, '', '#/welcome');
    await start();
  } catch (err) {
    publicCard(h('h1', { class: 'h2' }, 'This link has expired'), h('p', {}, err.message),
      h('a', { class: 'btn primary', href: '#/signup' }, 'Sign up again'), h('a', { class: 'btn', href: '#/new' }, 'Sign in'));
  }
}

async function viewVerify(token) {
  publicCard(loading('Confirming your email…'));
  try {
    await api('POST', '/api/email/verify', { token });
    if (session) await refreshSession();
    publicCard(h('h1', { class: 'h2' }, 'Email confirmed'), h('p', {}, 'Thanks. Your email address is confirmed.'),
      h('a', { class: 'btn primary', href: '#/new' }, session ? 'Continue' : 'Sign in'));
  } catch (err) {
    publicCard(h('h1', { class: 'h2' }, 'This link has expired'), h('p', {}, err.message),
      h('a', { class: 'btn', href: '#/new' }, session ? 'Continue' : 'Sign in'));
  }
}

function passwordForm({ currentLabel, onDone }) {
  const current = passwordField(currentLabel, 'current-password');
  const next = passwordField('New password');
  const error = h('p', { class: 'field-error', role: 'alert' });
  return h('form', { class: 'stack', onsubmit: async (e) => {
    e.preventDefault();
    error.textContent = '';
    try {
      await api('POST', '/api/password', { current: current.input.value, next: next.input.value });
      current.input.value = next.input.value = '';
      onDone();
    } catch (err) {
      if (err.status !== 401) error.textContent = err.message;
    }
  } },
    h('div', { class: 'form-grid' }, current.wrap, next.wrap),
    error, h('div', { class: 'btn-row' }, h('button', { class: 'btn primary', type: 'submit' }, 'Change password')));
}

function mfaSetupPanel(onDone, { askPassword = false } = {}) {
  const panel = h('div', { class: 'stack' });
  const pw = askPassword ? passwordField('Your password', 'current-password') : null;
  const begin = h('button', { class: 'btn primary', type: 'button', onclick: async () => {
    begin.disabled = true;
    if (pw) pw.error.textContent = '';
    let setup;
    try { setup = await api('POST', '/api/mfa/setup', pw ? { password: pw.input.value } : undefined); } catch (err) {
      begin.disabled = false;
      if (err.status === 401) return;
      if (pw) pw.error.textContent = err.message; else toast(err.message);
      return;
    }
    const code = h('input', { type: 'text', inputmode: 'numeric', autocomplete: 'one-time-code', maxlength: 6, placeholder: '6-digit code', 'aria-label': 'Authenticator code' });
    const error = h('p', { class: 'field-error', role: 'alert' });
    panel.replaceChildren(
      h('p', {}, h('strong', {}, '1. '), 'Open an authenticator app on your phone (Google Authenticator, Microsoft Authenticator, 1Password or Authy) and scan this code.'),
      h('img', { class: 'qr', src: setup.qr, width: 220, height: 220, alt: 'QR code to scan with your authenticator app' }),
      h('p', { class: 'small muted' }, 'Can’t scan? In the app, choose “enter a setup key” and type: ', h('span', { class: 'mono wrap' }, setup.secret.match(/.{1,4}/g).join(' '))),
      h('p', {}, h('strong', {}, '2. '), 'Type the 6-digit code the app now shows for Prior Auth Desk.'),
      h('form', { class: 'toolbar', onsubmit: async (e) => {
        e.preventDefault();
        error.textContent = '';
        try { await api('POST', '/api/mfa/enable', { code: code.value }); onDone(); }
        catch (err) { if (err.status !== 401) error.textContent = err.message; }
      } }, code, h('button', { class: 'btn primary', type: 'submit' }, 'Turn on')),
      error);
    code.focus();
  } }, 'Set up two-factor sign-in');
  if (pw) panel.append(h('p', { class: 'muted small' }, 'To start, confirm your password.'), pw.wrap);
  panel.append(begin);
  return panel;
}

// Shown instead of the app until the user has replaced a temporary password or set up required two-factor.
function renderGate() {
  const done = (message) => async () => { toast(message); await start(); };
  const body = session.gate === 'password'
    ? [h('h1', { class: 'h2' }, 'Choose your own password'), h('p', { class: 'muted' }, 'You signed in with a temporary password. Choose your own to continue.'),
       passwordForm({ currentLabel: 'Temporary password', onDone: done('Password changed') })]
    : [h('h1', { class: 'h2' }, 'Set up two-factor sign-in'), h('p', { class: 'muted' }, `${session.clinic.name} asks everyone to use a second step at sign-in to protect its records. It takes about a minute.`),
       mfaSetupPanel(done('Two-factor sign-in is on'))];
  root.replaceChildren(h('main', { class: 'login', id: 'main' }, h('div', { class: 'card wide stack' }, brand(), body,
    h('div', {}, h('button', { class: 'btn ghost', type: 'button', onclick: logout }, 'Sign out')))));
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

async function viewNew(fromId) {
  if (!canWrite()) {
    return shell('new',
      h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'New prior authorization'))),
      h('div', { class: 'card stack' },
        h('p', {}, h('strong', {}, 'New requests are paused for your clinic. '), 'You can still open, print and export every request you have made.'),
        h('div', { class: 'btn-row' },
          isAdmin() && session.access.reason !== 'suspended' ? h('a', { class: 'btn primary', href: '#/billing' }, 'Choose a plan') : null,
          h('a', { class: 'btn', href: '#/tracker' }, 'Open the tracker'))));
  }
  let from = null;
  if (fromId) {
    shell('new', loading());
    try { from = await api('GET', `/api/requests/${fromId}`); } catch (err) { if (err.status === 401) return; }
  }
  const errors = {};
  const errEl = (name) => (errors[name] = h('p', { class: 'field-error', role: 'alert' }));
  const cpt = h('input', { type: 'text', name: 'cpt_code', inputmode: 'text', autocapitalize: 'characters', maxlength: 5, placeholder: 'e.g. 72148', required: true, autocomplete: 'off' });
  const payer = h('select', { name: 'payer', required: true }, h('option', { value: '' }, 'Select insurer'), session.payers.map((p) => h('option', { value: p }, p)));
  const payerOther = h('input', { type: 'text', name: 'payer_other', maxlength: 60, placeholder: 'Insurer name', autocomplete: 'off' });
  const payerOtherWrap = h('label', { class: 'field', hidden: true }, h('span', {}, 'Insurer name'), payerOther);
  payer.addEventListener('change', () => (payerOtherWrap.hidden = payer.value !== 'Other'));
  const plan = h('select', { name: 'plan_type', required: true }, h('option', { value: '' }, 'Select plan type'), session.planTypes.map((p) => h('option', { value: p }, p)));
  const icd = h('input', { type: 'text', name: 'icd10', maxlength: 80, placeholder: 'e.g. M54.16', autocapitalize: 'characters', autocomplete: 'off' });
  const service = h('input', { type: 'text', name: 'service', maxlength: 80, placeholder: 'e.g. MRI lumbar spine without contrast', autocomplete: 'off' });
  const text = h('textarea', { name: 'justification', required: true, 'aria-describedby': 'just-count', placeholder: 'Symptoms and duration, treatments already tried, relevant findings, and why this service is needed now.' });
  const counter = h('div', { class: 'counter', id: 'just-count', 'aria-live': 'polite' }, '0 / 2,000');

  let urgency = 'standard';
  const urgencyBtns = ['standard', 'expedited'].map((u) =>
    h('button', { type: 'button', 'aria-pressed': String(u === urgency), onclick: () => {
      urgency = u;
      urgencyBtns.forEach((b, i) => b.setAttribute('aria-pressed', String(['standard', 'expedited'][i] === u)));
    } }, u[0].toUpperCase() + u.slice(1)));

  const check = h('div', {});
  function updateCheck() {
    const over = text.value.length - 2000;
    counter.textContent = over > 0 ? `${text.value.length.toLocaleString()} / 2,000 · ${over.toLocaleString()} too many, please shorten` : `${text.value.length.toLocaleString()} / 2,000`;
    counter.classList.toggle('over', over > 0);
    const combined = [text.value, service.value, payer.value === 'Other' ? payerOther.value : ''];
    const results = combined.map((v) => scrub(v, [], { allow: session.clinic.deidAllow }));
    const total = results.reduce((a, r) => a + r.total, 0);
    if (!text.value.trim()) return check.replaceChildren();
    if (total === 0) {
      return check.replaceChildren(h('div', { class: 'notice ok' }, icon('check'), h('div', {}, `No identifiers detected. This check runs again on the server before anything is saved${textSentToAi() ? ' or sent' : ''}.`)));
    }
    const counts = {};
    for (const r of results) for (const [k, v] of Object.entries(r.counts)) counts[k] = (counts[k] || 0) + v;
    check.replaceChildren(h('div', { class: 'notice warn' }, icon('alert'),
      h('div', {},
        h('strong', {}, `${total} identifier${total > 1 ? 's' : ''} will be removed: `), describeCounts(counts), '.',
        h('div', { class: 'small muted' }, textSentToAi() ? 'This is what will be saved and sent for drafting:' : 'This is what will be saved:'),
        h('div', { class: 'preview' }, renderScrubbed(results[0].text)))));
  }
  let debounce;
  for (const el of [text, service, payerOther]) el.addEventListener('input', () => { clearTimeout(debounce); debounce = setTimeout(updateCheck, 200); });

  const formError = h('p', { class: 'field-error', role: 'alert' });
  const submit = h('button', { class: 'btn primary', type: 'submit' }, 'Create request');
  const confirmBox = h('input', { type: 'checkbox', name: 'confirmNoIdentifiers', required: true });
  const inputs = { cpt_code: cpt, payer, plan_type: plan, icd10: icd, justification: text, confirmNoIdentifiers: confirmBox };

  const form = h('form', { class: 'card stack', novalidate: true, onsubmit: async (e) => {
    e.preventDefault();
    for (const [name, el] of Object.entries(errors)) { el.textContent = ''; inputs[name]?.classList.remove('invalid'); }
    formError.textContent = '';
    submit.disabled = true;
    try {
      const created = await api('POST', '/api/requests', {
        cpt_code: cpt.value, payer: payer.value, payer_other: payerOther.value, plan_type: plan.value,
        icd10: icd.value, service: service.value, urgency, justification: text.value, confirmNoIdentifiers: confirmBox.checked,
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
        `Each request gets a reference number to note in the chart. Anything that looks like an identifier is removed automatically before the request is saved${textSentToAi() ? ' or sent for drafting' : ''}.`,
        codesOnly() ? ' The AI that drafts the letter is given only the codes and the choices you pick from lists, never what you type.' : null)),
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
      h('div', { class: 'wide' }, check),
      h('div', { class: 'wide' },
        h('label', { class: 'check' }, confirmBox, h('span', {}, h('strong', {}, 'This request contains no patient names, dates of birth, ID numbers or contact details. '),
          h('span', { class: 'muted' }, 'Automatic removal is a safety net. Patient details are added only when you print.'))),
        errEl('confirmNoIdentifiers'))),
    formError,
    h('div', { class: 'btn-row fill' }, submit));

  if (from) {
    cpt.value = from.cpt_code;
    service.value = from.service || '';
    if (session.payers.includes(from.payer)) payer.value = from.payer;
    else { payer.value = 'Other'; payerOther.value = from.payer; payerOtherWrap.hidden = false; }
    plan.value = from.plan_type;
    icd.value = from.icd10 || '';
    urgency = from.urgency;
    urgencyBtns.forEach((b, i) => b.setAttribute('aria-pressed', String(['standard', 'expedited'][i] === urgency)));
    text.value = from.justification;
    updateCheck();
  }
  // A made-up example, so someone trying the product can see a whole draft without inventing clinical text.
  const fillExample = () => {
    cpt.value = '72148';
    service.value = 'MRI lumbar spine without contrast';
    payer.value = 'Aetna';
    payerOtherWrap.hidden = true;
    plan.value = 'Commercial';
    icd.value = 'M54.16';
    text.value = 'Adult with 10 weeks of low back pain radiating down the left leg. Completed 6 weeks of physical therapy and a course of NSAIDs without improvement. Positive straight leg raise and reduced ankle reflex on exam. MRI needed to evaluate for nerve root compression before considering an epidural injection.';
    updateCheck();
    text.focus();
    toast('Example filled in. It is made up; replace it with your real request.');
  };
  shell('new',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'New prior authorization'),
      h('p', { class: 'muted' }, from ? ['Copied from ', h('a', { class: 'mono', href: `#/request/${from.id}` }, from.ref), '. Change anything that differs for this patient.'] : 'Enter the service, the insurer and why it is needed.')),
      from ? null : h('button', { class: 'btn ghost', type: 'button', onclick: fillExample }, 'Fill in an example')),
    form);
  (from ? text : cpt).focus();
}

// ---------- tracker ----------
const trackerState = { status: '', q: '', restore: null };
const PAGE = 50;
// Search is for references, codes, insurers and services. Anything that looks like an identifier is
// dropped before it is sent, so it never reaches the server or its access logs.
const searchSafe = (value) => scrub(value).text.replace(/\[[A-Z0-9]+\]/g, ' ').replace(/\s+/g, ' ').trim();
async function viewTracker() {
  const listWrap = h('div', {}, loading());
  const filterRow = h('div', { class: 'segmented', role: 'group', 'aria-label': 'Filter requests' });
  const search = h('input', { type: 'search', placeholder: 'Search reference, code, insurer or service', value: trackerState.q, 'aria-label': 'Search requests', 'aria-describedby': 'search-note' });
  const searchNote = h('p', { class: 'muted small', id: 'search-note', hidden: true }, 'Names and other identifiers are not searchable, so they were left out of the search.');
  const exportLink = h('a', { class: 'btn', download: true }, 'Export CSV');
  let debounce;
  let items = [];
  search.addEventListener('input', () => {
    clearTimeout(debounce);
    debounce = setTimeout(() => {
      trackerState.q = searchSafe(search.value);
      searchNote.hidden = trackerState.q === search.value.trim().replace(/\s+/g, ' ');
      load();
    }, 250);
  });

  shell('tracker',
    h('div', { class: 'page-head' },
      h('div', {}, h('h1', {}, 'Request tracker'), h('p', { class: 'muted' }, 'Every request and where it stands with the payer.')),
      h('div', { class: 'btn-row' }, exportLink, h('a', { class: 'btn primary hide-mobile', href: '#/new' }, icon('plus'), 'New request'))),
    h('div', { class: 'card' }, h('div', { class: 'toolbar' }, filterRow, search), searchNote, listWrap));

  const remember = () => { trackerState.restore = { count: items.length, scrollY: window.scrollY }; };
  const row = (r) => h('li', {}, h('a', { class: 'req-row', href: `#/request/${r.id}`, onclick: remember },
    h('span', { class: 'title' }, `CPT ${r.cpt_code}`, r.service ? ` · ${r.service}` : ''),
    pill(r.status),
    h('span', { class: 'meta' }, h('span', { class: 'mono' }, r.ref), ` · ${r.payer} · ${ago(r.created_at)}`, r.urgency === 'expedited' ? ' · Expedited' : ''),
    r.followUp ? h('span', { class: 'flag' }, icon('alert'), `Follow up · waiting ${r.daysWaiting} days`) : null));

  async function load(more = false) {
    const params = new URLSearchParams();
    if (trackerState.status === 'followup') params.set('followup', '1');
    else if (trackerState.status) params.set('status', trackerState.status);
    if (trackerState.q) params.set('q', trackerState.q);
    exportLink.href = `/api/requests.csv?${params}`;
    const restore = !more && trackerState.restore;
    trackerState.restore = null;
    params.set('limit', restore ? Math.min(200, Math.max(PAGE, restore.count)) : PAGE);
    if (more && items.length) params.set('before', `${items.at(-1).created_at}|${items.at(-1).id}`);
    let data;
    try {
      data = await api('GET', `/api/requests?${params}`);
    } catch (err) {
      if (err.status !== 401) listWrap.replaceChildren(h('div', { class: 'notice error' }, err.message));
      return;
    }
    items = more ? [...items, ...data.requests] : data.requests;
    const all = Object.values(data.counts).reduce((a, b) => a + b, 0);
    const filters = [['', 'All', all], ['followup', 'Needs follow-up', data.followUpCount], ...session.statuses.map((st) => [st, STATUS[st].label, data.counts[st]])];
    filterRow.replaceChildren(...filters.map(([value, label, n]) =>
      h('button', { type: 'button', 'aria-pressed': String(trackerState.status === value), onclick: () => { trackerState.status = value; load(); } }, `${label} ${n}`)));

    if (!items.length) {
      const message = trackerState.q ? `No requests match “${trackerState.q}”. Check the spelling, or clear the search.`
        : !all ? 'No requests yet. Create the first one to get started.'
        : trackerState.status === 'followup' && !trackerState.q ? 'Nothing is overdue for follow-up.' : 'No requests match this filter.';
      return listWrap.replaceChildren(h('div', { class: 'empty' }, message));
    }
    listWrap.replaceChildren(
      h('ul', { class: 'req-list' }, items.map(row)),
      items.length < data.total
        ? h('div', { class: 'more' }, h('span', { class: 'muted small' }, `Showing ${items.length} of ${data.total}`),
            h('button', { class: 'btn', type: 'button', onclick: (e) => { e.currentTarget.disabled = true; load(true); } }, 'Load more'))
        : null);
    if (restore) window.scrollTo(0, restore.scrollY);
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
  if (r.draft === null && canWrite()) generateDraft(r, 'letter');
}

const KINDS = {
  letter: { path: 'draft', slot: 'draft-slot', text: 'draft', source: 'draft_source', note: 'draft_note', title: 'Medical necessity letter', noun: 'letter' },
  appeal: { path: 'appeal-draft', slot: 'appeal-slot', text: 'appeal_draft', source: 'appeal_source', note: 'appeal_note', title: 'Appeal letter', noun: 'appeal' },
};

async function generateDraft(r, kind) {
  const k = KINDS[kind];
  const slot = document.getElementById(k.slot);
  slot?.replaceChildren(loading(codesOnly() ? `Drafting the ${k.noun}. The AI is given the codes only; your summary is added afterwards…`
    : session.ai.enabled ? `Drafting the ${k.noun} from the de-identified request…` : 'Preparing a template draft…'));
  try {
    renderRequest(await api('POST', `/api/requests/${r.id}/${k.path}`));
  } catch (err) {
    if (err.status !== 401) slot?.replaceChildren(h('div', { class: 'notice error' }, err.message),
      h('div', { class: 'btn-row' }, h('button', { class: 'btn', type: 'button', onclick: () => generateDraft(r, kind) }, 'Try again')));
  }
}

// Letter edits that have not been saved yet, kept across re-renders (a status change redraws the page).
const unsaved = new Map();
const unsavedKey = (r, kind) => `${r.id}:${kind}`;

function draftEditor(r, kind) {
  const k = KINDS[kind];
  const key = unsavedKey(r, kind);
  const area = h('textarea', { class: 'draft', 'aria-label': `${k.title} draft`, value: unsaved.get(key) ?? r[k.text], readonly: !canWrite() });
  const dirtyNote = h('span', { class: 'dirty', 'aria-live': 'polite' }, unsaved.has(key) ? 'Unsaved changes' : '');
  area.addEventListener('input', () => {
    if (area.value === r[k.text]) unsaved.delete(key);
    else unsaved.set(key, area.value);
    dirtyNote.textContent = unsaved.has(key) ? 'Unsaved changes' : '';
  });
  const save = h('button', { class: 'btn primary', type: 'button', onclick: async () => {
    save.disabled = true;
    try {
      const updated = await api('PUT', `/api/requests/${r.id}/${k.path}`, { draft: area.value });
      unsaved.delete(key);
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
    r[`${kind === 'appeal' ? 'appeal' : 'draft'}_checklist`]
      ? h('div', { class: 'notice checklist-note' }, icon('list'), h('div', {}, h('strong', {}, kind === 'appeal' ? 'Attach before sending (for your team, not printed): ' : 'Before submitting, confirm (for your team, not printed): '),
          h('div', { class: 'pre' }, r[`${kind === 'appeal' ? 'appeal' : 'draft'}_checklist`])))
      : null,
    area,
    h('div', { class: 'btn-row fill' }, canWrite() ? save : null,
      h('button', { class: 'btn', type: 'button', onclick: () => openFinalize(area.value, `${k.title} · ${r.ref}`) }, 'Fill in & print'),
      h('button', { class: 'btn', type: 'button', onclick: async () => {
        try { await navigator.clipboard.writeText(area.value); toast('Copied to clipboard'); }
        catch { area.select(); toast('Press Ctrl/Cmd+C to copy'); }
      } }, 'Copy'),
      canWrite() ? h('button', { class: 'btn', type: 'button', onclick: () => { if (confirm('Replace the current draft with a new one? Your edits will be lost.')) { unsaved.delete(key); generateDraft(r, kind); } } }, 'Regenerate') : null,
      dirtyNote),
  ];
}

// Fill-in happens entirely in this browser tab: nothing typed here is saved or sent anywhere.
function openFinalize(text, title) {
  const slot = document.getElementById('finalize-slot');
  const TOKEN = /\[([A-Z][A-Z0-9 +]{1,40})\]/g;
  const tokens = [...new Set([...text.matchAll(TOKEN)].map((m) => m[1]))];
  const values = Object.fromEntries(tokens.map((t) => [t, '']));
  const inputs = {};
  // Clinic and provider details come from the clinic profile; they are not patient information.
  const providers = session.clinic.providers;
  if (tokens.includes('CLINIC NAME')) values['CLINIC NAME'] = session.clinic.name;
  if (tokens.includes('LETTER DATE')) values['LETTER DATE'] = new Date().toLocaleDateString(undefined, { year: 'numeric', month: 'long', day: 'numeric' });
  const merged = () => text.replace(TOKEN, (whole, t) => values[t]?.trim() || whole);
  const preview = h('div', { class: 'preview letter-preview' });
  const refresh = () => (preview.textContent = merged());
  const set = (t, v) => { if (t in values) { values[t] = v; if (inputs[t]) inputs[t].value = v; } };
  // Blank placeholders would go to the payer as literal [BRACKETS]; ask first.
  const readyToSend = () => {
    const blank = tokens.filter((t) => !values[t]?.trim());
    if (!blank.length) return true;
    if (confirm(`These are still blank and will print as [BRACKETS]: ${blank.join(', ')}. Continue anyway?`)) return true;
    inputs[blank[0]]?.focus();
    return false;
  };
  const titleCase = (t) => (TYPE_LABELS[t] ? `Removed ${TYPE_LABELS[t]}` : t === 'NPI' ? 'NPI' : (t[0] + t.slice(1).toLowerCase()).replace(/\bid\b/, 'ID'));

  const fields = tokens.map((t) => {
    const input = (inputs[t] = h('input', { type: 'text', autocomplete: 'off', autocorrect: 'off', spellcheck: 'false', maxlength: 120, value: values[t] }));
    input.addEventListener('input', () => { values[t] = input.value; refresh(); });
    return h('label', { class: 'field' }, h('span', {}, titleCase(t)), input);
  });

  let providerPicker = null;
  if (providers.length && (tokens.includes('PROVIDER NAME') || tokens.includes('NPI'))) {
    const pick = (p) => { set('PROVIDER NAME', p.name); set('NPI', p.npi); refresh(); };
    const select = h('select', {}, providers.map((p) => h('option', { value: p.id }, `${p.name} · NPI ${p.npi}`)));
    select.addEventListener('change', () => pick(providers.find((p) => String(p.id) === select.value)));
    providerPicker = h('label', { class: 'field wide' }, h('span', {}, 'Signing provider'), select);
    pick(providers[0]);
  }
  refresh();
  const close = () => slot.replaceChildren();

  slot.replaceChildren(h('div', { class: 'card stack' },
    h('div', { class: 'card-head' }, h('h2', {}, `Fill in & print · ${title}`), h('button', { class: 'btn ghost', type: 'button', onclick: close }, 'Close')),
    h('div', { class: 'notice ok' }, icon('shield'), h('div', {}, h('strong', {}, 'These details stay on this device. '),
      'They are merged into the letter in your browser only. Nothing typed here is saved or sent, and it is cleared when you close this panel or leave the page.')),
    tokens.length ? h('div', { class: 'form-grid' }, providerPicker, fields) : h('p', { class: 'muted' }, 'This letter has no placeholders to fill in.'),
    preview,
    h('div', { class: 'btn-row fill' },
      h('button', { class: 'btn primary', type: 'button', onclick: () => {
        if (!readyToSend()) return;
        const sheet = h('div', { id: 'print-sheet' }, merged());
        document.body.append(sheet);
        window.addEventListener('afterprint', () => sheet.remove(), { once: true });
        window.print();
      } }, 'Print or save as PDF'),
      h('button', { class: 'btn', type: 'button', onclick: async () => {
        if (!readyToSend()) return;
        try { await navigator.clipboard.writeText(merged()); toast('Completed letter copied'); } catch { toast('Copy is not available in this browser'); }
      } }, 'Copy completed letter'))));
  slot.scrollIntoView({ behavior: 'smooth', block: 'start' });
  const firstEmpty = tokens.find((t) => !values[t]);
  if (firstEmpty) inputs[firstEmpty].focus({ preventScroll: true });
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
      document.getElementById('status-h')?.focus();
    } catch (err) {
      button.disabled = false;
      if (err.status !== 401) toast(err.message);
    }
  }
  const actions = !canWrite()
    ? h('p', { class: 'muted small' }, 'Status changes are paused while your clinic’s account is read-only.')
    : r.nextStatuses.length
    ? h('div', { class: 'stack' },
        h('label', { class: 'field' }, h('span', {}, 'Update status ', h('span', { class: 'hint' }, '(do not include patient identifiers in notes)')), note),
        reasonWrap,
        h('div', { class: 'btn-row fill' }, r.nextStatuses.map((to) =>
          h('button', { class: `btn ${to === 'approved' ? 'primary' : ''}`, type: 'button', onclick: (e) => changeStatus(to, e.currentTarget) }, ACTION[to]))))
    : h('p', { class: 'muted small' }, 'This request is approved. No further status changes.');

  // correcting a status set by mistake
  const undoNote = h('input', { type: 'text', maxlength: 300, placeholder: 'Why is this being corrected?', 'aria-label': 'Reason for correction' });
  const undoForm = h('form', { class: 'toolbar', hidden: true, onsubmit: async (e) => {
    e.preventDefault();
    try {
      renderRequest(await api('POST', `/api/requests/${r.id}/status/undo`, { note: undoNote.value }));
      toast('Status corrected');
    } catch (err) {
      if (err.status !== 401) toast(err.message);
    }
  } }, undoNote, h('button', { class: 'btn', type: 'submit' }, 'Undo last change'));
  const undo = r.canUndo && canWrite() ? h('div', {},
    h('button', { class: 'btn ghost', type: 'button', onclick: (e) => { e.currentTarget.hidden = true; undoForm.hidden = false; undoNote.focus(); } }, 'Made a mistake? Correct the last change'),
    undoForm) : null;

  const limit = r.status === 'appealed' ? session.followUpDays.appealed : r.urgency === 'expedited' ? session.followUpDays.expedited : session.followUpDays.standard;

  shell('tracker',
    h('a', { class: 'back', href: '#/tracker' }, icon('back'), 'Tracker'),
    h('div', { class: 'page-head' },
      h('div', {}, h('h1', {}, `CPT ${r.cpt_code}`, r.service ? ` · ${r.service}` : ''),
        h('p', { class: 'muted' }, 'Reference ', h('span', { class: 'mono' }, r.ref), ' · note this in the patient’s chart')),
      h('div', { class: 'head-actions' }, pill(r.status),
        canWrite() ? h('a', { class: 'btn small-btn', href: `#/new/from/${r.id}` }, icon('copy'), 'Start a similar request') : null)),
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
        h('div', { class: 'card-head' }, h('h2', { id: 'status-h', tabindex: '-1' }, 'Status')),
        h('div', { class: 'stack' },
          h('ol', { class: 'timeline' }, r.events.map((e) =>
            h('li', {}, h('strong', {}, !e.from_status ? 'Submitted as pending'
                : e.kind === 'correction' ? `Corrected back to ${STATUS[e.to_status].label.toLowerCase()}` : STATUS[e.to_status].label),
              h('span', { class: 'muted' }, ` · ${fmtDateTime(e.at)} · ${e.actor}`),
              e.reason ? h('div', {}, e.reason) : null,
              e.note ? h('div', { class: 'muted' }, e.note) : null))),
          actions, undo))),
    r.canAppeal || r.appeal_draft ? h('div', { class: 'card' },
      h('div', { class: 'card-head' }, h('h2', {}, KINDS.appeal.title)),
      h('div', { class: 'stack', id: 'appeal-slot' }, r.appeal_draft
        ? draftEditor(r, 'appeal')
        : [h('p', { class: 'muted' }, `Draft an appeal that answers the denial reason${r.denial_reason ? ` (“${r.denial_reason}”)` : ''}${codesOnly() ? '. The AI is given the codes and the denial reason only; your clinical summary is added afterwards.' : ' using the de-identified request.'}`),
           canWrite() ? h('div', { class: 'btn-row' }, h('button', { class: 'btn primary', type: 'button', onclick: () => generateDraft(r, 'appeal') }, 'Draft appeal letter')) : null])) : null,
    h('div', { class: 'card' },
      h('div', { class: 'card-head' }, h('h2', {}, KINDS.letter.title)),
      h('div', { class: 'stack', id: 'draft-slot' }, r.draft === null ? (canWrite() ? loading() : h('p', { class: 'muted' }, 'No letter was drafted for this request.')) : draftEditor(r, 'letter'))),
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
      const hit = s('rect', { class: 'band', x: m.left + band * i, y: m.top, width: band, height: ph });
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
      st = await api('GET', `/api/stats?range=${dashRange}&tz=${-new Date().getTimezoneOffset()}`);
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
      onboardingCard({ compact: true }),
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

// ---------- getting started ----------
const ONBOARDING = [
  ['providers', 'Add your providers', 'So letters are signed with the right name and NPI.', '#/account/providers'],
  ['team', 'Invite your team', 'Give each person their own sign-in.', '#/account/staff'],
  ['mfa', 'Turn on two-factor sign-in', 'Protects your clinic’s account with a code from your phone.', '#/account/twofactor'],
  ['firstRequest', 'Create your first request', 'Enter a CPT code, insurer and short justification.', '#/new'],
  ['plan', 'Choose a plan', 'Keep going after your free trial.', '#/billing'],
];
const dismissKey = () => `pa.onboarding.hidden.${session.user.username}`;
function onboardingHidden() { try { return localStorage.getItem(dismissKey()) === '1'; } catch { return false; } }

function onboardingCard({ compact }) {
  const o = session.onboarding;
  if (!o) return null;
  const done = ONBOARDING.filter(([k]) => o[k]).length;
  if (compact && (done === ONBOARDING.length || onboardingHidden())) return null;
  return h('section', { class: 'card onboarding', 'aria-labelledby': 'onb-title' },
    h('div', { class: 'card-head' },
      h('h2', { id: 'onb-title' }, 'Get your clinic set up'),
      h('span', { class: 'muted small' }, `${done} of ${ONBOARDING.length} done`)),
    h('div', { class: 'progress', role: 'progressbar', 'aria-valuemin': 0, 'aria-valuemax': ONBOARDING.length, 'aria-valuenow': done, 'aria-label': 'Setup progress' },
      (() => { const f = h('span', {}); f.style.width = `${(done / ONBOARDING.length) * 100}%`; return f; })()),
    h('ol', { class: 'checklist' }, ONBOARDING.map(([k, title, why, href]) =>
      h('li', { class: o[k] ? 'done' : '' },
        h('span', { class: 'tick', 'aria-hidden': 'true' }, o[k] ? icon('check') : null),
        h('div', {}, o[k] ? h('span', { class: 'title' }, title) : h('a', { class: 'title', href }, title), h('div', { class: 'muted small' }, why)),
        h('span', { class: 'sr-only' }, o[k] ? 'Done' : 'Not done yet')))),
    compact ? h('div', { class: 'btn-row end' }, h('button', { class: 'btn ghost', type: 'button', onclick: (e) => {
      try { localStorage.setItem(dismissKey(), '1'); } catch { /* storage unavailable */ }
      e.currentTarget.closest('.onboarding').remove();
    } }, 'Hide this')) : null);
}

function viewWelcome() {
  if (!isAdmin()) return viewNew();
  shell('dashboard',
    h('div', { class: 'page-head' }, h('div', {},
      h('h1', {}, `Welcome to Prior Auth Desk${session.user.displayName ? `, ${session.user.displayName.split(' ')[0]}` : ''}`),
      h('p', { class: 'muted' }, `${session.clinic.name} is ready. A few quick steps and your team can start.`))),
    onboardingCard({ compact: false }),
    h('div', { class: 'card stack' },
      h('h2', {}, 'How it works'),
      h('ol', { class: 'how' },
        h('li', {}, h('strong', {}, 'Enter the request. '), 'CPT code, insurer and a few lines of clinical justification. Leave out names and dates of birth; anything that looks like one is removed automatically.'),
        h('li', {}, h('strong', {}, 'Review the letter. '), 'A draft appears in seconds. Edit it until it says exactly what you want.'),
        h('li', {}, h('strong', {}, 'Fill in and send. '), 'Add the patient’s details at print time. They stay on your computer.'),
        h('li', {}, h('strong', {}, 'Track it. '), 'Mark the payer’s decision. Requests that go quiet are flagged for follow-up.')),
      h('div', { class: 'btn-row' }, h('a', { class: 'btn primary', href: '#/new' }, icon('plus'), 'Create your first request'), h('a', { class: 'btn', href: '#/help' }, 'Read the quick guide'))));
}

// ---------- account & admin ----------
async function refreshSession() {
  session = await api('GET', '/api/session');
}

const act = async (fn) => { try { await fn(); } catch (err) { if (err.status !== 401) toast(err.message); } };
/** Like act(), but shows the error next to the form, where the person is looking. */
const inlineAct = async (errorEl, fn) => {
  errorEl.textContent = '';
  try { await fn(); } catch (err) { if (err.status !== 401) errorEl.textContent = err.message; }
};

function planSummary() {
  const a = session.access;
  if (a.status === 'trialing') return a.mode === 'full' ? `${a.planName} · free trial, ${a.trialDaysLeft} day${a.trialDaysLeft === 1 ? '' : 's'} left` : 'Free trial ended';
  if (a.status === 'active') return `${a.planName} plan`;
  if (a.status === 'past_due') return `${a.planName} plan · payment issue`;
  if (a.status === 'suspended') return 'Paused';
  return 'Subscription ended';
}

async function viewAccount(focus) {
  const admin = isAdmin();

  // profile
  const displayName = h('input', { type: 'text', maxlength: 80, autocomplete: 'name', value: session.user.displayName || '' });
  const digest = h('input', { type: 'checkbox', checked: session.user.digest });
  const profile = h('form', { class: 'stack', onsubmit: (e) => { e.preventDefault(); act(async () => {
    await api('PUT', '/api/profile', { name: displayName.value, ...(session.features.mail && session.user.email ? { digest: digest.checked } : {}) });
    await refreshSession(); toast('Saved');
  }); } },
    h('div', { class: 'form-grid' },
      h('label', { class: 'field' }, h('span', {}, 'Your name'), displayName),
      h('div', { class: 'field' }, h('span', { class: 'label' }, 'Signs in as'),
        h('p', { class: 'static' }, session.user.email || session.user.username,
          session.user.email ? h('span', { class: 'muted small' }, session.user.emailVerified ? ' · confirmed' : ' · not confirmed yet') : null))),
    session.features.mail && session.user.email
      ? h('label', { class: 'check' }, digest, h('span', {}, h('strong', {}, 'Email me each morning '), h('span', { class: 'muted' }, 'when requests need follow-up. It lists reference numbers and insurers only.')))
      : null,
    h('div', { class: 'btn-row' }, h('button', { class: 'btn', type: 'submit' }, 'Save')));

  // two-factor
  let mfaBody;
  if (session.user.mfaEnabled) {
    const pw = h('input', { type: 'password', autocomplete: 'current-password', placeholder: 'Your password', 'aria-label': 'Your password' });
    mfaBody = h('div', { class: 'stack' },
      h('div', { class: 'notice ok' }, icon('check'), h('div', {}, 'Two-factor sign-in is on. You enter a code from your authenticator app each time you sign in.')),
      session.clinic.requireMfa
        ? h('p', { class: 'muted small' }, 'Your clinic requires two-factor sign-in, so it cannot be turned off. If you replace your phone, ask an admin to reset it.')
        : h('form', { class: 'toolbar', onsubmit: (e) => { e.preventDefault(); act(async () => {
            await api('POST', '/api/mfa/disable', { password: pw.value });
            await refreshSession(); toast('Two-factor sign-in is off'); viewAccount();
          }); } }, pw, h('button', { class: 'btn', type: 'submit' }, 'Turn off')));
  } else {
    mfaBody = h('div', { class: 'stack' },
      h('p', { class: 'muted' }, 'Add a second step at sign-in. Even if someone learns your password, they cannot get in without your phone.'),
      mfaSetupPanel(async () => { await refreshSession(); toast('Two-factor sign-in is on'); viewAccount(); }, { askPassword: true }));
  }

  const clinicSlot = h('div', {});
  const usersSlot = h('div', {}, loading());
  const auditSlot = h('div', {}, loading());
  const secret = h('div', { 'aria-live': 'polite' });
  const section = (id, title, aside, ...body) => h('section', { class: 'card', id, 'aria-labelledby': `${id}-h` },
    h('div', { class: 'card-head' }, h('h2', { id: `${id}-h` }, title), aside), ...body);

  shell('account',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Account'),
      h('p', { class: 'muted' }, `${session.user.role === 'admin' ? 'Admin' : 'Staff'} at ${session.clinic.name}. You are signed out after ${session.idleMinutes} minutes of inactivity.`)),
      h('button', { class: 'btn', type: 'button', onclick: logout }, 'Sign out')),
    admin ? h('a', { class: 'card plan-link', href: '#/billing' },
      h('div', {}, h('p', { class: 'label' }, 'Plan and billing'), h('p', {}, planSummary())),
      h('span', { class: 'btn' }, 'Manage')) : null,
    session.user.isOperator ? h('a', { class: 'card plan-link', href: '#/operator' }, h('div', {}, h('p', { class: 'label' }, 'Operator console'), h('p', { class: 'muted' }, 'All customer clinics, plans and usage, and your HIPAA readiness checklist.')), h('span', { class: 'btn' }, 'Open')) : null,
    section('profile', 'Your profile', null, profile),
    section('password', 'Password', null, passwordForm({ currentLabel: 'Current password', onDone: () => toast('Password changed. Other devices were signed out.') })),
    section('twofactor', 'Two-factor sign-in', null, mfaBody),
    admin ? section('staff', 'Team', null, h('div', { class: 'stack' }, secret, usersSlot)) : null,
    admin ? section('clinic', 'Clinic settings', null, clinicSlot) : null,
    admin ? section('data', 'Your data', null,
      h('p', { class: 'muted' }, 'Download everything your clinic has stored here, at any time, including after a subscription ends.'),
      h('div', { class: 'btn-row' },
        h('a', { class: 'btn', href: '/api/export.json', download: true }, icon('download'), 'Download all data (JSON)'),
        h('a', { class: 'btn', href: '/api/requests.csv', download: true }, icon('download'), 'Tracker as spreadsheet (CSV)'),
        h('a', { class: 'btn', href: '/api/audit.csv', download: true }, icon('download'), 'Activity log (CSV)'))) : null,
    admin ? section('audit', 'Activity log', h('span', { class: 'muted small' }, 'Newest first'), auditSlot) : null);
  const jump = (id) => {
    const el = document.getElementById(id);
    if (!el) return;
    el.scrollIntoView({ block: 'start' });
    (el.querySelector('input, button, select, textarea') || el).focus({ preventScroll: true });
  };
  if (focus === 'twofactor') jump('twofactor');
  if (!admin) return;

  function renderClinic() {
    const c = session.clinic;
    const name = h('input', { type: 'text', maxlength: 80, value: c.name });
    const requireMfa = h('input', { type: 'checkbox', checked: c.requireMfa });
    const days = (key, label) => {
      const input = h('input', { type: 'number', min: 1, max: 120, inputmode: 'numeric', value: c.followUp[key], 'aria-describedby': 'followup-help' });
      return { input, wrap: h('label', { class: 'field' }, h('span', {}, label), h('div', { class: 'suffix' }, input, h('span', { class: 'muted' }, 'days'))) };
    };
    const fu = { standard: days('standard', 'Standard requests'), expedited: days('expedited', 'Expedited requests'), appealed: days('appealed', 'Appeals') };
    const allow = h('textarea', { rows: 3, 'aria-describedby': 'allow-help', placeholder: 'Bruce protocol\nHoffa fat pad', value: (c.deidAllow || []).join('\n') });
    const pName = h('input', { type: 'text', maxlength: 80, placeholder: 'e.g. Dr. A. Rivera', 'aria-label': 'Provider name' });
    const pNpi = h('input', { type: 'text', inputmode: 'numeric', maxlength: 10, placeholder: '10-digit NPI', 'aria-label': 'NPI' });
    const providerError = h('p', { class: 'field-error', role: 'alert' });
    clinicSlot.replaceChildren(h('div', { class: 'stack' },
      h('form', { class: 'stack', onsubmit: (e) => { e.preventDefault(); act(async () => {
        session.clinic = await api('PUT', '/api/clinic', {
          name: name.value, requireMfa: requireMfa.checked, deidAllow: allow.value.split('\n'),
          followUp: { standard: Number(fu.standard.input.value), expedited: Number(fu.expedited.input.value), appealed: Number(fu.appealed.input.value) },
        });
        await refreshSession(); toast('Clinic settings saved'); viewAccount();
      }); } },
        h('label', { class: 'field' }, h('span', {}, 'Clinic name ', h('span', { class: 'hint' }, '(appears on letters)')), name),
        h('fieldset', { class: 'plain' }, h('legend', { class: 'label' }, 'Follow-up reminders'),
          h('p', { class: 'muted small', id: 'followup-help' }, 'Flag a request for follow-up when the payer has not answered after this many days.'),
          h('div', { class: 'form-grid three' }, fu.standard.wrap, fu.expedited.wrap, fu.appealed.wrap)),
        h('label', { class: 'field' }, h('span', {}, 'Clinical terms that are never removed ', h('span', { class: 'hint' }, '(one per line, optional)')), allow,
          h('p', { class: 'muted small', id: 'allow-help' }, 'If a term your clinic uses is mistaken for a name, such as an eponymous test or protocol, add the whole phrase here. Never add a patient’s name.')),
        h('label', { class: 'check' }, requireMfa, h('span', {}, h('strong', {}, 'Require two-factor sign-in for everyone. '),
          h('span', { class: 'muted' }, 'Staff without it are asked to set it up the next time they open the app.'))),
        h('div', { class: 'btn-row' }, h('button', { class: 'btn primary', type: 'submit' }, 'Save clinic settings'))),
      h('div', { id: 'providers' },
        h('p', { class: 'label' }, 'Providers ', h('span', { class: 'hint' }, '(chosen when you fill in a letter)')),
        c.providers.length
          ? h('ul', { class: 'plain-list' }, c.providers.map((p) => h('li', {}, h('span', {}, p.name, h('span', { class: 'muted' }, ` · NPI ${p.npi}`)),
              h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Remove ${p.name}?`) && act(async () => { session.clinic = await api('DELETE', `/api/providers/${p.id}`); await refreshSession(); renderClinic(); }) }, 'Remove'))))
          : h('p', { class: 'muted small' }, 'No providers yet. Add one so letters can be signed without retyping.'),
        h('form', { class: 'toolbar gap', onsubmit: (e) => { e.preventDefault(); inlineAct(providerError, async () => {
          session.clinic = await api('POST', '/api/providers', { name: pName.value, npi: pNpi.value });
          await refreshSession(); toast('Provider added'); renderClinic();
        }); } }, pName, pNpi, h('button', { class: 'btn', type: 'submit' }, 'Add provider')), providerError)));
  }

  const showSecret = (username, password) => secret.replaceChildren(h('div', { class: 'notice warn' }, icon('alert'),
    h('div', {}, h('strong', {}, `Temporary password for ${username}: `), h('span', { class: 'mono' }, password),
      h('div', { class: 'small' }, 'It is shown only now. Give it to them in person. They choose their own password when they first sign in.'))));

  async function loadUsers() {
    let data;
    try { data = await api('GET', '/api/users'); } catch (err) { if (err.status !== 401) usersSlot.replaceChildren(h('div', { class: 'notice error' }, err.message)); return; }
    const who = h('input', { type: 'text', inputmode: 'email', placeholder: 'name@yourclinic.com', autocapitalize: 'none', autocomplete: 'off', spellcheck: 'false', maxlength: 254, 'aria-label': 'Email address', 'aria-describedby': 'invite-help' });
    const name = h('input', { type: 'text', placeholder: 'Their name (optional)', maxlength: 80, 'aria-label': 'Their name' });
    const role = h('select', { 'aria-label': 'Role' }, h('option', { value: 'staff' }, 'Staff'), h('option', { value: 'admin' }, 'Admin'));
    const inviteError = h('p', { class: 'field-error', role: 'alert' });
    const path = (u, tail = '') => `/api/users/${encodeURIComponent(u.username)}${tail}`;
    const full = data.seats >= data.seatLimit;
    const statusOf = (u) => u.invitePending ? 'Invited' : u.temporaryPassword ? 'Temporary password' : u.lastLoginAt ? `Last signed in ${ago(u.lastLoginAt)}` : 'Not signed in yet';
    usersSlot.replaceChildren(
      h('p', { class: 'muted small' }, `${data.seats} of ${data.seatLimit} seats used on your plan.`),
      h('ul', { class: 'people' }, data.users.map((u) => {
        const me = u.username === session.user.username;
        const roleSel = h('select', { 'aria-label': `Role for ${u.name || u.username}` }, h('option', { value: 'staff', selected: u.role === 'staff' }, 'Staff'), h('option', { value: 'admin', selected: u.role === 'admin' }, 'Admin'));
        roleSel.addEventListener('change', () => {
          if (roleSel.value === 'admin' && !confirm(`Make ${u.name || u.username} an admin? Admins manage staff, billing and exports, and can read the activity log.`)) { roleSel.value = u.role; return; }
          if (roleSel.value === 'staff' && !confirm(`Change ${u.name || u.username} to staff?`)) { roleSel.value = u.role; return; }
          act(async () => {
          try { await api('PUT', path(u, '/role'), { role: roleSel.value }); toast(`${u.name || u.username} is now ${roleSel.value === 'admin' ? 'an admin' : 'staff'}`); if (me) { await refreshSession(); viewAccount(); } }
          catch (err) { roleSel.value = u.role; throw err; }
          });
        });
        return h('li', {},
          h('div', { class: 'who' }, h('strong', {}, u.name || u.username, me ? ' (you)' : ''),
            h('span', { class: 'muted small' }, u.name ? `${u.email || u.username} · ` : '', statusOf(u), u.mfaEnabled ? ' · two-factor on' : '')),
          roleSel,
          h('div', { class: 'btn-row end' },
            u.invitePending && session.features.mail ? h('button', { class: 'btn ghost', type: 'button', onclick: () => act(async () => { await api('POST', path(u, '/invite')); toast(`Invitation sent again to ${u.email}`); }) }, 'Resend invite') : null,
            u.invitePending || me ? null : h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Give ${u.name || u.username} a temporary password? They will be signed out and choose a new password at next sign-in.`) && act(async () => {
              const out = await api('POST', path(u, '/reset'));
              showSecret(out.username, out.password);
              loadUsers();
            }) }, 'Reset password'),
            u.mfaEnabled && !me ? h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Reset two-factor for ${u.name || u.username}? Use this when they have lost or replaced their phone.`) && act(async () => {
              await api('POST', path(u, '/mfa-reset'));
              if (me) await refreshSession();
              toast(`Two-factor reset for ${u.name || u.username}`);
              loadUsers();
            }) }, 'Reset two-factor') : null,
            me ? null : h('button', { class: 'btn ghost danger', type: 'button', onclick: () => confirm(`Remove ${u.name || u.username}? They will lose access immediately.`) && act(async () => {
              await api('DELETE', path(u));
              toast(`${u.name || u.username} removed`);
              loadUsers();
            }) }, 'Remove')));
      })),
      full
        ? h('div', { class: 'notice' }, icon('user'), h('div', {}, `All ${data.seatLimit} seats on your plan are in use. `, h('a', { href: '#/billing' }, 'Upgrade your plan'), ' to add more people.'))
        : h('form', { class: 'stack invite', onsubmit: (e) => { e.preventDefault(); inlineAct(inviteError, async () => {
            const out = await api('POST', '/api/users', { username: who.value, name: name.value, role: role.value });
            if (out.invited) {
              secret.replaceChildren(h('div', { class: 'notice ok' }, icon('mail'), h('div', {}, out.sent ? `Invitation sent to ${out.username}. The link works for 7 days.` : `${out.username} was added, but the email could not be sent. Use “Resend invite” to try again.`)));
            } else showSecret(out.username, out.password);
            loadUsers();
          }); } },
            h('p', { class: 'label' }, 'Add someone'),
            h('div', { class: 'toolbar' }, who, name, role, h('button', { class: 'btn primary', type: 'submit' }, session.features.mail ? 'Send invite' : 'Add')),
            inviteError,
            h('p', { class: 'muted small', id: 'invite-help' }, session.features.mail
              ? 'We email them a link to choose their own password. For someone without email, enter a short username instead and you will get a temporary password to give them.'
              : 'You will get a temporary password to give them in person. They choose their own when they first sign in.')));
  }
  const auditRows = [];
  async function loadAudit(older = false) {
    let data;
    const before = older && auditRows.length ? `?before=${auditRows.at(-1).id}` : '';
    try { data = await api('GET', `/api/audit${before}`); } catch (err) { if (err.status !== 401) auditSlot.replaceChildren(h('div', { class: 'notice error' }, err.message)); return; }
    auditRows.push(...data.entries);
    auditSlot.replaceChildren(h('div', { class: 'table-scroll tall' }, h('table', { class: 'data plain' },
      h('thead', {}, h('tr', {}, h('th', {}, 'When'), h('th', {}, 'Who'), h('th', {}, 'What'), h('th', {}, 'Request'), h('th', {}, 'Detail'))),
      h('tbody', {}, auditRows.map((e) => h('tr', {},
        h('td', {}, fmtDateTime(e.at)), h('td', {}, e.actor), h('td', {}, e.action.replace(/_/g, ' ')),
        h('td', { class: 'mono' }, e.ref || ''), h('td', {}, e.detail || '')))))),
      data.more ? h('div', { class: 'btn-row gap-top' }, h('button', { class: 'btn', type: 'button', onclick: (e) => { e.currentTarget.disabled = true; loadAudit(true); } }, 'Show older entries')) : null);
  }
  renderClinic();
  await loadUsers();
  loadAudit();
  if (focus === 'providers' || focus === 'staff') jump(focus);
}

// ---------- billing ----------
const meter = (label, used, limit) => {
  const pct = limit ? Math.min(100, (used / limit) * 100) : 0;
  const bar = h('span', { class: `fill ${pct >= 100 ? 'denied' : pct >= 80 ? 'appealed' : ''}` });
  bar.style.width = `${pct}%`;
  return h('div', { class: 'bar-row' }, h('span', { class: 'name' }, label), h('span', { class: 'num' }, `${used.toLocaleString()} of ${limit.toLocaleString()}`),
    h('span', { class: 'track', role: 'progressbar', 'aria-label': label, 'aria-valuemin': 0, 'aria-valuemax': limit, 'aria-valuenow': used }, bar));
};

async function viewBilling(sub) {
  if (!isAdmin()) return viewAccount();
  shell('billing', loading());
  if (sub === 'success') {
    // Stripe sends people back before its webhook arrives; wait briefly for the plan to switch on.
    shell('billing', h('div', { class: 'card stack center-card' }, loading('Thanks! Activating your subscription…')));
    for (let i = 0; i < 10; i++) {
      await refreshSession().catch(() => {});
      if (session.access.status === 'active') break;
      await new Promise((r) => setTimeout(r, 1500));
    }
    history.replaceState(null, '', '#/billing');
    if (session.access.status === 'active') toast('Your subscription is active. Thank you!');
  }
  let b;
  try { b = await api('GET', '/api/billing'); } catch (err) { if (err.status !== 401) shell('billing', h('div', { class: 'notice error' }, err.message)); return; }
  await refreshSession().catch(() => {});

  const a = b.access;
  const statusLine = b.stripeTrialing ? `${a.planName} plan · your card is saved and first charged on ${fmtDate(b.currentPeriodEnd)}, when the free trial ends` : {
    trialing: a.mode === 'full' ? `Free trial of the ${a.planName} plan · ${a.trialDaysLeft} day${a.trialDaysLeft === 1 ? '' : 's'} left` : 'Your free trial has ended',
    active: `${a.planName} plan${b.currentPeriodEnd ? ` · renews ${fmtDate(b.currentPeriodEnd)}` : ''}`,
    past_due: `${a.planName} plan · we could not take the last payment`,
    canceled: 'Your subscription has ended',
  }[a.status];

  const go = async (button, path, body) => {
    button.disabled = true;
    try { location.href = (await api('POST', path, body)).url; } catch (err) { button.disabled = false; if (err.status !== 401) toast(err.message); }
  };
  const manage = b.canManage && b.billingEnabled
    ? h('button', { class: 'btn primary', type: 'button', onclick: (e) => go(e.currentTarget, '/api/billing/portal') }, icon('card'), 'Manage billing')
    : null;

  const planCard = (p) => {
    const current = b.hasSubscription && a.plan === p.key;
    let action;
    if (current) action = h('span', { class: 'badge-inline' }, 'Your plan');
    else if (b.hasSubscription && b.billingEnabled) action = h('button', { class: 'btn', type: 'button', onclick: (e) => go(e.currentTarget, '/api/billing/portal') }, `Switch to ${p.name}`);
    else if (b.billingEnabled && p.available) action = h('button', { class: `btn ${p.recommended ? 'primary' : ''}`, type: 'button', onclick: (e) => go(e.currentTarget, '/api/billing/checkout', { plan: p.key }) }, `Choose ${p.name}`);
    else action = b.supportEmail ? h('a', { class: 'btn', href: `mailto:${b.supportEmail}?subject=${encodeURIComponent(`${p.name} plan for ${session.clinic.name}`)}` }, 'Contact us') : null;
    return h('article', { class: `plan-card${p.recommended ? ' recommended' : ''}${current ? ' current' : ''}` },
      p.recommended && !current ? h('p', { class: 'badge' }, 'Most popular') : null,
      h('h3', {}, p.name), h('p', { class: 'muted small' }, p.blurb),
      h('p', { class: 'price' }, h('span', {}, `$${p.price}`), ' / month'),
      h('ul', {}, h('li', {}, icon('check'), `${p.seats} staff accounts`), h('li', {}, icon('check'), `${p.requestsPerMonth.toLocaleString()} requests a month`), session.ai.enabled ? h('li', {}, icon('check'), `${p.aiDraftsPerDay.toLocaleString()} AI drafts a day`) : null),
      action);
  };

  shell('billing',
    h('a', { class: 'back', href: '#/account' }, icon('back'), 'Account'),
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Plan and billing'), h('p', { class: 'muted' }, statusLine)), manage),
    h('section', { class: 'card stack', 'aria-labelledby': 'usage-h' },
      h('h2', { id: 'usage-h' }, 'Usage'),
      h('div', { class: 'bars' },
        meter('Staff accounts', b.usage.seats, b.usage.seatLimit),
        meter('Requests this month', b.usage.requestsThisMonth, b.usage.requestLimit),
        session.ai.enabled ? meter('AI drafts today', b.usage.aiToday, b.usage.aiLimit) : null)),
    h('section', { 'aria-labelledby': 'plans-h' },
      h('h2', { id: 'plans-h', class: 'section-title' }, b.hasSubscription ? 'Plans' : 'Choose a plan'),
      !b.billingEnabled ? h('div', { class: 'notice gap' }, icon('card'), h('div', {}, 'Online payment is not set up on this server. ',
        b.supportEmail ? ['Email ', h('a', { href: `mailto:${b.supportEmail}` }, b.supportEmail), ' and we will set up your plan.'] : 'Contact your provider to change plans.')) : null,
      h('div', { class: 'plan-grid' }, b.plans.map(planCard)),
      h('p', { class: 'small muted center gap-top' }, 'Prices in US dollars, billed monthly. Change or cancel any time. If you cancel, your account becomes read-only and you can still export everything.')));
}

// ---------- help ----------
function viewHelp() {
  const q = (question, ...answer) => h('details', { class: 'faq' }, h('summary', {}, question), h('div', { class: 'stack' }, answer.map((a) => (typeof a === 'string' ? h('p', {}, a) : a))));
  shell('help',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Help'), h('p', { class: 'muted' }, 'Quick answers for your team.'))),
    h('section', { class: 'card stack' },
      h('h2', {}, 'Getting started'),
      q('What should I type into a new request?',
        'The CPT or HCPCS code, the insurer, the plan type, and a short clinical justification: symptoms and how long they have lasted, treatments already tried, relevant findings, and why the service is needed now.',
        'Do not type the patient’s name, date of birth, phone number, member ID or address. The request gets a reference number (like PA-7F3K2Q) that you write in the patient’s chart instead.'),
      q('What happens if someone types a name or date of birth by mistake?',
        `Before anything is saved${textSentToAi() ? ' or sent for drafting' : ''}, the server looks for names, dates, phone numbers, ID numbers, addresses and emails and replaces them with labels like [NAME] or [DOB]. The form shows you what will be removed as you type.`,
        'Automatic removal can miss unusual names, so please still leave identifiers out.'),
      q('Where do the letters come from?',
        codesOnly()
          ? 'An AI writes the framework of the letter from the billing codes and the choices you pick from lists (insurer, plan type, review type). It is never given anything you type. Your clinical summary is then added to the letter on our own server, and placeholders like [PATIENT NAME] are left for you to fill in when you print. Always read and edit the draft before sending it.'
          : session.ai.enabled
            ? 'An AI drafts the letter from the de-identified request. It is told to use only the facts you entered and to leave placeholders like [PATIENT NAME] for anything identifying. Always read and edit the draft before sending it.'
            : 'Letters start from a standard template filled in from the de-identified request. Always read and edit the draft before sending it.'),
      q('How do I put the patient’s name on the letter?',
        'Open the request and choose “Fill in & print”. Type the patient’s details there; they are merged into the letter in your browser only and are never sent to our servers. Then print it or save it as a PDF.')),
    h('section', { class: 'card stack' },
      h('h2', {}, 'Tracking requests'),
      q('What do the statuses mean?',
        h('ul', { class: 'plain-bullets' },
          h('li', {}, h('strong', {}, 'Pending: '), 'sent to the payer, waiting for a decision.'),
          h('li', {}, h('strong', {}, 'Approved: '), 'the payer authorized the service.'),
          h('li', {}, h('strong', {}, 'Denied: '), 'the payer said no. Record the reason they gave; it is used to draft the appeal.'),
          h('li', {}, h('strong', {}, 'Appealed: '), 'you have sent an appeal and are waiting again.'))),
      q('What does “Needs follow-up” mean?',
        `A request is flagged when the payer has not answered after a set number of days (now ${session.followUpDays.standard} for standard, ${session.followUpDays.expedited} for expedited and ${session.followUpDays.appealed} for appeals). Admins can change these in Account › Clinic settings.`),
      q('I marked the wrong status. Can I undo it?',
        'Yes. Open the request and choose “Made a mistake? Correct the last change”. Give a short reason. The original change stays in the history so there is a clear record.'),
      q('How do I write an appeal?',
        'Mark the request as denied and choose the reason the payer gave. An “Appeal letter” section appears; choose “Draft appeal letter”, review it, then fill in and print as usual.'),
      q('Can I reuse a previous request?',
        'Open it and choose “Start a similar request”. The code, insurer and justification are copied into a new request for you to adjust.')),
    h('section', { class: 'card stack' },
      h('h2', {}, 'Your account'),
      q('What is two-factor sign-in?',
        'After your password, you enter a 6-digit code from an app on your phone. Set it up in Account. If you lose or replace your phone, ask a clinic admin to reset it, then set it up again.'),
      q('I forgot my password.', publicInfo.mailEnabled
        ? 'Use “Forgot your password?” on the sign-in page and we will email you a link. Or ask a clinic admin to give you a temporary password.'
        : 'Ask a clinic admin to reset it from Account. You will choose a new password when you sign in.'),
      q('Why was I signed out?', `For safety, you are signed out after ${session.idleMinutes} minutes without activity.`),
      q('How do we get our data out?', 'Admins can download everything from Account › Your data, at any time, including after a subscription ends.')),
    session.supportEmail ? h('div', { class: 'notice' }, icon('mail'), h('div', {}, 'Still stuck? Email ', h('a', { href: `mailto:${session.supportEmail}` }, session.supportEmail), '. Please do not include patient information.')) : null);
}

// ---------- operator console ----------
const READY_STATE = { ok: { icon: 'check', label: 'In place' }, todo: { icon: 'alert', label: 'To do' }, info: { icon: 'help', label: 'Optional' } };

function printReadiness(ready) {
  const mark = { ok: '[in place]', todo: '[TO DO]', info: '[optional]' };
  const lines = [
    'HIPAA readiness checklist',
    `Printed ${fmtDate(new Date().toISOString())} by ${session.user.email || session.user.username}`,
    'A working record of safeguards. It is not a certification and not legal advice.',
    '',
    'CHECKED AUTOMATICALLY',
    ...ready.checks.map((c) => `${mark[c.state]} ${c.title}: ${c.detail}${c.fix ? ` To fix: ${c.fix}` : ''}`),
    '',
    'CONFIRMED BY THE OPERATOR',
    ...ready.attestations.map((a) => (a.doneAt
      ? `[${a.due ? 'DUE AGAIN' : 'done'}] ${a.title} (confirmed ${fmtDate(a.doneAt)} by ${a.doneBy}${a.note ? `; ${a.note}` : ''})`
      : `[TO DO] ${a.title}`)),
    '',
    'ALWAYS ON IN THE SOFTWARE',
    ...ready.builtIn.map((b) => `- ${b}`),
  ];
  document.getElementById('print-sheet')?.remove();
  const sheet = h('div', { id: 'print-sheet' }, lines.join('\n'));
  document.body.append(sheet);
  window.addEventListener('afterprint', () => sheet.remove(), { once: true });
  window.print();
}

/** What the server can check for itself, what only a person can confirm, and what is always on. */
function readinessCard(ready) {
  const counted = ready.checks.filter((c) => c.state !== 'info');
  const total = counted.length + ready.attestations.length;
  const open = counted.filter((c) => c.state === 'todo').length + ready.attestations.filter((a) => !a.doneAt || a.due).length;
  const record = (a, done) => act(async () => {
    let note = null;
    if (done) {
      note = prompt('Add a note for your records (optional), for example where the signed copy is kept. Do not include patient information.', a.note ?? '');
      if (note === null) return;
    } else if (!confirm(`Clear “${a.title}”?`)) return;
    await api('PUT', `/api/operator/readiness/${a.key}`, { done, note });
    toast(done ? 'Recorded' : 'Cleared');
    viewOperator();
  });
  const mark = (state) => h('span', { class: 'ready-mark' }, icon(READY_STATE[state].icon), h('span', { class: 'sr-only' }, `${READY_STATE[state].label}: `));
  const auto = ready.checks.map((c) => h('li', { class: `ready-item ${c.state}` }, mark(c.state),
    h('div', { class: 'ready-body' }, h('strong', {}, c.title), h('div', { class: 'muted small' }, c.detail),
      c.fix ? h('div', { class: 'small' }, h('strong', {}, 'To fix: '), c.fix) : null)));
  const manual = ready.attestations.map((a) => {
    const done = Boolean(a.doneAt) && !a.due;
    const repeatBy = a.doneAt && a.renewDays ? fmtDate(new Date(Date.parse(a.doneAt) + a.renewDays * 86_400_000).toISOString()) : null;
    return h('li', { class: `ready-item ${done ? 'ok' : 'todo'}` }, mark(done ? 'ok' : 'todo'),
      h('div', { class: 'ready-body' }, h('strong', {}, a.title),
        h('div', { class: 'muted small' }, a.help, a.link ? [' ', h('a', { href: a.link, target: '_blank', rel: 'noopener noreferrer' }, a.linkText)] : null),
        a.doneAt ? h('div', { class: 'small' }, `Confirmed ${fmtDate(a.doneAt)} by ${a.doneBy}`, a.note ? ` · ${a.note}` : '',
          a.due ? h('strong', {}, ' · Due again: repeat it, then confirm.') : repeatBy ? ` · repeat by ${repeatBy}` : '') : null),
      h('div', { class: 'btn-row' }, done
        ? h('button', { class: 'btn ghost', type: 'button', onclick: () => record(a, false) }, 'Undo')
        : h('button', { class: 'btn', type: 'button', onclick: () => record(a, true) }, a.due ? 'Confirm again' : 'Mark as done')));
  });
  return h('section', { class: 'card stack', id: 'readiness' },
    h('div', { class: 'card-head' }, h('h2', {}, 'HIPAA readiness'),
      h('button', { class: 'btn ghost', type: 'button', onclick: () => printReadiness(ready) }, 'Print for your records')),
    h('p', { class: 'muted' }, 'A working checklist for running this service. It is not a certification (none exists for HIPAA) and not legal advice.'),
    h('div', { class: 'ready-summary' },
      h('progress', { value: total - open, max: total, 'aria-label': 'Readiness items in place' }),
      h('strong', {}, open ? `${total - open} of ${total} in place · ${open} to do` : `All ${total} in place`)),
    h('details', { class: 'ready-group', open: counted.some((c) => c.state === 'todo') },
      h('summary', {}, 'Checked automatically'), h('ul', { class: 'ready-list' }, auto)),
    h('details', { class: 'ready-group', open: ready.attestations.some((a) => !a.doneAt || a.due) },
      h('summary', {}, 'For you to confirm'), h('ul', { class: 'ready-list' }, manual)),
    h('details', { class: 'ready-group' },
      h('summary', {}, 'Always on in the software'),
      h('p', { class: 'muted small' }, 'Useful when filling in a risk assessment or a clinic’s security questionnaire.'),
      h('ul', { class: 'plain-bullets' }, ready.builtIn.map((b) => h('li', {}, b)))));
}

async function viewOperator() {
  if (!session.user.isOperator) return viewNew();
  shell('operator', loading());
  let d;
  let ready;
  try { [d, ready] = await Promise.all([api('GET', '/api/operator/clinics'), api('GET', '/api/operator/readiness')]); } catch (err) { if (err.status !== 401) shell('operator', h('h1', {}, 'Operator console'), h('div', { class: 'notice warn' }, icon('alert'), h('div', {}, err.message))); return; }
  const t = d.totals;
  const tile = (label, value, sub) => h('div', { class: 'tile' }, h('p', { class: 'label small' }, label), h('div', { class: 'value' }, value), sub ? h('div', { class: 'sub' }, sub) : null);
  const STATUS_LABEL = { trialing: 'Trial', active: 'Active', past_due: 'Past due', canceled: 'Ended' };
  const save = (c, body, message) => act(async () => { await api('PUT', `/api/operator/clinics/${c.id}`, body); toast(message || `${c.name} updated`); viewOperator(); });
  const rows = d.clinics.map((c) => {
    const override = h('select', { 'aria-label': `Free upgrade for ${c.name}` }, h('option', { value: '' }, 'None'), d.plans.map((p) => h('option', { value: p.key, selected: p.key === c.plan_override }, p.name)));
    override.addEventListener('change', () => {
      if (!confirm(override.value ? `Give ${c.name} the ${override.selectedOptions[0].text} plan for free?` : `Remove the free upgrade from ${c.name}?`)) { override.value = c.plan_override ?? ''; return; }
      save(c, { planOverride: override.value || null }, override.value ? `${c.name} upgraded for free to ${override.value}` : `Free upgrade removed for ${c.name}`);
    });
    let billingCell;
    if (c.stripeLive) {
      billingCell = h('div', {}, h('strong', {}, d.plans.find((p) => p.key === c.plan)?.name ?? c.plan), h('div', { class: 'muted small' }, `Stripe: ${c.stripe_status}${c.amount_cents ? ` · $${(c.amount_cents / 100).toLocaleString()}/mo` : ''}`));
    } else {
      const plan = h('select', { 'aria-label': `Plan for ${c.name}` }, d.plans.map((p) => h('option', { value: p.key, selected: p.key === c.plan }, p.name)));
      const status = h('select', { 'aria-label': `Status for ${c.name}` }, ['trialing', 'active', 'canceled'].map((st) => h('option', { value: st, selected: st === c.sub_status }, STATUS_LABEL[st])));
      plan.addEventListener('change', () => { if (!confirm(`Change ${c.name} to the ${plan.selectedOptions[0].text} plan?`)) { plan.value = c.plan; return; } save(c, { plan: plan.value }); });
      status.addEventListener('change', () => { if (!confirm(`Set ${c.name} to "${status.selectedOptions[0].text}"?`)) { status.value = c.sub_status; return; } save(c, { status: status.value }); });
      billingCell = h('div', { class: 'stack-tight' }, plan, status,
        c.sub_status === 'trialing' ? h('div', { class: 'muted small' }, c.mode === 'full' ? `${c.trialDaysLeft} days left` : 'trial expired') : h('div', { class: 'muted small' }, c.sub_status === 'active' ? 'invoiced outside Stripe' : ''));
    }
    return h('tr', { class: c.billing_alert ? 'alert-row' : null },
      h('td', {}, h('strong', {}, c.name), c.internal ? h('span', { class: 'internal-tag' }, 'Your company') : null,
        c.suspended ? h('span', { class: 'internal-tag warn-tag' }, 'Paused') : null,
        h('div', { class: 'muted small' }, `#${c.id} · since ${fmtDate(c.created_at)}`),
        c.billing_alert ? h('div', { class: 'field-error' }, `Two live Stripe subscriptions (${c.billing_alert}). Cancel one in Stripe and refund.`,
          ' ', h('button', { class: 'linklike', type: 'button', onclick: () => save(c, { clearAlert: true }, 'Alert cleared') }, 'Clear')) : null),
      h('td', {}, billingCell),
      h('td', {}, override),
      h('td', { class: 'num' }, c.users),
      h('td', { class: 'num' }, c.requests_this_month, h('span', { class: 'muted small' }, ` / ${c.requests}`)),
      h('td', {}, c.last_login_at ? ago(c.last_login_at) : '—'),
      h('td', {}, h('div', { class: 'btn-row end' },
        !c.stripeLive && ['trialing', 'canceled'].includes(c.sub_status) ? h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(`Give ${c.name} 14 more days of free trial?`) && save(c, { extendTrialDays: 14 }) }, '+14 day trial') : null,
        h('button', { class: 'btn ghost', type: 'button', onclick: () => confirm(c.suspended ? `Restore ${c.name}?` : `Pause ${c.name}? Its staff can still sign in and export, but cannot make or change requests.`) && save(c, { suspended: !c.suspended }, c.suspended ? `${c.name} restored` : `${c.name} paused`) }, c.suspended ? 'Restore' : 'Pause'),
        c.internal ? null : h('button', { class: 'btn ghost danger', type: 'button', onclick: () => {
          const typed = prompt(`This permanently deletes ${c.name} and all of its data${c.stripeLive ? ', and cancels its Stripe subscription' : ''}. Type the clinic name to confirm.`);
          if (typed !== null) act(async () => { await api('DELETE', `/api/operator/clinics/${c.id}`, { confirmName: typed }); toast(`${c.name} deleted`); viewOperator(); });
        } }, 'Delete'))));
  });
  shell('operator',
    h('div', { class: 'page-head' }, h('div', {}, h('h1', {}, 'Operator console'), h('p', { class: 'muted' }, 'Every customer clinic. Counts only; request content is never shown here.'))),
    t.alerts ? h('div', { class: 'notice warn gap' }, icon('alert'), h('div', {}, h('strong', {}, `${t.alerts} clinic${t.alerts === 1 ? ' has' : 's have'} two live Stripe subscriptions. `), 'They are being charged twice; see the rows marked below.')) : null,
    h('div', { class: 'tiles' },
      tile('Monthly revenue', `$${t.mrr.toLocaleString()}`, `${t.paying} paying through Stripe`),
      tile('In free trial', t.trialing, `${t.cardOnFileTrials} with a card saved · ${t.signups30d} sign-ups in 30 days`),
      tile('Past due', t.pastDue, 'card payment failing'),
      tile('Read-only', t.readonly, `trial ended, canceled or paused · ${t.manual} invoiced outside Stripe`)),
    readinessCard(ready),
    h('section', { class: 'card' },
      h('div', { class: 'card-head' }, h('h2', {}, 'Clinics'), h('span', { class: 'muted small' }, `${t.clinics} customer${t.clinics === 1 ? '' : 's'}`)),
      h('div', { class: 'table-scroll' }, h('table', { class: 'data plain ops' },
        h('thead', {}, h('tr', {}, h('th', {}, 'Clinic'), h('th', {}, 'Plan and billing'), h('th', {}, 'Free upgrade'), h('th', {}, 'Users'), h('th', {}, 'Requests (month / all)'), h('th', {}, 'Last sign-in'), h('th', {}, h('span', { class: 'sr-only' }, 'Actions')))),
        h('tbody', {}, rows)))),
    h('p', { class: 'small muted' }, 'Clinics billed through Stripe follow Stripe for plan and status; change those in Stripe. Pausing and free upgrades are kept here and are never undone by Stripe. Every change appears in the customer’s own activity log.'));
}

// ---------- router ----------
const PUBLIC_VIEWS = { signup: viewSignup, forgot: viewForgot, reset: viewReset, invite: viewInvite, verify: viewVerify, confirm: viewConfirmSignup };

function route() {
  const [, view, arg, arg2] = location.hash.split('/');
  if (PUBLIC_VIEWS[view] && !(session && (view === 'signup' || view === 'forgot'))) return PUBLIC_VIEWS[view](arg);
  if (!session) return renderLogin();
  if (session.gate) return renderGate();
  if (view === 'tracker') return viewTracker();
  if (view === 'request' && /^\d+$/.test(arg || '')) return viewRequest(arg);
  if (view === 'dashboard') return viewDashboard();
  if (view === 'account') return viewAccount(arg);
  if (view === 'billing') return viewBilling(arg);
  if (view === 'help') return viewHelp();
  if (view === 'welcome') return viewWelcome();
  if (view === 'operator') return viewOperator();
  if (view === 'new' && arg === 'from' && /^\d+$/.test(arg2 || '')) return viewNew(arg2);
  if (view !== 'new') history.replaceState(null, '', '#/new');
  viewNew();
}
let routedHash = location.hash;
window.addEventListener('hashchange', () => {
  const leavingRequest = /^#\/request\/(\d+)/.exec(routedHash)?.[1];
  const stillThere = leavingRequest && location.hash.startsWith(`#/request/${leavingRequest}`);
  const pending = leavingRequest && !stillThere && [...unsaved.keys()].some((k) => k.startsWith(`${leavingRequest}:`));
  if (pending && !confirm('You have unsaved changes to a letter. Leave without saving them?')) {
    history.replaceState(null, '', routedHash);
    return;
  }
  if (leavingRequest && !stillThere) for (const k of [...unsaved.keys()]) if (k.startsWith(`${leavingRequest}:`)) unsaved.delete(k);
  routedHash = location.hash;
  route();
});
window.addEventListener('beforeunload', (e) => {
  if (unsaved.size) e.preventDefault();
});

async function start() {
  try {
    const [pub, res] = await Promise.all([
      fetch('/api/public', { credentials: 'same-origin' }).then((r) => (r.ok ? r.json() : null)).catch(() => null),
      fetch('/api/session', { credentials: 'same-origin' }),
    ]);
    if (pub) publicInfo = pub;
    session = res.ok ? await res.json() : null;
    route();
  } catch {
    renderLogin('Could not reach the server. Check your connection and reload the page.');
  }
}
start();
