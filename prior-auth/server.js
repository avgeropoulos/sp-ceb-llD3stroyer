import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { createApp } from './src/app.js';
import { openStore } from './src/store.js';
import { createDeidentifier } from './src/deid/index.js';
import { createDrafter } from './src/ai.js';
import { followUpThresholds } from './src/followup.js';
import { createBilling } from './src/billing.js';
import { createMailer } from './src/mailer.js';
import { loadPlans, trialDays } from './src/plans.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const production = process.env.NODE_ENV === 'production';
const idleMinutes = Number(process.env.SESSION_IDLE_MINUTES || 15);
if (!Number.isFinite(idleMinutes) || idleMinutes < 1 || idleMinutes > 240) {
  console.error(`SESSION_IDLE_MINUTES must be a number of minutes between 1 and 240 (got "${process.env.SESSION_IDLE_MINUTES}").`);
  process.exit(1);
}
const store = openStore(dbPath);
const deid = createDeidentifier();
// The AI provider is not covered by a BAA, so in production AI drafting only runs when a second, stronger
// detector (self-hosted Presidio, or AWS Comprehend Medical under an AWS BAA) checks text alongside the
// built-in rules. AI_REQUIRE_NER=0 turns this off; without it, letters are drafted from templates.
const needsNer = production && process.env.AI_REQUIRE_NER !== '0' && deid.provider === 'rules';
const drafter = createDrafter(needsNer ? { ...process.env, AI_DISABLED: '1' } : process.env);
if (needsNer && process.env.ANTHROPIC_API_KEY) {
  console.warn('  AI drafting is off: in production it needs DEID_PROVIDER=presidio or comprehend (or AI_REQUIRE_NER=0).');
}
const billing = createBilling();
const mailer = createMailer();
const port = Number(process.env.PORT || 3000);
const appUrl = process.env.APP_URL || `http://localhost:${port}`;
if (production && process.env.OPERATOR_MFA_OPTIONAL === '1') console.warn('  OPERATOR_MFA_OPTIONAL is ignored in production; operators need two-factor sign-in.');
if (production && !process.env.APP_URL) console.warn('  APP_URL is not set; links in emails and billing redirects will point at localhost.');

const app = createApp({
  store,
  deid,
  drafter,
  billing,
  mailer,
  config: {
    appUrl,
    plans: loadPlans(),
    trialDays: trialDays(),
    signupEnabled: process.env.SIGNUP_ENABLED !== '0',
    landing: process.env.LANDING_PAGE !== '0',
    supportEmail: process.env.SUPPORT_EMAIL || null,
    legal: { terms: process.env.TERMS_URL, privacy: process.env.PRIVACY_URL, baa: process.env.BAA_URL },
    // Development convenience only: never honoured in production.
    operatorMfaRequired: production || process.env.OPERATOR_MFA_OPTIONAL !== '1',
    ...(process.env.TRIAL_AI_DAILY_CAP ? { trialAiDailyCap: Number(process.env.TRIAL_AI_DAILY_CAP) } : {}),
    secureCookies: production,
    trustProxy: process.env.TRUST_PROXY === '1',
    followUp: followUpThresholds(),
    sessionIdleMinutes: idleMinutes,
    ...(process.env.AI_DAILY_LIMIT_PER_CLINIC ? { aiDailyLimit: Number(process.env.AI_DAILY_LIMIT_PER_CLINIC) } : {}),
  },
});

const host = process.env.HOST || '127.0.0.1';
const server = app.listen(port, host, () => {
  console.log(`Prior auth platform listening on http://${host}:${port}`);
  console.log(`  de-identification: ${deid.provider}`);
  console.log(`  AI drafting: ${drafter.enabled ? drafter.model : needsNer ? 'off (template drafts) - needs a second de-identification detector' : 'off (template drafts) - set ANTHROPIC_API_KEY to enable'}`);
  console.log(`  billing: ${billing.enabled ? `Stripe (${billing.availablePlans.join(', ')})` : 'off - set STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET and STRIPE_PRICE_<PLAN>'}`);
  console.log(`  email: ${mailer.enabled ? 'on' : 'off - set SMTP_URL and MAIL_FROM'}`);
  if (store.userCount() === 0) console.log('  No clinics yet. Sign up at /app#/signup, run npm run add-clinic, or npm run seed for demo data.');
});

// Expired sessions are rejected on use; this just keeps the table small.
const purge = setInterval(() => {
  store.purgeSessions(Date.now() - idleMinutes * 60_000);
  store.purgeTokens();
  store.purgeStaleInvites();
}, 10 * 60_000);
purge.unref();

// Daily follow-up emails go out once a day after DIGEST_HOUR_UTC (default 13:00 UTC, morning in the US).
const digestHour = Number(process.env.DIGEST_HOUR_UTC ?? 13);
const digests = setInterval(() => {
  if (new Date().getUTCHours() < digestHour) return;
  app.locals.sendDigests().catch((err) => console.error(`[digest] failed: ${err?.constructor?.name}`));
}, 5 * 60_000);
digests.unref();

// Finish in-flight requests before exiting, so deploys and restarts do not drop work.
function shutdown(signal) {
  console.log(`${signal} received, shutting down`);
  server.close(() => {
    store.close();
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
