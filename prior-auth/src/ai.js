// Draft generation.
//
// What reaches the AI provider depends on the input mode:
//
//   codes         (default) Only validated billing codes and choices from fixed lists. Nothing anyone
//                 typed is sent. The clinic's own text is merged into the letter on this server afterwards.
//   deidentified  The de-identified free text is sent as well, so the letter is written around the facts.
//
// In both modes the letter keeps bracketed placeholders for the patient's details, which staff fill in
// in their own browser at print time.

import Anthropic from '@anthropic-ai/sdk';
import { CPT_RE, DENIAL_REASONS, ICD10_RE, MAX_ICD10_CODES, PAYERS, PLAN_TYPES } from './lists.js';

export const AI_INPUT_MODES = ['codes', 'deidentified'];

/** Placeholders this server fills in after the model has finished (codes mode). */
export const SLOTS = {
  justification: '[CLINICAL JUSTIFICATION]',
  service: '[SERVICE DESCRIPTION]',
  payer: '[PAYER NAME]',
};

const STAFF_PLACEHOLDERS = `- Wherever the finished letter needs something identifying or clinic-specific, write a bracketed placeholder for staff to fill in outside this system: [PATIENT NAME], [DATE OF BIRTH], [MEMBER ID], [PROVIDER NAME], [NPI], [CLINIC NAME], and [LETTER DATE] for the date the letter is sent.
- Output plain text only, with no markdown formatting.`;

// ---------- de-identified text mode ----------

const SHARED_RULES = `The request you receive has been de-identified. Tokens such as [NAME], [DATE], [DOB] or [ID] mark where an identifier was removed; treat them as unknown and never try to reconstruct them.

- Use only the clinical facts in the request. Do not invent exam findings, test results, durations, prior treatments, dates, guideline citations or payer policy numbers. A letter with a fabricated detail can get a claim denied or the clinic audited.
${STAFF_PLACEHOLDERS}`;

const LETTER_SYSTEM = `You draft prior authorization medical-necessity letters for small outpatient clinics. Clinic staff review and edit every draft before it is sent to a payer.

${SHARED_RULES}
- Address it to the payer's utilization management department, state the requested service with its CPT code and any diagnosis codes given, then make the medical-necessity case from the supplied justification in clear, specific clinical prose. For an expedited request, say why delay would be harmful only if the request gives a reason.
- Keep the letter to roughly 250-350 words.
- After the letter, add a section headed "Before submitting, confirm:" listing the documentation a payer commonly asks for with this kind of service that the request did not mention. Keep it to the few items that matter most.`;

const APPEAL_SYSTEM = `You draft appeal letters for denied prior authorization requests at small outpatient clinics. Clinic staff review and edit every draft before it is sent to a payer.

${SHARED_RULES}
- Also use [DENIAL REFERENCE NUMBER] and [DENIAL DATE] as placeholders for the payer's denial details.
- Address it to the payer's appeals department. State that this is a formal appeal of the denial for the named service, then answer the stated denial reason directly, using the clinical facts supplied. If the facts supplied do not answer the denial reason, say what the clinic is providing in general terms and leave the specifics for staff; do not fill the gap with invented detail.
- Do not state that a document is enclosed. Close by requesting reconsideration and, where it fits the denial reason, a peer-to-peer review with the treating provider.
- Keep the letter to roughly 250-350 words.
- After the letter, add a section headed "Attach before sending:" listing the few documents most likely to overturn this kind of denial.`;

// ---------- codes-only mode ----------

