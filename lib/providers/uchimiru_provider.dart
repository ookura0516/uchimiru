import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ookura_badges/ookura_badges.dart';
import 'package:uuid/uuid.dart';

import '../db/database_helper.dart';
import '../features/rewards/badge_sync.dart';
import '../features/rewards/widget_sync.dart';
import '../models/property.dart';
import '../models/checklist_item.dart';
import '../models/photo.dart';
import '../models/measurement.dart';
import '../models/initial_cost.dart';
import '../models/score_preferences.dart';

/// アプリ全体の状態管理。物件と、その配下のチェックリスト・写真・計測を扱う。
class UchimiruProvider extends ChangeNotifier {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  List<Property> _properties = [];
  List<Property> get properties => _properties;

  bool _loading = true;
  bool get loading => _loading;

  // ④称号: 直近の操作で新規解除された称号（UI が取り出して演出する）。
  List<Badge> _pendingUnlocks = const [];

  /// 新規解除された称号を取り出してクリアする。UI 側でダイアログ表示に使う。
  List<Badge> takePendingUnlocks() {
    final u = _pendingUnlocks;
    _pendingUnlocks = const [];
    return u;
  }

  Future<void> load() async {
    _properties = await _db.getProperties();
    await _loadCosts();
    await _loadScorePrefs();
    _loading = false;
    notifyListeners();
    await _syncRewards();
  }

  // ---- rewards (④称号 / ⑨Widget) ----

  /// いずれかの物件で到達したチェックリスト最高達成率（%・0〜100）。
  Future<int> _bestChecklistPercent() async {
    var best = 0;
    for (final p in _properties) {
      final items = await _db.getChecklist(p.id);
      if (items.isEmpty) continue;
      final done = items.where((e) => e.checked).length;
      final pct = (done * 100 / items.length).round();
      if (pct > best) best = pct;
    }
    return best;
  }

  /// 称号の網羅同期＋Widget publish。[recordAdded] 時は累計/連続も供給。
  /// 新規解除は _pendingUnlocks に積む。
  Future<void> _syncRewards({bool recordAdded = false}) async {
    final propertyCount = _properties.length;
    final bestPct = await _bestChecklistPercent();
    final unlocked = recordAdded
        ? onPropertyAdded(
            propertyCount: propertyCount, bestChecklistPercent: bestPct)
        : onRecordsChanged(
            propertyCount: propertyCount, bestChecklistPercent: bestPct);
    if (unlocked.isNotEmpty) {
      _pendingUnlocks = [..._pendingUnlocks, ...unlocked];
    }
    await publishUchimiruWidget(
        properties: _properties, bestChecklistPercent: bestPct);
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
    // ④称号: 内見記録を +1（累計/連続/網羅を供給し、新規解除を積む）。
    await _syncRewards(recordAdded: true);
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
    // 初期費用は物件テーブルの外にあるので、ここで一緒に始末する。
    _costs.remove(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_costKey(id));
    _properties = await _db.getProperties();
    await _syncRewards();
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
    // ④称号: チェック達成率の網羅を再同期（新規解除を積む）。
    await _syncRewards();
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
    await _syncRewards();
    notifyListeners();
  }

  Future<void> deleteChecklistItem(String id) async {
    await _db.deleteChecklistItem(id);
    await _syncRewards();
    notifyListeners();
  }

  // ---- 初期費用 ----
  //
  // 物件テーブルには持たせず、端末内の設定領域に物件IDで置く。既存DBの
  // マイグレーションを増やさずに済み、消したい人は物件ごと消せば消える。
  final Map<String, InitialCost> _costs = {};

  static String _costKey(String propertyId) => 'initial_cost_$propertyId';

  /// 起動時に全物件ぶんの初期費用を読む。
  Future<void> _loadCosts() async {
    final prefs = await SharedPreferences.getInstance();
    _costs.clear();
    for (final p in _properties) {
      final raw = prefs.getString(_costKey(p.id));
      if (raw == null) continue;
      _costs[p.id] = InitialCost.decode(raw);
    }
  }

  /// 物件の初期費用（未入力なら空）。
  InitialCost initialCost(String propertyId) =>
      _costs[propertyId] ?? InitialCost.empty;

  Future<void> saveInitialCost(String propertyId, InitialCost cost) async {
    _costs[propertyId] = cost;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_costKey(propertyId), cost.encode());
    notifyListeners();
  }

  // ---- 希望条件と重み（比較表の総合スコア） ----
  //
  // 物件ではなく利用者の好みなので、初期費用と同じく端末内の設定領域に
  // 1本だけ持つ。既存DBのマイグレーションは増やさない。
  ScorePreferences _scorePrefs = ScorePreferences.empty;
  ScorePreferences get scorePrefs => _scorePrefs;

  static const _scorePrefsKey = 'score_preferences';

  Future<void> _loadScorePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    _scorePrefs = ScorePreferences.decode(prefs.getString(_scorePrefsKey));
  }

  Future<void> saveScorePreferences(ScorePreferences value) async {
    _scorePrefs = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_scorePrefsKey, value.encode());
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

  /// 全物件の計測（振り返りグラフ用）。
  Future<List<Measurement>> allMeasurements() => _db.getAllMeasurements();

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
