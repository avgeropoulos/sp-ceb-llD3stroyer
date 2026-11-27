import test from 'node:test';
import assert from 'node:assert/strict';
import { scrub } from '../src/deid/rules.js';
import { createDeidentifier, DeidError } from '../src/deid/index.js';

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

test('pipeline fails closed when an external provider is unreachable', async () => {
  const deid = createDeidentifier({ DEID_PROVIDER: 'presidio', PRESIDIO_ANALYZER_URL: 'http://127.0.0.1:1' });
  await assert.rejects(() => deid.deidentify('some clinical text here'), DeidError);
});
