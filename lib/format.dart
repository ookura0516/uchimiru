import 'package:intl/intl.dart';

final _yen = NumberFormat('#,###', 'ja_JP');

String formatYen(int? value) {
  if (value == null) return '—';
  return '¥${_yen.format(value)}';
}

String formatArea(double? area) {
  if (area == null) return '—';
  return '${area.toStringAsFixed(area.truncateToDouble() == area ? 0 : 1)}㎡';
}

/// 秒数を mm:ss に整形（実歩タイマー用）。
String formatDuration(int seconds) {
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// 方位角（度）→ 16方位の日本語表記。
String compassDirection(double degrees) {
  const names = [
    '北', '北北東', '北東', '東北東',
    '東', '東南東', '南東', '南南東',
    '南', '南南西', '南西', '西南西',
    '西', '西北西', '北西', '北北西',
  ];
  final index = (((degrees % 360) + 11.25) / 22.5).floor() % 16;
  return names[index];
}

/// 騒音レベル（dB）のざっくり評価ラベル。
String noiseLabel(double db) {
  if (db < 40) return '静か';
  if (db < 55) return 'やや静か';
  if (db < 70) return '普通〜やや騒がしい';
  return '騒がしい';
}

final dateFormat = DateFormat('M/d HH:mm', 'ja_JP');
