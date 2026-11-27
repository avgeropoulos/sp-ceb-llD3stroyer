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
export const STATUSES = ['trialing', 'active', 'past_due', 'canceled'];
// Trials get the Practice plan's features and seats, with smaller AI and request allowances so a free
// trial cannot run up large AI costs (TRIAL_AI_PER_DAY, TRIAL_REQUESTS_PER_MONTH).
export const TRIAL_PLAN = 'practice';

export function loadPlans(env = process.env) {
  const plans = {};
  for (const [key, plan] of Object.entries(BASE_PLANS)) {
    const override = Number(env[`PRICE_${key.toUpperCase()}`]);
    plans[key] = { key, ...plan, price: Number.isFinite(override) && override > 0 ? override : plan.price };
  }
  const num = (v, d) => (Number.isInteger(Number(v)) && Number(v) > 0 ? Number(v) : d);
  plans.trial = {
    ...plans[TRIAL_PLAN],
    key: TRIAL_PLAN,
    aiDraftsPerDay: num(env.TRIAL_AI_PER_DAY, 30),
    requestsPerMonth: num(env.TRIAL_REQUESTS_PER_MONTH, 150),
  };
  return plans;
}

export const trialDays = (env = process.env) => Math.max(1, Number(env.TRIAL_DAYS || 14));

/**
 * What a clinic may do now.
 * mode 'full'     - everything its plan allows
 * mode 'readonly' - sign in, view, export, manage billing and staff; no new or changed requests
 */
export function accessFor(clinic, plans, now = Date.now()) {
  // An operator's free upgrade (plan_override) wins over the plan Stripe bills.
  const effective = clinic.plan_override && plans[clinic.plan_override] ? clinic.plan_override : clinic.plan;
  const plan = plans[effective] || plans[TRIAL_PLAN];
  const limits = clinic.sub_status === 'trialing' ? (plans.trial ?? plan) : plan;
  const base = { plan: plan.key, planName: plan.name, status: clinic.sub_status, limits, comped: Boolean(clinic.plan_override) };
  if (clinic.suspended || clinic.sub_status === 'suspended') return { ...base, mode: 'readonly', reason: 'suspended' };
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
