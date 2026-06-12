/// 物件に紐づく写真（端末ローカル保存）。
class Photo {
  final String id;
  final String propertyId;
  String path; // アプリ専用領域に保存した画像パス
  String caption; // ひとことメモ
  final DateTime createdAt;

  Photo({
    required this.id,
    required this.propertyId,
    required this.path,
    this.caption = '',
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'propertyId': propertyId,
        'path': path,
        'caption': caption,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Photo.fromMap(Map<String, Object?> m) => Photo(
        id: m['id'] as String,
        propertyId: m['propertyId'] as String,
        path: m['path'] as String,
        caption: (m['caption'] as String?) ?? '',
        createdAt: DateTime.parse(m['createdAt'] as String),
      );
}
