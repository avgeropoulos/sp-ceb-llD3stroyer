// Fills the database with SYNTHETIC demo requests. No real patient data.
// Usage: npm run seed            (prints a generated password for the "demo" user)

import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { randomBytes } from 'node:crypto';
import { openStore } from '../src/store.js';
import { scrub } from '../src/deid/rules.js';
import { templateDraft } from '../src/ai.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, '..', 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });
const store = openStore(dbPath);

// Small deterministic PRNG so the demo data is the same on every run.
let seed = 20261127;
const rand = () => {
  seed = (seed * 1664525 + 1013904223) >>> 0;
  return seed / 2 ** 32;
};
const pick = (list) => list[Math.floor(rand() * list.length)];
const weighted = (pairs) => {
  let r = rand() * pairs.reduce((a, [, w]) => a + w, 0);
  for (const [v, w] of pairs) if ((r -= w) < 0) return v;
  return pairs[0][0];
};

const CASES = [
  { cpt: '72148', service: 'MRI lumbar spine without contrast', icd: 'M54.16',
    text: 'Adult with 10 weeks of lumbar radicular pain into the left leg. Completed 6 weeks of physical therapy and a course of NSAIDs without improvement. Positive straight leg raise and reduced ankle reflex on exam. Imaging needed to evaluate for nerve root compression before considering injection.' },
  { cpt: '73721', service: 'MRI knee without contrast', icd: 'M23.205',
    text: 'Persistent medial knee pain with mechanical locking for 8 weeks after a twisting injury. Positive McMurray test and joint line tenderness. X-ray unremarkable. Conservative care with bracing and 4 weeks of therapy has not resolved symptoms.' },
  { cpt: '97110', service: 'Therapeutic exercise, additional visits', icd: 'M75.101',
    text: 'Rotator cuff tendinopathy with measurable gains after 8 visits: forward flexion improved from 95 to 140 degrees. Still limited overhead and unable to return to work duties. Requesting 8 additional visits to reach functional goals.' },
  { cpt: '95810', service: 'Polysomnography', icd: 'G47.33',
    text: 'Loud snoring, witnessed apneas and daytime sleepiness with an Epworth score of 16. BMI 36 with treated hypertension. Home sleep testing is not appropriate because of coexisting COPD. In-lab study requested.' },
  { cpt: '62323', service: 'Lumbar epidural steroid injection', icd: 'M51.16',
    text: 'Lumbar disc herniation with radiculopathy confirmed on MRI. Pain 7/10 despite 6 weeks of physical therapy, NSAIDs and a neuropathic agent. Functional limitation in walking tolerance. Injection requested to avoid surgical referral.' },
  { cpt: '70553', service: 'MRI brain with and without contrast', icd: 'G43.909',
    text: 'New change in headache pattern over 6 weeks with morning predominance and one episode of transient visual disturbance. Neurological exam shows no focal deficit. Imaging requested to exclude a structural cause.' },
  { cpt: '93306', service: 'Transthoracic echocardiogram', icd: 'R06.02',
    text: 'Progressive exertional shortness of breath over 3 months with new lower extremity edema and a systolic murmur on exam. ECG shows left ventricular hypertrophy. Echo needed to assess function and valves.' },
  { cpt: '43239', service: 'Upper endoscopy with biopsy', icd: 'K21.9',
    text: 'Reflux symptoms persisting after 8 weeks of twice-daily proton pump inhibitor therapy, now with intermittent difficulty swallowing solids. No weight loss. Endoscopy requested to evaluate for stricture or esophagitis.' },
  { cpt: 'J0585', service: 'OnabotulinumtoxinA for chronic migraine', icd: 'G43.709',
    text: 'Chronic migraine with 18 headache days per month for over 3 months. Adequate trials of two preventive classes (a beta blocker and an anticonvulsant) were ineffective or not tolerated. Requesting treatment per chronic migraine protocol.' },
  { cpt: 'E0601', service: 'CPAP device', icd: 'G47.33',
    text: 'Moderate obstructive sleep apnea on recent in-lab study with AHI of 22. Symptomatic with daytime sleepiness and morning headaches. CPAP titration completed with good response at 9 cm.' },
];

