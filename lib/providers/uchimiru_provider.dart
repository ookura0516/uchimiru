import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../models/property.dart';
import '../models/checklist_item.dart';
import '../models/photo.dart';
import '../models/measurement.dart';

/// アプリ全体の状態管理。物件と、その配下のチェックリスト・写真・計測を扱う。
class UchimiruProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  List<Property> _properties = [];
  List<Property> get properties => _properties;

  bool _loading = true;
  bool get loading => _loading;

  Future<void> load() async {
    _properties = await _db.getProperties();
    _loading = false;
    notifyListeners();
  }

  // ---- properties ----
  Future<Property> addProperty(Property base) async {
    final property = Property(
      id: _uuid.v4(),
      name: base.name,
      address: base.address,
      rent: base.rent,
      managementFee: base.managementFee,
      deposit: base.deposit,
      keyMoney: base.keyMoney,
      layout: base.layout,
      area: base.area,
      floor: base.floor,
      station: base.station,
      walkMinutes: base.walkMinutes,
      rating: base.rating,
      memo: base.memo,
      createdAt: DateTime.now(),
    );
    await _db.insertProperty(property);

    // 標準チェックリストを投入。
    final items = <ChecklistItem>[];
    var order = 0;
    kDefaultChecklist.forEach((category, labels) {
      for (final label in labels) {
        items.add(ChecklistItem(
          id: _uuid.v4(),
          propertyId: property.id,
          category: category,
          label: label,
          sortOrder: order++,
        ));
      }
    });
    await _db.insertChecklistItems(items);

    _properties = await _db.getProperties();
    notifyListeners();
    return property;
  }

  Future<void> updateProperty(Property property) async {
    await _db.updateProperty(property);
    _properties = await _db.getProperties();
    notifyListeners();
  }

  Future<void> deleteProperty(String id) async {
    await _db.deleteProperty(id);
    _properties = await _db.getProperties();
    notifyListeners();
  }

  Property? propertyById(String id) {
    for (final prop in _properties) {
      if (prop.id == id) return prop;
    }
    return null;
  }

  // ---- checklist ----
  Future<List<ChecklistItem>> checklist(String propertyId) =>
      _db.getChecklist(propertyId);

  Future<void> updateChecklistItem(ChecklistItem item) async {
    await _db.updateChecklistItem(item);
    notifyListeners();
  }

  Future<void> addChecklistItem(
      String propertyId, String category, String label) async {
    final existing = await _db.getChecklist(propertyId);
    final maxOrder =
        existing.fold<int>(0, (m, e) => e.sortOrder > m ? e.sortOrder : m);
    await _db.insertChecklistItems([
      ChecklistItem(
        id: _uuid.v4(),
        propertyId: propertyId,
        category: category.isEmpty ? 'その他' : category,
        label: label,
        sortOrder: maxOrder + 1,
      )
    ]);
    notifyListeners();
  }

  Future<void> deleteChecklistItem(String id) async {
    await _db.deleteChecklistItem(id);
    notifyListeners();
  }

  /// チェックリストの達成率（0.0〜1.0）。比較表・カードで使う。
  Future<double> checklistProgress(String propertyId) async {
    final items = await _db.getChecklist(propertyId);
    if (items.isEmpty) return 0;
    final done = items.where((e) => e.checked).length;
    return done / items.length;
  }

  // ---- photos ----
  Future<List<Photo>> photos(String propertyId) => _db.getPhotos(propertyId);

  Future<void> addPhoto(String propertyId, String path,
      {String caption = ''}) async {
    await _db.insertPhoto(Photo(
      id: _uuid.v4(),
      propertyId: propertyId,
      path: path,
      caption: caption,
      createdAt: DateTime.now(),
    ));
    notifyListeners();
  }

  Future<void> updatePhoto(Photo photo) async {
    await _db.updatePhoto(photo);
    notifyListeners();
  }

  Future<void> deletePhoto(String id) async {
    await _db.deletePhoto(id);
    notifyListeners();
  }

  // ---- measurements ----
  Future<List<Measurement>> measurements(String propertyId) =>
      _db.getMeasurements(propertyId);

  Future<void> addMeasurement(Measurement m) async {
    await _db.insertMeasurement(Measurement(
      id: _uuid.v4(),
      propertyId: m.propertyId,
      type: m.type,
      label: m.label,
      value: m.value,
      unit: m.unit,
      memo: m.memo,
      createdAt: DateTime.now(),
    ));
    notifyListeners();
  }

  Future<void> deleteMeasurement(String id) async {
    await _db.deleteMeasurement(id);
    notifyListeners();
  }

  /// 指定種別の最新計測（比較表で代表値として表示）。
  Future<Measurement?> latestMeasurement(
      String propertyId, MeasurementType type) async {
    final all = await _db.getMeasurements(propertyId);
    final filtered = all.where((m) => m.type == type).toList();
    if (filtered.isEmpty) return null;
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered.first;
  }
}
