import test from 'node:test';
import assert from 'node:assert/strict';
import { scrub } from '../src/deid/rules.js';
import { createDeidentifier, DeidError } from '../src/deid/index.js';
import { templateDraft, templateAppeal } from '../src/ai.js';
import { PAYERS, PLAN_TYPES } from '../src/app.js';

// All examples are invented. No real patient data.
const redacts = (input, expected) => assert.equal(scrub(input).text, expected);
const untouched = (input) => assert.equal(scrub(input).text, input);

test('removes names', () => {
  redacts('Patient John Smith has lumbar pain', 'Patient [NAME] has lumbar pain');
  redacts('Mrs. Alvarez reports worsening symptoms', '[NAME] reports worsening symptoms');
  redacts('Referred by Dr. Patel for imaging', 'Referred by [NAME] for imaging');
  redacts('Sarah completed 6 weeks of PT', '[NAME] completed 6 weeks of PT');
  redacts('pt name: Okonkwo Adeyemi, knee pain', 'pt name: [NAME], knee pain');
  redacts('Appeal for Jane Doe, see notes', 'Appeal for [NAME], see notes');
});

test('removes dates of birth and full dates but keeps years and durations', () => {
  redacts('DOB 03/14/1961, knee pain', '[DOB], knee pain');
  redacts('born on March 14, 1961', '[DOB]');
  redacts('MRI performed 2026-01-09 showed herniation', 'MRI performed [DATE] showed herniation');
  redacts('Injury on January 5, 2026 at work', 'Injury on [DATE] at work');
  redacts('Symptoms since March 2026', 'Symptoms since [DATE]');
  redacts('last seen on 3/14 for follow up', 'last seen on [DATE] for follow up');
  untouched('Symptoms began in 2024 and persisted for 10 weeks');
  untouched('Strength 4/5, pain 7/10, BP 128/82');
  untouched('May 3 weeks of bracing be sufficient');
});

test('removes contact details and numbers', () => {
  redacts('call (555) 010-4477 or 555-010-9921', 'call [PHONE] or [PHONE]');
  redacts('email jordan.doe@example.com', 'email [EMAIL]');
  redacts('SSN 078-05-1120', 'SSN [SSN]');
  redacts('MRN: 00482913', 'MRN: [ID]');
  redacts('member ID W123456789', 'member ID [ID]');
  redacts('policy number ABC-99812-X', 'policy number [ID]');
  redacts('subscriber 912345678', 'subscriber [ID]');
  redacts('lives at 42 Maple Grove Road, Apt 3B', 'lives at [ADDRESS]');
  redacts('Springfield, IL 62704.', 'Springfield, IL [ZIP].');
});

test('generalises ages 90 and over only', () => {
  redacts('93-year-old with hip fracture', '[AGE90]-year-old with hip fracture');
  untouched('67-year-old with hip fracture');
});

test('leaves clinical content intact', () => {
  untouched(
    'Adult with 10 weeks of lumbar radicular pain. Completed 6 weeks of physical therapy and NSAIDs. ' +
      'Positive straight leg raise. CPT 72148, ICD-10 M54.16. BMI 36, AHI 22, Epworth score 16.'
  );
  untouched('Positive McMurray test and Thomas test; Patrick sign negative.');
  untouched('Patient reports pain. Patient has failed conservative therapy.');
});

test('reports counts by type and never the values', () => {
  const r = scrub('John Smith, DOB 01/02/1950, MRN 5551234');
  assert.deepEqual(r.counts, { NAME: 1, DOB: 1, ID: 1 });
  assert.equal(r.total, 3);
});

test('is idempotent', () => {
  const once = scrub('Patient Maria Lopez seen on 4/2/2026, phone 555-010-1234').text;
  assert.equal(scrub(once).text, once);
});

// Regression cases from the security review. All synthetic.
const gone = (input, ...pieces) => {
  const out = scrub(input).text;
  for (const p of pieces) assert.ok(!out.includes(p), `${JSON.stringify(input)} -> ${JSON.stringify(out)} still contains ${p}`);
};
const kept = (input, ...pieces) => {
  const out = scrub(input).text;
  for (const p of pieces) assert.ok(out.includes(p), `${JSON.stringify(input)} -> ${JSON.stringify(out)} lost ${p}`);
};

test('EHR date formats, including labelled dates of birth', () => {
  gone('DOB: 14-Mar-1950, knee OA', '14-Mar', '1950');
  gone('DOB 14MAR1950', '14MAR1950');
  gone('Seen MARCH 14, 2026 for follow-up', 'MARCH 14');
  gone('Admit date 14 MAR 2026', '14 MAR');
  gone('Imaging 2026/03/14 reviewed', '2026/03/14');
  gone('DOB 1950-3-14', '-3-14');
  gone('MRI 3/14 showed L4-5 herniation', '3/14');
  gone('born in 1931', '1931');
});

test('names in capitals, lower case, Last-First order, and with apostrophes, hyphens or accents', () => {
  gone('PATIENT NAME: JOHN SMITH', 'JOHN', 'SMITH');
  gone('Patient: SMITH, JOHN', 'SMITH', 'JOHN');
  gone('Mrs. SMITH reports pain', 'SMITH');
  gone('seen by dr. smith', 'smith');
  gone('patient john smith has knee pain', 'john', 'smith');
  gone('Re: Doe, Jane - lumbar MRI', 'Doe', 'Jane');
  gone("Pt name: O'Brien, knee pain", 'Brien');
  kept("Pt name: O'Brien, knee pain", 'knee pain');
  gone('Patient: Maria Garcia-Lopez with OA', 'Garcia', 'Lopez');
  gone('Patient: Sean McDonald with OA', 'McDonald');
  gone('Patient: José Núñez, knee pain', 'José', 'Núñez');
  kept('Name: John Smith presents with knee pain', 'presents with knee pain');
});

