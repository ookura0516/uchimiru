import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../features/rewards/badge_share.dart';
import '../format.dart';
import '../models/checklist_item.dart';
import '../models/measurement.dart';
import '../models/photo.dart';
import '../models/property.dart';
import '../providers/uchimiru_provider.dart';
import 'property_edit_screen.dart';
import 'sensors/compass_screen.dart';
import 'sensors/noise_screen.dart';
import 'sensors/walk_timer_screen.dart';
import 'initial_cost_sheet.dart';

class PropertyDetailScreen extends StatelessWidget {
  final String propertyId;
  const PropertyDetailScreen({super.key, required this.propertyId});

  @override
  Widget build(BuildContext context) {
    return Consumer<UchimiruProvider>(
      builder: (context, provider, _) {
        final property = provider.propertyById(propertyId);
        if (property == null) {
          return const Scaffold(body: Center(child: Text('物件が見つかりません')));
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(property.name),
              actions: [
                IconButton(
                  tooltip: '編集',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            PropertyEditScreen(existing: property)),
                  ),
                ),
                IconButton(
                  tooltip: '削除',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _confirmDelete(context, provider, property),
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [
                  Tab(text: '基本情報'),
                  Tab(text: 'チェック'),
                  Tab(text: '写真'),
                  Tab(text: '計測'),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                _InfoTab(property: property),
                _ChecklistTab(propertyId: propertyId),
                _PhotosTab(propertyId: propertyId),
                _MeasureTab(property: property),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, UchimiruProvider provider,
      Property property) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('物件を削除'),
        content: Text('「${property.name}」とその記録をすべて削除します。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('削除')),
        ],
      ),
    );
    if (ok == true) {
      await provider.deleteProperty(property.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

// ---------------- 基本情報タブ ----------------
class _InfoTab extends StatelessWidget {
  final Property property;
  const _InfoTab({required this.property});

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('家賃', formatYen(property.rent)),
      ('管理費', formatYen(property.managementFee)),
      ('実質月額', formatYen(property.monthlyCost)),
      ('敷金', formatYen(property.deposit)),
      ('礼金', formatYen(property.keyMoney)),
      ('間取り', property.layout.isEmpty ? '—' : property.layout),
      ('専有面積', formatArea(property.area)),
      ('階数', property.floor.isEmpty ? '—' : property.floor),
      ('最寄駅', property.station.isEmpty ? '—' : property.station),
      ('駅徒歩', property.walkMinutes == null ? '—' : '${property.walkMinutes}分'),
      ('住所', property.address.isEmpty ? '—' : property.address),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          width: 88,
                          child: Text(rows[i].$1,
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant))),
                      Expanded(
                          child: Text(rows[i].$2,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _InitialCostCard(property: property),
        if (property.memo.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('メモ',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(property.memo, style: const TextStyle(height: 1.5)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------- チェックリストタブ ----------------
class _ChecklistTab extends StatefulWidget {
  final String propertyId;
  const _ChecklistTab({required this.propertyId});

  @override
  State<_ChecklistTab> createState() => _ChecklistTabState();
}

class _ChecklistTabState extends State<_ChecklistTab> {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UchimiruProvider>();
    return FutureBuilder<List<ChecklistItem>>(
      future: provider.checklist(widget.propertyId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snap.data!;
        final byCategory = <String, List<ChecklistItem>>{};
        for (final item in items) {
          byCategory.putIfAbsent(item.category, () => []).add(item);
        }
        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              for (final entry in byCategory.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
                  child: Text(entry.key,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary)),
                ),
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < entry.value.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        _ChecklistTile(
                          item: entry.value[i],
                          onChanged: () => setState(() {}),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
          floatingActionButton: FloatingActionButton.small(
            onPressed: () => _addItem(context),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  Future<void> _addItem(BuildContext context) async {
    final categoryCtrl = TextEditingController();
    final labelCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('チェック項目を追加'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: categoryCtrl,
              decoration:
                  const InputDecoration(labelText: 'カテゴリ', hintText: '室内・採光'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: labelCtrl,
              decoration: const InputDecoration(labelText: '項目名'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('追加')),
        ],
      ),
    );
    if (ok == true && labelCtrl.text.trim().isNotEmpty && context.mounted) {
      await context.read<UchimiruProvider>().addChecklistItem(
          widget.propertyId, categoryCtrl.text.trim(), labelCtrl.text.trim());
      setState(() {});
    }
  }
}

class _ChecklistTile extends StatelessWidget {
  final ChecklistItem item;
  final VoidCallback onChanged;
  const _ChecklistTile({required this.item, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<UchimiruProvider>();
    return Column(
      children: [
        CheckboxListTile(
          value: item.checked,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(item.label),
          subtitle: item.memo.isEmpty
              ? null
              : Text(item.memo,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
          secondary: IconButton(
            icon: const Icon(Icons.sticky_note_2_outlined, size: 20),
            tooltip: 'メモ',
            onPressed: () => _editMemo(context, provider),
          ),
          onChanged: (v) async {
            item.checked = v ?? false;
            await provider.updateChecklistItem(item);
            onChanged();
            // ④称号: チェック網羅で解除された称号があれば祝う。
            final unlocked = provider.takePendingUnlocks();
            if (context.mounted && unlocked.isNotEmpty) {
              await showBadgeUnlockDialog(context, unlocked);
            }
          },
        ),
      ],
    );
  }

  Future<void> _editMemo(
      BuildContext context, UchimiruProvider provider) async {
    final ctrl = TextEditingController(text: item.memo);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(item.label),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: '気づいたことをメモ'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('保存')),
        ],
      ),
    );
    if (ok == true) {
      item.memo = ctrl.text.trim();
      await provider.updateChecklistItem(item);
      onChanged();
    }
  }
}

// ---------------- 写真タブ ----------------
class _PhotosTab extends StatefulWidget {
  final String propertyId;
  const _PhotosTab({required this.propertyId});

  @override
  State<_PhotosTab> createState() => _PhotosTabState();
}

class _PhotosTabState extends State<_PhotosTab> {
  final _picker = ImagePicker();

  Future<void> _add(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final photosDir = Directory(p.join(dir.path, 'photos'));
    if (!photosDir.existsSync()) photosDir.createSync(recursive: true);
    final ext = p.extension(picked.path);
    final dest = p.join(photosDir.path,
        '${DateTime.now().microsecondsSinceEpoch}$ext');
    await File(picked.path).copy(dest);
    if (!mounted) return;
    await context
        .read<UchimiruProvider>()
        .addPhoto(widget.propertyId, dest);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UchimiruProvider>();
    return Scaffold(
      body: FutureBuilder<List<Photo>>(
        future: provider.photos(widget.propertyId),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final photos = snap.data!;
          if (photos.isEmpty) {
            return Center(
              child: Text('写真がありません\n右下のボタンで追加',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: photos.length,
            itemBuilder: (context, i) =>
                _PhotoCard(photo: photos[i], onChanged: () => setState(() {})),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showModalBottomSheet(
          context: context,
          builder: (_) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('カメラで撮影'),
                  onTap: () {
                    Navigator.pop(context);
                    _add(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('ライブラリから選択'),
                  onTap: () {
                    Navigator.pop(context);
                    _add(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        ),
        child: const Icon(Icons.add_a_photo_outlined),
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final Photo photo;
  final VoidCallback onChanged;
  const _PhotoCard({required this.photo, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<UchimiruProvider>();
    final file = File(photo.path);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => _editCaption(context, provider),
              child: file.existsSync()
                  ? Image.file(file, fit: BoxFit.cover)
                  : Container(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    photo.caption.isEmpty ? 'タップでメモ' : photo.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        color: photo.caption.isEmpty
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : null),
                  ),
                ),
                InkWell(
                  onTap: () async {
                    await provider.deletePhoto(photo.id);
                    if (file.existsSync()) file.deleteSync();
                    onChanged();
                  },
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.delete_outline, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editCaption(
      BuildContext context, UchimiruProvider provider) async {
    final ctrl = TextEditingController(text: photo.caption);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('写真メモ'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: '例: リビングから北側の窓'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('保存')),
        ],
      ),
    );
    if (ok == true) {
      photo.caption = ctrl.text.trim();
      await provider.updatePhoto(photo);
      onChanged();
    }
  }
}

// ---------------- 計測（センサー）タブ ----------------
class _MeasureTab extends StatefulWidget {
  final Property property;
  const _MeasureTab({required this.property});

  @override
  State<_MeasureTab> createState() => _MeasureTabState();
}

class _MeasureTabState extends State<_MeasureTab> {
  String get _pid => widget.property.id;

  Future<void> _openTool(MeasurementType type) async {
    Widget? tool;
    switch (type) {
      case MeasurementType.compass:
        tool = CompassScreen(propertyId: _pid);
        break;
      case MeasurementType.noise:
        tool = NoiseScreen(propertyId: _pid);
        break;
      case MeasurementType.walk:
        tool = WalkTimerScreen(
            propertyId: _pid, station: widget.property.station);
        break;
      case MeasurementType.signal:
        await _signalDialog();
        return;
    }
    if (!mounted) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => tool!));
    if (mounted) setState(() {});
  }

  Future<void> _signalDialog() async {
    final labelCtrl = TextEditingController(text: '室内');
    int bars = 3;
    final carrierCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('電波強度メモ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: labelCtrl,
                decoration: const InputDecoration(
                    labelText: '場所', hintText: '室内 / 玄関 / ベランダ'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: carrierCtrl,
                decoration: const InputDecoration(
                    labelText: 'キャリア（任意）', hintText: 'docomo など'),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    onPressed: () => setLocal(() => bars = i),
                    icon: Icon(
                      i <= bars
                          ? Icons.signal_cellular_alt
                          : Icons.signal_cellular_alt_outlined,
                      color: i <= bars
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                  ),
                ),
              ),
              Text('アンテナ $bars/4',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('キャンセル')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('保存')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      await context.read<UchimiruProvider>().addMeasurement(Measurement(
            id: '',
            propertyId: _pid,
            type: MeasurementType.signal,
            label: labelCtrl.text.trim(),
            value: bars.toDouble(),
            unit: '段階',
            memo: carrierCtrl.text.trim(),
            createdAt: DateTime.now(),
          ));
      setState(() {});
    }
  }

  String _displayValue(Measurement m) {
    switch (m.type) {
      case MeasurementType.noise:
        return '${m.value.toStringAsFixed(0)} dB（${noiseLabel(m.value)}）';
      case MeasurementType.compass:
        return '${compassDirection(m.value)}向き（${m.value.toStringAsFixed(0)}°）';
      case MeasurementType.walk:
        return formatDuration(m.value.round());
      case MeasurementType.signal:
        return 'アンテナ ${m.value.toStringAsFixed(0)}/4';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UchimiruProvider>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
      children: [
        Padding(
          padding: const EdgeInsets.all(4),
          child: Text('スマホのセンサーで内見を記録',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary)),
        ),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _ToolButton(
                icon: Icons.explore_outlined,
                label: '日当たり方角\n（コンパス）',
                onTap: () => _openTool(MeasurementType.compass)),
            _ToolButton(
                icon: Icons.mic_none_outlined,
                label: '騒音測定\n（マイク）',
                onTap: () => _openTool(MeasurementType.noise)),
            _ToolButton(
                icon: Icons.directions_walk,
                label: '駅から実歩\n（タイマー）',
                onTap: () => _openTool(MeasurementType.walk)),
            _ToolButton(
                icon: Icons.signal_cellular_alt,
                label: '電波強度\n（メモ）',
                onTap: () => _openTool(MeasurementType.signal)),
          ],
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<Measurement>>(
          future: provider.measurements(_pid),
          builder: (context, snap) {
            final list = snap.data ?? [];
            if (list.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text('まだ計測がありません',
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant)),
                ),
              );
            }
            final sorted = [...list]
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return Column(
              children: [
                for (final m in sorted)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(_iconFor(m.type)),
                      title: Text(_displayValue(m),
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text([
                        m.type.label,
                        if (m.label.isNotEmpty) m.label,
                        if (m.memo.isNotEmpty) m.memo,
                        dateFormat.format(m.createdAt),
                      ].join('・')),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () async {
                          await provider.deleteMeasurement(m.id);
                          setState(() {});
                        },
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  IconData _iconFor(MeasurementType type) {
    switch (type) {
      case MeasurementType.noise:
        return Icons.mic_none_outlined;
      case MeasurementType.compass:
        return Icons.explore_outlined;
      case MeasurementType.walk:
        return Icons.directions_walk;
      case MeasurementType.signal:
        return Icons.signal_cellular_alt;
    }
  }
}

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ToolButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: scheme.onPrimaryContainer),
              const SizedBox(height: 8),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: scheme.onPrimaryContainer)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 初期費用の要約カード。未入力なら入力への入口だけを見せる。
class _InitialCostCard extends StatelessWidget {
  const _InitialCostCard({required this.property});
  final Property property;

  @override
  Widget build(BuildContext context) {
    final cost = context.watch<UchimiruProvider>().initialCost(property.id);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => InitialCostSheet.show(context, property),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('初期費用',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Icon(Icons.edit_outlined,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 8),
              if (!cost.hasAny)
                Text('敷金・礼金・仲介手数料などを入れると、入居時の総額と2年総額を出します。',
                    style: Theme.of(context).textTheme.bodySmall)
              else ...[
                Row(
                  children: [
                    const Text('入居時'),
                    const Spacer(),
                    Text(formatYen(cost.total),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text('2年総額'),
                    const Spacer(),
                    Text(property.monthlyCost == null
                        ? '家賃未入力'
                        : formatYen(cost.twoYearTotal(property.monthlyCost))),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
