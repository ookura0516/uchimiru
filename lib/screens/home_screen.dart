import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/property.dart';
import '../monetize/banner_ad_widget.dart';
import '../providers/uchimiru_provider.dart';
import 'compare_screen.dart';
import 'property_detail_screen.dart';
import 'property_edit_screen.dart';
import 'review_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('うちみる',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Consumer<UchimiruProvider>(
            builder: (context, provider, _) => IconButton(
              tooltip: '比較表',
              icon: const Icon(Icons.table_chart_outlined),
              onPressed: provider.properties.length < 2
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const CompareScreen()),
                      ),
            ),
          ),
          IconButton(
            tooltip: '振り返り',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReviewScreen()),
            ),
          ),
          IconButton(
            tooltip: '設定',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
      body: Consumer<UchimiruProvider>(
        builder: (context, provider, _) {
          if (provider.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.properties.isEmpty) {
            return const _EmptyState();
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            itemCount: provider.properties.length,
            itemBuilder: (context, i) =>
                _PropertyCard(property: provider.properties[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PropertyEditScreen()),
        ),
        icon: const Icon(Icons.add_home_work_outlined),
        label: const Text('物件を追加'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.apartment_outlined, size: 72, color: scheme.primary),
            const SizedBox(height: 16),
            const Text('内見する物件を追加しましょう',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'チェックリスト・写真・メモに加えて、\nコンパスで日当たり方角、マイクで騒音、\n駅からの実歩タイマーまで記録できます。',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}

class _PropertyCard extends StatelessWidget {
  final Property property;
  const _PropertyCard({required this.property});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final provider = context.read<UchimiruProvider>();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => PropertyDetailScreen(propertyId: property.id)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      property.name,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  _Stars(rating: property.rating),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(formatYen(property.monthlyCost),
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary)),
                  if (property.monthlyCost != null)
                    Text(' /月',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  const Spacer(),
                  if (property.layout.isNotEmpty)
                    _Chip(text: property.layout),
                  if (property.area != null) ...[
                    const SizedBox(width: 6),
                    _Chip(text: formatArea(property.area)),
                  ],
                ],
              ),
              if (property.station.isNotEmpty || property.address.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.train_outlined,
                        size: 16, color: scheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [
                          if (property.station.isNotEmpty) property.station,
                          if (property.walkMinutes != null)
                            '徒歩${property.walkMinutes}分',
                          if (property.address.isNotEmpty) property.address,
                        ].join('・'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              FutureBuilder<double>(
                future: provider.checklistProgress(property.id),
                builder: (context, snap) {
                  final value = snap.data ?? 0;
                  return Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: value,
                            minHeight: 6,
                            backgroundColor: scheme.surfaceContainerHighest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('チェック ${(value * 100).round()}%',
                          style: TextStyle(
                              fontSize: 12, color: scheme.onSurfaceVariant)),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final int rating;
  const _Stars({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < rating ? Icons.star : Icons.star_border,
          size: 18,
          color: Colors.amber.shade700,
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 12, color: scheme.onSecondaryContainer)),
    );
  }
}
