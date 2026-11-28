import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { createApp } from './src/app.js';
import { openStore } from './src/store.js';
import { createDeidentifier } from './src/deid/index.js';
import { AI_INPUT_MODES, createDrafter } from './src/ai.js';
import { followUpThresholds } from './src/followup.js';
import { createBilling } from './src/billing.js';
import { createMailer } from './src/mailer.js';
import { loadPlans, trialDays } from './src/plans.js';
import { BackupError, checkPassphrase, createBackup, listBackups, pruneBackups } from './src/backup.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const fail = (message) => {
  console.error(message);
  process.exit(1);
};

const production = process.env.NODE_ENV === 'production';
const idleMinutes = Number(process.env.SESSION_IDLE_MINUTES || 15);
if (!Number.isFinite(idleMinutes) || idleMinutes < 1 || idleMinutes > 240) {
  fail(`SESSION_IDLE_MINUTES must be a number of minutes between 1 and 240 (got "${process.env.SESSION_IDLE_MINUTES}").`);
}
const store = openStore(dbPath);
const deid = createDeidentifier();

// What the AI provider is given. The default, "codes", sends only billing codes and choices from fixed
// lists: nothing anyone typed leaves this server, so drafting does not depend on an agreement with the
// AI provider. "deidentified" also sends the scrubbed free text; in production that needs a second
// detector (self-hosted Presidio, or AWS Comprehend Medical) beside the built-in rules, unless
// AI_REQUIRE_NER=0 says otherwise. Without one, the server stays on codes.
const wantedInput = process.env.AI_INPUT || 'codes';
if (!AI_INPUT_MODES.includes(wantedInput)) fail(`AI_INPUT must be "codes" or "deidentified" (got "${wantedInput}").`);
const textAllowed = !production || deid.provider !== 'rules' || process.env.AI_REQUIRE_NER === '0';
const aiInput = wantedInput === 'deidentified' && textAllowed ? 'deidentified' : 'codes';
const drafter = createDrafter({ ...process.env, AI_INPUT: aiInput });
if (wantedInput !== aiInput) {
  console.warn('  AI_INPUT=deidentified needs DEID_PROVIDER=presidio or comprehend in production. Using codes-only drafting instead.');
}

const billing = createBilling();
const mailer = createMailer();
const port = Number(process.env.PORT || 3000);
const appUrl = process.env.APP_URL || `http://localhost:${port}`;
if (production && process.env.OPERATOR_MFA_OPTIONAL === '1') console.warn('  OPERATOR_MFA_OPTIONAL is ignored in production; operators need two-factor sign-in.');
if (production && !process.env.APP_URL) console.warn('  APP_URL is not set; links in emails and billing redirects will point at localhost.');

// Encrypted backups: switched on by BACKUP_PASSPHRASE. One is written whenever the newest is a day old.
const backupDir = path.resolve(process.env.BACKUP_DIR || path.join(path.dirname(dbPath), 'backups'));
const backupPassphrase = process.env.BACKUP_PASSPHRASE || '';
const backupKeep = Number(process.env.BACKUP_KEEP || 14);
if (!Number.isInteger(backupKeep) || backupKeep < 1 || backupKeep > 3650) fail(`BACKUP_KEEP must be a whole number of backups to keep (got "${process.env.BACKUP_KEEP}").`);
if (backupPassphrase) {
  try {
    checkPassphrase(backupPassphrase);
  } catch (err) {
    fail(`BACKUP_PASSPHRASE: ${err.message}`);
  }
}
const backupsOn = Boolean(backupPassphrase) && process.env.BACKUP_AUTO !== '0';
const lastBackup = () => {
  try {
    return listBackups(backupDir).find((b) => b.encrypted) ?? null;
  } catch {
    return null;
  }
};

const app = createApp({
  store,
  deid,
  drafter,
  billing,
  mailer,
  config: {
    appUrl,
    production,
    plans: loadPlans(),
    trialDays: trialDays(),
    signupEnabled: process.env.SIGNUP_ENABLED !== '0',
    landing: process.env.LANDING_PAGE !== '0',
    supportEmail: process.env.SUPPORT_EMAIL || null,
    legal: { terms: process.env.TERMS_URL, privacy: process.env.PRIVACY_URL, baa: process.env.BAA_URL },
    ...(process.env.LEGAL_DIR ? { legalDir: path.resolve(process.env.LEGAL_DIR) } : {}),
    backups: { enabled: backupsOn, keep: backupKeep, last: lastBackup },
    // Where the server physically is (a cloud region name, recorded by scripts/server-setup.sh).
    dataLocation: process.env.DATA_LOCATION || null,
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

const AI_INPUT_LABEL = { codes: 'given billing codes and menu choices only', deidentified: 'given de-identified text' };
const host = process.env.HOST || '127.0.0.1';
const server = app.listen(port, host, () => {
  console.log(`Prior auth platform listening on http://${host}:${port}`);
  console.log(`  de-identification: ${deid.provider}`);
  console.log(`  AI drafting: ${drafter.enabled ? `${drafter.model}, ${AI_INPUT_LABEL[drafter.input]}` : 'off (template drafts) - set ANTHROPIC_API_KEY to enable'}`);
  console.log(`  billing: ${billing.enabled ? `Stripe (${billing.availablePlans.join(', ')})` : 'off - set STRIPE_SECRET_KEY, STRIPE_WEBHOOK_SECRET and STRIPE_PRICE_<PLAN>'}`);
  console.log(`  email: ${mailer.enabled ? 'on' : 'off - set SMTP_URL and MAIL_FROM'}`);
  console.log(`  backups: ${backupsOn ? `encrypted, daily, newest ${backupKeep} kept in ${backupDir}` : 'off - set BACKUP_PASSPHRASE to switch on encrypted daily backups'}`);
  if (production) {
    const todo = app.locals.readiness().checks.filter((c) => c.state === 'todo');
    if (todo.length) {
      console.log(`  ${todo.length} setup item${todo.length === 1 ? ' needs' : 's need'} attention (also listed in the operator console under "HIPAA readiness"):`);
      for (const c of todo) console.log(`    - ${c.title}: ${c.fix ?? c.detail}`);
    }
  }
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

// A new encrypted backup whenever the newest one is more than a day old; older ones are pruned.
let backingUp = false;
async function backupIfDue() {
  if (!backupsOn || backingUp) return;
  const last = lastBackup();
  if (last && Date.now() - Date.parse(last.at) < 24 * 3_600_000) return;
  backingUp = true;
  try {
    const b = await createBackup({ dbPath, outDir: backupDir, passphrase: backupPassphrase });
    const removed = pruneBackups(backupDir, backupKeep);
    console.log(`[backup] wrote ${path.basename(b.file)} (${Math.ceil(b.bytes / 1024)} KB)${removed ? `, removed ${removed} older` : ''}`);
  } catch (err) {
    console.error(`[backup] failed: ${err instanceof BackupError ? err.message : err?.constructor?.name}`);
  } finally {
    backingUp = false;
  }
}
if (backupsOn) {
  setTimeout(backupIfDue, 60_000).unref();
  setInterval(backupIfDue, 30 * 60_000).unref();
}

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