const CODES_RULES = `You are given only billing codes and choices from fixed lists. You are told nothing about the patient, and you do not see the clinic's clinical summary. After you finish, the clinic's own system inserts that summary into your letter.

- Write ${SLOTS.justification} on a line of its own, exactly once, where the patient-specific medical-necessity case belongs. Introduce it in the paragraph before, and in the paragraph after it conclude that the service is medically necessary on that basis, so the letter reads naturally once a short clinical summary sits there.
- Never state or imply anything about this patient: no symptoms, durations, exam findings, test results, prior treatments, history, age or sex. You may explain in general terms what the requested service is for and why it is commonly used with the listed diagnoses.
- Do not invent guideline citations, study results or payer policy numbers. A letter with a fabricated detail can get a claim denied or the clinic audited.
- A value given as a bracketed placeholder, such as ${SLOTS.service} or ${SLOTS.payer}, stands for text the clinic's system fills in: copy it exactly where that value belongs. When no service description is given, refer to the service by its code, and put the code into words only if you are certain what it denotes.
${STAFF_PLACEHOLDERS}`;

const LETTER_SYSTEM_CODES = `You draft prior authorization medical-necessity letters for small outpatient clinics. Clinic staff review and edit every draft before it is sent to a payer.

${CODES_RULES}
- Address it to the payer's utilization management department and state the requested service with its CPT code and any diagnosis codes given. For an expedited request, say that expedited review is requested and leave the reason to the clinical summary.
- Keep your own text to roughly 150-250 words; the inserted summary adds to that.
- After the letter, add a section headed "Before submitting, confirm:" listing the few documents a payer most commonly asks for with this service and these diagnoses.`;

const APPEAL_SYSTEM_CODES = `You draft appeal letters for denied prior authorization requests at small outpatient clinics. Clinic staff review and edit every draft before it is sent to a payer.

${CODES_RULES}
- Also use [DENIAL REFERENCE NUMBER] and [DENIAL DATE] as placeholders for the payer's denial details.
- Address it to the payer's appeals department. State that this is a formal appeal of the denial for the named service, then answer the denial reason category you are given: say in general terms what kind of evidence addresses that reason, and that the clinical summary supplies it. Leave every patient-specific fact to the summary.
- Do not state that a document is enclosed. Close by requesting reconsideration and, where it fits the denial reason, a peer-to-peer review with the treating provider.
- Keep your own text to roughly 150-250 words; the inserted summary adds to that.
- After the letter, add a section headed "Attach before sending:" listing the few documents most likely to overturn this kind of denial.`;

const tag = (name, value) => (value ? `<${name}>${value}</${name}>` : null);
const fromList = (list, value) => (list.includes(value) ? value : null);

/**
 * Everything the AI may see in codes mode, rebuilt from scratch: each value is either checked against a
 * code format or taken from a fixed list. Free text never passes through. Where the letter needs it, a
 * placeholder goes instead and this server fills it in afterwards.
 */
export function codedFields(r, kind = 'letter') {
  const cpt = String(r.cpt_code ?? '');
  const icd10 = String(r.icd10 ?? '')
    .split(/[\s,;]+/)
    .filter((c) => ICD10_RE.test(c))
    .slice(0, MAX_ICD10_CODES);
  const listedPayer = fromList(PAYERS, r.payer);
  return {
    cpt_code: CPT_RE.test(cpt) ? cpt : null,
    service_description: r.service ? SLOTS.service : null,
    payer: listedPayer && listedPayer !== 'Other' ? listedPayer : SLOTS.payer,
    plan_type: fromList(PLAN_TYPES, r.plan_type),
    icd10_codes: icd10.join(', ') || null,
    urgency: r.urgency === 'expedited' ? 'expedited' : 'standard',
    ...(kind === 'appeal' ? { denial_reason: fromList(DENIAL_REASONS, r.denial_reason) ?? 'Not recorded' } : {}),
  };
}

function textFields(r, kind) {
  return {
    cpt_code: r.cpt_code,
    service_description: r.service,
    payer: r.payer,
    plan_type: r.plan_type,
    icd10_codes: r.icd10,
    urgency: r.urgency,
    clinical_justification: r.justification,
    ...(kind === 'appeal' ? { denial_reason: r.denial_reason || 'Not recorded', staff_note_on_denial: r.denial_note } : {}),
  };
}

const INTRO = {
  letter: 'Draft a prior authorization letter for this request.',
  appeal: 'Draft an appeal letter for this denied prior authorization request.',
};
const SYSTEMS = {
  codes: { letter: LETTER_SYSTEM_CODES, appeal: APPEAL_SYSTEM_CODES },
  deidentified: { letter: LETTER_SYSTEM, appeal: APPEAL_SYSTEM },
};

