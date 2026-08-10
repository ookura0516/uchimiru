// Pure-logic unit test for the Wrapped (⑥) data collector.
import 'package:flutter_test/flutter_test.dart';
import 'package:uchimiru/features/rewards/wrapped_provider.dart';
import 'package:uchimiru/models/property.dart';

Property _prop(String name, DateTime createdAt, {int rating = 0}) => Property(
      id: name,
      name: name,
      rating: rating,
      createdAt: createdAt,
    );

void main() {
  group('UchimiruWrappedProvider.collect', () {
    test('returns null for a year with no properties', () {
      final provider = UchimiruWrappedProvider(properties: [
        _prop('A', DateTime(2025, 3, 1)),
      ]);
      expect(provider.collect(2026), isNull);
    });

    test('aggregates count, top5, grass and busiest month', () {
      final provider = UchimiruWrappedProvider(properties: [
        _prop('A', DateTime(2026, 2, 5), rating: 3),
        _prop('B', DateTime(2026, 2, 20), rating: 5),
        _prop('C', DateTime(2026, 7, 1), rating: 1),
        _prop('old', DateTime(2025, 12, 1), rating: 4), // 別年は除外
      ]);

      final data = provider.collect(2026)!;
      expect(data.year, 2026);
      expect(data.totalCount, 3); // 2026 の物件のみ
      expect(data.headline.value, 3);
      // 評価の高い順にトップ5（B=5 → A=3 → C=1）。
      expect(data.top5.first.label, 'B');
      expect(data.top5.first.value, 5);
      // 草は日付ユニーク（3日）。
      expect(data.grass.length, 3);
      // いちばん内見したのは2月（2件）。平均★は (3+5+1)/3=3.0。
      expect(data.fact.contains('2月'), isTrue);
      expect(data.fact.contains('3.0'), isTrue);
    });
  });
}
