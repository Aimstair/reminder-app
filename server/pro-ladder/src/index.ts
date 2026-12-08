// Reminder App Pro seat counter (architecture.md §10). One Cloud Run service:
//   POST /pubsub     Pub/Sub push of Play Real-time Developer Notifications (OIDC-authenticated)
//   GET  /pro/ladder public, read-only: { step, priceUsd, nextPriceUsd, spotsLeft, stepSize }
// It never stores reminders, accounts, emails or raw purchase tokens, and doesn't log IP addresses.
import { createHash } from 'node:crypto';
import { Firestore, FieldValue } from '@google-cloud/firestore';
import * as ff from '@google-cloud/functions-framework';
import { OAuth2Client } from 'google-auth-library';
import { ladderView, needsRaise, stepFor } from './ladder';
import { PRODUCT, raiseTo, verify } from './play';

const db = new Firestore();
const counter = db.doc('ladder/pro_lifetime');
const oauth = new OAuth2Client();

const PUSH_AUDIENCE = process.env.PUSH_AUDIENCE ?? ''; // e.g. https://<service>.run.app/pubsub
const PUSH_SERVICE_ACCOUNT = process.env.PUSH_SERVICE_ACCOUNT ?? ''; // the subscription's SA email
const ONE_TIME_PRODUCT_PURCHASED = 1;

interface Counter {
  sold: number;
  priceStep: number; // the step whose price is live on Play
}

// ---- tiny log helper: structured, severity-tagged (ERROR lines drive the owner's email alert) ----
function log(severity: 'INFO' | 'WARNING' | 'ERROR', message: string, extra: object = {}): void {
  console.log(JSON.stringify({ severity, message, ...extra }));
}

async function readCounter(): Promise<Counter> {
  const snap = await counter.get();
  const d = snap.data() ?? {};
  return { sold: Number(d.sold ?? 0), priceStep: Number(d.priceStep ?? 0) };
}

// ---- GET /pro/ladder (PRO-6) ----
let cache: { at: number; body: string } | null = null;

async function ladder(res: ff.Response): Promise<void> {
  if (!cache || Date.now() - cache.at > 60_000) {
    const c = await readCounter();
    cache = { at: Date.now(), body: JSON.stringify(ladderView(c.sold, c.priceStep)) };
  }
  res.set('Cache-Control', 'public, max-age=60');
  res.set('Content-Type', 'application/json');
  res.status(200).send(cache.body);
}

// ---- POST /pubsub ----
async function authorized(req: ff.Request): Promise<boolean> {
  const header = req.get('authorization') ?? '';
  if (!header.startsWith('Bearer ') || !PUSH_AUDIENCE) return false;
  try {
    const ticket = await oauth.verifyIdToken({ idToken: header.slice(7), audience: PUSH_AUDIENCE });
    const p = ticket.getPayload();
    return !!p?.email_verified && (!PUSH_SERVICE_ACCOUNT || p.email === PUSH_SERVICE_ACCOUNT);
  } catch {
    return false;
  }
}

interface Rtdn {
  packageName?: string;
  oneTimeProductNotification?: { notificationType?: number; purchaseToken?: string; sku?: string };
  testNotification?: unknown;
}

function decode(body: unknown): Rtdn | null {
  const data = (body as { message?: { data?: string } })?.message?.data;
  if (!data) return null;
  try {
    return JSON.parse(Buffer.from(data, 'base64').toString('utf8')) as Rtdn;
  } catch {
    return null;
  }
}

/** Counts one sale at most once per purchase token; returns the counter after it. */
async function count(token: string): Promise<Counter | null> {
  const id = createHash('sha256').update(token).digest('hex'); // never store the raw token
  const seen = db.doc(`ladder/pro_lifetime/purchases/${id}`);
  return db.runTransaction(async (tx) => {
    const [s, c] = await Promise.all([tx.get(seen), tx.get(counter)]);
    if (s.exists) return null; // repeated notification
    const sold = Number(c.data()?.sold ?? 0) + 1;
    const priceStep = Number(c.data()?.priceStep ?? 0);
    tx.set(seen, { at: FieldValue.serverTimestamp() });
    tx.set(counter, { sold, priceStep, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    return { sold, priceStep };
  });
}

/** Raises the Play price when a step filled; retried by later sales and by Pub/Sub redelivery. */
async function raiseIfDue(c: Counter): Promise<void> {
  if (!needsRaise(c.sold, c.priceStep)) return;
  const step = stepFor(c.sold);
  try {
    await raiseTo(step);
    await counter.set({ priceStep: step, raisedAt: FieldValue.serverTimestamp() }, { merge: true });
    cache = null;
    log('INFO', 'price raised', { step, sold: c.sold });
  } catch (e) {
    log('ERROR', 'PRICE RAISE FAILED', { step, sold: c.sold, error: String(e) });
    throw e; // non-2xx → Pub/Sub redelivers and the raise is tried again
  }
}

async function pubsub(req: ff.Request, res: ff.Response): Promise<void> {
  if (!(await authorized(req))) {
    res.status(403).send('forbidden');
    return;
  }
  const n = decode(req.body);
  const p = n?.oneTimeProductNotification;
  if (!p || p.notificationType !== ONE_TIME_PRODUCT_PURCHASED || !p.purchaseToken || !p.sku) {
    res.status(204).send(); // test notifications, cancellations, refunds: a sale is a sale
    return;
  }
  const v = await verify(p.sku, p.purchaseToken);
  if (!v.counts) {
    log('INFO', 'not counted', { reason: v.reason });
    res.status(204).send();
    return;
  }
  const after = (await count(p.purchaseToken)) ?? (await readCounter());
  cache = null;
  await raiseIfDue(after);
  res.status(204).send();
}

ff.http('app', async (req, res) => {
  try {
    if (req.method === 'GET' && req.path === '/pro/ladder') return await ladder(res);
    if (req.method === 'POST' && req.path === '/pubsub') return await pubsub(req, res);
    res.status(404).send('not found');
  } catch (e) {
    log('ERROR', 'request failed', { path: req.path, error: String(e) });
    res.status(500).send('error');
  }
});

export { PRODUCT };
