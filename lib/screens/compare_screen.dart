import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/share/share_card_helper.dart';
import '../format.dart';
import '../models/measurement.dart';
import '../models/initial_cost.dart';
import '../models/property.dart';
import '../providers/uchimiru_provider.dart';
import 'property_detail_screen.dart';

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
    final cols = <_Col>[];
    for (final prop in properties) {
      final progress = await provider.checklistProgress(prop.id);
      final noise = await provider.latestMeasurement(prop.id, MeasurementType.noise);
      final compass =
          await provider.latestMeasurement(prop.id, MeasurementType.compass);
      final walk = await provider.latestMeasurement(prop.id, MeasurementType.walk);
      final signal =
          await provider.latestMeasurement(prop.id, MeasurementType.signal);
      cols.add(_Col(
        property: prop,
        initialCost: provider.initialCost(prop.id),
        progress: progress,
        noise: noise,
        compass: compass,
        walk: walk,
        signal: signal,
      ));
    }
    return cols;
  }

  Future<void> _showShareDialog(BuildContext context,
      UchimiruProvider provider, List<Property> properties) async {
    // 共有用サマリを集計（最安実質月額・平均チェック完了率）。
    int? cheapest;
    for (final p in properties) {
      final cost = p.monthlyCost;
      if (cost == null) continue;
      if (cheapest == null || cost < cheapest) cheapest = cost;
    }
    var progressSum = 0.0;
    var bestRating = 0;
    for (final p in properties) {
      progressSum += await provider.checklistProgress(p.id);
      if (p.rating > bestRating) bestRating = p.rating;
    }
    final avgProgress =
        properties.isEmpty ? 0 : (progressSum / properties.length * 100).round();

    if (!context.mounted) return;

    // Build SNS post text with auto + dynamic hashtags (no address / PII).
    final dynamicTags = <String>[
      '内見${properties.length}件比較',
      if (bestRating > 0) '★$bestRatingつ星',
    ];
    final shareText = ShareCardHelper.buildPostText(
      '内見した物件をウチミルで比較中。最安 実質月額 ${formatYen(cheapest)}／チェック完了 $avgProgress%。家族でじっくり選ぼう！',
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
  const _SummaryCard({
    required this.propertyCount,
    required this.cheapestMonthly,
    required this.avgProgress,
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
  _Col({
    required this.property,
    required this.initialCost,
    required this.progress,
    this.noise,
    this.compass,
    this.walk,
    this.signal,
  });
}

class _Row {
  final String label;
  final String Function(_Col) value;
  const _Row(this.label, this.value);
}

class _CompareTable extends StatelessWidget {
  final List<_Col> columns;
  const _CompareTable({required this.columns});

  static final _rows = <_Row>[
    _Row('実質月額', (c) => formatYen(c.property.monthlyCost)),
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
    _Row('面積', (c) => formatArea(c.property.area)),
    _Row('階', (c) => c.property.floor.isEmpty ? '—' : c.property.floor),
    _Row('最寄駅', (c) => c.property.station.isEmpty ? '—' : c.property.station),
    _Row('徒歩(表記)',
        (c) => c.property.walkMinutes == null ? '—' : '${c.property.walkMinutes}分'),
    _Row('徒歩(実測)',
        (c) => c.walk == null ? '—' : formatDuration(c.walk!.value.round())),
    _Row('騒音',
        (c) => c.noise == null ? '—' : '${c.noise!.value.toStringAsFixed(0)}dB'),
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
                  for (final col in columns) cell(row.value(col)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
