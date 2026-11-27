// Draft generation. Only de-identified fields ever reach this module.

import Anthropic from '@anthropic-ai/sdk';

const SHARED_RULES = `The request you receive has been de-identified. Tokens such as [NAME], [DATE], [DOB] or [ID] mark where an identifier was removed; treat them as unknown and never try to reconstruct them.

- Use only the clinical facts in the request. Do not invent exam findings, test results, durations, prior treatments, dates, guideline citations or payer policy numbers. A letter with a fabricated detail can get a claim denied or the clinic audited.
- Wherever the finished letter needs something identifying or clinic-specific, write a bracketed placeholder for staff to fill in outside this system: [PATIENT NAME], [DATE OF BIRTH], [MEMBER ID], [PROVIDER NAME], [NPI], [CLINIC NAME], and [LETTER DATE] for the date the letter is sent.
- Output plain text only, with no markdown formatting.`;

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

const tag = (name, value) => (value ? `<${name}>${value}</${name}>` : null);

function requestFields(r) {
  return [
    tag('cpt_code', r.cpt_code),
    tag('service_description', r.service),
    tag('payer', r.payer),
    tag('plan_type', r.plan_type),
    tag('icd10_codes', r.icd10),
    tag('urgency', r.urgency),
    tag('clinical_justification', r.justification),
  ];
}

const letterContent = (r) =>
  ['Draft a prior authorization letter for this request.', '', ...requestFields(r)].filter((l) => l !== null).join('\n');

const appealContent = (r) =>
  [
    'Draft an appeal letter for this denied prior authorization request.',
    '',
    ...requestFields(r),
    tag('denial_reason', r.denial_reason || 'Not recorded'),
    tag('staff_note_on_denial', r.denial_note),
  ]
    .filter((l) => l !== null)
    .join('\n');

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

export function createDrafter(env = process.env) {
  const hasCredentials = Boolean(env.ANTHROPIC_API_KEY || env.ANTHROPIC_AUTH_TOKEN);
  const enabled = hasCredentials && env.AI_DISABLED !== '1';
  const model = env.ANTHROPIC_MODEL || 'claude-opus-5-5';
  // On a safety-classifier decline, let the API re-run the request on a fallback
  // model instead of returning nothing. Set ANTHROPIC_REFUSAL_FALLBACK=0 to turn off.
  const useFallback = env.ANTHROPIC_REFUSAL_FALLBACK !== '0';
  const client = enabled ? new Anthropic() : null;

  /** @returns {Promise<{draft: string, source: 'ai'|'template', model?: string, reason?: string}>} */
  async function run(system, content, fallbackText) {
    const template = (reason) => ({ draft: fallbackText, source: 'template', reason });
    if (!client) return template('AI is not configured');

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
      return { draft: letter.trimEnd(), checklist: checklist.trim() || null, source: 'ai', model: res.model };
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
    draft: (request) => run(LETTER_SYSTEM, letterContent(request), templateDraft(request)),
    appeal: (request) => run(APPEAL_SYSTEM, appealContent(request), templateAppeal(request)),
  };
}
