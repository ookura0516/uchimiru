import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_frequency_gate.dart';
import 'ad_unit_ids.dart';
import 'iap_service.dart';

/// AdMob の初期化とインタースティシャル広告を扱う自己完結シングルトン。
class AdService {
  final AdFrequencyGate _gate = AdFrequencyGate();

  AdService._();
  static final AdService instance = AdService._();

  bool _initialized = false;
  InterstitialAd? _interstitial;
  int _actionCount = 0;

  /// 何アクションごとにインタースティシャルを出すか。
  static const int _interstitialEvery = 4;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await MobileAds.instance.initialize();
    _loadInterstitial();
  }

  void _loadInterstitial() {
    InterstitialAd.load(
      adUnitId: AdUnitIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitial = ad;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitial = null;
              _loadInterstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, _) {
              ad.dispose();
              _interstitial = null;
              _loadInterstitial();
            },
          );
        },
        onAdFailedToLoad: (_) {
          _interstitial = null;
        },
      ),
    );
  }

  /// 区切りの良いアクションで呼ぶ。一定回数ごとにインタースティシャルを表示。
  /// Pro ユーザーでは呼ばないこと。
  Future<void> maybeShowInterstitial() async {
    if (kDebugMode) return;
    if (IapService.instance.isPro.value) return;
    _actionCount++;
    if (_actionCount % _interstitialEvery != 0) return;
    final ad = _interstitial;
    if (ad == null) return;
    // 頻度ゲート: 前回表示からの間隔・セッション上限・新規インストール猶予。
    if (!await _gate.canShow()) return;
    await ad.show();
    await _gate.recordShown();
  }
}
