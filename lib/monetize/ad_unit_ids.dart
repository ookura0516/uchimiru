import 'dart:io';

import 'package:flutter/foundation.dart';

/// AdMob 広告ユニット ID。
///
/// ⚠ 現在はすべて Google 公式テスト ID（`isPlaceholder == true`）。
/// 実アプリ＆広告ユニットを AdMob で作成したら、下記の本番 ID（_*Android/_*Ios と
/// appIdAndroid/appIdIos）を置き換え、`isPlaceholder` を false にして再ビルドする。
/// あわせて AndroidManifest / Info.plist の App ID も実 ID に置換すること。
class AdUnitIds {
  // ── 本番 ID（要置換）─────────────────────────────
  // Android は Play 未公開のため AdMob アプリ未作成。Play へ出すときに
  // Android 用アプリと広告ユニットを発行してここを差し替える。
  static const _bannerAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const _bannerIos = 'ca-app-pub-9199154622597369/8308464886';
  static const _interstitialAndroid = 'ca-app-pub-3940256099942544/1033173712';
  static const _interstitialIos = 'ca-app-pub-9199154622597369/1705301585';

  // ── Google 公式テスト ID ─────────────────────────
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testInterstitialIos = 'ca-app-pub-3940256099942544/4411468910';

  /// 本番 ID 未設定（テスト ID 使用中）かどうか。
  static const bool isPlaceholder = false;

  static String get banner {
    if (kDebugMode || isPlaceholder) {
      return Platform.isAndroid ? _testBanner : _testBannerIos;
    }
    return Platform.isAndroid ? _bannerAndroid : _bannerIos;
  }

  static String get interstitial {
    if (kDebugMode || isPlaceholder) {
      return Platform.isAndroid ? _testInterstitial : _testInterstitialIos;
    }
    return Platform.isAndroid ? _interstitialAndroid : _interstitialIos;
  }
}
