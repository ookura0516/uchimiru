// 振り返りグラフ用のデータ整形（純粋関数・テスト対象）。
// ②ookura_charts の値オブジェクトへ Measurement を写す。DB問い合わせはしない。
import 'package:ookura_charts/ookura_charts.dart';
import 'package:ookura_foundation/ookura_foundation.dart';

import '../models/measurement.dart';

/// 直近 [months] か月の月別計測回数（古い→新しい）。BarChart 用。
List<BarDatum> monthlyMeasurementBars(
    List<Measurement> measurements, DateTime now, int months) {
  final bars = <BarDatum>[];
  for (var i = months - 1; i >= 0; i--) {
    final m = DateTime(now.year, now.month - i, 1);
    final count = measurements
        .where((x) =>
            x.createdAt.year == m.year && x.createdAt.month == m.month)
        .length;
    bars.add(BarDatum(label: '${m.month}月', value: count.toDouble()));
  }
  return bars;
}

/// 直近 [months] か月の月平均計測値。記録のない月は NaN（LineChart で線をとぎれさせる）。
List<DataPoint> monthlyAvgValue(
    List<Measurement> measurements, DateTime now, int months) {
  final pts = <DataPoint>[];
  for (var i = months - 1; i >= 0; i--) {
    final m = DateTime(now.year, now.month - i, 1);
    final xs = measurements.where(
        (x) => x.createdAt.year == m.year && x.createdAt.month == m.month);
    final x = (months - 1 - i).toDouble();
    if (xs.isEmpty) {
      pts.add(DataPoint(x, double.nan));
    } else {
      final avg =
          xs.map((e) => e.value).reduce((a, b) => a + b) / xs.length;
      pts.add(DataPoint(x, avg));
    }
  }
  return pts;
}

/// 計測日 → その日の回数（Heatmap の草。強度は 4 でクランプされる）。
Map<LocalDay, int> measurementDayIntensity(List<Measurement> measurements) {
  final map = <LocalDay, int>{};
  for (final x in measurements) {
    final d = LocalDay(x.createdAt.year, x.createdAt.month, x.createdAt.day);
    map[d] = (map[d] ?? 0) + 1;
  }
  return map;
}
