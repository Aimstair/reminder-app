/// Pro Lifetime through Google Play, via RevenueCat (PRO-1–PRO-7, FL-20): prices, buying, pending
/// payments, restore, and the ownership check at every start. Ownership comes only from the Play
/// purchase (PRO-2), as RevenueCat's `pro` entitlement; the ladder server only supplies the
/// "spots left" line (PRO-6, architecture.md §10).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../app/providers.dart';
import '../data/prefs_repository.dart';

abstract final class ProProducts {
  static const pro = 'pro_lifetime';

  /// Never sold: its Play price is the crossed-out regular price in the buyer's currency (PRO-5).
  static const regular = 'pro_lifetime_regular';

  /// The RevenueCat entitlement `pro_lifetime` grants (PRO-2).
  static const entitlement = 'pro';
}

/// RevenueCat public SDK key: `--dart-define=REVENUECAT_KEY=goog_…` (config/release.json).
const revenueCatKey = String.fromEnvironment('REVENUECAT_KEY');

/// What the Pro screen shows.
@immutable
class ProStoreState {
  const ProStoreState({this.price, this.regularPrice, this.pending = false, this.busy = false});

  /// Play's formatted prices, or null when they couldn't load.
  final String? price, regularPrice;

  /// PRO-3: a payment is waiting (e.g. cash at a store).
  final bool pending;

  /// A purchase or restore is in progress.
  final bool busy;

  /// PRO-5: cross out only a real, different regular price.
  String? get crossedOut => regularPrice != null && regularPrice != price ? regularPrice : null;

  ProStoreState copyWith({String? price, String? regularPrice, bool? pending, bool? busy}) => ProStoreState(
    price: price ?? this.price,
    regularPrice: regularPrice ?? this.regularPrice,
    pending: pending ?? this.pending,
    busy: busy ?? this.busy,
  );
}

/// One-shot results the screens react to.
enum ProEvent { purchased, restoreNone, errorPlay, unavailable }

class ProStore extends Notifier<ProStoreState> {
  final _events = StreamController<ProEvent>.broadcast();
  Map<String, StoreProduct> _products = const {};
  bool _configured = false;

  Stream<ProEvent> get events => _events.stream;

  @override
  ProStoreState build() {
    ref.onDispose(_events.close);
    return const ProStoreState();
  }

  PrefsRepository get _prefs => ref.read(servicesProvider).prefs;

  /// Configures RevenueCat once (anonymous app user ID). False without a key (tests, dev builds).
  Future<bool> _ready() async {
    if (_configured) return true;
    if (revenueCatKey.isEmpty) return false;
    try {
      await Purchases.configure(PurchasesConfiguration(revenueCatKey));
      Purchases.addCustomerInfoUpdateListener(_apply); // e.g. a pending payment completing (PRO-3)
      _configured = true;
    } catch (_) {}
    return _configured;
  }

  /// App start (PRO-2): ask RevenueCat what the user owns. No active `pro` entitlement → the local
  /// flag is cleared (PRO-7); if it can't be reached the flag stays.
  Future<void> start() async {
    if (!await _ready()) return;
    try {
      await _apply(await Purchases.getCustomerInfo());
    } catch (_) {
      // Offline with no saved answer, or no Play services: keep the flag as it is (PRO-2).
    }
  }

  /// Loads both prices for the Pro screen (PRO-5).
  Future<void> loadPrices() async {
    if (!await _ready()) return;
    try {
      final list = await Purchases.getProducts([
        ProProducts.pro,
        ProProducts.regular,
      ], productCategory: ProductCategory.nonSubscription);
      _products = {for (final p in list) p.identifier: p};
      state = state.copyWith(
        price: _products[ProProducts.pro]?.priceString,
        regularPrice: _products[ProProducts.regular]?.priceString,
      );
    } catch (_) {
      // No prices: the button reads just "Get Pro" (PRO-5).
    }
  }

