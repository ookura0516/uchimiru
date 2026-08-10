import 'package:flutter/material.dart';
import 'package:ookura_charts/ookura_charts.dart';
import 'package:provider/provider.dart';

import '../data/measurement_chart_data.dart';
import '../models/measurement.dart';
import '../providers/uchimiru_provider.dart';

/// 振り返り — 全物件の計測記録をグラフで俯瞰する。
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<UchimiruProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('振り返り',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<List<Measurement>>(
        future: provider.allMeasurements(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final measurements = snap.data!;
          if (measurements.isEmpty) {
            return const _EmptyState();
          }
          final now = DateTime.now();
          final dayIntensity = measurementDayIntensity(measurements);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _ChartSection(
                title: '計測のペース',
                caption: 'ここ6か月に記録した計測の回数',
                height: 150,
                child: BarChart(
                    bars: monthlyMeasurementBars(measurements, now, 6)),
              ),
              const SizedBox(height: 20),
              _ChartSection(
                title: '月ごとの平均値',
                caption: '月別の計測値の平均（記録のない月はとぎれます）',
                height: 150,
                child: LineChart(
                  series: [
                    ChartSeries(points: monthlyAvgValue(measurements, now, 6))
                  ],
                  missing: MissingPolicy.gap,
                ),
              ),
              const SizedBox(height: 20),
              _ChartSection(
                title: '計測した日',
                caption: '濃いほどたくさん計測した日',
                child: Heatmap(
                  days: dayIntensity.keys.toSet(),
                  intensity: dayIntensity,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📈', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 14),
            Text('振り返りはこれから',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('内見で計測を重ねると、記録のあとが見えてきます。',
                textAlign: TextAlign.center,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

/// グラフ1枚分の見出し＋余白の共通枠。
class _ChartSection extends StatelessWidget {
  const _ChartSection({
    required this.title,
    required this.caption,
    required this.child,
    this.height,
  });
  final String title;
  final String caption;
  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: tt.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(caption,
            style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: 10),
        height != null ? SizedBox(height: height, child: child) : child,
      ],
    );
  }
}
