// 称号（④）と実データの配線 — 物件追加・チェック更新時に emit / emitDaily /
// setCoverage を呼び、その場で新規解除された Badge を差分検出して返す。
//
// BadgeModule は boot.dart で onUnlock 無しに登録済みのため、コールバックに頼らず
// 解除済み ID の前後差分で新規解除を拾う（表示・シェア導線はアプリ側で出す）。
import 'package:ookura_badges/ookura_badges.dart';

import 'badge_defs.dart';

/// 起動後に一度だけ呼ぶ。同梱称号を BadgeModule へ登録する。
void registerUchimiruBadges() {
  BadgeModule.instance.mergeDefinitions(uchimiruBadges);
}

/// 物件（内見記録）が1件追加されたときに呼ぶ。累計/連続/網羅を供給し、
/// この操作で新規解除された称号を返す（無ければ空）。
List<Badge> onPropertyAdded({
  required int propertyCount,
  required int bestChecklistPercent,
}) {
  final module = BadgeModule.instance;
  final before = module.unlocked().map((b) => b.id).toSet();

  // 累計記録数（+1）と、内見した「日」（連続記録の材料）。
  module.emit(kEventRecord);
  module.emitDaily(kEventVisitDay);
  // 網羅系（絶対値・冪等）。
  _syncCoverage(module,
      propertyCount: propertyCount,
      bestChecklistPercent: bestChecklistPercent);

  return _newlyUnlocked(module, before);
}

/// チェック更新・物件削除など件数系を動かさない変更で、網羅率を再同期する。
/// 網羅系で新規解除された称号を返す。
List<Badge> onRecordsChanged({
  required int propertyCount,
  required int bestChecklistPercent,
}) {
  final module = BadgeModule.instance;
  final before = module.unlocked().map((b) => b.id).toSet();
  _syncCoverage(module,
      propertyCount: propertyCount,
      bestChecklistPercent: bestChecklistPercent);
  return _newlyUnlocked(module, before);
}

List<Badge> _newlyUnlocked(BadgeModule module, Set<String> before) => module
    .unlocked()
    .where((b) => !before.contains(b.id))
    .toList(growable: false);

/// チェックリスト最高達成率・比較できる物件数を実データから供給。
void _syncCoverage(
  BadgeModule module, {
  required int propertyCount,
  required int bestChecklistPercent,
}) {
  module.setCoverage(kCoverageChecklist, done: bestChecklistPercent, total: 100);
  module.setCoverage(kCoveragePropertyCount, done: propertyCount, total: 5);
}
