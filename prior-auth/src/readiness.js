// The operator's HIPAA readiness checklist.
//
// Three parts: what this server can check about its own setup, what is always on in the software, and
// what only the people running the service can confirm (agreements signed, a risk assessment done).
// It is a working list, not legal advice and not a certification: no such certification exists.

const HOUR = 3_600_000;
const DAY = 24 * HOUR;

/**
 * Things only a person can confirm. `renewDays` marks the ones that need repeating.
 * Links go to free, official resources where there is one.
 */
export const ATTESTATIONS = [
  {
    key: 'host_baa',
    title: 'Business associate agreement in place with the company that hosts this server',
    help: 'Your hosting company stores the database, so HIPAA treats it as your business associate even though it never looks at the data. Amazon Web Services and Google Cloud both let you accept their agreement online at no charge. Do this before the first clinic signs up.',
  },
  {
    key: 'disk_encryption',
    title: 'Disk encryption is switched on for the server and anywhere backups are copied',
    help: 'On the big cloud hosts this is a free setting (often already on). It protects the data if a disk is ever lost or reused.',
  },
  {
    key: 'legal_docs',
    title: 'Your Business Associate Agreement, Terms and Privacy Policy say what you actually do',
    help: 'A starter BAA is included in the legal/templates folder. Fill in the blanks and read every line. A healthcare lawyer reviewing all three is money well spent, but it is not a legal requirement.',
  },
  {
    key: 'risk_assessment',
    title: 'Security risk assessment completed and written down',
    help: 'Required by the HIPAA Security Rule, and the first thing a regulator asks for. The US government publishes a free question-by-question tool for small organisations (the SRA Tool). Repeat it every year and after any big change.',
    link: 'https://www.healthit.gov/topic/privacy-security-and-hipaa/security-risk-assessment-tool',
    linkText: 'Free SRA Tool (HealthIT.gov)',
    renewDays: 365,
  },
  {
    key: 'policies',
    title: 'Written privacy and security policies, with one named person responsible',
    help: 'A few plain pages are enough for a small company: who may access what, passwords and two-factor sign-in, lost devices, what happens when someone leaves, and how you would respond to a breach. Name a security officer (it can be you).',
    renewDays: 365,
  },
  {
    key: 'breach_plan',
    title: 'Breach response plan: who decides, and how clinics are told',
    help: 'If patient information is ever exposed, you must tell the affected clinic without unreasonable delay. HIPAA allows up to 60 days after you discover it, but Florida gives a vendor no more than 10 days, and the clinic then has 30 days to tell the people affected. Write down who does what, and promise 10 days or fewer in your agreement.',
  },
  {
    key: 'training',
    title: 'Everyone who can reach the server or the operator console has had HIPAA training',
    help: 'Free material from HHS is enough. Keep a dated note of who was trained; the record matters as much as the training.',
    link: 'https://www.hhs.gov/hipaa/for-professionals/training',
    linkText: 'Free training material (HHS)',
    renewDays: 365,
  },
  {
    key: 'restore_test',
    title: 'A backup has been restored as a test',
    help: 'Run "npm run restore" on a spare copy and check you can sign in. A backup nobody has restored is a hope, not a backup.',
    renewDays: 365,
  },
  {
    key: 'offsite_backup',
    title: 'Backups are also kept somewhere other than the server itself',
    help: 'Turn on your host\'s automatic disk snapshots, or copy the encrypted backup files to storage at the same host, so they are covered by the agreement you already signed. Keep the copies in the United States: Florida\'s data-location rule covers backups too.',
  },
  {
    key: 'access_review',
    title: 'Access reviewed: only the people who need it can reach the server and the operator console',
    help: 'Remove accounts and keys for anyone who has left. Check that every operator uses two-factor sign-in. Keep administration inside the United States as well: some lawyers read Florida\'s data-location rule as covering access from abroad, not only storage.',
    renewDays: 180,
  },
];

/** What the software always does. Useful when answering a risk assessment or a clinic's security questionnaire. */
export const BUILT_IN = [
  'The intake form has no field for a patient name, date of birth or member ID. Names, dates, phone numbers, ID numbers, addresses and emails that staff type by mistake are detected and removed before anything is saved.',
  'Staff confirm on every request that it contains no patient identifiers.',
  'Patient details are added to a letter in the browser at print time and are never sent to this server.',
  'Each person has their own account. Passwords are stored only as salted scrypt hashes.',
  'Two-factor sign-in is available to everyone, and a clinic can require it for all of its staff.',
  'People are signed out automatically when idle, and every session ends after 12 hours.',
  'Each clinic\'s data is kept separate: every lookup is limited to the signed-in person\'s clinic.',
  'Every sign-in, change, export and operator action is recorded in an activity log the clinic can download.',
  'Clinics can export all of their data at any time, including after a subscription ends.',
  'Operators see counts and billing status only, never request content.',
];

