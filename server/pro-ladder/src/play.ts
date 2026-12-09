// Google Play Developer API calls: verify a purchase, raise the price.
import { google } from 'googleapis';
import { priceFor } from './ladder';

export const PACKAGE = process.env.PACKAGE_NAME ?? 'com.aimteralabs.reminderapp'; // Play application ID (product-decisions.md)
export const PRODUCT = 'pro_lifetime';

const auth = new google.auth.GoogleAuth({ scopes: ['https://www.googleapis.com/auth/androidpublisher'] });
const publisher = google.androidpublisher({ version: 'v3', auth });

export interface VerifiedPurchase {
  counts: boolean;
  reason: string;
}

/** Counts only a real, completed `pro_lifetime` purchase; test/license-tester purchases never count (PRO-10). */
export async function verify(productId: string, token: string): Promise<VerifiedPurchase> {
  if (productId !== PRODUCT) return { counts: false, reason: `product ${productId}` };
  const { data } = await publisher.purchases.products.get({ packageName: PACKAGE, productId, token });
  if (data.purchaseState !== 0) return { counts: false, reason: `state ${data.purchaseState}` };
  // purchaseType: 0 = test (license tester), 1 = promo, 2 = rewarded; absent = a normal purchase.
  if (data.purchaseType === 0) return { counts: false, reason: 'test purchase' };
  return { counts: true, reason: 'purchased' };
}

/**
 * Raises `pro_lifetime` to the price of [step] in every region: Play converts the USD price into
 * local prices (monetization.convertRegionPrices), then the one-time product's purchase option is
 * updated. VERIFY against a throwaway product before launch (see README).
 */
export async function raiseTo(step: number): Promise<void> {
  const usd = priceFor(step);
  const units = Math.floor(usd);
  const nanos = Math.round((usd - units) * 1e9);
  const converted = await publisher.monetization.convertRegionPrices({
    packageName: PACKAGE,
    requestBody: { price: { currencyCode: 'USD', units: String(units), nanos } },
  });
  const regional = converted.data.convertedRegionPrices ?? {};
  const other = converted.data.convertedOtherRegionsPrice;

  const { data: product } = await publisher.monetization.onetimeproducts.get({ packageName: PACKAGE, productId: PRODUCT });
  for (const option of product.purchaseOptions ?? []) {
    if (option.newRegionsConfig && other) {
      option.newRegionsConfig.usdPrice = other.usdPrice ?? option.newRegionsConfig.usdPrice;
      option.newRegionsConfig.eurPrice = other.eurPrice ?? option.newRegionsConfig.eurPrice;
    }
    for (const cfg of option.regionalPricingAndAvailabilityConfigs ?? []) {
      const p = cfg.regionCode ? regional[cfg.regionCode]?.price : undefined;
      if (p) cfg.price = p;
    }
  }
  await publisher.monetization.onetimeproducts.patch({
    packageName: PACKAGE,
    productId: PRODUCT,
    updateMask: 'purchaseOptions',
    'regionsVersion.version': '2022/02',
    requestBody: product,
  });
}
