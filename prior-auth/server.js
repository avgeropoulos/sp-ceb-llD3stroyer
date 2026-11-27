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
    sessionIdleMinutes: Number(process.env.SESSION_IDLE_MINUTES || 15),
  },
});

const port = Number(process.env.PORT || 3000);
const host = process.env.HOST || '127.0.0.1';
app.listen(port, host, () => {
  console.log(`Prior auth platform listening on http://${host}:${port}`);
  console.log(`  de-identification: ${deid.provider}`);
  console.log(`  AI drafting: ${drafter.enabled ? drafter.model : 'off (template drafts) - set ANTHROPIC_API_KEY to enable'}`);
  if (store.userCount() === 0) console.log('  No users yet. Run: npm run add-user -- <username>   (or npm run seed for demo data)');
});
