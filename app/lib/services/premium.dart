import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../app/config.dart';
import 'storage.dart';

enum PremiumStoreState { loading, ready, unavailable }

/// Premium entitlement (non-consumable) backed by Google Play Billing /
/// StoreKit through the official in_app_purchase plugin. The entitlement is
/// cached locally so it works offline; "Restore purchases" re-syncs it.
class PremiumService extends ChangeNotifier {
  PremiumService(this._store, {InAppPurchase? iap}) : _iapOverride = iap;

  static const _key = 'premium.owned';
  final KeyValueStore _store;
  final InAppPurchase? _iapOverride;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool _owned = false;
  PremiumStoreState _state = PremiumStoreState.loading;
  ProductDetails? _product;
  String? _lastError;
  bool _pending = false;

  bool get isPremium => _owned;

  /// A purchase is waiting for payment (e.g. cash/bank methods on Play).
  /// Premium is granted when the store reports it as purchased.
  bool get isPending => _pending;
  PremiumStoreState get storeState => _state;
  ProductDetails? get product => _product;
  String? get lastError => _lastError;

  /// Reads the cached entitlement only (no plugin access). Used at startup
  /// and in tests.
  void loadCached() {
    _owned = _store.getString(_key) == 'true';
  }

  /// Connects to the store. Safe to call once after the first frame.
  Future<void> connect() async {
    loadCached();
    final iap = _iapOverride ?? InAppPurchase.instance;
    try {
      if (!await iap.isAvailable()) {
        _setState(PremiumStoreState.unavailable);
        return;
      }
      _sub ??= iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
        _lastError = '$e';
        notifyListeners();
      });
      final resp = await iap.queryProductDetails({AppConfig.premiumProductId});
      _product = resp.productDetails.isEmpty ? null : resp.productDetails.first;
      _setState(_product == null
          ? PremiumStoreState.unavailable
          : PremiumStoreState.ready);
      // On Google Play, re-sync owned purchases silently at startup so a
      // reinstall, a second device or a purchase that completed while the
      // app was closed unlocks Premium without user action. (Not on iOS:
      // there a restore may prompt for the Apple ID, so it stays manual.)
      if (!_owned && defaultTargetPlatform == TargetPlatform.android) {
        await iap.restorePurchases();
      }
    } on Object catch (e) {
      _lastError = '$e';
      _setState(PremiumStoreState.unavailable);
    }
  }

  Future<bool> buy() async {
    final p = _product;
    if (p == null) return false;
    final iap = _iapOverride ?? InAppPurchase.instance;
    _lastError = null;
    try {
      return await iap.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: p));
    } on Object catch (e) {
      // e.g. a purchase already pending or a StoreKit/Play Billing error.
      _lastError = '$e';
      notifyListeners();
      return false;
    }
  }

  Future<void> restore() async {
    final iap = _iapOverride ?? InAppPurchase.instance;
    _lastError = null;
    try {
      await iap.restorePurchases();
    } on Object catch (e) {
      _lastError = '$e';
      notifyListeners();
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    final iap = _iapOverride ?? InAppPurchase.instance;
    for (final p in purchases) {
      if (p.productID != AppConfig.premiumProductId) continue;
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          _pending = false;
          await _grant();
        case PurchaseStatus.error:
          _pending = false;
          _lastError = p.error?.message ?? 'error';
        case PurchaseStatus.canceled:
          _pending = false;
        case PurchaseStatus.pending:
          _pending = true;
      }
      if (p.pendingCompletePurchase) {
        await iap.completePurchase(p);
      }
    }
    notifyListeners();
  }

  Future<void> _grant() async {
    _owned = true;
    _lastError = null;
    await _store.setString(_key, 'true');
  }

  void _setState(PremiumStoreState s) {
    _state = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
