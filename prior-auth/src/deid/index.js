// De-identification pipeline.
//
//   DEID_PROVIDER=rules       built-in Safe Harbor rules only (default, fully local)
//   DEID_PROVIDER=presidio    Microsoft Presidio analyzer (open source, self-hosted) + rules
//   DEID_PROVIDER=comprehend  AWS Comprehend Medical DetectPHI + rules
//
// The built-in rules always run. An external provider only ever ADDS redactions.
// The pipeline fails closed: if a configured provider errors, the caller gets an
// exception and nothing is stored or sent to the AI.

import { isEponymAt, scrub } from './rules.js';

export class DeidError extends Error {}

// External spans outrank rule spans when they overlap.
const EXTERNAL_PRIORITY = -1;

const PRESIDIO_TYPES = {
  PERSON: 'NAME',
  LOCATION: 'ADDRESS',
  PHONE_NUMBER: 'PHONE',
  EMAIL_ADDRESS: 'EMAIL',
  US_SSN: 'SSN',
  US_ITIN: 'SSN',
  MEDICAL_LICENSE: 'ID',
  US_DRIVER_LICENSE: 'ID',
  US_PASSPORT: 'ID',
  US_BANK_NUMBER: 'ID',
  CREDIT_CARD: 'ID',
  IP_ADDRESS: 'IP',
  URL: 'URL',
  // DATE_TIME is intentionally not mapped: Presidio tags clinical durations
  // ("6 weeks") as DATE_TIME. Real dates are handled by the built-in rules.
};

// Clinical eponyms that are very rare as people's names, and set phrases. Named-entity models tag them as
// people or places, which would blank ordinary clinical language ("Romberg negative", "Dix-Hallpike
// positive"). Eponyms that are also common surnames (Thomas, Finkelstein, McMurray) are deliberately not
// here: they are kept only where the next word shows a clinical term ("Finkelstein test"). A real person
// with a listed name is still caught by the built-in rules wherever a title or label marks them
// ("Mr. Romberg", "Patient: Tinel"); this list only stops the model's guess from counting on its own.
const CLINICAL_EPONYMS = [
  'Romberg', 'Tinel', 'Phalen', 'Lachman', 'Babinski', 'Spurling', 'Epley', 'Apley', 'Homans', 'McBurney', 'Trendelenburg',
  'Kernig', 'Brudzinski', 'Rovsing', 'Dupuytren', 'Raynaud', 'Crohn', 'Alzheimer', 'Sjogren', 'Sjögren', 'Guillain-Barre',
  'Guillain-Barré', 'Meniere', 'Ménière', 'Epworth', 'Mallampati', 'Apgar', 'Lhermitte', 'Tinetti', 'Yergason', 'Charcot',
  'Peyronie', 'Dix-Hallpike', 'Hoehn and Yahr', 'Hunt and Hess', 'Kellgren-Lawrence', 'Child-Pugh', 'Osgood-Schlatter',
  'Salter-Harris', 'Tanner stage', 'Ann Arbor stage', 'Fitzpatrick skin type', "Parkinson's", 'Parkinson’s',
];
const EPONYM_PHRASES = new RegExp(`(?<![\\p{L}])(?:${CLINICAL_EPONYMS.join('|')})(?![\\p{L}])`, 'giu');
const NER_GUESSES = new Set(['NAME', 'ADDRESS']);

/**
 * Drops a model's person/place guess where the text shows it is a clinical term: a listed eponym, or a
 * word followed by "test", "sign", "score" and the like ("Thomas test", "Ottawa ankle rules"), including
 * the first half of a pair ("Tinel and Phalen sign"). Other kinds of span are never dropped.
 */
