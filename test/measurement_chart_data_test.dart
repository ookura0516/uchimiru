import 'package:flutter_test/flutter_test.dart';
import 'package:ookura_foundation/ookura_foundation.dart';
import 'package:uchimiru/data/measurement_chart_data.dart';
import 'package:uchimiru/models/measurement.dart';

Measurement _m(DateTime at, double value) => Measurement(
      id: at.toIso8601String(),
      propertyId: 'p1',
      type: MeasurementType.noise,
      value: value,
      createdAt: at,
    );

void main() {
  final now = DateTime(2026, 7, 8);

  group('monthlyMeasurementBars', () {
    test('直近6か月・月別回数・古い→新しい', () {
      final data = [
        _m(DateTime(2026, 7, 1), 40),
        _m(DateTime(2026, 7, 5), 50),
        _m(DateTime(2026, 6, 2), 30),
        _m(DateTime(2026, 1, 9), 20), // 6か月外
      ];
      final bars = monthlyMeasurementBars(data, now, 6);
      expect(bars.length, 6);
      expect(bars.last.label, '7月');
      expect(bars.last.value, 2); // 7月は2回
      expect(bars[bars.length - 2].value, 1); // 6月は1回
      expect(bars.first.label, '2月'); // 6か月前は2月（1月は範囲外）
    });

    test('空リストは全ゼロ', () {
      final bars = monthlyMeasurementBars([], now, 6);
      expect(bars.length, 6);
      expect(bars.every((b) => b.value == 0), isTrue);
    });
  });

  group('monthlyAvgValue', () {
    test('記録のある月は平均・無い月は NaN', () {
      final data = [
        _m(DateTime(2026, 7, 1), 40),
        _m(DateTime(2026, 7, 5), 20), // 7月平均=30
      ];
      final pts = monthlyAvgValue(data, now, 3);
      expect(pts.length, 3);
      expect(pts.last.y, closeTo(30.0, 1e-9)); // 7月
      expect(pts.first.y.isNaN, isTrue); // 5月は記録なし
      expect(pts.map((p) => p.x), [0, 1, 2]);
    });
  });

  group('measurementDayIntensity', () {
    test('同じ日は回数が積算される', () {
      final data = [
        _m(DateTime(2026, 7, 8, 9), 40),
        _m(DateTime(2026, 7, 8, 20), 50), // 同日2回目
        _m(DateTime(2026, 7, 7, 12), 30),
      ];
      final map = measurementDayIntensity(data);
      expect(map[const LocalDay(2026, 7, 8)], 2);
      expect(map[const LocalDay(2026, 7, 7)], 1);
      expect(map.length, 2);
    });

    test('空リストは空マップ', () => expect(measurementDayIntensity([]), isEmpty));
  });
}
