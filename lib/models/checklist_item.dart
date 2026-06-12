/// 内見チェックリストの1項目。
class ChecklistItem {
  final String id;
  final String propertyId;
  String category; // カテゴリ（室内 / 水回り など）
  String label; // 項目名
  bool checked; // 確認済みか
  int score; // その項目の評価（0=未評価, 1〜3）
  String memo; // 個別メモ
  int sortOrder;

  ChecklistItem({
    required this.id,
    required this.propertyId,
    required this.category,
    required this.label,
    this.checked = false,
    this.score = 0,
    this.memo = '',
    this.sortOrder = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'propertyId': propertyId,
        'category': category,
        'label': label,
        'checked': checked ? 1 : 0,
        'score': score,
        'memo': memo,
        'sortOrder': sortOrder,
      };

  factory ChecklistItem.fromMap(Map<String, Object?> m) => ChecklistItem(
        id: m['id'] as String,
        propertyId: m['propertyId'] as String,
        category: m['category'] as String,
        label: m['label'] as String,
        checked: (m['checked'] as int? ?? 0) == 1,
        score: (m['score'] as int?) ?? 0,
        memo: (m['memo'] as String?) ?? '',
        sortOrder: (m['sortOrder'] as int?) ?? 0,
      );
}

/// 物件作成時に投入する標準チェックリスト（内見でよく見るポイント）。
const Map<String, List<String>> kDefaultChecklist = {
  '室内・採光': [
    '日当たり・採光（方角／時間帯）',
    'コンセントの位置と数',
    '収納の広さ・数',
    'エアコンの有無・型式',
    '窓の開閉・建付け',
    '床／壁の傷・汚れ・きしみ',
    '室内のニオイ・カビ臭',
    '天井高・圧迫感',
  ],
  '水回り': [
    '水圧・お湯の出',
    'シンク・洗面台の状態',
    '浴室乾燥・追い焚き',
    'トイレの広さ・ウォシュレット',
    '排水の流れ・ニオイ',
    '洗濯機置き場・防水パン',
  ],
  '騒音・周辺環境': [
    '外の騒音（車・電車）',
    '隣室・上下階の生活音',
    '昼夜の雰囲気・治安',
    '周辺の店・スーパー',
    '携帯電波の強さ',
  ],
  '設備・セキュリティ': [
    'ネット環境（無料／要契約）',
    'TVモニタ付きインターホン',
    '宅配ボックス',
    'オートロック',
    '駐輪場・駐車場',
    'ガス（都市ガス／プロパン）',
  ],
  '共用部・管理': [
    'ゴミ置き場の清潔さ・ルール',
    '郵便受け・掲示板',
    '廊下／階段の清掃状態',
    'エレベーターの有無',
    '管理会社・管理状態',
  ],
};
