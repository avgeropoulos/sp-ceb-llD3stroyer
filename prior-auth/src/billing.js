// Stripe billing: hosted Checkout to subscribe, the Customer Portal to manage, webhooks to stay in sync.
// Only the clinic's name and the admin's email go to Stripe. No request data ever does.
//
// Webhooks are treated as "something changed" signals. The app then fetches the subscription's
// current state from Stripe, so retried or out-of-order events can never apply stale data.

import Stripe from 'stripe';
import { PLAN_KEYS } from './plans.js';

const LIVE = new Set(['active', 'trialing', 'past_due']);
export const isLiveStripeStatus = (status) => LIVE.has(status);

export function createBilling(env = process.env) {
  const priceIds = Object.fromEntries(PLAN_KEYS.map((k) => [k, env[`STRIPE_PRICE_${k.toUpperCase()}`] || null]));
  const enabled = Boolean(env.STRIPE_SECRET_KEY && env.STRIPE_WEBHOOK_SECRET && Object.values(priceIds).some(Boolean));
  const stripe = env.STRIPE_SECRET_KEY ? new Stripe(env.STRIPE_SECRET_KEY) : null;
  const planForPrice = (priceId) => PLAN_KEYS.find((k) => priceIds[k] && priceIds[k] === priceId) || null;

  /** The parts of a Stripe subscription the app cares about. */
  function summarise(sub) {
    const item = sub.items?.data?.[0];
    const periodEnd = item?.current_period_end ?? sub.current_period_end;
    return {
      id: sub.id,
      customerId: typeof sub.customer === 'string' ? sub.customer : sub.customer?.id,
      clinicId: Number(sub.metadata?.clinic_id) || null,
      status: sub.status, // Stripe's own status: active, trialing, past_due, canceled, unpaid, ...
      plan: planForPrice(item?.price?.id),
      amountCents: (item?.price?.unit_amount ?? 0) * (item?.quantity ?? 1),
      created: sub.created ? new Date(sub.created * 1000).toISOString() : null,
      currentPeriodEnd: periodEnd ? new Date(periodEnd * 1000).toISOString() : null,
      trialEnd: sub.trial_end ? new Date(sub.trial_end * 1000).toISOString() : null,
    };
  }

  return {
    enabled,
    availablePlans: PLAN_KEYS.filter((k) => priceIds[k]),

    /** One Stripe customer per clinic, created the first time it starts a checkout. */
    async ensureCustomer({ clinic, email }) {
      if (clinic.stripe_customer_id) return clinic.stripe_customer_id;
      const customer = await stripe.customers.create(
        { name: clinic.name, email: email || undefined, metadata: { clinic_id: String(clinic.id) } },
        { idempotencyKey: `clinic-customer-${clinic.id}-${clinic.created_at}` }
      );
      return customer.id;
    },

    /** Live (not canceled) subscriptions for a customer, newest first. */
    async liveSubscriptions(customerId) {
      const list = await stripe.subscriptions.list({ customer: customerId, status: 'all', limit: 20 });
      return list.data.filter((s) => isLiveStripeStatus(s.status)).map(summarise);
    },

    async fetchSubscription(subscriptionId) {
      return summarise(await stripe.subscriptions.retrieve(subscriptionId));
    },

    async cancelSubscription(subscriptionId) {
      await stripe.subscriptions.cancel(subscriptionId);
    },

    /** Reuses an open Checkout Session for the same plan; otherwise expires it and starts a new one. */
    async createCheckout({ clinic, customerId, plan, appUrl, trialEnd }) {
      if (!priceIds[plan]) throw new Error(`No Stripe price configured for plan "${plan}"`);
      if (clinic.checkout_session_id) {
        const open = await stripe.checkout.sessions.retrieve(clinic.checkout_session_id).catch(() => null);
        if (open?.status === 'open') {
          if (open.metadata?.plan === plan) return { id: open.id, url: open.url };
          await stripe.checkout.sessions.expire(open.id).catch(() => {});
        }
      }
      const session = await stripe.checkout.sessions.create({
        mode: 'subscription',
        customer: customerId,
        line_items: [{ price: priceIds[plan], quantity: 1 }],
        client_reference_id: String(clinic.id),
        metadata: { clinic_id: String(clinic.id), plan },
        subscription_data: {
          metadata: { clinic_id: String(clinic.id) },
          // Keep the rest of the free trial: the card is saved now and first charged when the trial ends.
          ...(trialEnd ? { trial_end: Math.floor(Date.parse(trialEnd) / 1000) } : {}),
        },
        allow_promotion_codes: true,
        success_url: `${appUrl}/app#/billing/success`,
        cancel_url: `${appUrl}/app#/billing`,
      });
      return { id: session.id, url: session.url };
    },

    async createPortal({ customerId, appUrl }) {
      const session = await stripe.billingPortal.sessions.create({ customer: customerId, return_url: `${appUrl}/app#/billing` });
      return session.url;
    },

    /**
     * Verifies a webhook and says which subscription it is about, or returns null to ignore it.
     * Throws if the signature is invalid.
     */
    parseWebhook(rawBody, signature) {
      const event = Stripe.webhooks.constructEvent(rawBody, signature, env.STRIPE_WEBHOOK_SECRET);
      const obj = event.data.object;
      if (event.type === 'checkout.session.completed' && obj.mode === 'subscription' && obj.subscription) {
        return { eventId: event.id, subscriptionId: obj.subscription, customerId: obj.customer, clinicId: Number(obj.metadata?.clinic_id || obj.client_reference_id) || null };
      }
      if (event.type.startsWith('customer.subscription.')) {
        return { eventId: event.id, subscriptionId: obj.id, customerId: obj.customer, clinicId: Number(obj.metadata?.clinic_id) || null };
      }
      return null;
    },
  };
}
