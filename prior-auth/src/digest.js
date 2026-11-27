// Daily follow-up email: for each person who asked for it, the requests in their clinic that have
// waited past the clinic's follow-up threshold. It contains only reference numbers, insurers and
// days waiting: no clinical text, and nothing that identifies a patient.

import { waiting } from './followup.js';

const MAX_LISTED = 15;

export function digestText({ clinicName, overdue, link }) {
  const lines = overdue.slice(0, MAX_LISTED).map((r) => `  ${r.ref}  ${r.payer}  ${r.status === 'appealed' ? 'appeal ' : ''}waiting ${r.daysWaiting} days`);
  const more = overdue.length > MAX_LISTED ? `\n  …and ${overdue.length - MAX_LISTED} more` : '';
  return {
    subject: `${overdue.length} prior auth request${overdue.length === 1 ? ' needs' : 's need'} follow-up at ${clinicName}`,
    text:
      `These requests have waited longer than your clinic's follow-up time:\n\n${lines.join('\n')}${more}\n\n` +
      `Open the tracker: ${link}\n\n` +
      `You get this because you turned on the daily follow-up email. Turn it off on your Account page.\n\nPrior Auth Desk`,
  };
}

/**
 * Sends today's digest to everyone who opted in and has not had one today. Safe to call repeatedly
 * (for example every few minutes): each person gets at most one per UTC day.
 * thresholdsFor(clinic) gives that clinic's follow-up days.
 */
export async function sendDigests({ store, mailer, appUrl, thresholdsFor, now = new Date() }) {
  if (!mailer.enabled) return { sent: 0 };
  const today = now.toISOString().slice(0, 10);
  let sent = 0;
  const byClinic = new Map();
  for (const user of store.digestRecipients(today)) {
    if (!byClinic.has(user.clinic_id)) {
      const clinic = store.getClinic(user.clinic_id);
      const thresholds = thresholdsFor(clinic);
      const overdue = store
        .listRequests(clinic.id, { open: true, limit: 5000 })
        .map((r) => ({ ...r, ...waiting(r, thresholds, now.getTime()) }))
        .filter((r) => r.followUp)
        .sort((a, b) => b.daysWaiting - a.daysWaiting);
      byClinic.set(user.clinic_id, { clinic, overdue });
    }
    const { clinic, overdue } = byClinic.get(user.clinic_id);
    // Mark first, so a crash or slow mail server never sends the same digest twice.
    store.markDigestSent(user.username, today);
    if (!overdue.length) continue;
    const ok = await mailer.send({ to: user.email, ...digestText({ clinicName: clinic.name, overdue, link: `${appUrl}/app#/tracker` }) });
    if (ok) sent++;
  }
  return { sent };
}
