// Subscription plans and what each clinic may do right now.
//
// Prices here are for display only; what customers are charged is set by the Stripe Price objects
// named in STRIPE_PRICE_<PLAN>. Keep the two in sync. Display prices can be overridden with
// PRICE_<PLAN> (whole dollars per month).

const DAY = 86_400_000;

const BASE_PLANS = {
  starter: {
    name: 'Starter',
    blurb: 'For a solo practice getting started.',
    price: 99,
    seats: 3,
    requestsPerMonth: 100,
    aiDraftsPerDay: 50,
  },
  practice: {
    name: 'Practice',
    blurb: 'For a busy clinic with a front-desk team.',
    price: 249,
    seats: 10,
    requestsPerMonth: 500,
    aiDraftsPerDay: 200,
    recommended: true,
  },
  group: {
    name: 'Group',
    blurb: 'For multi-provider groups with high volume.',
    price: 599,
    seats: 40,
    requestsPerMonth: 2500,
    aiDraftsPerDay: 1000,
  },
};

export const PLAN_KEYS = Object.keys(BASE_PLANS);
export const STATUSES = ['trialing', 'active', 'past_due', 'canceled', 'suspended'];
// Trials get the middle plan's limits so clinics can try everything that matters.
export const TRIAL_PLAN = 'practice';

export function loadPlans(env = process.env) {
  const plans = {};
  for (const [key, plan] of Object.entries(BASE_PLANS)) {
    const override = Number(env[`PRICE_${key.toUpperCase()}`]);
    plans[key] = { key, ...plan, price: Number.isFinite(override) && override > 0 ? override : plan.price };
  }
  return plans;
}

export const trialDays = (env = process.env) => Math.max(1, Number(env.TRIAL_DAYS || 14));

/**
 * What a clinic may do now.
 * mode 'full'     - everything its plan allows
 * mode 'readonly' - sign in, view, export, manage billing and staff; no new or changed requests
 */
export function accessFor(clinic, plans, now = Date.now()) {
  const plan = plans[clinic.plan] || plans[TRIAL_PLAN];
  const base = { plan: plan.key, planName: plan.name, status: clinic.sub_status, limits: plan };
  switch (clinic.sub_status) {
    case 'trialing': {
      const ends = Date.parse(clinic.trial_ends_at);
      const daysLeft = Math.max(0, Math.ceil((ends - now) / DAY));
      if (Number.isFinite(ends) && ends > now) return { ...base, mode: 'full', trialDaysLeft: daysLeft, trialEndsAt: clinic.trial_ends_at };
      return { ...base, mode: 'readonly', reason: 'trial_ended', trialDaysLeft: 0, trialEndsAt: clinic.trial_ends_at };
    }
    case 'active':
      return { ...base, mode: 'full' };
    case 'past_due':
      // Stripe keeps retrying the card; keep the clinic working and warn the admins.
      return { ...base, mode: 'full', warning: 'past_due' };
    case 'suspended':
      return { ...base, mode: 'readonly', reason: 'suspended' };
    case 'canceled':
    default:
      return { ...base, mode: 'readonly', reason: 'canceled' };
  }
}

/** Map a Stripe subscription status onto ours. Returns null for states that should not change anything. */
export function fromStripeStatus(status) {
  switch (status) {
    case 'active':
    case 'trialing':
      return 'active';
    case 'past_due':
      return 'past_due';
    case 'canceled':
    case 'unpaid':
    case 'incomplete_expired':
    case 'paused':
      return 'canceled';
    default:
      return null; // 'incomplete': the first payment is still being attempted
  }
}
