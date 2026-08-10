// 年間まとめ Wrapped（⑥）のデータ供給 — ローカルの Property から WrappedData を
// 組み立てる純ロジック（DB・ネットワーク非依存・テスト対象）。
import 'package:ookura_foundation/ookura_foundation.dart';
import 'package:ookura_wrapped/ookura_wrapped.dart';

import '../../models/property.dart';

class UchimiruWrappedProvider extends WrappedProvider {
  UchimiruWrappedProvider({required this.properties});

  final List<Property> properties;

  @override
  WrappedData? collect(int year) {
    final yearProps = properties
        .where((p) => p.createdAt.year == year)
        .toList(growable: false);
    if (yearProps.isEmpty) return null;

    // 評価の高い物件トップ5（同点は追加順）。
    final ranked = [...yearProps]
      ..sort((a, b) => b.rating.compareTo(a.rating));
    final top5 = ranked
        .take(5)
        .map((p) => WrappedStat(p.name.isEmpty ? '物件' : p.name, p.rating))
        .toList(growable: false);

    // 活動日（草）。
    final grass = yearProps
        .map((p) =>
            LocalDay(p.createdAt.year, p.createdAt.month, p.createdAt.day))
        .toSet();

    // いちばん内見した月。
    final byMonth = <int, int>{};
    for (final p in yearProps) {
      byMonth[p.createdAt.month] = (byMonth[p.createdAt.month] ?? 0) + 1;
    }
    final busiestMonth =
        byMonth.entries.reduce((a, b) => b.value > a.value ? b : a).key;

    // 平均★（未評価は除外）。
    final rated =
        yearProps.where((p) => p.rating > 0).toList(growable: false);
    final avg = rated.isEmpty
        ? 0.0
        : rated.map((p) => p.rating).reduce((a, b) => a + b) / rated.length;

    return WrappedData(
      year: year,
      headline: WrappedStat('内見した物件', yearProps.length),
      top5: top5,
      grass: grass,
      fact: avg > 0
          ? 'いちばん内見したのは$busiestMonth月。平均★${avg.toStringAsFixed(1)}でじっくり選んだ1年。'
          : 'いちばん内見したのは$busiestMonth月。気になる部屋をコツコツ記録した1年。',
      totalCount: yearProps.length,
    );
  }
}
