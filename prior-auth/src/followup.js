// "Needs follow-up" = an open request that has waited on the payer longer than the clinic's threshold.

const DAY = 86_400_000;

export function followUpThresholds(env = process.env) {
  return {
    standard: Number(env.FOLLOWUP_DAYS_STANDARD || 7),
    expedited: Number(env.FOLLOWUP_DAYS_EXPEDITED || 3),
    appealed: Number(env.FOLLOWUP_DAYS_APPEAL || 30),
  };
}

/** @returns {{ daysWaiting: number|null, followUp: boolean }} */
export function waiting(row, thresholds, now = Date.now()) {
  if (row.status !== 'pending' && row.status !== 'appealed') return { daysWaiting: null, followUp: false };
  const daysWaiting = Math.max(0, Math.floor((now - Date.parse(row.status_at || row.created_at)) / DAY));
  const limit =
    row.status === 'appealed' ? thresholds.appealed : row.urgency === 'expedited' ? thresholds.expedited : thresholds.standard;
  return { daysWaiting, followUp: daysWaiting >= limit };
}