function ago(iso, now) {
  const hours = Math.max(0, Math.round((now - Date.parse(iso)) / HOUR));
  if (hours < 1) return 'less than an hour ago';
  if (hours < 48) return `${hours} hour${hours === 1 ? '' : 's'} ago`;
  return `${Math.round(hours / 24)} days ago`;
}

const DETECTOR_NAMES = { presidio: 'Microsoft Presidio', comprehend: 'AWS Comprehend Medical' };

// Cloud regions by where they physically are. Florida (s. 408.051(3)) requires clinics' patient information
// kept off-site, including with a cloud company, to stay in the continental United States, a US territory
// or Canada. Google and Amazon region names both start with the area they are in.
const US_REGION = /^us-/i;
const CANADA_REGION = /^(?:northamerica-northeast\d|ca-(?:central|west)-\d)/i;
const OTHER_REGION = /^(?:(?:europe|asia|australia|southamerica|me|africa|eu|ap|sa|af|il|mx|cn)-|northamerica-south)/i;

/** The country a recorded server location is in, when it is a cloud region name we recognise. */
export function locationCountry(location) {
  const value = String(location ?? '').trim();
  if (US_REGION.test(value)) return 'the United States';
  if (CANADA_REGION.test(value)) return 'Canada';
  return null;
}
const LEGAL_NAMES = { terms: 'Terms', privacy: 'Privacy Policy', baa: 'Business Associate Agreement' };

/**
 * What the server can tell about its own setup.
 * state: 'ok' (in place), 'todo' (needs doing), 'info' (optional or for your information).
 */
