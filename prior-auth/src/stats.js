// Dashboard aggregation. Clinic-scale data, so this is computed in memory.

import { waiting } from './followup.js';

const DAY = 86_400_000;

const startOfDay = (d) => Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate());

function median(values) {
  if (!values.length) return null;
  const s = [...values].sort((a, b) => a - b);
  const mid = s.length >> 1;
  return s.length % 2 ? s[mid] : (s[mid - 1] + s[mid]) / 2;
}

function top(rows, key, n = 5) {
  const map = new Map();
  for (const r of rows) {
    const e = map.get(r[key]) || { label: r[key], total: 0, approved: 0, denied: 0 };
    e.total++;
    if (r.status === 'approved') e.approved++;
    if (r.status === 'denied') e.denied++;
    map.set(r[key], e);
  }
  return [...map.values()].sort((a, b) => b.total - a.total || a.label.localeCompare(b.label)).slice(0, n);
}

/**
 * tzOffsetMinutes: the viewer's offset from UTC (e.g. -300 for US Eastern in winter), so days
 * start at local midnight and a request made at 9pm counts on the day the clinic made it.
 */
export function computeStats(store, clinicId, rangeDays, thresholds, nowDate = new Date(), tzOffsetMinutes = 0) {
  const shift = tzOffsetMinutes * 60_000;
  const today = startOfDay(new Date(nowDate.getTime() + shift)) - shift;
  const bucketDays = rangeDays <= 31 ? 1 : 7;
  const bucketCount = Math.ceil(rangeDays / bucketDays);
  const start = today - (bucketCount * bucketDays - 1) * DAY;
  const rows = store.requestsSince(clinicId, new Date(start).toISOString());

  const series = Array.from({ length: bucketCount }, (_, i) => ({
    start: new Date(start + i * bucketDays * DAY + shift).toISOString().slice(0, 10),
    count: 0,
  }));
  const byStatus = { pending: 0, approved: 0, denied: 0, appealed: 0 };
  const turnaround = [];

  for (const r of rows) {
    const idx = Math.floor((Date.parse(r.created_at) - start) / (bucketDays * DAY));
    if (series[idx]) series[idx].count++;
    byStatus[r.status]++;
    if (r.decided_at) turnaround.push((Date.parse(r.decided_at) - Date.parse(r.created_at)) / DAY);
  }

  const decided = byStatus.approved + byStatus.denied;
  const all = store.statusCounts(clinicId);
  return {
    rangeDays,
    bucket: bucketDays === 1 ? 'day' : 'week',
    total: rows.length,
    byStatus,
    approvalRate: decided ? byStatus.approved / decided : null,
    decided,
    medianDaysToDecision: median(turnaround),
    openNow: all.pending + all.appealed,
    needFollowUp: store.openRequests(clinicId).filter((r) => waiting(r, thresholds, nowDate.getTime()).followUp).length,
    denialReasons: top(rows.filter((r) => r.denial_reason), 'denial_reason', 7),
    series,
    topPayers: top(rows, 'payer'),
    topCpt: top(rows, 'cpt_code'),
  };
}
