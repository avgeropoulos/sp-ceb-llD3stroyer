// Codes-only AI drafting, encrypted backups, the operator readiness checklist and the operator's own
// legal documents. All data is invented.

import test, { after, before } from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import path from 'node:path';
import { tmpdir } from 'node:os';
import { existsSync, mkdtempSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import { createApp } from '../src/app.js';
import { openStore } from '../src/store.js';
import { DeidError, createDeidentifier } from '../src/deid/index.js';
import { SLOTS, buildPrompt, codedFields, createDrafter, fillSlots } from '../src/ai.js';
import { BackupError, createBackup, listBackups, pruneBackups, restoreBackup } from '../src/backup.js';
import { ATTESTATIONS, attestationList, automaticChecks, locationCountry } from '../src/readiness.js';
import { renderLanding } from '../src/site.js';

const PASSWORD = 'a long enough passphrase';

// Free text that must never reach the AI in codes mode. The name is one the built-in rules do not know.
const SECRETS = {
  justification: 'Zyxwell Quorbin has had ten weeks of radicular pain and failed six weeks of therapy.',
  service: 'MRI lumbar spine ordered for Quorbin',
  payer: 'Northwind Mutual of Quorbinville',
  denial_note: 'Reviewer said Quorbin needs more therapy notes',
};
const request = {
  cpt_code: '72148',
  icd10: 'M54.16, M51.26',
  payer: 'Aetna',
  plan_type: 'Commercial',
  urgency: 'expedited',
  service: SECRETS.service,
  justification: SECRETS.justification,
  denial_reason: 'Medical necessity not met',
  denial_note: SECRETS.denial_note,
};

/** A stand-in for the Anthropic client that records every request and replies with `reply(params)`. */
function fakeClient(reply) {
  const calls = [];
  const create = async (params) => {
    calls.push(params);
    return { stop_reason: 'end_turn', model: 'test-model', content: [{ type: 'text', text: reply(params) }] };
  };
  return { calls, beta: { messages: { create } }, messages: { create } };
}
const LETTER = [
  '[LETTER DATE]',
  '',
  `${SLOTS.payer} - Utilization Management`,
  `Re: Expedited prior authorization for CPT 72148 (${SLOTS.service})`,
  'Patient: [PATIENT NAME]   DOB: [DATE OF BIRTH]   Member ID: [MEMBER ID]',
  '',
  'The clinical basis for this request is as follows.',
  '',
  SLOTS.justification,
  '',
  'On that basis the service is medically necessary.',
  '',
  'Sincerely,',
  '[PROVIDER NAME], NPI [NPI]',
  '',
  'Before submitting, confirm:',
  `- Prior imaging reports for ${SLOTS.service}`,
].join('\n');

// ---------- codes-only AI ----------

test('codes mode sends billing codes and list choices, and nothing anyone typed', () => {
  for (const kind of ['letter', 'appeal']) {
    const { system, content } = buildPrompt(kind, { ...request, payer: SECRETS.payer }, 'codes');
    for (const [field, secret] of Object.entries(SECRETS)) {
      assert.ok(!content.includes(secret), `${field} is not in the ${kind} message`);
      assert.ok(!system.includes(secret));
    }
    assert.ok(!/Quorbin/.test(system + content));
    assert.match(content, /<cpt_code>72148<\/cpt_code>/);
    assert.match(content, /<icd10_codes>M54\.16, M51\.26<\/icd10_codes>/);
    assert.match(content, /<plan_type>Commercial<\/plan_type>/);
    assert.match(content, /<urgency>expedited<\/urgency>/);
    // A typed insurer and a typed service description go as placeholders this server fills in later.
    assert.match(content, /<payer>\[PAYER NAME\]<\/payer>/);
    assert.match(content, /<service_description>\[SERVICE DESCRIPTION\]<\/service_description>/);
    assert.ok(!content.includes('clinical_justification'));
  }
  assert.match(buildPrompt('appeal', request, 'codes').content, /<denial_reason>Medical necessity not met<\/denial_reason>/);
  assert.match(buildPrompt('letter', request, 'codes').content, /<payer>Aetna<\/payer>/, 'an insurer from the list is sent by name');
});

test('codes mode rebuilds every value: anything that is not a valid code or a list choice is dropped', () => {
  const odd = codedFields({
    cpt_code: 'Quorbin',
    icd10: 'M54.16, Zyxwell, Q1, 555-12-3456',
    payer: 'Other',
    plan_type: 'Quorbin Gold PPO',
    urgency: 'whenever Quorbin likes',
    denial_reason: 'They said Quorbin is fine',
  }, 'appeal');
  assert.deepEqual(odd, {
    cpt_code: null,
    service_description: null,
    payer: SLOTS.payer,
    plan_type: null,
    icd10_codes: 'M54.16',
    urgency: 'standard',
    denial_reason: 'Not recorded',
  });
});

test('the request to the AI provider carries no typed text, and the clinic summary is merged in on the server', async () => {
  const client = fakeClient(() => LETTER);
  const drafter = createDrafter({ ANTHROPIC_API_KEY: 'test-key' }, { client });
  assert.equal(drafter.input, 'codes', 'codes is the default');
  const result = await drafter.draft({ ...request, payer: SECRETS.payer });

  const sent = JSON.stringify(client.calls);
  assert.equal(client.calls.length, 1);
  for (const secret of Object.values(SECRETS)) assert.ok(!sent.includes(secret));
  assert.ok(!sent.includes('Quorbin'));

  assert.equal(result.source, 'ai');
  assert.ok(result.draft.includes(SECRETS.justification), 'the summary is in the finished letter');
  assert.ok(result.draft.includes(`${SECRETS.payer} - Utilization Management`));
  assert.ok(result.draft.includes(`CPT 72148 (${SECRETS.service})`));
  assert.ok(!/\[CLINICAL JUSTIFICATION\]|\[PAYER NAME\]|\[SERVICE DESCRIPTION\]/.test(result.draft), 'no server-side slot is left behind');
  assert.match(result.draft, /\[PATIENT NAME\]/, 'placeholders for staff stay');
  assert.ok(!result.draft.includes('Before submitting'), 'the checklist is kept apart from the letter');
  assert.equal(result.checklist, `- Prior imaging reports for ${SECRETS.service}`);

  await drafter.appeal(request);
  const appealSent = JSON.stringify(client.calls[1]);
  assert.ok(!appealSent.includes('Quorbin'));
  assert.match(appealSent, /Medical necessity not met/);
});

test('the summary is never lost or doubled, whatever the model does with its slot', () => {
  const r = { payer: 'Aetna', service: '', justification: 'Summary text here.' };
  const missing = fillSlots('Dear reviewer,\n\nPlease approve CPT 72148 ([SERVICE DESCRIPTION]).\n\nSincerely,\n[PROVIDER NAME]', r);
  assert.equal(missing, 'Dear reviewer,\n\nPlease approve CPT 72148.\n\nClinical summary:\nSummary text here.\n\nSincerely,\n[PROVIDER NAME]');

  const twice = fillSlots('Intro.\n\n[CLINICAL JUSTIFICATION]\n\nMore.\n\n[Clinical Justification]\n\nSincerely,', r);
  assert.equal(twice.split('Summary text here.').length - 1, 1);
  assert.ok(!/justification\]/i.test(twice));

  assert.equal(fillSlots('No closing at all.', r), 'No closing at all.\n\nClinical summary:\nSummary text here.');
  // Text with characters that are special in replacements is inserted exactly as typed.
  assert.ok(fillSlots('[CLINICAL JUSTIFICATION]', { ...r, justification: 'Costs $1 and $& more $$.' }).includes('Costs $1 and $& more $$.'));
});

