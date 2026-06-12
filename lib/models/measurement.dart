/// センサー計測の種類。
enum MeasurementType {
  noise, // 騒音（dB）
  compass, // 方角（度・日当たり方角）
  walk, // 駅からの実歩タイマー（秒）
  signal, // 電波強度メモ（0〜4 段階）
}

extension MeasurementTypeX on MeasurementType {
  String get key => name;

  String get label {
    switch (this) {
      case MeasurementType.noise:
        return '騒音';
      case MeasurementType.compass:
        return '方角';
      case MeasurementType.walk:
        return '駅からの徒歩';
      case MeasurementType.signal:
        return '電波強度';
    }
  }

  static MeasurementType fromKey(String key) =>
      MeasurementType.values.firstWhere((e) => e.name == key,
          orElse: () => MeasurementType.noise);
}

/// スマホセンサーでの計測結果。
class Measurement {
  final String id;
  final String propertyId;
  final MeasurementType type;
  String label; // 計測ラベル（例: リビング、玄関前）
  double value; // 数値（dB / 度 / 秒 / 段階）
  String unit; // 単位
  String memo;
  final DateTime createdAt;

  Measurement({
    required this.id,
    required this.propertyId,
    required this.type,
    this.label = '',
    required this.value,
    this.unit = '',
    this.memo = '',
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'propertyId': propertyId,
        'type': type.key,
        'label': label,
        'value': value,
        'unit': unit,
        'memo': memo,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Measurement.fromMap(Map<String, Object?> m) => Measurement(
        id: m['id'] as String,
        propertyId: m['propertyId'] as String,
        type: MeasurementTypeX.fromKey(m['type'] as String),
        label: (m['label'] as String?) ?? '',
        value: (m['value'] as num).toDouble(),
        unit: (m['unit'] as String?) ?? '',
        memo: (m['memo'] as String?) ?? '',
        createdAt: DateTime.parse(m['createdAt'] as String),
      );
}
