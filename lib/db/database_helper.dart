import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/property.dart';
import '../models/checklist_item.dart';
import '../models/photo.dart';
import '../models/measurement.dart';

/// 完全ローカル保存（sqflite）。サーバーは持たない。
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'uchimiru.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE properties (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        address TEXT,
        rent INTEGER,
        managementFee INTEGER,
        deposit INTEGER,
        keyMoney INTEGER,
        layout TEXT,
        area REAL,
        floor TEXT,
        station TEXT,
        walkMinutes INTEGER,
        rating INTEGER,
        memo TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE checklist_items (
        id TEXT PRIMARY KEY,
        propertyId TEXT NOT NULL,
        category TEXT NOT NULL,
        label TEXT NOT NULL,
        checked INTEGER NOT NULL DEFAULT 0,
        score INTEGER NOT NULL DEFAULT 0,
        memo TEXT,
        sortOrder INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE photos (
        id TEXT PRIMARY KEY,
        propertyId TEXT NOT NULL,
        path TEXT NOT NULL,
        caption TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE measurements (
        id TEXT PRIMARY KEY,
        propertyId TEXT NOT NULL,
        type TEXT NOT NULL,
        label TEXT,
        value REAL NOT NULL,
        unit TEXT,
        memo TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (propertyId) REFERENCES properties (id) ON DELETE CASCADE
      )
    ''');
  }

  // ---- properties ----
  Future<List<Property>> getProperties() async {
    final db = await database;
    final rows = await db.query('properties', orderBy: 'createdAt DESC');
    return rows.map(Property.fromMap).toList();
  }

  Future<void> insertProperty(Property property) async {
    final db = await database;
    await db.insert('properties', property.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateProperty(Property property) async {
    final db = await database;
    await db.update('properties', property.toMap(),
        where: 'id = ?', whereArgs: [property.id]);
  }

  Future<void> deleteProperty(String id) async {
    final db = await database;
    await db.delete('properties', where: 'id = ?', whereArgs: [id]);
  }

  // ---- checklist ----
  Future<List<ChecklistItem>> getChecklist(String propertyId) async {
    final db = await database;
    final rows = await db.query('checklist_items',
        where: 'propertyId = ?', whereArgs: [propertyId], orderBy: 'sortOrder ASC');
    return rows.map(ChecklistItem.fromMap).toList();
  }

  Future<void> insertChecklistItems(List<ChecklistItem> items) async {
    final db = await database;
    final batch = db.batch();
    for (final item in items) {
      batch.insert('checklist_items', item.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> updateChecklistItem(ChecklistItem item) async {
    final db = await database;
    await db.update('checklist_items', item.toMap(),
        where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> deleteChecklistItem(String id) async {
    final db = await database;
    await db.delete('checklist_items', where: 'id = ?', whereArgs: [id]);
  }

  // ---- photos ----
  Future<List<Photo>> getPhotos(String propertyId) async {
    final db = await database;
    final rows = await db.query('photos',
        where: 'propertyId = ?', whereArgs: [propertyId], orderBy: 'createdAt ASC');
    return rows.map(Photo.fromMap).toList();
  }

  Future<void> insertPhoto(Photo photo) async {
    final db = await database;
    await db.insert('photos', photo.toMap());
  }

  Future<void> updatePhoto(Photo photo) async {
    final db = await database;
    await db.update('photos', photo.toMap(),
        where: 'id = ?', whereArgs: [photo.id]);
  }

  Future<void> deletePhoto(String id) async {
    final db = await database;
    await db.delete('photos', where: 'id = ?', whereArgs: [id]);
  }

  // ---- measurements ----
  Future<List<Measurement>> getMeasurements(String propertyId) async {
    final db = await database;
    final rows = await db.query('measurements',
        where: 'propertyId = ?', whereArgs: [propertyId], orderBy: 'createdAt ASC');
    return rows.map(Measurement.fromMap).toList();
  }

  /// 全物件の計測を一括取得（振り返りグラフ用）。
  Future<List<Measurement>> getAllMeasurements() async {
    final db = await database;
    final rows = await db.query('measurements', orderBy: 'createdAt ASC');
    return rows.map(Measurement.fromMap).toList();
  }

  Future<void> insertMeasurement(Measurement m) async {
    final db = await database;
    await db.insert('measurements', m.toMap());
  }

  Future<void> deleteMeasurement(String id) async {
    final db = await database;
    await db.delete('measurements', where: 'id = ?', whereArgs: [id]);
  }
}
