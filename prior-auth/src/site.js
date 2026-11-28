// Server-rendered public pages: the landing page (with live plan prices) and legal pages.
// No scripts, no third-party assets, so the strict Content-Security-Policy applies unchanged.
//
// Marketing copy is deliberately careful: it describes what the software does and never claims
// "HIPAA compliant" or certification. Compliance depends on how a clinic and its vendors operate.

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

const ICON = {
  check: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>',
  shield: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3l7 3v6c0 4.5-3 7.6-7 9-4-1.4-7-4.5-7-9V6l7-3z"/></svg>',
  pen: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20h4L19 9l-4-4L4 16v4zM14 6l4 4"/></svg>',
  list: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/></svg>',
  chart: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/></svg>',
  redo: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 12a8 8 0 0114-5.3L20 9M20 4v5h-5M20 12a8 8 0 01-14 5.3L4 15M4 20v-5h5"/></svg>',
  lock: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 11h12v9H6zM8 11V8a4 4 0 018 0v3"/></svg>',
};

function page({ title, description, body }) {
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="light dark">
<title>${esc(title)}</title>
<meta name="description" content="${esc(description)}">
<link rel="stylesheet" href="/site.css">
</head>
<body>
<header class="site-head">
  <a class="brand" href="/"><span class="brand-mark" aria-hidden="true">PA</span>Prior Auth Desk</a>
  <nav aria-label="Site">
    <a href="/#how">How it works</a>
    <a href="/#pricing">Pricing</a>
    <a href="/#faq">FAQ</a>
    <a class="btn ghost" href="/app">Sign in</a>
  </nav>
</header>
${body}
<footer class="site-foot">
  <div>&copy; Prior Auth Desk</div>
  <nav aria-label="Legal">
    <a href="/legal/terms">Terms</a>
    <a href="/legal/privacy">Privacy</a>
    <a href="/legal/baa">Business Associate Agreement</a>
  </nav>
</footer>
</body>
</html>`;
}

export function renderLanding({ plans, trialDays, signupEnabled, supportEmail, aiEnabled = true, aiInput = 'codes', dataCountry = null }) {
  const drafted = aiEnabled ? 'AI-drafted' : 'Drafted';
  // What the page may promise depends on what the AI is actually given.
  const codesOnly = aiEnabled && aiInput === 'codes';
  const sentForDrafting = aiEnabled && !codesOnly;
  const cta = signupEnabled
    ? `<a class="btn primary large" href="/app#/signup">Start your ${trialDays}-day free trial</a>`
    : `<a class="btn primary large" href="/app">Sign in</a>`;
  const contact = supportEmail ? `<a href="mailto:${esc(supportEmail)}">${esc(supportEmail)}</a>` : 'us';

  const pricing = plans
    .map(
      (p) => `
    <article class="plan${p.recommended ? ' recommended' : ''}">
      ${p.recommended ? '<p class="badge">Most popular</p>' : ''}
      <h3>${esc(p.name)}</h3>
      <p class="muted">${esc(p.blurb)}</p>
      <p class="price"><span>$${esc(p.price)}</span>/month</p>
      <ul>
        <li>${ICON.check}${esc(p.seats)} staff accounts</li>
        <li>${ICON.check}${esc(p.requestsPerMonth.toLocaleString('en-US'))} requests a month</li>
        <li>${ICON.check}${drafted} letters and appeals</li>
        <li>${ICON.check}Tracker, dashboard and exports</li>
      </ul>
      ${signupEnabled ? `<a class="btn${p.recommended ? ' primary' : ''}" href="/app#/signup">Start free trial</a>` : ''}
    </article>`
    )
    .join('');

  const body = `
<main>
  <section class="hero">
    <div class="hero-text">
      <p class="eyebrow">Prior authorization for outpatient clinics</p>
      <h1>Draft prior auth letters in minutes, designed to keep patient names out of it.</h1>
      <p class="lead">Your staff enter the CPT code, the insurer and a few lines of clinical justification. Prior Auth Desk removes identifiers it detects, drafts the medical-necessity letter, and tracks every request until the payer decides.</p>
      <div class="cta-row">${cta}<a class="btn large" href="#how">See how it works</a></div>
      <p class="small muted">No credit card needed for the trial. Cancel any time, and export everything you stored.</p>
    </div>
    <div class="hero-card" aria-hidden="true">
      <div class="mock-row"><span class="mock-label">CPT</span><span>72148 · MRI lumbar spine</span></div>
      <div class="mock-row"><span class="mock-label">Insurer</span><span>Aetna · Commercial</span></div>
      <div class="mock-text">Patient <mark>[NAME]</mark>, <mark>[DOB]</mark>, has 10 weeks of radicular pain. Failed 6 weeks of PT and NSAIDs…</div>
      <div class="mock-note">${ICON.shield}2 identifiers removed before saving</div>
      <div class="mock-status"><span class="pill ok">${ICON.check}Approved</span><span class="muted">in 4 days</span></div>
    </div>
  </section>

  <section id="how" class="section">
    <h2>How it works</h2>
    <ol class="steps">
      <li><span class="step-n">1</span><h3>Enter the request</h3><p>CPT code, insurer and a short justification. There is no field for a name or date of birth, and identifiers the system detects are removed automatically.</p></li>
      <li><span class="step-n">2</span><h3>Review the draft</h3><p>${aiEnabled ? 'An AI-drafted medical-necessity letter appears in seconds, with a checklist of documents payers usually ask for.' : 'A medical-necessity letter is drafted from the request in seconds.'}${codesOnly ? ' The AI is given only the billing codes and your menu choices, never anything your staff typed.' : ''} Staff edit and approve every word.</p></li>
      <li><span class="step-n">3</span><h3>Fill in and send</h3><p>Patient details are filled in on your own computer at print time and are never sent to our servers. Track the request through to a decision.</p></li>
    </ol>
  </section>

  <section class="section features">
    <h2>Everything your front desk needs</h2>
    <div class="feature-grid">
      <div class="feature">${ICON.shield}<h3>De-identification built in</h3><p>Names, dates of birth, phone numbers, member IDs and addresses that it detects are removed on the server before anything is stored${sentForDrafting ? ' or sent for drafting' : ''}. Staff should still leave identifiers out.</p></div>
      <div class="feature">${ICON.pen}<h3>Letters and appeals</h3><p>Medical-necessity letters, and appeal letters that answer the payer's stated denial reason.</p></div>
      <div class="feature">${ICON.list}<h3>One tracker for every request</h3><p>Pending, approved, denied and appealed, with automatic follow-up reminders when a payer goes quiet.</p></div>
      <div class="feature">${ICON.chart}<h3>See what is working</h3><p>Approval rates, turnaround time, top denial reasons and volume by insurer and code.</p></div>
      <div class="feature">${ICON.lock}<h3>Built-in security</h3><p>Two-factor sign-in (optional, or required for everyone), automatic sign-out, an activity log you can download, and each clinic's data kept separate.</p></div>
      <div class="feature">${ICON.redo}<h3>Works on any device</h3><p>Built for phones, tablets and desktops. Nothing to install.</p></div>
    </div>
  </section>

  <section id="pricing" class="section">
    <h2>Simple monthly pricing</h2>
    <p class="lead center">Every plan starts with a ${trialDays}-day free trial of the full product.</p>
    <div class="plans">${pricing}</div>
    <p class="small muted center">Need more staff or volume? Contact ${contact}.</p>
  </section>

  <section id="faq" class="section faq">
    <h2>Questions clinics ask</h2>
    <details><summary>What patient information do you store?</summary><p>None that staff are asked to enter. The intake form has no field for a patient's name, date of birth or member ID, and the server removes anything that looks like an identifier from free text before saving it${sentForDrafting ? ' or sending it for drafting' : ''}. Each request gets a reference number you note in your own chart. Automated de-identification can miss things, so staff should still leave identifiers out.</p></details>
    <details><summary>How do patient details get onto the letter?</summary><p>When you print, you type the patient's details into a panel that merges them into the letter in your browser only. They are not sent to or stored on our servers.</p></details>
    ${codesOnly ? `<details><summary>What does the AI see?</summary><p>Only the CPT and ICD-10 codes, the insurer and plan type you pick from a list, and whether the request is expedited. Nothing your staff type is sent to the AI provider. Your clinical summary is added to the letter on our own server.</p></details>` : ''}
    <details><summary>Does the AI make decisions?</summary><p>No. ${codesOnly ? 'It writes the framework of the letter from the billing codes, and your own clinical summary is added to it.' : aiEnabled ? 'It drafts letters from the clinical facts your staff enter.' : 'Letters start from a standard template.'} A person at your clinic reviews and edits every letter before it goes to a payer.</p></details>
${dataCountry ? `<details><summary>Where is our data kept?</summary><p>On servers in ${esc(dataCountry)}.</p></details>
    ` : ''}<details><summary>Will you sign a Business Associate Agreement?</summary><p>Our Business Associate Agreement is part of sign-up. You can read it before you start.</p></details>
    <details><summary>What happens if we cancel?</summary><p>Your account becomes read-only. You can still sign in, view everything and export all of your data. Nothing is held hostage.</p></details>
    <details><summary>Can we try it first?</summary><p>Yes. Every plan starts with a ${trialDays}-day free trial with no card required.</p></details>
  </section>

  <section class="section final-cta">
    <h2>Spend less time on prior auth paperwork.</h2>
    ${cta}
  </section>
</main>`;

  return page({
    title: 'Prior Auth Desk · Prior authorization letters for outpatient clinics',
    description: 'Draft prior authorization letters in minutes and track every request, without sending patient identifiers to anyone.',
    body,
  });
}

const LEGAL_TITLES = { terms: 'Terms of Service', privacy: 'Privacy Policy', baa: 'Business Associate Agreement' };

/**
 * A small, safe subset of Markdown for the operator's own legal documents: headings, paragraphs,
 * bullet and numbered lists, and **bold**. Everything is escaped; no HTML or links pass through.
 */
export function renderMarkdown(src) {
  const out = [];
  let list = null;
  let para = [];
  const inline = (text) => esc(text).replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
  const endPara = () => {
    if (para.length) out.push(`<p>${inline(para.join(' '))}</p>`);
    para = [];
  };
  const endList = () => {
    if (list) out.push(`</${list}>`);
    list = null;
  };
  const item = (kind, text) => {
    endPara();
    if (list !== kind) {
      endList();
      out.push(`<${kind}>`);
      list = kind;
    }
    out.push(`<li>${inline(text)}</li>`);
  };
  for (const raw of String(src).split(/\r?\n/)) {
    const line = raw.trim();
    let m;
    if (!line) {
      endPara();
      endList();
    } else if ((m = /^(#{1,3})\s+(.*)$/.exec(line))) {
      endPara();
      endList();
      const level = m[1].length + 1; // the page title is the only h1
      out.push(`<h${level}>${inline(m[2])}</h${level}>`);
    } else if ((m = /^[-*]\s+(.*)$/.exec(line))) {
      item('ul', m[1]);
    } else if ((m = /^\d+[.)]\s+(.*)$/.exec(line))) {
      item('ol', m[1]);
    } else {
      endList();
      para.push(line);
    }
  }
  endPara();
  endList();
  return out.join('\n');
}

/** A blank the operator has not filled in yet, written {{LIKE THIS}} in the templates. */
export const hasBlanks = (text) => /\{\{[^}]*\}\}/.test(text);

/** @param markdown the operator's own document, or null to show the placeholder */
export function renderLegal(doc, { supportEmail, markdown = null }) {
  const title = LEGAL_TITLES[doc];
  const content = markdown
    ? renderMarkdown(markdown)
    : `<div class="notice-box" role="note">
    <strong>This is a placeholder.</strong> The operator of this service has not published this document yet.
    To publish it, copy <code>legal/templates/${doc}.md</code> to <code>legal/${doc}.md</code> and fill in the blanks,
    or set <code>${doc.toUpperCase()}_URL</code> to a page of your own.
  </div>`;
  const body = `
<main class="legal">
  <h1>${esc(title)}</h1>
  ${content}
  ${supportEmail ? `<p>Questions: <a href="mailto:${esc(supportEmail)}">${esc(supportEmail)}</a></p>` : ''}
</main>`;
  return page({ title: `${title} · Prior Auth Desk`, description: title, body });
}
