// 称号（④）の解除演出とシェアカード生成。
//
// カード描画は共通の ShareCardRenderer（PictureRecorder→PNG）を使い、シェアは
// 必ず ShareCardShare.share（share_plus 直 import 禁止）を経由する。
import 'dart:ui' as ui;

import 'package:flutter/material.dart' hide Badge;
import 'package:ookura_badges/ookura_badges.dart';
import 'package:ookura_sharecard/ookura_sharecard.dart';

import 'badge_defs.dart';

/// 称号カードを生成して共有シートを開く。
Future<void> shareBadgeCard(Badge badge, ColorScheme scheme) async {
  final theme = ShareCardTheme.fromColorScheme(scheme);
  final png = await ShareCardRenderer.render(
    spec: ShareCardSpec.square(),
    theme: theme,
    footer: const CardFooter(appName: 'うちみる', hashtag: '#うちみる #内見 #部屋探し'),
    body: (canvas, size) => _drawBadge(canvas, size, badge, theme),
  );
  await ShareCardShare.share(
    png,
    stamp: 'badge_${badge.id}_${DateTime.now().microsecondsSinceEpoch}',
    text: '「うちみる」で称号『${badgeName(badge)}』を獲得！ #うちみる #内見 #部屋探し',
  );
}

void _drawBadge(Canvas canvas, Size size, Badge badge, ShareCardTheme theme) {
  final cx = size.width / 2;
  final medalY = size.height * 0.36;
  final r = size.width * 0.17;

  // メダルの円（アクセント）。
  canvas.drawCircle(Offset(cx, medalY), r,
      Paint()..color = theme.accent.withValues(alpha: 0.18));
  canvas.drawCircle(
    Offset(cx, medalY),
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..color = theme.accent,
  );

  _center(canvas, '🏅', cx, medalY, r * 1.1, theme.foreground);
  _center(canvas, badgeName(badge), cx, size.height * 0.62,
      size.width * 0.072, theme.foreground,
      weight: FontWeight.bold, maxWidth: size.width * 0.86);
  _center(canvas, 'ACHIEVEMENT UNLOCKED', cx, size.height * 0.72,
      size.width * 0.032, theme.accent,
      weight: FontWeight.w600);
}

void _center(Canvas canvas, String text, double cx, double cy, double fontSize,
    Color color,
    {FontWeight weight = FontWeight.normal, double? maxWidth}) {
  final tp = TextPainter(
    text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize, fontWeight: weight)),
    textDirection: ui.TextDirection.ltr,
    textAlign: TextAlign.center,
    maxLines: 2,
  )..layout(maxWidth: maxWidth ?? cx * 2);
  tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
}

/// 新規解除された称号を祝うダイアログ（複数可）。各称号を共有できる。
Future<void> showBadgeUnlockDialog(
    BuildContext context, List<Badge> badges) async {
  if (badges.isEmpty) return;
  final scheme = Theme.of(context).colorScheme;
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Text('🏅 ', style: TextStyle(fontSize: 22)),
          Text('称号を獲得！'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final b in badges)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(badgeName(b)),
              trailing: IconButton(
                icon: const Icon(Icons.ios_share),
                tooltip: 'シェア',
                onPressed: () => shareBadgeCard(b, scheme),
              ),
            ),
        ],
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
