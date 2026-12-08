import { strict as assert } from 'node:assert';
import { test } from 'node:test';
import { ladderView, needsRaise, priceFor, stepFor } from '../src/ladder';

test('D1 the first 25 buyers pay $2.99, then +$1 per step, $9.99 from buyer 176', () => {
  assert.equal(priceFor(stepFor(0)), 2.99);
  assert.equal(priceFor(stepFor(24)), 2.99); // 25th buyer
  assert.equal(priceFor(stepFor(25)), 3.99); // 26th buyer
  assert.equal(priceFor(stepFor(174)), 8.99); // 175th buyer
  assert.equal(priceFor(stepFor(175)), 9.99); // 176th buyer
  assert.equal(priceFor(stepFor(10_000)), 9.99);
});

test('PRO-6 spots left count down within a step', () => {
  assert.deepEqual(ladderView(0, 0), { step: 0, priceUsd: 2.99, nextPriceUsd: 3.99, spotsLeft: 25, stepSize: 25 });
  assert.equal(ladderView(18, 0).spotsLeft, 7);
  assert.equal(ladderView(26, 1).spotsLeft, 24);
});

test('PRO-6 spots left is 0 while a raise is pending and at the regular price', () => {
  assert.equal(ladderView(25, 0).spotsLeft, 0);
  const regular = ladderView(200, 7);
  assert.equal(regular.spotsLeft, 0);
  assert.equal(regular.nextPriceUsd, regular.priceUsd);
});

test('D1 a raise is due exactly when a step fills, never past the regular price', () => {
  assert.equal(needsRaise(24, 0), false);
  assert.equal(needsRaise(25, 0), true);
  assert.equal(needsRaise(25, 1), false);
  assert.equal(needsRaise(175, 6), true);
  assert.equal(needsRaise(400, 7), false);
});