/** The exact system prompt and message for one draft. Exported so tests can check what would be sent. */
export function buildPrompt(kind, r, mode = 'codes') {
  const fields = mode === 'codes' ? codedFields(r, kind) : textFields(r, kind);
  const content = [INTRO[kind], '', ...Object.entries(fields).map(([name, value]) => tag(name, value))]
    .filter((line) => line !== null)
    .join('\n');
  return { system: SYSTEMS[mode][kind], content };
}

const slotRe = (slot, flags = 'gi') => new RegExp(slot.replace(/[[\]]/g, '\\$&'), flags);

/** Fills in the insurer and service names the model was given as placeholders. */
function fillNames(text, r) {
  let out = String(text);
  if (r.payer) out = out.replace(slotRe(SLOTS.payer), () => r.payer);
  if (r.service) return out.replace(slotRe(SLOTS.service), () => r.service);
  // No description was entered: drop a stray slot (and its brackets) instead of printing it.
  return out.replace(/[ \t]*\(\s*\[SERVICE DESCRIPTION\]\s*\)/gi, '').replace(/[ \t]*\[SERVICE DESCRIPTION\]/gi, '');
}

/** Puts the clinic's own text into a letter drafted in codes mode. That text never left this server. */
export function fillSlots(letter, r) {
  let text = fillNames(letter, r);
  const summary = String(r.justification ?? '').trim();
  if (!summary) return text;
  if (slotRe(SLOTS.justification, 'i').test(text)) {
    // The first slot takes the summary; a repeated slot is dropped rather than printing it twice.
    let used = false;
    text = text.replace(slotRe(SLOTS.justification), () => (used ? '' : ((used = true), summary)));
    return text.replace(/\n{3,}/g, '\n\n');
  }
  // The model left the slot out: put the summary just above the sign-off so it is never lost.
  const block = `Clinical summary:\n${summary}`;
  const closings = [...text.matchAll(/^[ \t]*(?:Sincerely|Respectfully|Regards|Kind regards|Best regards|Yours)\b/gim)];
  const at = closings.length ? closings.at(-1).index : -1;
  if (at < 0) return `${text.trimEnd()}\n\n${block}`;
  return `${text.slice(0, at).trimEnd()}\n\n${block}\n\n${text.slice(at)}`;
}

const SIGN_OFF = ['Sincerely,', '[PROVIDER NAME], NPI [NPI]', '[CLINIC NAME]'];

/** Deterministic fallbacks so the workflow still works with no AI configured. */
export function templateDraft(r) {
  return [
    '[LETTER DATE]',
    '',
    `${r.payer} - Utilization Management`,
    `Re: Prior authorization request (${r.urgency === 'expedited' ? 'EXPEDITED' : 'standard'})`,
    'Patient: [PATIENT NAME]   DOB: [DATE OF BIRTH]   Member ID: [MEMBER ID]',
    `Plan type: ${r.plan_type}`,
    '',
    'To whom it may concern,',
    '',
    `I am requesting prior authorization for CPT ${r.cpt_code}${r.service ? ` (${r.service})` : ''}` +
      `${r.icd10 ? ` for diagnosis ${r.icd10}` : ''}.`,
    '',
    'Clinical justification:',
    r.justification,
    '',
    'Based on the above, this service is medically necessary. Supporting chart notes are available on request.',
    '',
    ...SIGN_OFF,
  ].join('\n');
}