test('de-identified text mode is an explicit choice and does send the scrubbed summary', async () => {
  const client = fakeClient(() => 'A letter.');
  const drafter = createDrafter({ ANTHROPIC_API_KEY: 'test-key', AI_INPUT: 'deidentified' }, { client });
  assert.equal(drafter.input, 'deidentified');
  await drafter.draft(request);
  assert.ok(JSON.stringify(client.calls).includes(SECRETS.justification));
  assert.equal(createDrafter({ ANTHROPIC_API_KEY: 'k', AI_INPUT: 'anything-else' }, { client }).input, 'codes');
});

// ---------- through the app ----------

let server, base, store, vendorClinic, legalDir;
const client = fakeClient(() => LETTER);
const backups = { enabled: true, keep: 14, lastAt: null };

function session() {
  let cookie = null;
  const call = async (method, url, body) => {
    const res = await fetch(base + url, {
      method,
      headers: { 'content-type': 'application/json', 'x-requested-with': 'prior-auth-app', ...(cookie ? { cookie } : {}) },
      body: body === undefined ? undefined : JSON.stringify(body),
      redirect: 'manual',
    });
    const set = res.headers.get('set-cookie');
    if (set && /pa_session=[0-9a-f]{64}/.test(set)) cookie = set.split(';')[0];
    const text = await res.text();
    try { return { status: res.status, body: JSON.parse(text), headers: res.headers }; } catch { return { status: res.status, body: text, headers: res.headers }; }
  };
  return call;
}