export function dropClinicalEponyms(text, spans) {
  const phrases = [...text.matchAll(EPONYM_PHRASES)].map((m) => [m.index, m.index + m[0].length]);
  const guesses = spans.filter((s) => NER_GUESSES.has(s.type)).sort((a, b) => a.start - b.start);
  const drop = new Set();
  for (let i = guesses.length - 1; i >= 0; i--) {
    const s = guesses[i];
    const next = guesses[i + 1];
    if (phrases.some(([a, b]) => a <= s.start && s.end <= b) || isEponymAt(text, s.end)) drop.add(s);
    else if (next && drop.has(next) && /^\s*(?:and|&|\/|-)\s*$/i.test(text.slice(s.end, next.start))) drop.add(s);
  }
  return spans.filter((s) => !drop.has(s));
}

async function presidioSpans(text, { url, minScore }) {
  const res = await fetch(`${url.replace(/\/$/, '')}/analyze`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ text, language: 'en' }),
    signal: AbortSignal.timeout(10_000),
  });
  if (!res.ok) throw new Error(`Presidio analyzer returned ${res.status}`);
  const entities = await res.json();
  const spans = entities
    .filter((e) => PRESIDIO_TYPES[e.entity_type] && e.score >= minScore)
    .map((e) => ({ type: PRESIDIO_TYPES[e.entity_type], start: e.start, end: e.end, priority: EXTERNAL_PRIORITY }));
  return dropClinicalEponyms(text, spans);
}

const COMPREHEND_TYPES = {
  NAME: 'NAME',
  DATE: 'DATE',
  ID: 'ID',
  ADDRESS: 'ADDRESS',
  PHONE_OR_FAX: 'PHONE',
  EMAIL: 'EMAIL',
  URL: 'URL',
  // AGE handled below (only 90+ is an identifier). PROFESSION is not a Safe Harbor identifier.
};

let comprehendClient;
async function comprehendSpans(text, { minScore }) {
  let sdk;
  try {
    sdk = await import('@aws-sdk/client-comprehendmedical');
  } catch {
    throw new Error('DEID_PROVIDER=comprehend needs: npm install @aws-sdk/client-comprehendmedical');
  }
  comprehendClient ??= new sdk.ComprehendMedicalClient({});
  const out = await comprehendClient.send(new sdk.DetectPHICommand({ Text: text }));
  const spans = [];
  for (const e of out.Entities ?? []) {
    if (e.Score < minScore) continue;
    let type = COMPREHEND_TYPES[e.Type];
    if (e.Type === 'AGE' && parseInt(e.Text, 10) >= 90) type = 'AGE90';
    if (type) spans.push({ type, start: e.BeginOffset, end: e.EndOffset, priority: EXTERNAL_PRIORITY });
  }
  return spans;
}

export function createDeidentifier(env = process.env) {
  const provider = (env.DEID_PROVIDER || 'rules').toLowerCase();
  const minScore = Number(env.DEID_MIN_SCORE || 0.5);
  if (!['rules', 'presidio', 'comprehend'].includes(provider)) {
    throw new Error(`Unknown DEID_PROVIDER "${provider}"`);
  }
  if (provider === 'presidio' && !env.PRESIDIO_ANALYZER_URL) {
    throw new Error('DEID_PROVIDER=presidio requires PRESIDIO_ANALYZER_URL');
  }

  /** @returns {Promise<{text: string, counts: Record<string, number>, total: number}>} */
  /** options.allow: phrases this clinic has said must never be removed. */
  async function deidentify(text, options = {}) {
    const input = String(text ?? '');
    if (!input.trim()) return { text: input, counts: {}, total: 0 };
    let extra = [];
    try {
      if (provider === 'presidio') extra = await presidioSpans(input, { url: env.PRESIDIO_ANALYZER_URL, minScore });
      if (provider === 'comprehend') extra = await comprehendSpans(input, { minScore });
    } catch (err) {
      // Never include the input text in the error.
      throw new DeidError(`De-identification provider "${provider}" failed: ${err.message}`);
    }
    const { text: clean, counts, total } = scrub(input, extra, { allow: options.allow });
    return { text: clean, counts, total };
  }

  return { provider, deidentify };
}
