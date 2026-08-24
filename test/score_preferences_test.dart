import 'package:flutter_test/flutter_test.dart';
import 'package:uchimiru/models/score_preferences.dart';

void main() {
  group('ScorePreferences judgments', () {
    const prefs = ScorePreferences(
      budgetMax: 100000,
      areaMin: 25,
      walkMax: 10,
      noiseMax: 55,
    );

    test('an unset criterion or missing data yields no verdict', () {
      expect(ScorePreferences.empty.judgeBudget(80000), isNull);
      expect(prefs.judgeBudget(null), isNull);
      expect(ScorePreferences.empty.hasAny, isFalse);
      expect(prefs.hasAny, isTrue);
    });

    test('budget: within limit / within 10% over / beyond', () {
      expect(prefs.judgeBudget(100000), Verdict.ok);
      expect(prefs.judgeBudget(110000), Verdict.near);
      expect(prefs.judgeBudget(110001), Verdict.ng);
    });

    test('area: at least the minimum / within 10% under / smaller', () {
      expect(prefs.judgeArea(25), Verdict.ok);
      expect(prefs.judgeArea(22.5), Verdict.near);
      expect(prefs.judgeArea(22.4), Verdict.ng);
    });

    test('walk: within limit / up to 3 minutes over / farther', () {
      expect(prefs.judgeWalk(10), Verdict.ok);
      expect(prefs.judgeWalk(13), Verdict.near);
      expect(prefs.judgeWalk(14), Verdict.ng);
    });

    test('noise: within limit / up to 5dB over / louder', () {
      expect(prefs.judgeNoise(55), Verdict.ok);
      expect(prefs.judgeNoise(60), Verdict.near);
      expect(prefs.judgeNoise(60.1), Verdict.ng);
    });
  });

  group('ScorePreferences score', () {
    test('no criteria set means no score, not zero', () {
      expect(ScorePreferences.empty.score(monthlyCost: 80000), isNull);
    });

    test('criteria without data are left out of the denominator', () {
      const prefs = ScorePreferences(budgetMax: 100000, noiseMax: 55);
      // 騒音未計測 → 予算だけで採点され、満点になる。
      expect(prefs.score(monthlyCost: 90000), 100);
    });

    test('weights shift the average toward what matters', () {
      const prefs = ScorePreferences(
        budgetMax: 100000,
        walkMax: 10,
        budgetWeight: 3,
        walkWeight: 1,
      );
      // 予算◯(100点)×3 + 徒歩✕(0点)×1 → 300/4 = 75点。
      expect(prefs.score(monthlyCost: 90000, walkMinutes: 20), 75);
      // 等重みなら 50点。
      const even = ScorePreferences(budgetMax: 100000, walkMax: 10);
      expect(even.score(monthlyCost: 90000, walkMinutes: 20), 50);
    });

    test('a near miss counts as half marks', () {
      const prefs = ScorePreferences(budgetMax: 100000);
      expect(prefs.score(monthlyCost: 105000), 50);
    });

    test('score verdict bands: 75 and 50 are the edges', () {
      expect(ScorePreferences.scoreVerdict(75), Verdict.ok);
      expect(ScorePreferences.scoreVerdict(74), Verdict.near);
      expect(ScorePreferences.scoreVerdict(50), Verdict.near);
      expect(ScorePreferences.scoreVerdict(49), Verdict.ng);
    });
  });

  group('ScorePreferences persistence', () {
    test('survives an encode/decode round trip', () {
      const prefs = ScorePreferences(
        budgetMax: 95000,
        areaMin: 30.5,
        walkMax: 12,
        noiseMax: 50,
        budgetWeight: 3,
        areaWeight: 1,
      );
      final back = ScorePreferences.decode(prefs.encode());
      expect(back.budgetMax, 95000);
      expect(back.areaMin, 30.5);
      expect(back.walkMax, 12);
      expect(back.noiseMax, 50);
      expect(back.budgetWeight, 3);
      expect(back.areaWeight, 1);
      expect(back.walkWeight, ScorePreferences.defaultWeight);
    });

    // 後方互換: 既存ユーザーにはキー自体が無い／将来フィールドが欠けた
    // JSON が来ても、既定値で読めること。
    test('missing key or junk falls back to empty defaults', () {
      expect(ScorePreferences.decode(null).hasAny, isFalse);
      expect(ScorePreferences.decode('').hasAny, isFalse);
      expect(ScorePreferences.decode('not json').hasAny, isFalse);
      expect(ScorePreferences.decode('[1,2]').hasAny, isFalse);
    });

    test('a partial map keeps defaults for missing fields', () {
      final prefs = ScorePreferences.decode('{"budgetMax": 80000}');
      expect(prefs.budgetMax, 80000);
      expect(prefs.areaMin, isNull);
      expect(prefs.budgetWeight, ScorePreferences.defaultWeight);
      // 壊れた重みは範囲内に丸める。
      final odd = ScorePreferences.decode('{"budgetWeight": 99}');
      expect(odd.budgetWeight, ScorePreferences.maxWeight);
    });
  });
}