before(async () => {
  store = openStore(':memory:');
  vendorClinic = store.createClinic('Vendor HQ');
  store.addUser(vendorClinic, 'owner', PASSWORD, 'admin');
  store.addUser(vendorClinic, 'staffer', PASSWORD, 'staff');
  store.setOperator('owner', true);
  legalDir = mkdtempSync(path.join(tmpdir(), 'pa-legal-'));
  const app = createApp({
    store,
    deid: createDeidentifier({}),
    drafter: createDrafter({ ANTHROPIC_API_KEY: 'test-key' }, { client }),
    mailer: { enabled: true, send: async () => true },
    config: {
      appUrl: 'https://app.example.test',
      production: true,
      supportEmail: 'help@example.test',
      operatorMfaRequired: false,
      legalDir,
      legal: { privacy: 'https://example.test/privacy' },
      backups: { enabled: true, keep: 14, last: () => (backups.lastAt ? { at: backups.lastAt } : null) },
    },
  });
  server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${server.address().port}`;
});
after(() => server.close());

test('a name the rules miss still never reaches the AI, yet the letter is complete', async () => {
  const api = session();
  await api('POST', '/api/login', { username: 'owner', password: PASSWORD });
  assert.deepEqual((await api('GET', '/api/session')).body.ai, { enabled: true, input: 'codes' });
  assert.equal((await api('GET', '/api/public')).body.aiInput, 'codes');

  client.calls.length = 0;
  const created = await api('POST', '/api/requests', {
    confirmNoIdentifiers: true, cpt_code: '72148', icd10: 'M5416', payer: 'Other', payer_other: 'Northwind Mutual', plan_type: 'Commercial',
    urgency: 'standard', service: 'MRI lumbar spine', justification: SECRETS.justification,
  });
  assert.equal(created.status, 201);
  assert.match(created.body.justification, /Zyxwell Quorbin/, 'the built-in rules did not recognise this name');
  assert.equal(client.calls.length, 0, 'nothing is sent anywhere when a request is saved');

  const drafted = (await api('POST', `/api/requests/${created.body.id}/draft`)).body;
  assert.equal(client.calls.length, 1);
  const sent = JSON.stringify(client.calls[0]);
  for (const typed of ['Quorbin', 'radicular', 'Northwind', 'MRI lumbar']) assert.ok(!sent.includes(typed), `"${typed}" was not sent`);
  assert.match(client.calls[0].messages[0].content, /<cpt_code>72148<\/cpt_code>/);
  assert.match(client.calls[0].messages[0].content, /<icd10_codes>M54\.16<\/icd10_codes>/);

  assert.equal(drafted.draft_source, 'ai');
  assert.ok(drafted.draft.includes('ten weeks of radicular pain'));
  assert.ok(drafted.draft.includes('Northwind Mutual - Utilization Management'));
  assert.ok(drafted.draft.includes('CPT 72148 (MRI lumbar spine)'));
  assert.match(drafted.draft_checklist, /Prior imaging reports for MRI lumbar spine/);

  // An appeal: the denial category is sent, the staff note about the denial is not.
  await api('POST', `/api/requests/${created.body.id}/status`, { status: 'denied', reason: 'Medical necessity not met', note: 'Reviewer wants Quorbin therapy notes' });
  const appeal = await api('POST', `/api/requests/${created.body.id}/appeal-draft`);
  assert.equal(appeal.status, 200);
  const appealSent = JSON.stringify(client.calls[1]);
  assert.ok(!appealSent.includes('Quorbin') && !appealSent.includes('therapy notes'));
  assert.match(appealSent, /Medical necessity not met/);
  assert.ok(appeal.body.appeal_draft.includes('ten weeks of radicular pain'));
});

test('the landing page only promises what the AI mode delivers', () => {
  const args = { plans: [], trialDays: 14, signupEnabled: true, supportEmail: null };
  const codes = renderLanding({ ...args, aiEnabled: true, aiInput: 'codes' });
  assert.match(codes, /What does the AI see\?/);
  assert.match(codes, /never anything your staff typed/);
  assert.ok(!codes.includes('or sent for drafting'));
  const text = renderLanding({ ...args, aiEnabled: true, aiInput: 'deidentified' });
  assert.ok(!text.includes('What does the AI see?'));
  assert.match(text, /or sent for drafting/);
  assert.ok(!renderLanding({ ...args, aiEnabled: false }).includes('What does the AI see?'));
  // The page says where data is kept only when the server's location is known.
  assert.ok(!codes.includes('Where is our data kept?'));
  assert.match(renderLanding({ ...args, dataCountry: 'the United States' }), /Where is our data kept\?<\/summary><p>On servers in the United States\.<\/p>/);
});

// ---------- readiness checklist ----------

test('the readiness checklist is for operators only, records who confirmed what, and can be undone', async () => {
  const staff = session();
  await staff('POST', '/api/login', { username: 'staffer', password: PASSWORD });
  assert.equal((await staff('GET', '/api/operator/readiness')).status, 404);
  assert.equal((await staff('PUT', '/api/operator/readiness/host_baa', { done: true })).status, 404);

  const ops = session();
  await ops('POST', '/api/login', { username: 'owner', password: PASSWORD });
  const first = await ops('GET', '/api/operator/readiness');
  assert.equal(first.status, 200);
  assert.equal(first.body.attestations.length, ATTESTATIONS.length);
  assert.ok(first.body.attestations.every((a) => a.doneAt === null));
  assert.ok(first.body.builtIn.length > 5);
  const state = (body, key) => body.checks.find((c) => c.key === key).state;
  assert.equal(state(first.body, 'https'), 'ok');
  assert.equal(state(first.body, 'ai_input'), 'ok');
  assert.equal(state(first.body, 'email'), 'ok');
  assert.equal(state(first.body, 'support_contact'), 'ok');
  assert.equal(state(first.body, 'backups'), 'info', 'switched on, first backup not written yet');
  assert.equal(state(first.body, 'legal_pages'), 'todo');
  assert.match(first.body.checks.find((c) => c.key === 'legal_pages').detail, /Terms, Business Associate Agreement/);

  assert.equal((await ops('PUT', '/api/operator/readiness/no_such_item', { done: true })).status, 404);
  assert.equal((await ops('PUT', '/api/operator/readiness/host_baa', {})).status, 400);
  const marked = await ops('PUT', '/api/operator/readiness/host_baa', { done: true, note: '  Accepted online, copy in the shared drive  ' });
  assert.equal(marked.status, 200);
  const item = marked.body.attestations.find((a) => a.key === 'host_baa');
  assert.equal(item.doneBy, 'owner');
  assert.equal(item.note, 'Accepted online, copy in the shared drive');
  assert.ok(Date.now() - Date.parse(item.doneAt) < 5000);
  assert.ok(store.auditLog(vendorClinic).some((e) => e.action === 'readiness_confirmed' && e.detail === 'host_baa'));

  const cleared = await ops('PUT', '/api/operator/readiness/host_baa', { done: false });
  assert.equal(cleared.body.attestations.find((a) => a.key === 'host_baa').doneAt, null);

  backups.lastAt = new Date(Date.now() - 3 * 3_600_000).toISOString();
  assert.equal(state((await ops('GET', '/api/operator/readiness')).body, 'backups'), 'ok');
  backups.lastAt = new Date(Date.now() - 3 * 86_400_000).toISOString();
  assert.equal(state((await ops('GET', '/api/operator/readiness')).body, 'backups'), 'todo', 'a stale backup is flagged');
});

test('yearly items come due again, and risky settings are flagged', () => {
  const now = Date.parse('2026-11-27T12:00:00Z');
  const rows = [
    { key: 'risk_assessment', done_at: '2025-11-01T00:00:00Z', done_by: 'owner', note: null },
    { key: 'training', done_at: '2026-06-01T00:00:00Z', done_by: 'owner', note: null },
    { key: 'host_baa', done_at: '2020-01-01T00:00:00Z', done_by: 'owner', note: null },
  ];
  const list = Object.fromEntries(attestationList(rows, now).map((a) => [a.key, a]));
  assert.equal(list.risk_assessment.due, true, 'more than a year old');
  assert.equal(list.training.due, false);
  assert.equal(list.host_baa.due, false, 'an agreement does not expire on a schedule');
  assert.equal(list.policies.doneAt, null);

  const settings = {
    production: true, appUrl: 'https://app.example.test', ai: { enabled: true, input: 'codes' }, deidProvider: 'rules',
    backups: { enabled: false }, legal: { terms: 'file', privacy: 'custom', baa: 'file' }, mail: false, supportEmail: null,
    operatorMfaRequired: true, idleMinutes: 15, dataLocation: 'us-central1',
  };
  const states = (s) => Object.fromEntries(automaticChecks(s, now).map((c) => [c.key, c.state]));
  assert.deepEqual(states(settings), {
    https: 'ok', ai_input: 'ok', second_detector: 'info', backups: 'todo', data_location: 'ok', operator_mfa: 'ok', auto_signout: 'ok',
    email: 'todo', support_contact: 'todo', legal_pages: 'ok',
  });
  // Florida: clinics' patient information has to stay in the continental United States, a US territory or Canada.
  assert.equal(states({ ...settings, dataLocation: 'us-east-1' }).data_location, 'ok');
  assert.equal(states({ ...settings, dataLocation: 'northamerica-northeast1' }).data_location, 'ok');
  assert.equal(states({ ...settings, dataLocation: 'ca-central-1' }).data_location, 'ok');
  assert.equal(states({ ...settings, dataLocation: 'europe-west1' }).data_location, 'todo');
  assert.equal(states({ ...settings, dataLocation: 'northamerica-south1' }).data_location, 'todo', 'Mexico is not Canada');
  assert.equal(states({ ...settings, dataLocation: 'ap-southeast-2' }).data_location, 'todo');
  assert.equal(states({ ...settings, dataLocation: null }).data_location, 'todo', 'not recorded yet');
  assert.equal(states({ ...settings, dataLocation: 'a rack in our Tampa office' }).data_location, 'info', 'free text cannot be judged');
  assert.equal(locationCountry('us-west1'), 'the United States');
  assert.equal(locationCountry('ca-west-1'), 'Canada');
  assert.equal(locationCountry('used-to-be-somewhere'), null);
  assert.equal(locationCountry('europe-west1'), null);
  assert.equal(states({ ...settings, appUrl: 'http://app.example.test' }).https, 'todo');
  assert.equal(states({ ...settings, production: false }).https, 'todo');
  assert.equal(states({ ...settings, ai: { enabled: true, input: 'deidentified' } }).ai_input, 'todo', 'typed text sent with only the built-in rules');
  assert.equal(states({ ...settings, ai: { enabled: true, input: 'deidentified' }, deidProvider: 'presidio' }).ai_input, 'info');
  assert.equal(states({ ...settings, ai: { enabled: false, input: 'codes' } }).ai_input, 'ok');
  assert.equal(states({ ...settings, idleMinutes: 120 }).auto_signout, 'todo');
});

// ---------- the operator's own legal documents ----------

test('a legal page is published from the legal folder only once every blank is filled in', async () => {
  const get = session();
  const placeholder = await get('GET', '/legal/baa');
  assert.match(placeholder.body, /This is a placeholder/);

  writeFileSync(path.join(legalDir, 'baa.md'), '# Parties\n\nThis agreement is between {{COMPANY LEGAL NAME}} and the clinic.\n');
  assert.match((await get('GET', '/legal/baa')).body, /This is a placeholder/, 'an unfinished template is not published');

  writeFileSync(path.join(legalDir, 'baa.md'), '# Parties\n\nThis agreement is between **Example Health Software LLC** and the clinic.\n\n- One <script>alert(1)</script>\n');
  const page = (await get('GET', '/legal/baa')).body;
  assert.match(page, /<h2>Parties<\/h2>/);
  assert.match(page, /<strong>Example Health Software LLC<\/strong>/);
  assert.match(page, /&lt;script&gt;/);
  assert.ok(!page.includes('<script>'));
  assert.ok(!page.includes('This is a placeholder'));

  const redirect = await get('GET', '/legal/privacy');
  assert.equal(redirect.status, 302);
  assert.equal(redirect.headers.get('location'), 'https://example.test/privacy');
  assert.equal((await get('GET', '/legal/nothing')).status, 404);
});

// ---------- the optional second detector ----------

test('a second detector adds names the rules miss, without blanking medical eponyms, and fails closed', async (t) => {
  // A stand-in analyzer that answers the way Presidio does: it tags whichever of these words appear.
  // The tags mirror what the real analyzer returned for the same sentences.
  const TAGS = {
    'Zyxwell Quorbin': 'PERSON', Okafor: 'PERSON', Kalamazoo: 'LOCATION', McMurray: 'PERSON', Thomas: 'PERSON', Patrick: 'PERSON',
    Hoehn: 'PERSON', Yahr: 'PERSON', Romberg: 'PERSON', Tinel: 'PERSON', Finkelstein: 'PERSON', Epworth: 'LOCATION',
    Ottawa: 'LOCATION', Glasgow: 'LOCATION', Dix: 'LOCATION', Stelara: 'PERSON', '6 weeks': 'DATE_TIME',
  };
  const analyzer = http.createServer((req, res) => {
    let body = '';
    req.on('data', (chunk) => (body += chunk));
    req.on('end', () => {
      const { text } = JSON.parse(body);
      const found = [];
      for (const [word, type] of Object.entries(TAGS)) {
        for (let i = text.indexOf(word); i >= 0; i = text.indexOf(word, i + 1)) found.push({ entity_type: type, start: i, end: i + word.length, score: 0.85 });
      }
      res.setHeader('content-type', 'application/json');
      res.end(JSON.stringify(found));
    });
  });
  analyzer.listen(0, '127.0.0.1');
  await new Promise((r) => analyzer.once('listening', r));
  const url = `http://127.0.0.1:${analyzer.address().port}`;
  const deid = createDeidentifier({ DEID_PROVIDER: 'presidio', PRESIDIO_ANALYZER_URL: url });
  const clean = async (text) => (await deid.deidentify(text)).text;
  const stop = () => new Promise((r) => {
    analyzer.close(r);
    analyzer.closeAllConnections(); // the client keeps its connection open, which would hold close() back
  });
  t.after(stop);

  assert.equal(await clean('Zyxwell Quorbin has had pain for 6 weeks and lives in Kalamazoo.'), '[NAME] has had pain for 6 weeks and lives in [ADDRESS].');
  // Clinical language the model mistakes for people and places stays as written.
  for (const text of [
    'Positive McMurray test and Thomas test; Patrick sign negative.',
    'Parkinson disease with Hoehn and Yahr stage 3.',
    'Epworth score of 16. Ottawa ankle rules negative.',
    'Dix-Hallpike positive on the right. Romberg negative.',
    'Tinel and Phalen positive. Finkelstein test negative.',
    'Glasgow Coma Scale 15. History of Parkinson’s.',
  ]) assert.equal(await clean(text), text);
  // An eponym that is also a common surname is kept only where the next word shows a clinical term.
  assert.equal(await clean('Finkelstein negative.'), '[NAME] negative.');
  // Everyday words after a name or place do not excuse it, and neither does an eponym that follows it.
  assert.equal(await clean('Okafor stage 3 CKD, seen in Kalamazoo type 2 diabetes clinic.'), '[NAME] stage 3 CKD, seen in [ADDRESS] type 2 diabetes clinic.');
  assert.equal(await clean('Okafor knee brace fitted. Okafor McMurray test positive.'), '[NAME] knee brace fitted. [NAME] McMurray test positive.');
  // The same words are still removed when a title or a label marks a person.
  assert.equal(await clean('Seen by Mr. Thomas after the Thomas test.'), 'Seen by Mr. [NAME] after the Thomas test.');
  assert.equal(await clean('Patient name: Tinel. Tinel sign positive at the wrist.'), 'Patient name: [NAME]. Tinel sign positive at the wrist.');
  // A drug brand the model takes for a person is removed until the clinic protects the phrase.
  assert.equal(await clean('Requesting Stelara after Humira failed.'), 'Requesting [NAME] after Humira failed.');
  assert.equal((await deid.deidentify('Requesting Stelara after Humira failed.', { allow: ['Stelara'] })).text, 'Requesting Stelara after Humira failed.');

  // If the detector cannot be reached, nothing is returned for saving.
  await stop();
  await assert.rejects(deid.deidentify('Any text at all.'), DeidError);
});

