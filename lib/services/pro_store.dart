/// Pro Lifetime through Google Play (PRO-1–PRO-7, FL-20): prices, buying, pending payments,
/// restore, and the ownership check at every start. Ownership comes only from Play (PRO-2); the
/// ladder server only supplies the "spots left" line (PRO-6, architecture.md §10).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../app/providers.dart';
import '../data/prefs_repository.dart';

abstract final class ProProducts {
  static const pro = 'pro_lifetime';

  /// Never sold: its Play price is the crossed-out regular price in the buyer's currency (PRO-5).
  static const regular = 'pro_lifetime_regular';
}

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
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final _events = StreamController<ProEvent>.broadcast();
  bool _userRestore = false;
  bool _sawPro = false;
  Map<String, ProductDetails> _products = const {};

  Stream<ProEvent> get events => _events.stream;

  /// Tests replace the store.
  @visibleForTesting
  static InAppPurchase Function() iap = () => InAppPurchase.instance;

  @override
  ProStoreState build() {
    ref.onDispose(() {
      _sub?.cancel();
      _events.close();
    });
    return const ProStoreState();
  }

  PrefsRepository get _prefs => ref.read(servicesProvider).prefs;

  /// App start (PRO-2): listen to Play, then ask it what the user owns. If Play answers without a
  /// `pro_lifetime` purchase the local flag is cleared (PRO-7); if it can't be reached the flag stays.
  Future<void> start() async {
    try {
      final store = iap();
      _sub ??= store.purchaseStream.listen(_onPurchases, onError: (_) {});
      if (!await store.isAvailable()) return;
      _sawPro = false;
      await store.restorePurchases();
      // Restored purchases arrive on the stream right after the call completes.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!_sawPro && _prefs.flag(PrefKeys.proOwned)) await _prefs.set(PrefKeys.proOwned, false); // PRO-7
    } catch (_) {
      // Offline or no Play services: keep the flag as it is (PRO-2).
    }
  }

  /// Loads both prices for the Pro screen (PRO-5).
  Future<void> loadPrices() async {
    try {
      final store = iap();
      _sub ??= store.purchaseStream.listen(_onPurchases, onError: (_) {});
      if (!await store.isAvailable()) return;
      final r = await store.queryProductDetails({ProProducts.pro, ProProducts.regular});
      _products = {for (final p in r.productDetails) p.id: p};
      state = state.copyWith(
        price: _products[ProProducts.pro]?.price,
        regularPrice: _products[ProProducts.regular]?.price,
      );
    } catch (_) {
      // No prices: the button reads just "Get Pro" (PRO-5).
    }
  }

  Future<void> buy() async {
    if (state.busy || state.pending) return;
    try {
      final store = iap();
      if (!await store.isAvailable()) return _events.add(ProEvent.unavailable);
      if (_products[ProProducts.pro] == null) await loadPrices();
      final product = _products[ProProducts.pro];
      if (product == null) return _events.add(ProEvent.errorPlay);
      state = state.copyWith(busy: true);
      await store.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));
    } catch (_) {
      state = state.copyWith(busy: false);
      _events.add(ProEvent.errorPlay);
    }
  }

  /// PRO-4: ask Play again.
  Future<void> restore() async {
    if (state.busy) return;
    try {
      final store = iap();
      if (!await store.isAvailable()) return _events.add(ProEvent.unavailable);
      state = state.copyWith(busy: true);
      _userRestore = true;
      _sawPro = false;
      await store.restorePurchases();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!_sawPro) _events.add(ProEvent.restoreNone);
    } catch (_) {
      _events.add(ProEvent.errorPlay);
    } finally {
      _userRestore = false;
      state = state.copyWith(busy: false);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != ProProducts.pro) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          _sawPro = true;
          state = state.copyWith(pending: true, busy: false); // PRO-3
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          _sawPro = true;
          final fresh = !_prefs.flag(PrefKeys.proOwned);
          await _grant(p);
          state = state.copyWith(pending: false, busy: false);
          if (p.status == PurchaseStatus.purchased || _userRestore || fresh) {
            _events.add(ProEvent.purchased);
          }
        case PurchaseStatus.error:
          state = state.copyWith(busy: false);
          _events.add(ProEvent.errorPlay);
        case PurchaseStatus.canceled:
          state = state.copyWith(busy: false); // FL-20 step 6: nothing changes
      }
      if (p.pendingCompletePurchase) {
        try {
          await iap().completePurchase(p); // acknowledge (PRO-2)
        } catch (_) {}
      }
    }
  }

  /// PRO-2 / PRO-8: the local flag and the purchase month.
  Future<void> _grant(PurchaseDetails p) async {
    await _prefs.set(PrefKeys.proOwned, true);
    if (_prefs.string(PrefKeys.proSince) == null) {
      final ms = int.tryParse(p.transactionDate ?? '');
      final d = ms == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(ms);
      await _prefs.set(PrefKeys.proSince, '${d.year}-${d.month.toString().padLeft(2, '0')}');
    }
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
