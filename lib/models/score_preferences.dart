import 'dart:convert';

/// 希望条件1項目の判定。◯（合格）／△（惜しい）／✕（不合格）。
enum Verdict {
  ok,
  near,
  ng;

  String get mark => switch (this) {
        Verdict.ok => '◯',
        Verdict.near => '△',
        Verdict.ng => '✕',
      };
}

/// 希望条件（上限・下限）と各項目の優先度の重み。
///
/// 2〜3物件で迷うと、家賃は安いが駅から遠い・広いがうるさい、のように
/// 項目ごとの勝ち負けがねじれて決めきれない。ここで「自分にとっての
/// 重み」を先に決めておき、比較表の先頭に重み付き総合スコアとして出す。
/// 上限・下限が未入力の項目は採点から外れる（＝こだわらない）。
class ScorePreferences {
  const ScorePreferences({
    this.budgetMax,
    this.areaMin,
    this.walkMax,
    this.noiseMax,
    this.budgetWeight = defaultWeight,
    this.areaWeight = defaultWeight,
    this.walkWeight = defaultWeight,
    this.noiseWeight = defaultWeight,
  });

  /// 実質月額（家賃＋管理費）の上限（円）。
  final int? budgetMax;

  /// 専有面積の下限（㎡）。
  final double? areaMin;

  /// 駅徒歩の上限（分）。実測があれば実測、なければ表記で判定する。
  final int? walkMax;

  /// 騒音の上限（dB）。
  final int? noiseMax;

  /// 各項目の重み（1=低 / 2=中 / 3=高）。
  final int budgetWeight;
  final int areaWeight;
  final int walkWeight;
  final int noiseWeight;

  static const int minWeight = 1;
  static const int defaultWeight = 2;
  static const int maxWeight = 3;

  static const ScorePreferences empty = ScorePreferences();

  /// 条件が1つでも設定されているか。未設定ならスコア行は「—」のまま。
  bool get hasAny =>
      budgetMax != null || areaMin != null || walkMax != null || noiseMax != null;

  // ---- 項目別判定 ----
  //
  // △の幅は「上限は少し超えても候補に残したい」実務感覚に合わせる。
  // 予算・面積は1割、徒歩は+3分、騒音は+5dB まで △。

  Verdict? judgeBudget(int? monthlyCost) {
    final max = budgetMax;
    if (max == null || monthlyCost == null) return null;
    if (monthlyCost <= max) return Verdict.ok;
    if (monthlyCost <= (max * 1.1).round()) return Verdict.near;
    return Verdict.ng;
  }

  Verdict? judgeArea(double? area) {
    final min = areaMin;
    if (min == null || area == null) return null;
    if (area >= min) return Verdict.ok;
    if (area >= min * 0.9) return Verdict.near;
    return Verdict.ng;
  }

  Verdict? judgeWalk(int? minutes) {
    final max = walkMax;
    if (max == null || minutes == null) return null;
    if (minutes <= max) return Verdict.ok;
    if (minutes <= max + 3) return Verdict.near;
    return Verdict.ng;
  }

  Verdict? judgeNoise(double? db) {
    final max = noiseMax;
    if (max == null || db == null) return null;
    if (db <= max) return Verdict.ok;
    if (db <= max + 5) return Verdict.near;
    return Verdict.ng;
  }

  /// 重み付き総合スコア（0〜100）。
  ///
  /// ◯=100点・△=50点・✕=0点を重みで加重平均する。条件未設定、または
  /// データ未計測の項目は分母に入れない。採点できる項目が1つもなければ
  /// null（比較表では「—」）。
  int? score({
    int? monthlyCost,
    double? area,
    int? walkMinutes,
    double? noiseDb,
  }) {
    var sum = 0.0;
    var weightSum = 0;
    void add(Verdict? v, int weight) {
      if (v == null) return;
      weightSum += weight;
      sum += weight *
          switch (v) {
            Verdict.ok => 1.0,
            Verdict.near => 0.5,
            Verdict.ng => 0.0,
          };
    }

    add(judgeBudget(monthlyCost), budgetWeight);
    add(judgeArea(area), areaWeight);
    add(judgeWalk(walkMinutes), walkWeight);
    add(judgeNoise(noiseDb), noiseWeight);
    if (weightSum == 0) return null;
    return (sum / weightSum * 100).round();
  }

  /// 総合スコアの色分け。75点以上◯・50点以上△・それ未満✕。
  static Verdict scoreVerdict(int score) {
    if (score >= 75) return Verdict.ok;
    if (score >= 50) return Verdict.near;
    return Verdict.ng;
  }

  static int _clampWeight(Object? v) {
    final w = (v as num?)?.toInt() ?? defaultWeight;
    if (w < minWeight) return minWeight;
    if (w > maxWeight) return maxWeight;
    return w;
  }

  Map<String, Object?> toMap() => {
        'budgetMax': budgetMax,
        'areaMin': areaMin,
        'walkMax': walkMax,
        'noiseMax': noiseMax,
        'budgetWeight': budgetWeight,
        'areaWeight': areaWeight,
        'walkWeight': walkWeight,
        'noiseWeight': noiseWeight,
      };

  factory ScorePreferences.fromMap(Map<String, Object?> m) => ScorePreferences(
        budgetMax: (m['budgetMax'] as num?)?.toInt(),
        areaMin: (m['areaMin'] as num?)?.toDouble(),
        walkMax: (m['walkMax'] as num?)?.toInt(),
        noiseMax: (m['noiseMax'] as num?)?.toInt(),
        budgetWeight: _clampWeight(m['budgetWeight']),
        areaWeight: _clampWeight(m['areaWeight']),
        walkWeight: _clampWeight(m['walkWeight']),
        noiseWeight: _clampWeight(m['noiseWeight']),
      );

  String encode() => jsonEncode(toMap());

  static ScorePreferences decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return empty;
      return ScorePreferences.fromMap(Map<String, Object?>.from(m));
    } on FormatException {
      return empty;
    }
  }
}