// ---------- encrypted backups ----------

test('backups are encrypted, restore exactly, and refuse a wrong passphrase or a damaged file', async () => {
  const dir = mkdtempSync(path.join(tmpdir(), 'pa-backup-'));
  const dbPath = path.join(dir, 'live.db');
  const live = openStore(dbPath);
  const clinic = live.createClinic('Backup Marker Clinic');
  live.addUser(clinic, 'someone', PASSWORD, 'admin');
  const passphrase = 'four random words here';
  const outDir = path.join(dir, 'backups');

  // Taken while the database is open, as it is on a running server.
  const made = await createBackup({ dbPath, outDir, passphrase });
  live.close();
  assert.equal(made.encrypted, true);
  assert.match(path.basename(made.file), /^prior-auth-.*\.db\.enc$/);
  const raw = readFileSync(made.file);
  assert.equal(raw.subarray(0, 4).toString(), 'PAB1');
  assert.ok(!raw.includes('Backup Marker Clinic'), 'nothing readable in the file');
  assert.ok(!raw.includes('SQLite format 3'));
  assert.deepEqual(readdirSync(outDir), [path.basename(made.file)], 'no plain copy is left behind');

  const restored = path.join(dir, 'restored.db');
  await assert.rejects(restoreBackup({ file: made.file, passphrase: 'not the right words!', outPath: restored }), BackupError);
  await assert.rejects(restoreBackup({ file: made.file, passphrase: '', outPath: restored }), /encrypted/);
  const damaged = path.join(dir, 'prior-auth-damaged.db.enc');
  const bytes = Buffer.from(raw);
  bytes[bytes.length - 40] ^= 0xff;
  writeFileSync(damaged, bytes);
  await assert.rejects(restoreBackup({ file: damaged, passphrase, outPath: restored }), /damaged/);
  assert.ok(!existsSync(restored) && !existsSync(`${restored}.restoring`), 'a failed restore leaves nothing behind');

  await restoreBackup({ file: made.file, passphrase, outPath: restored });
  const db = new DatabaseSync(restored);
  assert.equal(db.prepare('SELECT name FROM clinics').get().name, 'Backup Marker Clinic');
  assert.equal(db.prepare('SELECT username FROM users').get().username, 'someone');
  db.close();
  await assert.rejects(restoreBackup({ file: made.file, passphrase, outPath: restored }), /already exists/);
  await restoreBackup({ file: made.file, passphrase, outPath: restored, force: true });

  await assert.rejects(createBackup({ dbPath, outDir, passphrase: 'too short' }), /at least 16 characters/);
  await assert.rejects(createBackup({ dbPath: path.join(dir, 'missing.db'), outDir, passphrase }), /No database/);
});

