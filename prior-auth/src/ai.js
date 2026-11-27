// Draft generation. Only de-identified fields ever reach this module.

import Anthropic from '@anthropic-ai/sdk';

const SYSTEM = `You draft prior authorization medical-necessity letters for small outpatient clinics. Clinic staff review and edit every draft before it is sent to a payer.

The request you receive has been de-identified. Tokens such as [NAME], [DATE], [DOB] or [ID] mark where an identifier was removed; treat them as unknown and never try to reconstruct them.

How to write the draft:
- Use only the clinical facts in the request. Do not invent exam findings, test results, durations, prior treatments, dates, guideline citations or payer policy numbers. A letter with a fabricated detail can get a claim denied or the clinic audited.
- Wherever the finished letter needs something identifying or clinic-specific, write a bracketed placeholder for staff to fill in outside this system: [PATIENT NAME], [DATE OF BIRTH], [MEMBER ID], [PROVIDER NAME], [NPI], [CLINIC NAME], [DATE].
- Address it to the payer's utilization management department, state the requested service with its CPT code and any diagnosis codes given, then make the medical-necessity case from the supplied justification in clear, specific clinical prose. For an expedited request, say why delay would be harmful only if the request gives a reason.
- Keep the letter to roughly 250-350 words.
- After the letter, add a section headed "Before submitting, confirm:" listing the documentation a payer commonly asks for with this kind of service that the request did not mention. Keep it to the few items that matter most.

Output plain text only, with no markdown formatting.`;

function userContent(r) {
  return [
    'Draft a prior authorization letter for this request.',
    '',
    `<cpt_code>${r.cpt_code}</cpt_code>`,
    r.service ? `<service_description>${r.service}</service_description>` : null,
    `<payer>${r.payer}</payer>`,
    `<plan_type>${r.plan_type}</plan_type>`,
    r.icd10 ? `<icd10_codes>${r.icd10}</icd10_codes>` : null,
    `<urgency>${r.urgency}</urgency>`,
    `<clinical_justification>${r.justification}</clinical_justification>`,
  ]
    .filter((l) => l !== null)
    .join('\n');
}

/** Deterministic fallback so the workflow still works with no AI configured. */
export function templateDraft(r) {
  return [
    '[DATE]',
    '',
    `${r.payer} - Utilization Management`,
    `Re: Prior authorization request (${r.urgency === 'expedited' ? 'EXPEDITED' : 'standard'})`,
    'Patient: [PATIENT NAME]   DOB: [DATE OF BIRTH]   Member ID: [MEMBER ID]',
    '',
    'To whom it may concern,',
    '',
    `I am requesting prior authorization for CPT ${r.cpt_code}${r.service ? ` (${r.service})` : ''}` +
      `${r.icd10 ? ` for diagnosis ${r.icd10}` : ''} under the patient's ${r.plan_type} plan.`,
    '',
    'Clinical justification:',
    r.justification,
    '',
    'Based on the above, this service is medically necessary. Supporting chart notes are available on request.',
    '',
    'Sincerely,',
    '[PROVIDER NAME], NPI [NPI]',
    '[CLINIC NAME]',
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
  async function draft(request) {
    if (!client) return { draft: templateDraft(request), source: 'template', reason: 'AI is not configured' };

    const params = {
      model,
      max_tokens: 16000,
      thinking: { type: 'adaptive' },
      output_config: { effort: 'medium' },
      system: SYSTEM,
      messages: [{ role: 'user', content: userContent(request) }],
    };
    try {
      const res = useFallback
        ? await client.beta.messages.create(
            { ...params, betas: ['server-side-fallback-2026-07-01'], fallbacks: 'default' },
            { timeout: 120_000 }
          )
        : await client.messages.create(params, { timeout: 120_000 });

      if (res.stop_reason === 'refusal') {
        return { draft: templateDraft(request), source: 'template', reason: 'The AI declined this request' };
      }
      const text = res.content
        .filter((b) => b.type === 'text')
        .map((b) => b.text)
        .join('')
        .trim();
      if (!text) return { draft: templateDraft(request), source: 'template', reason: 'The AI returned an empty draft' };
      return { draft: text, source: 'ai', model: res.model };
    } catch (err) {
      let reason = 'The AI service could not be reached';
      if (err instanceof Anthropic.AuthenticationError) reason = 'The AI credentials were rejected';
      else if (err instanceof Anthropic.RateLimitError) reason = 'The AI service is rate limited; try again shortly';
      else if (err instanceof Anthropic.APIConnectionError) reason = 'The AI service could not be reached';
      else if (err instanceof Anthropic.APIError) reason = `The AI service returned an error (${err.status})`;
      // Log status only - never the request body.
      console.error(`[ai] draft failed: ${err?.constructor?.name} ${err?.status ?? ''}`);
      return { draft: templateDraft(request), source: 'template', reason };
    }
  }

  return { enabled, model, draft };
}