const PAYERS = [
  ['UnitedHealthcare', 'Commercial', 24], ['Aetna', 'Commercial', 18], ['Anthem Blue Cross Blue Shield', 'Commercial', 17],
  ['Cigna', 'Commercial', 12], ['Humana', 'Medicare Advantage', 12], ['Medicare', 'Medicare', 9], ['Medicaid', 'Medicaid', 8],
];
const DENIALS = [
  ['Medical necessity not met', 'Payer cited its medical policy criteria.', 5],
  ['Missing or insufficient documentation', 'Payer asked for recent therapy notes.', 4],
  ['Conservative treatment or step therapy required', 'Payer wants a longer trial of conservative care.', 3],
  ['Coding or eligibility issue', null, 1],
];
const APPEAL_NOTES = ['Appeal filed with updated therapy notes.', 'Peer-to-peer review requested.'];

const DAY = 86_400_000;
const iso = (ms) => new Date(ms).toISOString();
const now = Date.now();

// Demo data only ever goes into the demo clinic, and never into a production database.
if (process.env.NODE_ENV === 'production' && !process.argv.includes('--force')) {
  console.error('Refusing to add demo data with NODE_ENV=production.');
  process.exit(1);
}
const existingDemo = store.getUser('demo');
if (existingDemo && store.getClinic(existingDemo.clinic_id)?.name !== 'Demo Family Practice') {
  console.error('A real account named "demo" already exists, so demo data was not added.');
  process.exit(1);
}
let clinicId = existingDemo?.clinic_id;
if (!clinicId) {
  clinicId = store.createClinic('Demo Family Practice');
  store.addProvider(clinicId, 'Dr. Sample Provider', '1234567893');
  const password = process.env.SEED_PASSWORD || randomBytes(9).toString('base64url');
  store.addUser(clinicId, 'demo', password, 'admin');
  console.log(`Created user "demo"${process.env.SEED_PASSWORD ? '' : ` with password: ${password}`}`);
}

if (store.countRequests(clinicId) > 0) {
  console.log('Requests already exist; not adding demo data again.');
  process.exit(0);
}

let created = 0;
for (let daysAgo = 150; daysAgo >= 0; daysAgo--) {
  const weekday = new Date(now - daysAgo * DAY).getUTCDay();
  if (weekday === 0 || weekday === 6) continue;
  // Volume grows gently over the period.
  const expected = 0.45 + (150 - daysAgo) / 220;
  const n = Math.floor(expected + rand());
  for (let i = 0; i < n; i++) {
    const c = pick(CASES);
    const [payer, plan_type] = weighted(PAYERS.map(([p, t, w]) => [[p, t], w]));
    const at = now - daysAgo * DAY - Math.floor(rand() * 8 * 3600_000);
    const clean = scrub(c.text);
    const intake = {
      cpt_code: c.cpt, service: c.service, payer, plan_type, icd10: c.icd,
      urgency: rand() < 0.12 ? 'expedited' : 'standard', justification: clean.text, redactions: clean.counts,
    };
    const r = store.createRequest(clinicId, intake, 'demo', iso(at));
    store.setDraft(r.id, { draft: templateDraft(intake), source: 'template', note: 'Demo data' });

    const decideAfter = (2 + rand() * 7) * DAY;
    if (at + decideAfter < now) {
      const approveP = payer === 'Medicare' ? 0.85 : payer === 'Cigna' ? 0.58 : 0.72;
      if (rand() < approveP) {
        store.setStatus(clinicId, r.id, 'approved', { actor: 'demo', at: iso(at + decideAfter) });
      } else {
        const [reason, note] = weighted(DENIALS.map(([d, n, w]) => [[d, n], w]));
        store.setStatus(clinicId, r.id, 'denied', { note, reason, actor: 'demo', at: iso(at + decideAfter) });
        const appealAt = at + decideAfter + (1 + rand() * 4) * DAY;
        if (rand() < 0.6 && appealAt < now) {
          store.setStatus(clinicId, r.id, 'appealed', { note: pick(APPEAL_NOTES), actor: 'demo', at: iso(appealAt) });
          const finalAt = appealAt + (5 + rand() * 12) * DAY;
          if (finalAt < now) {
            if (rand() < 0.55) store.setStatus(clinicId, r.id, 'approved', { actor: 'demo', at: iso(finalAt) });
            else store.setStatus(clinicId, r.id, 'denied', { note: 'Appeal upheld the original decision.', reason: 'Medical necessity not met', actor: 'demo', at: iso(finalAt) });
          }
        }
      }
    }
    created++;
  }
}
console.log(`Seeded ${created} synthetic requests.`);
