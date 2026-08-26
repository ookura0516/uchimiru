import 'package:shared_preferences/shared_preferences.dart';

/// インタースティシャル広告の表示頻度ゲート（R5便・2026-08-26）。
///
/// 全画面広告は「出せるときに出す」だけだと離脱とストア評価に直結する。
/// 判断材料を3つに絞り、AdService.show() の内側で必ず通す:
///
///   1. 前回表示から [minInterval] 未満なら出さない（**アプリ再起動をまたいで有効**）
///   2. 1セッション [sessionCap] 回まで
///   3. 新規インストール直後 [installGrace] は出さない
///
/// 3 は「初回評価の時点で SharedPreferences が空か」で新規インストールを判定する。
/// 既存ユーザーは他のキーを持っているので猶予の対象にならない（＝アップデートで
/// 広告が数日消える事故を起こさない）。判定できない場合は猶予なし＝表示する側に倒す。
class AdFrequencyGate {
  static const _kLastShownMs = 'ad_gate_last_shown_ms';
  static const _kFirstSeenMs = 'ad_gate_first_seen_ms';
  static const _kFreshInstall = 'ad_gate_fresh_install';

  final Duration minInterval;
  final int sessionCap;
  final Duration installGrace;

  AdFrequencyGate({
    this.minInterval = const Duration(seconds: 180),
    this.sessionCap = 3,
    this.installGrace = const Duration(days: 3),
  });

  int _shownThisSession = 0;

  /// テストと「設定で広告を減らす」導線のために公開しておく。
  int get shownThisSession => _shownThisSession;

  Future<bool> canShow() async {
    if (_shownThisSession >= sessionCap) return false;

    final prefs = await SharedPreferences.getInstance();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    // 初回評価時に「新規インストールか」を確定させる。
    // 自分のキーを書く前に判定すること（順序が意味を持つ）。
    if (!prefs.containsKey(_kFirstSeenMs)) {
      final fresh = prefs.getKeys().isEmpty;
      await prefs.setInt(_kFirstSeenMs, nowMs);
      await prefs.setBool(_kFreshInstall, fresh);
    }

    if (prefs.getBool(_kFreshInstall) ?? false) {
      final firstSeenMs = prefs.getInt(_kFirstSeenMs) ?? nowMs;
      if (nowMs - firstSeenMs < installGrace.inMilliseconds) return false;
    }

    final lastMs = prefs.getInt(_kLastShownMs);
    if (lastMs != null) {
      final elapsed = nowMs - lastMs;
      // 端末時計を戻されると elapsed が負になり、放置すると永久に出せなくなる。
      // 記録を now に付け替えて、ここから minInterval で復帰させる。
      if (elapsed < 0) {
        await prefs.setInt(_kLastShownMs, nowMs);
        return false;
      }
      if (elapsed < minInterval.inMilliseconds) return false;
    }
    return true;
  }

  Future<void> recordShown() async {
    _shownThisSession++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastShownMs, DateTime.now().millisecondsSinceEpoch);
  }
}