test('insurance, Medicare and Medicaid numbers, short MRNs and spaced SSNs', () => {
  gone('Medicare ID: 1EG4-TE5-MK73', '1EG4');
  gone('Medicare ID 1EG4TE5MK73', '1EG4TE5MK73');
  gone('Medicaid ID: AB12345C', 'AB12345C');
  gone('Insurance ID: ZGP123A45678', 'ZGP123A45678');
  gone('MR# 123456', '123456');
  gone('MRN 4471', '4471');
  gone('SSN 123 45 6789', '6789');
  gone('call 555-0101', '0101');
});

test('ages over 89 in clinical shorthand', () => {
  gone('92yoM with hip fracture', '92');
  gone('92M presenting with CHF', '92');
  gone('Pt is 94.', '94');
  gone('ninety-two year old with hip fracture', 'ninety');
  kept('temp 99 F overnight', '99 F');
});

test('clinical terms, codes and values are not mistaken for identifiers', () => {
  kept('Exercise treadmill test using the Bruce protocol', 'Bruce protocol');
  kept('Hodgkin lymphoma, Ann Arbor stage IIIB', 'Ann Arbor stage');
  kept('requesting Tommy John surgery', 'Tommy John surgery');
  kept('Russell-Silver syndrome; Kelly clamp; Marcus Gunn pupil', 'Russell-Silver', 'Kelly clamp', 'Marcus Gunn');
  kept('Patient Specific Functional Scale score 3/10', 'Specific Functional Scale');
  kept('Pt Ambulates 50 ft; Patient Tolerated PT poorly', 'Ambulates', 'Tolerated');
  kept('Failed brand name Synthroid', 'Synthroid');
  kept('Failed prednisone taper 40-30-20-10 mg', '40-30-20-10 mg');
  kept('Requesting CT 74177. Completed PT 97110.', 'CT 74177', 'PT 97110');
  kept('CPAP device E0601; authorization 72148 requested; Patient L4-L5 stenosis', 'E0601', '72148', 'L4-L5');
  kept('HCV RNA 2450000 IU/mL; NDC 0074379902', '2450000', '0074379902');
  kept('MS patient; ALI after sepsis', 'MS patient', 'ALI');
});

test('a clinic can protect phrases it uses that look like names', () => {
  const allow = ['Hoffa fat pad', 'Grace Score'];
  assert.equal(scrub('Grace Score 120 and Hoffa fat pad edema', [], { allow }).text, 'Grace Score 120 and Hoffa fat pad edema');
  assert.equal(scrub('Patient Grace Hoffa', [], { allow }).text, 'Patient [NAME]');
});

test('second review: ages after "Patient", Last-First labels, plan durations, protected phrases, speed', () => {
  gone('Patient 91 yo M with hip fracture', '91');
  gone('Pt 94 yo F', '94');
  kept('T 99 F overnight; Temp: 98 F', '99 F', '98 F');
  gone('Patient name: Okafor, Chinwe', 'Okafor', 'Chinwe');
  gone('Pt name: Smith, Maria 58F knee', 'Smith', 'Maria');
  kept('Pt name: Smith, Maria 58F knee', 'knee');
  kept('Plan: 6-week trial of physical therapy', '6-week');
  kept('Plan 12 sessions over 6 weeks', '12 sessions');
  gone('Insurance ID ZGP123A45678', 'ZGP123A45678');
  gone('Medicare: 1EG4-TE5-MK73', '1EG4');
  // A protected phrase never releases the identifier beside it.
  assert.equal(scrub('MRS. Smith reports pain', [], { allow: ['MRS'] }).text.includes('Smith'), false);
  assert.equal(scrub('Baker, Jennifer here', [], { allow: ['Baker'] }).text.includes('Jennifer'), false);
  // Long adversarial input finishes quickly.
  for (const attack of ['Ab'.repeat(6000), 'Aa, '.repeat(3000), '1 '.repeat(6000), 'Patient: '.repeat(1300), 'John '.repeat(2400)]) {
    const t0 = Date.now();
    scrub(attack);
    assert.ok(Date.now() - t0 < 1500, `slow on ${attack.slice(0, 12)}… (${Date.now() - t0} ms)`);
  }
});

test('pipeline fails closed when an external provider is unreachable', async () => {
  const deid = createDeidentifier({ DEID_PROVIDER: 'presidio', PRESIDIO_ANALYZER_URL: 'http://127.0.0.1:1' });
  await assert.rejects(() => deid.deidentify('some clinical text here'), DeidError);
});

test('template letters pass through de-identification unchanged for every plan type and insurer', () => {
  for (const plan_type of PLAN_TYPES) {
    for (const payer of PAYERS) {
      const r = { cpt_code: '72148', service: 'MRI lumbar spine', payer, plan_type, icd10: 'M54.16', urgency: 'standard', justification: 'Synthetic: ten weeks of pain after therapy.', denial_reason: 'Medical necessity not met' };
      for (const letter of [templateDraft(r), templateAppeal(r)]) assert.equal(scrub(letter).text, letter, `${plan_type} / ${payer}`);
    }
  }
});
