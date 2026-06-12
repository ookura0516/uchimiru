/// 物件（内見対象）のモデル。
class Property {
  final String id;
  String name; // 物件名 / 部屋番号
  String address; // 住所
  int? rent; // 家賃（円/月）
  int? managementFee; // 管理費・共益費（円/月）
  int? deposit; // 敷金（万円）→ 単位は円で保持
  int? keyMoney; // 礼金（円）
  String layout; // 間取り（例: 1LDK）
  double? area; // 専有面積（㎡）
  String floor; // 階数（例: 3/8）
  String station; // 最寄駅
  int? walkMinutes; // 駅徒歩（分・物件情報の表記値）
  int rating; // 総合評価（0〜5）
  String memo; // 自由メモ
  final DateTime createdAt;

  Property({
    required this.id,
    required this.name,
    this.address = '',
    this.rent,
    this.managementFee,
    this.deposit,
    this.keyMoney,
    this.layout = '',
    this.area,
    this.floor = '',
    this.station = '',
    this.walkMinutes,
    this.rating = 0,
    this.memo = '',
    required this.createdAt,
  });

  /// 月の実質コスト（家賃＋管理費）。
  int? get monthlyCost {
    if (rent == null) return null;
    return rent! + (managementFee ?? 0);
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'address': address,
        'rent': rent,
        'managementFee': managementFee,
        'deposit': deposit,
        'keyMoney': keyMoney,
        'layout': layout,
        'area': area,
        'floor': floor,
        'station': station,
        'walkMinutes': walkMinutes,
        'rating': rating,
        'memo': memo,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Property.fromMap(Map<String, Object?> m) => Property(
        id: m['id'] as String,
        name: m['name'] as String,
        address: (m['address'] as String?) ?? '',
        rent: m['rent'] as int?,
        managementFee: m['managementFee'] as int?,
        deposit: m['deposit'] as int?,
        keyMoney: m['keyMoney'] as int?,
        layout: (m['layout'] as String?) ?? '',
        area: (m['area'] as num?)?.toDouble(),
        floor: (m['floor'] as String?) ?? '',
        station: (m['station'] as String?) ?? '',
        walkMinutes: m['walkMinutes'] as int?,
        rating: (m['rating'] as int?) ?? 0,
        memo: (m['memo'] as String?) ?? '',
        createdAt: DateTime.parse(m['createdAt'] as String),
      );
}
