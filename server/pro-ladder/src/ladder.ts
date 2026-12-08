// The early-bird ladder (D1, architecture.md §10): pure math, no I/O.

export const STEP_SIZE = 25;
export const START_PRICE_USD = 2.99;
export const STEP_RAISE_USD = 1;
export const REGULAR_PRICE_USD = 9.99;

/** Step index for a number of sold copies: 0 for buyers 1–25, 1 for 26–50, … */
export function stepFor(sold: number): number {
  return Math.floor(Math.max(0, sold) / STEP_SIZE);
}

/** Price of a step in USD, capped at the regular price (buyer 176 on pays $9.99). */
export function priceFor(step: number): number {
  return Math.min(round2(START_PRICE_USD + step * STEP_RAISE_USD), REGULAR_PRICE_USD);
}

export interface LadderView {
  step: number;
  priceUsd: number;
  nextPriceUsd: number;
  spotsLeft: number;
  stepSize: number;
}

/**
 * The public answer of GET /pro/ladder (PRO-6). [priceStep] is the step whose price is live on
 * Play; while a raise is still pending (priceStep < step) spotsLeft is 0 so the app hides the line.
 */
export function ladderView(sold: number, priceStep: number): LadderView {
  const step = stepFor(sold);
  const priceUsd = priceFor(step);
  const atRegular = priceUsd >= REGULAR_PRICE_USD;
  const nextPriceUsd = atRegular ? priceUsd : priceFor(step + 1);
  const raisePending = priceStep < step;
  const spotsLeft = atRegular || raisePending ? 0 : STEP_SIZE - (Math.max(0, sold) % STEP_SIZE);
  return { step, priceUsd, nextPriceUsd, spotsLeft, stepSize: STEP_SIZE };
}

/** True when this sale filled a step and the price must go up (never past the regular price). */
export function needsRaise(sold: number, priceStep: number): boolean {
  return stepFor(sold) > priceStep && priceFor(priceStep) < REGULAR_PRICE_USD;
}

function round2(n: number): number {
  return Math.round(n * 100) / 100;
}
