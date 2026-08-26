import 'dart:async';

import 'package:ookura_notify/ookura_notify.dart';
import 'dart:io';
import 'ookura/boot.dart';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'features/rewards/badge_sync.dart';
import 'monetize/ad_service.dart';
import 'monetize/iap_service.dart';
import 'providers/uchimiru_provider.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';

/// ストア用スクリーンショット・動作確認モード。
/// `--dart-define=SCREENSHOT_MODE=true` で ATT/広告などのダイアログをスキップ。
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await bootOokura();
  // ④称号: 同梱の称号定義を BadgeModule へ登録する。
  registerUchimiruBadges();
  try { await OokuraCore.instance.init(appId: 'uchimiru'); } catch (_) {}
  await initializeDateFormatting('ja_JP', null);

  // iOS の ATT は広告初期化より先に要求する。
  if (Platform.isIOS && !kScreenshotMode) {
    final status = await AppTrackingTransparency.trackingAuthorizationStatus;
    if (status == TrackingStatus.notDetermined) {
      await Future.delayed(const Duration(milliseconds: 200));
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  await IapService.instance.initialize();
  if (!kScreenshotMode) {
    await AdService.instance.initialize();
  }

  // 通知の予約。許可が無い端末では sync が落とすので副作用は無い。
  // 起動を止めないよう await しない。
  unawaited(syncNotifyOnLaunch());

  runApp(const UchimiruApp());
}

class UchimiruApp extends StatelessWidget {
  const UchimiruApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UchimiruProvider()..load(),
      child: MaterialApp(
        title: 'うちみる',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ja'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ja'), Locale('en')],
        // ⑧アプリロック: ルート最上位を AppLockGate でラップ。
        builder: (context, child) {
          // 通知は許可が無いと1通も出ない。起動直後ではなく3回目以降に、
          // 何が届くかを見せてから OS ダイアログを出す（1度しか出せない）。
          // ロック中は PIN 画面に重なるので canShowNow で止める。
          final content = NotifyPrimingGate(
            reason: 'まいにち決まった時刻に、その日の分を1通だけお知らせします。',
            canShowNow: () {
              final lock = AppLockModule.instance?.controller;
              return !(lock != null && lock.isLocked);
            },
            child: child ?? const SizedBox.shrink(),
          );
          final controller = AppLockModule.instance?.controller;
          if (controller == null) return content;
          return AppLockGate(controller: controller, child: content);
        },
        home: const HomeScreen(),
      ),
    );
  }
}
