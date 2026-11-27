import path from 'node:path';
import { mkdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { createApp } from './src/app.js';
import { openStore } from './src/store.js';
import { createDeidentifier } from './src/deid/index.js';
import { createDrafter } from './src/ai.js';
import { followUpThresholds } from './src/followup.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const dbPath = process.env.DB_PATH || path.join(here, 'data', 'prior-auth.db');
mkdirSync(path.dirname(dbPath), { recursive: true });

const production = process.env.NODE_ENV === 'production';
const idleMinutes = Number(process.env.SESSION_IDLE_MINUTES || 15);
const store = openStore(dbPath);
const deid = createDeidentifier();
const drafter = createDrafter();

const app = createApp({
  store,
  deid,
  drafter,
  config: {
    secureCookies: production,
    trustProxy: process.env.TRUST_PROXY === '1',
    followUp: followUpThresholds(),
    sessionIdleMinutes: idleMinutes,
    aiDailyLimit: Number(process.env.AI_DAILY_LIMIT_PER_CLINIC || 200),
  },
});

const port = Number(process.env.PORT || 3000);
const host = process.env.HOST || '127.0.0.1';
const server = app.listen(port, host, () => {
  console.log(`Prior auth platform listening on http://${host}:${port}`);
  console.log(`  de-identification: ${deid.provider}`);
  console.log(`  AI drafting: ${drafter.enabled ? drafter.model : 'off (template drafts) - set ANTHROPIC_API_KEY to enable'}`);
  if (store.userCount() === 0) console.log('  No clinics yet. Run: npm run add-clinic -- "Clinic name" <admin-username>   (or npm run seed for demo data)');
});

// Expired sessions are rejected on use; this just keeps the table small.
const purge = setInterval(() => store.purgeSessions(Date.now() - idleMinutes * 60_000), 10 * 60_000);
purge.unref();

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
