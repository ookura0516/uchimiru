import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

/// 汎用 SQLite バックアップ/復元サービス（横断テンプレート・sqflite版）。
///
/// SharedPreferences ではなく sqflite にユーザーデータを持つアプリ用。
/// [tables] のユーザーデータテーブルの全行を JSON にダンプし、復元時は
/// それらのテーブルを空にしてから再投入する。
///
/// 設計方針:
/// - prefs 版 BackupService と同じ JSON 形（app/schema/exportedAt/data）。
/// - [tables] は **親→子（外部キー参照される側→する側）の順** で渡す。
///   復元時は削除を逆順（子→親）、挿入を順方向（親→子）で行い FK 整合を保つ。
/// - BLOB 列（Uint8List）は base64 にして JSON 化（写真等を BLOB 保存するアプリ対応）。
/// - 同梱の読み取り専用データ（マスタ等）は [tables] に**含めない**こと。
/// - openDb はアプリの DB シングルトン取得関数を渡す（テストでは差し替え可能）。
class DbBackupService {
  DbBackupService({
    required this.appId,
    required this.tables,
    required this.openDb,
  });

  /// バックアップの所属を識別するアプリ ID（例: 'nebari'）。
  final String appId;

  /// バックアップ対象テーブル（親→子の順）。
  final List<String> tables;

  /// アプリの DB を取得する関数。
  final Future<Database> Function() openDb;

  static const int schemaVersion = 1;

  Future<Map<String, dynamic>> _dump(Database db) async {
    final data = <String, dynamic>{};
    for (final table in tables) {
      final rows = await db.query(table);
      data[table] = rows.map(_sanitizeRow).toList();
    }
    return {
      'app': appId,
      'schema': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': data,
    };
  }

  /// バックアップ内容を整形済み JSON 文字列で返す（テスト・共有で使用）。
  Future<String> exportToJsonString() async {
    final db = await openDb();
    return const JsonEncoder.withIndent('  ').convert(await _dump(db));
  }

  /// バックアップ JSON を一時ファイルに書き出し、共有シートを開く。
  Future<void> share() async {
    final json = await exportToJsonString();
    final stamp =
        DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final file =
        File('${Directory.systemTemp.path}/${appId}_backup_$stamp.json');
    await file.writeAsString(json);
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: '$appId バックアップ',
    );
  }

  /// ファイルピッカーでバックアップ JSON を選び復元する。
  /// 復元したら [DbImportResult]、キャンセルなら null。
  Future<DbImportResult?> importViaPicker() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return null;
    final file = picked.files.single;
    final bytes = file.bytes ??
        (file.path != null ? await File(file.path!).readAsBytes() : null);
    if (bytes == null) {
      throw const BackupException('ファイルを読み込めませんでした');
    }
    return importFromString(utf8.decode(bytes));
  }

  /// 文字列から復元する（テスト・ペースト経路でも利用可能）。
  Future<DbImportResult> importFromString(String raw) async {
    final Map<String, dynamic> map;
    try {
      map = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      throw const BackupException('バックアップファイルの形式が正しくありません');
    }
    if (map['app'] != appId) {
      throw BackupException(
          'このバックアップは別のアプリ（${map['app'] ?? '不明'}）のものです');
    }
    final data = (map['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final db = await openDb();
    var restoredRows = 0;
    await db.transaction((txn) async {
      // 子→親の順で全削除（FK 整合）
      for (final table in tables.reversed) {
        if (!data.containsKey(table)) continue;
        await txn.delete(table);
      }
      // 親→子の順で再投入
      for (final table in tables) {
        final rows = (data[table] as List?) ?? const [];
        for (final row in rows) {
          await txn.insert(
            table,
            _desanitizeRow((row as Map).cast<String, dynamic>()),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          restoredRows++;
        }
      }
    });
    final exportedAt = DateTime.tryParse(map['exportedAt'] as String? ?? '');
    return DbImportResult(restoredRows: restoredRows, exportedAt: exportedAt);
  }

  // BLOB(Uint8List) を base64 でラップして JSON 安全にする。
  Map<String, dynamic> _sanitizeRow(Map<String, Object?> row) {
    final out = <String, dynamic>{};
    row.forEach((key, value) {
      if (value is Uint8List) {
        out[key] = {'__blob': base64Encode(value)};
      } else {
        out[key] = value;
      }
    });
    return out;
  }

  Map<String, Object?> _desanitizeRow(Map<String, dynamic> row) {
    final out = <String, Object?>{};
    row.forEach((key, value) {
      if (value is Map && value['__blob'] is String) {
        out[key] = base64Decode(value['__blob'] as String);
      } else {
        out[key] = value;
      }
    });
    return out;
  }
}

/// インポート結果。
class DbImportResult {
  const DbImportResult({required this.restoredRows, this.exportedAt});

  /// 復元できた行数（全テーブル合計）。
  final int restoredRows;

  /// バックアップが作成された日時。
  final DateTime? exportedAt;
}

/// ユーザーに提示する文言を持つバックアップ例外。
class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}
