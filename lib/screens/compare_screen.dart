import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/measurement.dart';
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
      appBar: AppBar(title: const Text('物件比較表')),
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
        progress: progress,
        noise: noise,
        compass: compass,
        walk: walk,
        signal: signal,
      ));
    }
    return cols;
  }
}

class _Col {
  final Property property;
  final double progress;
  final Measurement? noise;
  final Measurement? compass;
  final Measurement? walk;
  final Measurement? signal;
  _Col({
    required this.property,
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
