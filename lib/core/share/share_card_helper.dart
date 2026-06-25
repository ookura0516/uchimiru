import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// 共有カードの再利用ヘルパー（横断テンプレート）。
class ShareCardHelper {
  ShareCardHelper._();

  static Future<bool> shareBoundary(
    GlobalKey boundaryKey, {
    String? text,
    String filenamePrefix = 'card',
    double pixelRatio = 3.0,
  }) async {
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return false;
    final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return false;
      final bytes = data.buffer.asUint8List();
      final file = await _writeTempPng(bytes, filenamePrefix);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: text,
      );
      return true;
    } finally {
      image.dispose();
    }
  }

  /// Build share post text with auto hashtags for SNS diffusion.
  ///
  /// [lead] is the human-readable summary sentence (UI Japanese).
  /// [dynamicTags] are value-derived tags (e.g. rating / count) appended after
  /// the fixed base tags. Privacy: callers must NOT pass address or other
  /// personally identifiable info — only aggregate / non-identifying values.
  static String buildPostText(
    String lead, {
    List<String> dynamicTags = const [],
  }) {
    const baseTags = ['#ウチミル', '#内見', '#賃貸', '#部屋探し'];
    final seen = <String>{};
    final tags = <String>[];
    for (final t in [...baseTags, ...dynamicTags]) {
      final tag = t.startsWith('#') ? t : '#$t';
      if (tag.length > 1 && seen.add(tag)) tags.add(tag);
    }
    return '$lead\n\n${tags.join(' ')}';
  }

  static Future<File> _writeTempPng(Uint8List bytes, String prefix) async {
    final stamp =
        DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file = File('${Directory.systemTemp.path}/${prefix}_$stamp.png');
    await file.writeAsBytes(bytes);
    return file;
  }
}
