// 称号（④）一覧画面。獲得済み/未獲得を並べ、獲得済みはタップでシェアできる。
import 'package:flutter/material.dart' hide Badge;
import 'package:ookura_badges/ookura_badges.dart';

import 'badge_defs.dart';
import 'badge_share.dart';

class BadgesScreen extends StatelessWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = BadgeModule.instance.stats;
    // 同梱定義を並べ替え（獲得済み→未獲得、tier 昇順）。
    final defs = [...uchimiruBadges]..sort((a, b) {
        final ua = stats.isUnlocked(a.id) ? 0 : 1;
        final ub = stats.isUnlocked(b.id) ? 0 : 1;
        if (ua != ub) return ua - ub;
        return a.tier - b.tier;
      });
    final unlockedCount = defs.where((b) => stats.isUnlocked(b.id)).length;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('称号')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '獲得 $unlockedCount / ${defs.length}',
              style: tt.titleMedium?.copyWith(
                  color: cs.primary, fontWeight: FontWeight.bold),
            ),
          ),
          for (final b in defs)
            _BadgeTile(badge: b, unlocked: stats.isUnlocked(b.id)),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge, required this.unlocked});
  final Badge badge;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: unlocked
              ? cs.primary.withValues(alpha: 0.16)
              : cs.surfaceContainerHighest,
          child: Text(
            unlocked ? '🏅' : '🔒',
            style: const TextStyle(fontSize: 20),
          ),
        ),
        title: Text(
          badgeName(badge),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: unlocked ? null : cs.onSurfaceVariant,
          ),
        ),
        subtitle: Text(unlocked ? '獲得済み' : '未獲得'),
        trailing: unlocked
            ? IconButton(
                icon: const Icon(Icons.ios_share),
                tooltip: 'シェア',
                onPressed: () =>
                    shareBadgeCard(badge, Theme.of(context).colorScheme),
              )
            : null,
      ),
    );
  }
}
