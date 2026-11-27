// Fixed lists and code formats. Values on these lists are the only request details that can reach the
// AI provider when it runs in codes-only mode (see ai.js), so keep them free of anything patient-specific.

export const PAYERS = [
  'Aetna', 'Anthem Blue Cross Blue Shield', 'Cigna', 'Humana', 'Kaiser Permanente',
  'Medicaid', 'Medicare', 'Tricare', 'UnitedHealthcare', 'Other',
];
export const PLAN_TYPES = ['Commercial', 'Medicare Advantage', 'Medicare', 'Medicaid', 'Other'];
export const DENIAL_REASONS = [
  'Medical necessity not met',
  'Missing or insufficient documentation',
  'Conservative treatment or step therapy required',
  'Not a covered benefit',
  'Out of network',
  'Coding or eligibility issue',
  'Other',
];
export const URGENCIES = ['standard', 'expedited'];

// CPT Category I (5 digits), Category II/III (4 digits + F/T), PLA (4 digits + U), HCPCS Level II (letter + 4 digits)
export const CPT_RE = /^(?:\d{5}|\d{4}[FTU]|[A-V]\d{4})$/;
export const ICD10_RE = /^[A-TV-Z]\d[0-9A-Z](?:\.[0-9A-Z]{1,4})?$/;
export const MAX_ICD10_CODES = 4;
