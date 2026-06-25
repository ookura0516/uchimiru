import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uchimiru/services/db_backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<Database> openTestDb() async {
    final db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) async {
          await db.execute('''
            CREATE TABLE properties (
              id TEXT PRIMARY KEY, name TEXT NOT NULL, address TEXT,
              rent INTEGER, managementFee INTEGER, deposit INTEGER,
              keyMoney INTEGER, layout TEXT, area REAL, floor TEXT,
              station TEXT, walkMinutes INTEGER, rating INTEGER, memo TEXT,
              createdAt TEXT NOT NULL)''');
          await db.execute('''
            CREATE TABLE checklist_items (
              id TEXT PRIMARY KEY, propertyId TEXT NOT NULL, category TEXT NOT NULL,
              label TEXT NOT NULL, checked INTEGER NOT NULL DEFAULT 0,
              score INTEGER NOT NULL DEFAULT 0, memo TEXT,
              sortOrder INTEGER NOT NULL DEFAULT 0,
              FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE)''');
          await db.execute('''
            CREATE TABLE photos (
              id TEXT PRIMARY KEY, propertyId TEXT NOT NULL, path TEXT NOT NULL,
              caption TEXT, createdAt TEXT NOT NULL,
              FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE)''');
          await db.execute('''
            CREATE TABLE measurements (
              id TEXT PRIMARY KEY, propertyId TEXT NOT NULL, type TEXT NOT NULL,
              label TEXT, value REAL NOT NULL, unit TEXT, memo TEXT,
              createdAt TEXT NOT NULL,
              FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE)''');
        },
      ),
    );
    return db;
  }

  DbBackupService serviceFor(Database db) => DbBackupService(
        appId: 'uchimiru',
        tables: ['properties', 'checklist_items', 'measurements', 'photos'],
        openDb: () async => db,
      );

  test('エクスポート→インポートで物件・内見記録が往復する', () async {
    final db = await openTestDb();
    await db.insert('properties', {
      'id': 'p1', 'name': 'メゾン桜', 'address': '東京都', 'rent': 80000,
      'createdAt': '2026-01-01T00:00:00.000'
    });
    await db.insert('checklist_items', {
      'id': 'c1', 'propertyId': 'p1', 'category': '室内', 'label': '日当たり',
      'checked': 1, 'score': 4, 'memo': '南向き', 'sortOrder': 0
    });
    await db.insert('measurements', {
      'id': 'm1', 'propertyId': 'p1', 'type': 'noise', 'label': '騒音',
      'value': 42.5, 'unit': 'dB', 'memo': '', 'createdAt': '2026-01-01T00:00:00.000'
    });
    await db.insert('photos', {
      'id': 'ph1', 'propertyId': 'p1', 'path': '/data/a.jpg',
      'caption': '玄関', 'createdAt': '2026-01-01T00:00:00.000'
    });

    final svc = serviceFor(db);
    final json = await svc.exportToJsonString();
    expect(json, contains('"app": "uchimiru"'));
    expect(json, contains('メゾン桜'));

    // 全削除してから復元
    await db.delete('photos');
    await db.delete('measurements');
    await db.delete('checklist_items');
    await db.delete('properties');
    expect((await db.query('properties')), isEmpty);

    final result = await svc.importFromString(json);
    expect(result.restoredRows, 4);
    expect((await db.query('properties')).length, 1);
    expect((await db.query('checklist_items')).first['label'], '日当たり');
    expect((await db.query('measurements')).first['value'], 42.5);
    expect((await db.query('photos')).first['path'], '/data/a.jpg');
    await db.close();
  });

  test('別アプリのバックアップは拒否される', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('{"app":"nebari","schema":1,"data":{}}'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });

  test('壊れた JSON は例外になる', () async {
    final db = await openTestDb();
    final svc = serviceFor(db);
    expect(
      () => svc.importFromString('not json'),
      throwsA(isA<BackupException>()),
    );
    await db.close();
  });
}
