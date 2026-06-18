import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 課金（Pro/広告非表示）の状態を管理する自己完結シングルトン。
///
/// 状態管理ライブラリに依存しないため、どのアプリにもそのままコピーできる。
/// Pro 状態は [isPro]（[ValueListenable]）で購読し、UI を再描画する。
class IapService {
  IapService._();
  static final IapService instance = IapService._();

  /// App Store / Play Console に登録する商品 ID（買い切り）。
  static const String proProductId = 'uchimiru_pro';
  static const String _prefKey = 'is_pro';

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  final ValueNotifier<bool> isPro = ValueNotifier<bool>(false);
  ProductDetails? _product;
  ProductDetails? get product => _product;

  bool _available = false;
  bool get available => _available;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    isPro.value = prefs.getBool(_prefKey) ?? false;

    _available = await _iap.isAvailable();
    if (!_available) return;

    _sub = _iap.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (_) {},
    );

    try {
      final resp = await _iap.queryProductDetails({proProductId});
      if (resp.productDetails.isNotEmpty) {
        _product = resp.productDetails.first;
      }
    } catch (_) {}
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.productID != proProductId) continue;
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        await _setPro(true);
      }
      if (p.pendingCompletePurchase) {
        await _iap.completePurchase(p);
      }
    }
  }

  Future<void> _setPro(bool value) async {
    isPro.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
  }

  /// Pro を購入。商品が取得できていれば購入フローを開始する。
  Future<bool> buyPro() async {
    if (!_available || _product == null) return false;
    final param = PurchaseParam(productDetails: _product!);
    return _iap.buyNonConsumable(purchaseParam: param);
  }

  /// 購入の復元。
  Future<void> restore() async {
    if (!_available) return;
    await _iap.restorePurchases();
  }

  void dispose() {
    _sub?.cancel();
  }
}