test('old backups are pruned, newest first', async () => {
  const dir = mkdtempSync(path.join(tmpdir(), 'pa-prune-'));
  const dbPath = path.join(dir, 'live.db');
  openStore(dbPath).close();
  const outDir = path.join(dir, 'backups');
  for (let day = 1; day <= 5; day++) {
    await createBackup({ dbPath, outDir, passphrase: 'four random words here', now: new Date(Date.UTC(2026, 10, day, 8)) });
  }
  writeFileSync(path.join(outDir, 'prior-auth-2026-11-09T08-00-00-000Z.db.tmp'), 'half written');
  writeFileSync(path.join(outDir, 'notes.txt'), 'not a backup');
  assert.equal(listBackups(outDir).length, 5);
  assert.equal(listBackups(outDir)[0].at, '2026-11-05T08:00:00.000Z');
  assert.equal(pruneBackups(outDir, 2), 3);
  assert.deepEqual(listBackups(outDir).map((b) => b.at), ['2026-11-05T08:00:00.000Z', '2026-11-04T08:00:00.000Z']);
  assert.deepEqual(readdirSync(outDir).filter((f) => !f.endsWith('.enc')), ['notes.txt'], 'half-written files are cleared, other files are left alone');
  assert.deepEqual(listBackups(path.join(dir, 'nowhere')), []);
});
