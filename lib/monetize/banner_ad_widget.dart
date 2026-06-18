import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_unit_ids.dart';
import 'iap_service.dart';

/// 画面下部に置くバナー広告。Pro ユーザーには何も表示しない。
/// 状態管理に依存せず、[IapService.instance.isPro] を購読して自動で消える。
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final size = await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
      MediaQuery.of(context).size.width.truncate(),
    );
    final ad = BannerAd(
      adUnitId: AdUnitIds.banner,
      size: size ?? AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    await ad.load();
    if (!mounted) {
      ad.dispose();
      return;
    }
    _ad = ad;
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: IapService.instance.isPro,
      builder: (context, isPro, _) {
        if (isPro || !_loaded || _ad == null) {
          return const SizedBox.shrink();
        }
        return SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            height: _ad!.size.height.toDouble(),
            child: Center(
              child: SizedBox(
                width: _ad!.size.width.toDouble(),
                height: _ad!.size.height.toDouble(),
                child: AdWidget(ad: _ad!),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Android/iOS 以外（テスト等）でバナーを無効化したい場合のヘルパ。
bool get adsSupported => Platform.isAndroid || Platform.isIOS;
