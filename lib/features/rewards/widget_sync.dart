// ホームWidget（⑨）— 記録更新後に「内見した物件数・チェック最高達成率」を
// WidgetSnapshot として App Group 経由で WidgetKit へ渡す。
//
// iOS WidgetKit 側の雛形は `okr widget scaffold` で別途生成する。ここは Dart 側の
// publish 配線と snapshot 構築のみ。
import 'package:ookura_widget/ookura_widget.dart';

import '../../models/property.dart';

const _publisher = WidgetPublisher(appGroupId: 'group.ookura.uchimiru');

/// 物件・チェックの追加/更新/削除後に呼ぶ。失敗は publisher 側で握られる。
Future<void> publishUchimiruWidget({
  required List<Property> properties,
  required int bestChecklistPercent,
}) async {
  final now = DateTime.now();
  final count = properties.length;

  final snapshot = WidgetSnapshot(
    headline: '内見した物件',
    value: '$count',
    unit: '件',
    subtitle: count == 0
        ? '物件を追加して内見を記録'
        : 'チェック最高 $bestChecklistPercent%',
    progress: (bestChecklistPercent / 100).clamp(0.0, 1.0),
    deeplink: 'ookura-uchimiru://home',
    updatedAt: now.toIso8601String(),
  );
  await _publisher.publish(snapshot);
}