export function automaticChecks(s, now = Date.now()) {
  const checks = [];
  const add = (key, title, state, detail, fix = null) => checks.push({ key, title, state, detail, fix });

  const https = /^https:\/\//i.test(s.appUrl || '');
  if (s.production && https) add('https', 'Encrypted connections (HTTPS)', 'ok', `Served at ${s.appUrl}, with secure cookies and browsers told to use HTTPS only.`);
  else if (s.production) add('https', 'Encrypted connections (HTTPS)', 'todo', 'APP_URL is not an https:// address.', 'Set DOMAIN (Docker setup) or APP_URL to your https address. The included Caddy setup gets a free certificate automatically.');
  else add('https', 'Encrypted connections (HTTPS)', 'todo', 'This server is running in development mode.', 'Run it with NODE_ENV=production behind HTTPS before any clinic uses it. The included Docker setup does both.');

  if (!s.ai.enabled) {
    add('ai_input', 'What the AI provider receives', 'ok', 'AI drafting is off. Letters come from the built-in template and nothing is sent to an AI provider.');
  } else if (s.ai.input === 'codes') {
    add('ai_input', 'What the AI provider receives', 'ok', 'Billing codes and menu choices only. Nothing staff type is sent, so no agreement with the AI provider is needed for patient information.');
  } else if (s.deidProvider !== 'rules') {
    add('ai_input', 'What the AI provider receives', 'info', `De-identified text, checked by the built-in rules and ${DETECTOR_NAMES[s.deidProvider] ?? s.deidProvider}. Automatic removal can still miss an unusual name; codes-only mode (AI_INPUT=codes) removes that risk.`);
  } else {
    add('ai_input', 'What the AI provider receives', 'todo', 'De-identified text, with only the built-in rules checking it.', 'Set AI_INPUT=codes, or add a second detector (DEID_PROVIDER=presidio).');
  }

  if (s.deidProvider === 'rules') add('second_detector', 'Second identifier detector', 'info', 'Not in use. The built-in rules check everything staff type. Adding the free, self-hosted Presidio detector catches more unusual names (optional).');
  else add('second_detector', 'Second identifier detector', 'ok', `${DETECTOR_NAMES[s.deidProvider] ?? s.deidProvider} checks text alongside the built-in rules. If it is unreachable, nothing is saved.`);

  const b = s.backups ?? {};
  if (!b.enabled) {
    add('backups', 'Encrypted daily backups', 'todo', 'Automatic backups are off.', 'Set BACKUP_PASSPHRASE (16 or more characters) and keep a copy of it somewhere other than this server.');
  } else if (!b.lastAt) {
    add('backups', 'Encrypted daily backups', 'info', 'Switched on. The first backup is written a few minutes after the server starts.');
  } else if (now - Date.parse(b.lastAt) > 36 * HOUR) {
    add('backups', 'Encrypted daily backups', 'todo', `The newest backup is from ${ago(b.lastAt, now)}.`, 'Check the server log for "[backup]" messages and that the disk is not full.');
  } else {
    add('backups', 'Encrypted daily backups', 'ok', `Newest backup ${ago(b.lastAt, now)}; the newest ${b.keep} are kept.`);
  }

  const location = String(s.dataLocation ?? '').trim();
  const FLORIDA_RULE = 'Florida requires clinics\' patient information, backups included, to be kept in the continental United States, a US territory or Canada.';
  if (!location) {
    add('data_location', 'Where the data is kept', 'todo', `Not recorded. ${FLORIDA_RULE}`, 'Run scripts/server-setup.sh on the server (it detects the location), or set DATA_LOCATION to the region your hosting company shows.');
  } else if (locationCountry(location)) {
    add('data_location', 'Where the data is kept', 'ok', `${location}, in ${locationCountry(location)}. ${FLORIDA_RULE}`);
  } else if (OTHER_REGION.test(location)) {
    add('data_location', 'Where the data is kept', 'todo', `${location} is outside the United States and Canada. ${FLORIDA_RULE}`, 'Move the server to a United States region before a Florida clinic uses it.');
  } else {
    add('data_location', 'Where the data is kept', 'info', `Recorded as "${location}". ${FLORIDA_RULE}`);
  }

  add('operator_mfa', 'Two-factor sign-in for operators', s.operatorMfaRequired ? 'ok' : 'todo',
    s.operatorMfaRequired ? 'Required: the operator console only opens for a session signed in with a code.' : 'Not required on this server (development setting).',
    s.operatorMfaRequired ? null : 'Remove OPERATOR_MFA_OPTIONAL. It is ignored in production.');

  add('auto_signout', 'Automatic sign-out', s.idleMinutes <= 30 ? 'ok' : 'todo', `After ${s.idleMinutes} minutes without activity.`,
    s.idleMinutes <= 30 ? null : 'Set SESSION_IDLE_MINUTES to 30 or less.');

  add('email', 'Email for password resets and confirming new sign-ups', s.mail ? 'ok' : 'todo',
    s.mail ? 'Switched on. New clinics confirm their email address before an account is created.' : 'Email is not set up, so sign-ups are not confirmed and people cannot reset their own passwords.',
    s.mail ? null : 'Set SMTP_URL and MAIL_FROM.');

  add('support_contact', 'A contact address clinics can report problems to', s.supportEmail ? 'ok' : 'todo',
    s.supportEmail ? s.supportEmail : 'No support address is shown to clinics.', s.supportEmail ? null : 'Set SUPPORT_EMAIL.');

  const missing = Object.entries(s.legal ?? {}).filter(([, state]) => state === 'placeholder').map(([doc]) => LEGAL_NAMES[doc] ?? doc);
  add('legal_pages', 'Your agreements are published', missing.length ? 'todo' : 'ok',
    missing.length ? `Still showing a placeholder: ${missing.join(', ')}.` : 'Terms, Privacy Policy and Business Associate Agreement are all in place.',
    missing.length ? 'Copy the files in legal/templates into the legal folder and fill in the blanks, or set TERMS_URL, PRIVACY_URL and BAA_URL.' : null);

  return checks;
}

/** Merges what the operator has confirmed with the list above. */
export function attestationList(rows, now = Date.now()) {
  const byKey = new Map(rows.map((r) => [r.key, r]));
  return ATTESTATIONS.map((a) => {
    const row = byKey.get(a.key);
    const due = Boolean(row && a.renewDays && now - Date.parse(row.done_at) > a.renewDays * DAY);
    return {
      key: a.key,
      title: a.title,
      help: a.help,
      link: a.link ?? null,
      linkText: a.linkText ?? null,
      renewDays: a.renewDays ?? null,
      doneAt: row?.done_at ?? null,
      doneBy: row?.done_by ?? null,
      note: row?.note ?? null,
      due,
    };
  });
}