export function templateAppeal(r) {
  return [
    '[LETTER DATE]',
    '',
    `${r.payer} - Appeals Department`,
    `Re: Appeal of prior authorization denial, reference [DENIAL REFERENCE NUMBER], dated [DENIAL DATE]`,
    'Patient: [PATIENT NAME]   DOB: [DATE OF BIRTH]   Member ID: [MEMBER ID]',
    '',
    'To whom it may concern,',
    '',
    `I am writing to appeal the denial of CPT ${r.cpt_code}${r.service ? ` (${r.service})` : ''}` +
      `${r.icd10 ? ` for diagnosis ${r.icd10}` : ''}.` +
      (r.denial_reason ? ` The stated reason for denial was: ${r.denial_reason}.` : ''),
    '',
    'Clinical summary:',
    r.justification,
    '',
    'I ask that this decision be reconsidered. I am available for a peer-to-peer review at your earliest convenience.',
    '',
    ...SIGN_OFF,
  ].join('\n');
}

/**
 * @param env     configuration (ANTHROPIC_API_KEY, ANTHROPIC_MODEL, AI_INPUT, AI_DISABLED, ...)
 * @param options `client` replaces the Anthropic client, for tests
 */
export function createDrafter(env = process.env, { client: injected } = {}) {
  const hasCredentials = Boolean(env.ANTHROPIC_API_KEY || env.ANTHROPIC_AUTH_TOKEN);
  const enabled = hasCredentials && env.AI_DISABLED !== '1';
  const model = env.ANTHROPIC_MODEL || 'claude-opus-5-5';
  // Anything other than an explicit "deidentified" means the stricter codes-only mode.
  const input = env.AI_INPUT === 'deidentified' ? 'deidentified' : 'codes';
  // On a safety-classifier decline, let the API re-run the request on a fallback
  // model instead of returning nothing. Set ANTHROPIC_REFUSAL_FALLBACK=0 to turn off.
  const useFallback = env.ANTHROPIC_REFUSAL_FALLBACK !== '0';
  const client = enabled ? (injected ?? new Anthropic()) : null;

  /** @returns {Promise<{draft: string, checklist?: string|null, source: 'ai'|'template', model?: string, reason?: string}>} */
  async function run(kind, request, fallbackText) {
    const template = (reason) => ({ draft: fallbackText, source: 'template', reason });
    if (!client) return template('AI is not configured');

    const { system, content } = buildPrompt(kind, request, input);
    const params = {
      model,
      max_tokens: 16000,
      thinking: { type: 'adaptive' },
      output_config: { effort: 'medium' },
      system,
      messages: [{ role: 'user', content }],
    };
    try {
      const res = useFallback
        ? await client.beta.messages.create(
            { ...params, betas: ['server-side-fallback-2026-07-01'], fallbacks: 'default' },
            { timeout: 120_000 }
          )
        : await client.messages.create(params, { timeout: 120_000 });

      if (res.stop_reason === 'refusal') return template('The AI declined this request');
      const text = res.content
        .filter((b) => b.type === 'text')
        .map((b) => b.text)
        .join('')
        .trim();
      if (!text) return template('The AI returned an empty draft');
      // The checklist after the letter is for staff, not the payer: keep it apart from the letter text.
      const [letter, checklist = ''] = text.split(/^\s*(?:Before submitting, confirm:|Attach before sending:)\s*$/m);
      const coded = input === 'codes';
      return {
        draft: coded ? fillSlots(letter.trimEnd(), request) : letter.trimEnd(),
        checklist: (coded ? fillNames(checklist, request) : checklist).trim() || null,
        source: 'ai',
        model: res.model,
      };
    } catch (err) {
      let reason = 'The AI service could not be reached';
      if (err instanceof Anthropic.AuthenticationError) reason = 'The AI credentials were rejected';
      else if (err instanceof Anthropic.RateLimitError) reason = 'The AI service is rate limited; try again shortly';
      else if (err instanceof Anthropic.APIConnectionError) reason = 'The AI service could not be reached';
      else if (err instanceof Anthropic.APIError) reason = `The AI service returned an error (${err.status})`;
      // Log status only - never the request body.
      console.error(`[ai] draft failed: ${err?.constructor?.name} ${err?.status ?? ''}`);
      return template(reason);
    }
  }

  return {
    enabled,
    model,
    input,
    draft: (request) => run('letter', request, templateDraft(request)),
    appeal: (request) => run('appeal', request, templateAppeal(request)),
  };
}
