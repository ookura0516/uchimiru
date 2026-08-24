import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/share/share_card_helper.dart';
import '../format.dart';
import '../models/measurement.dart';
import '../models/initial_cost.dart';
import '../models/property.dart';
import '../models/score_preferences.dart';
import '../providers/uchimiru_provider.dart';
import 'property_detail_screen.dart';
import 'score_preferences_sheet.dart';

/// 複数物件を並べて比較する表。
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UchimiruProvider>();
    final properties = provider.properties;
    return Scaffold(
      appBar: AppBar(
        title: const Text('物件比較表'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: '希望条件と重み',
            onPressed: () => ScorePreferencesSheet.show(context),
          ),
          if (properties.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: '共有',
              onPressed: () => _showShareDialog(context, provider, properties),
            ),
        ],
      ),
      body: FutureBuilder<List<_Col>>(
        future: _buildColumns(provider, properties),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _CompareTable(columns: snap.data!);
        },
      ),
    );
  }

  Future<List<_Col>> _buildColumns(
      UchimiruProvider provider, List<Property> properties) async {
    final prefs = provider.scorePrefs;
    final cols = <_Col>[];
    for (final prop in properties) {
      final progress = await provider.checklistProgress(prop.id);
      final noise = await provider.latestMeasurement(prop.id, MeasurementType.noise);
      final compass =
          await provider.latestMeasurement(prop.id, MeasurementType.compass);
      final walk = await provider.latestMeasurement(prop.id, MeasurementType.walk);
      final signal =
          await provider.latestMeasurement(prop.id, MeasurementType.signal);
      // 徒歩は実測（秒→分・切り上げ）を優先し、なければ表記値で採点する。
      final walkMinutes =
          walk != null ? (walk.value / 60).ceil() : prop.walkMinutes;
      cols.add(_Col(
        property: prop,
        initialCost: provider.initialCost(prop.id),
        progress: progress,
        noise: noise,
        compass: compass,
        walk: walk,
        signal: signal,
        budgetVerdict: prefs.judgeBudget(prop.monthlyCost),
        areaVerdict: prefs.judgeArea(prop.area),
        walkVerdict: prefs.judgeWalk(walkMinutes),
        noiseVerdict: prefs.judgeNoise(noise?.value),
        score: prefs.score(
          monthlyCost: prop.monthlyCost,
          area: prop.area,
          walkMinutes: walkMinutes,
          noiseDb: noise?.value,
        ),
      ));
    }
    return cols;
  }

  Future<void> _showShareDialog(BuildContext context,
      UchimiruProvider provider, List<Property> properties) async {
    // 共有用サマリを集計（最安実質月額・平均チェック完了率・最高スコア）。
    final cols = await _buildColumns(provider, properties);
    int? cheapest;
    int? bestScore;
    var progressSum = 0.0;
    var bestRating = 0;
    for (final c in cols) {
      final cost = c.property.monthlyCost;
      if (cost != null && (cheapest == null || cost < cheapest)) cheapest = cost;
      final score = c.score;
      if (score != null && (bestScore == null || score > bestScore)) {
        bestScore = score;
      }
      progressSum += c.progress;
      if (c.property.rating > bestRating) bestRating = c.property.rating;
    }
    final avgProgress =
        cols.isEmpty ? 0 : (progressSum / cols.length * 100).round();

    if (!context.mounted) return;

    // Build SNS post text with auto + dynamic hashtags (no address / PII).
    final dynamicTags = <String>[
      '内見${properties.length}件比較',
      if (bestRating > 0) '★$bestRatingつ星',
    ];
    final shareText = ShareCardHelper.buildPostText(
      '内見した物件をウチミルで比較中。最安 実質月額 ${formatYen(cheapest)}／チェック完了 $avgProgress%'
      '${bestScore == null ? '' : '／希望条件スコア 最高$bestScore点'}。家族でじっくり選ぼう！',
      dynamicTags: dynamicTags,
    );

    final boundaryKey = GlobalKey();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: boundaryKey,
                child: _SummaryCard(
                  propertyCount: properties.length,
                  cheapestMonthly: cheapest,
                  avgProgress: avgProgress,
                  bestScore: bestScore,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.ios_share),
                label: const Text('共有する'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(ctx);
                  final ok = await ShareCardHelper.shareBoundary(
                    boundaryKey,
                    text: shareText,
                    filenamePrefix: 'uchimiru',
                  );
                  if (ctx.mounted && !ok) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('共有用の画像を作成できませんでした')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
}

/// 共有用のサマリカード（控えめなグラデーション）。
class _SummaryCard extends StatelessWidget {
  final int propertyCount;
  final int? cheapestMonthly;
  final int avgProgress;
  final int? bestScore;
  const _SummaryCard({
    required this.propertyCount,
    required this.cheapestMonthly,
    required this.avgProgress,
    this.bestScore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B6E6B), Color(0xFF2E9E8F)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(Icons.home_work_outlined, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'ウチミル 内見メモ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            '$propertyCount件',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 48,
              fontWeight: FontWeight.bold,
              height: 1.0,
            ),
          ),
          const Text(
            '比較中の物件',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _stat('最安 実質月額', formatYen(cheapestMonthly)),
              _stat('チェック完了', '$avgProgress%'),
              // 希望条件が設定されているときだけ最高スコアを載せる。
              if (bestScore != null) _stat('希望スコア', '$bestScore点'),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            '#ウチミル  家族で内見を比較',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _Col {
  final Property property;
  final InitialCost initialCost;
  final double progress;
  final Measurement? noise;
  final Measurement? compass;
  final Measurement? walk;
  final Measurement? signal;

  // 希望条件（設定）に対する判定と重み付き総合スコア。条件未設定や
  // データ未計測の項目は null（＝色を付けない）。
  final Verdict? budgetVerdict;
  final Verdict? areaVerdict;
  final Verdict? walkVerdict;
  final Verdict? noiseVerdict;
  final int? score;
  _Col({
    required this.property,
    required this.initialCost,
    required this.progress,
    this.noise,
    this.compass,
    this.walk,
    this.signal,
    this.budgetVerdict,
    this.areaVerdict,
    this.walkVerdict,
    this.noiseVerdict,
    this.score,
  });
}

class _Row {
  final String label;
  final String Function(_Col) value;

  /// 希望条件に対する ◯△✕。null を返すと無色（判定対象外）。
  final Verdict? Function(_Col)? verdict;
  const _Row(this.label, this.value, {this.verdict});
}

class _CompareTable extends StatelessWidget {
  final List<_Col> columns;
  const _CompareTable({required this.columns});

  static final _rows = <_Row>[
    // 希望条件（設定）の重み付き総合スコア。迷った物件の差をここで見る。
    _Row('総合スコア', (c) => c.score == null ? '—' : '${c.score}点',
        verdict: (c) =>
            c.score == null ? null : ScorePreferences.scoreVerdict(c.score!)),
    _Row('実質月額', (c) => formatYen(c.property.monthlyCost),
        verdict: (c) => c.budgetVerdict),
    _Row('家賃', (c) => formatYen(c.property.rent)),
    _Row('管理費', (c) => formatYen(c.property.managementFee)),
    _Row('敷金', (c) => formatYen(c.property.deposit)),
    _Row('礼金', (c) => formatYen(c.property.keyMoney)),
    _Row(
        '初期費用',
        (c) => c.initialCost.hasAny ? formatYen(c.initialCost.total) : '—'),
    _Row(
        '2年総額',
        (c) => c.initialCost.hasAny && c.property.monthlyCost != null
            ? formatYen(c.initialCost.twoYearTotal(c.property.monthlyCost))
            : '—'),
    _Row('間取り', (c) => c.property.layout.isEmpty ? '—' : c.property.layout),
    _Row('面積', (c) => formatArea(c.property.area),
        verdict: (c) => c.areaVerdict),
    _Row('階', (c) => c.property.floor.isEmpty ? '—' : c.property.floor),
    _Row('最寄駅', (c) => c.property.station.isEmpty ? '—' : c.property.station),
    // 徒歩の◯△✕は採点に使った側（実測があれば実測、なければ表記）に付ける。
    _Row('徒歩(表記)',
        (c) => c.property.walkMinutes == null ? '—' : '${c.property.walkMinutes}分',
        verdict: (c) => c.walk == null ? c.walkVerdict : null),
    _Row('徒歩(実測)',
        (c) => c.walk == null ? '—' : formatDuration(c.walk!.value.round()),
        verdict: (c) => c.walk != null ? c.walkVerdict : null),
    _Row('騒音',
        (c) => c.noise == null ? '—' : '${c.noise!.value.toStringAsFixed(0)}dB',
        verdict: (c) => c.noiseVerdict),
    _Row('日当たり',
        (c) => c.compass == null ? '—' : compassDirection(c.compass!.value)),
    _Row('電波',
        (c) => c.signal == null ? '—' : 'アンテナ${c.signal!.value.toStringAsFixed(0)}/4'),
    _Row('チェック', (c) => '${(c.progress * 100).round()}%'),
    _Row('評価', (c) => c.property.rating == 0 ? '—' : '★${c.property.rating}'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const labelWidth = 92.0;
    const colWidth = 130.0;

    Widget cell(String text,
        {bool header = false, bool label = false, Color? bg, VoidCallback? onTap}) {
      return InkWell(
        onTap: onTap,
        child: Container(
          width: label ? labelWidth : colWidth,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            border: Border(
              right: BorderSide(color: scheme.outlineVariant),
              bottom: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight:
                  header || label ? FontWeight.bold : FontWeight.normal,
              fontSize: header ? 15 : 14,
            ),
          ),
        ),
      );
    }

    // 希望条件の判定色。◯=緑 / △=琥珀 / ✕=赤の薄い下地。
    Color? verdictBg(Verdict? v) => switch (v) {
          null => null,
          Verdict.ok => Colors.green.withValues(alpha: 0.14),
          Verdict.near => Colors.amber.withValues(alpha: 0.20),
          Verdict.ng => Colors.red.withValues(alpha: 0.14),
        };

    Widget dataCell(_Row row, _Col col) {
      final v = row.verdict?.call(col);
      final text = row.value(col);
      return cell(v == null ? text : '${v.mark} $text', bg: verdictBg(v));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ヘッダー行（物件名）
            Row(
              children: [
                cell('項目',
                    label: true,
                    header: true,
                    bg: scheme.surfaceContainerHighest),
                for (final col in columns)
                  cell(col.property.name,
                      header: true,
                      bg: scheme.primaryContainer,
                      onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => PropertyDetailScreen(
                                    propertyId: col.property.id)),
                          )),
              ],
            ),
            for (final row in _rows)
              Row(
                children: [
                  cell(row.label,
                      label: true, bg: scheme.surfaceContainerHighest),
                  for (final col in columns) dataCell(row, col),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
