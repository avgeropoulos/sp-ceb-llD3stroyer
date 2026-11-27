// Stripe billing: hosted Checkout to subscribe, the Customer Portal to manage, webhooks to stay in sync.
// Only the clinic's name and the admin's email go to Stripe. No request data ever does.

import Stripe from 'stripe';
import { PLAN_KEYS, fromStripeStatus } from './plans.js';

export function createBilling(env = process.env) {
  const priceIds = Object.fromEntries(PLAN_KEYS.map((k) => [k, env[`STRIPE_PRICE_${k.toUpperCase()}`] || null]));
  const enabled = Boolean(env.STRIPE_SECRET_KEY && env.STRIPE_WEBHOOK_SECRET && Object.values(priceIds).some(Boolean));
  const stripe = env.STRIPE_SECRET_KEY ? new Stripe(env.STRIPE_SECRET_KEY) : null;
  const planForPrice = (priceId) => PLAN_KEYS.find((k) => priceIds[k] && priceIds[k] === priceId) || null;

  return {
    enabled,
    availablePlans: PLAN_KEYS.filter((k) => priceIds[k]),

    async createCheckout({ clinic, plan, email, appUrl }) {
      if (!priceIds[plan]) throw new Error(`No Stripe price configured for plan "${plan}"`);
      const session = await stripe.checkout.sessions.create({
        mode: 'subscription',
        line_items: [{ price: priceIds[plan], quantity: 1 }],
        ...(clinic.stripe_customer_id ? { customer: clinic.stripe_customer_id } : { customer_email: email || undefined }),
        client_reference_id: String(clinic.id),
        metadata: { clinic_id: String(clinic.id) },
        subscription_data: { metadata: { clinic_id: String(clinic.id) } },
        allow_promotion_codes: true,
        success_url: `${appUrl}/app#/billing/success`,
        cancel_url: `${appUrl}/app#/billing`,
      });
      return session.url;
    },

    async createPortal({ clinic, appUrl }) {
      const session = await stripe.billingPortal.sessions.create({
        customer: clinic.stripe_customer_id,
        return_url: `${appUrl}/app#/billing`,
      });
      return session.url;
    },

    /**
     * Verify a webhook and reduce it to the change it implies for one clinic, or null to ignore.
     * Throws if the signature is invalid.
     */
    parseWebhook(rawBody, signature) {
      const event = Stripe.webhooks.constructEvent(rawBody, signature, env.STRIPE_WEBHOOK_SECRET);
      const obj = event.data.object;
      const clinicId = Number(obj.metadata?.clinic_id || obj.client_reference_id) || null;

      if (event.type === 'checkout.session.completed' && obj.mode === 'subscription') {
        return { eventId: event.id, clinicId, customerId: obj.customer, subscriptionId: obj.subscription, kind: 'checkout' };
      }
      if (event.type.startsWith('customer.subscription.')) {
        const item = obj.items?.data?.[0];
        const periodEnd = item?.current_period_end ?? obj.current_period_end;
        return {
          eventId: event.id,
          clinicId,
          customerId: obj.customer,
          subscriptionId: obj.id,
          kind: 'subscription',
          status: event.type === 'customer.subscription.deleted' ? 'canceled' : fromStripeStatus(obj.status),
          plan: planForPrice(item?.price?.id),
          currentPeriodEnd: periodEnd ? new Date(periodEnd * 1000).toISOString() : null,
        };
      }
      return null;
    },
  };
}
