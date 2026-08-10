// 称号（④）の定義 — うちみるの実イベントに接続した BadgeCondition 群。
//
// イベント/キーの供給元は badge_sync.dart（物件追加・チェック更新時に emit /
// emitDaily / setCoverage を呼ぶ）。ここは純粋な定義のみ（Dart 定数）。
import 'package:ookura_badges/ookura_badges.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

/// 累計の内見記録数イベント（物件を追加するたびに +1）。
const String kEventRecord = 'record';

/// 内見した「日」イベント（連続記録＝streak の材料。日境界4時）。
const String kEventVisitDay = 'visit_day';

/// いずれかの物件で到達したチェックリスト最高達成率（0..1・%×100→total100）。
const String kCoverageChecklist = 'checklist';

/// 比較できる物件数（done=保存済み物件数 / total=5）の網羅キー。
const String kCoveragePropertyCount = 'property_count';

/// うちみるの同梱称号（9個）。BadgeModule へ mergeDefinitions で登録する。
const List<Badge> uchimiruBadges = [
  // --- 累計の内見記録数（emit 'record' の count） ---
  Badge(
    id: 'first_visit',
    tier: 1,
    name: LocaleText({'ja': 'はじめの内見', 'en': 'First Viewing'}),
    cond: BadgeCondition(type: 'count', event: kEventRecord, gte: 1),
  ),
  Badge(
    id: 'visit_5',
    tier: 1,
    name: LocaleText({'ja': '内見5件', 'en': '5 Viewings'}),
    cond: BadgeCondition(type: 'count', event: kEventRecord, gte: 5),
  ),
  Badge(
    id: 'visit_10',
    tier: 2,
    name: LocaleText({'ja': '内見の達人', 'en': '10 Viewings'}),
    cond: BadgeCondition(type: 'count', event: kEventRecord, gte: 10),
  ),
  Badge(
    id: 'visit_20',
    tier: 3,
    name: LocaleText({'ja': '部屋探しの主', 'en': '20 Viewings'}),
    cond: BadgeCondition(type: 'count', event: kEventRecord, gte: 20),
  ),
  // --- 連続内見日数（emitDaily → streak） ---
  Badge(
    id: 'streak_3',
    tier: 1,
    name: LocaleText({'ja': '三日連続で内見', 'en': '3-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventVisitDay, gte: 3),
  ),
  Badge(
    id: 'streak_7',
    tier: 2,
    name: LocaleText({'ja': '一週間の物件めぐり', 'en': '7-Day Streak'}),
    cond: BadgeCondition(type: 'streak', event: kEventVisitDay, gte: 7),
  ),
  // --- チェックリストの網羅（setCoverage の達成率） ---
  Badge(
    id: 'checklist_half',
    tier: 1,
    name: LocaleText({'ja': 'チェック半分', 'en': 'Half Checked'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageChecklist, gte: 0.5),
  ),
  Badge(
    id: 'checklist_full',
    tier: 2,
    name: LocaleText({'ja': '完全チェック', 'en': 'Fully Checked'}),
    cond: BadgeCondition(type: 'coverage', key: kCoverageChecklist, gte: 1.0),
  ),
  // --- 比較できる物件数（setCoverage の網羅率） ---
  Badge(
    id: 'compare_3',
    tier: 2,
    name: LocaleText({'ja': '3件を比較', 'en': 'Compare 3'}),
    cond:
        BadgeCondition(type: 'coverage', key: kCoveragePropertyCount, gte: 0.6),
  ),
  Badge(
    id: 'compare_5',
    tier: 3,
    name: LocaleText({'ja': '5件を見くらべる', 'en': 'Compare 5'}),
    cond:
        BadgeCondition(type: 'coverage', key: kCoveragePropertyCount, gte: 1.0),
  ),
];

/// ロケール解決した称号名（既定は日本語）。
String badgeName(Badge b, [String locale = 'ja']) =>
    b.name.pick(locale) ?? b.id;