  Future<void> buy() async {
    if (state.busy || state.pending) return;
    if (!await _ready()) return _events.add(ProEvent.unavailable);
    if (_products[ProProducts.pro] == null) await loadPrices();
    final product = _products[ProProducts.pro];
    if (product == null) return _events.add(ProEvent.errorPlay);
    state = state.copyWith(busy: true);
    try {
      final r = await Purchases.purchase(PurchaseParams.storeProduct(product));
      if (await _apply(r.customerInfo)) _events.add(ProEvent.purchased);
    } on PlatformException catch (e) {
      switch (PurchasesErrorHelper.getErrorCode(e)) {
        case PurchasesErrorCode.purchaseCancelledError:
          break; // FL-20 step 6: nothing changes
        case PurchasesErrorCode.paymentPendingError:
          state = state.copyWith(pending: true); // PRO-3
        case PurchasesErrorCode.purchaseNotAllowedError || PurchasesErrorCode.storeProblemError:
          _events.add(ProEvent.unavailable);
        default:
          _events.add(ProEvent.errorPlay);
      }
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// PRO-4: ask Play again.
  Future<void> restore() async {
    if (state.busy) return;
    if (!await _ready()) return _events.add(ProEvent.unavailable);
    state = state.copyWith(busy: true);
    try {
      final owned = await _apply(await Purchases.restorePurchases());
      _events.add(owned ? ProEvent.purchased : ProEvent.restoreNone);
    } catch (_) {
      _events.add(ProEvent.errorPlay);
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  /// PRO-2 / PRO-7 / PRO-8: mirror the `pro` entitlement into the local flag and purchase month.
  /// Returns whether Pro is owned.
  Future<bool> _apply(CustomerInfo info) async {
    final e = info.entitlements.active[ProProducts.entitlement];
    if (e == null) {
      if (_prefs.flag(PrefKeys.proOwned)) await _prefs.set(PrefKeys.proOwned, false); // PRO-7
      return false;
    }
    if (state.pending) state = state.copyWith(pending: false); // PRO-3 completed
    await _prefs.set(PrefKeys.proOwned, true);
    if (_prefs.string(PrefKeys.proSince) == null) {
      final d = DateTime.tryParse(e.originalPurchaseDate)?.toLocal() ?? DateTime.now();
      await _prefs.set(PrefKeys.proSince, '${d.year}-${d.month.toString().padLeft(2, '0')}');
    }
    return true;
  }
}

final proStoreProvider = NotifierProvider<ProStore, ProStoreState>(ProStore.new);

/// The early-bird ladder (architecture.md §10), from `GET {PRO_LADDER_URL}`.
@immutable
class Ladder {
  const Ladder({required this.spotsLeft, required this.stepSize, required this.atRegular});
  final int spotsLeft, stepSize;
  final bool atRegular;

  /// PRO-6: show the line only for a real, open step below the regular price.
  bool get showSpots => spotsLeft > 0 && !atRegular;

  static Ladder? parse(Object? json) {
    if (json is! Map) return null;
    final spots = json['spotsLeft'], size = json['stepSize'], price = json['priceUsd'], next = json['nextPriceUsd'];
    if (spots is! int || size is! int || size <= 0) return null;
    return Ladder(spotsLeft: spots.clamp(0, size), stepSize: size, atRegular: next == null || next == price);
  }
}

/// Built in for beta/store builds: `--dart-define=PRO_LADDER_URL=https://…/pro/ladder`.
const proLadderUrl = String.fromEnvironment('PRO_LADDER_URL');

/// PRO-6: fetched each time the Pro screen opens; 3 s timeout; null on any failure. Never cached.
final ladderProvider = FutureProvider.autoDispose<Ladder?>((ref) async {
  if (proLadderUrl.isEmpty) return null;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final req = await client.getUrl(Uri.parse(proLadderUrl)).timeout(const Duration(seconds: 3));
    final res = await req.close().timeout(const Duration(seconds: 3));
    if (res.statusCode != 200) return null;
    final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 3));
    return Ladder.parse(jsonDecode(body));
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
});
