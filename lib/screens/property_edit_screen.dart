import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../features/rewards/badge_share.dart';
import '../models/property.dart';
import '../monetize/ad_service.dart';
import '../providers/uchimiru_provider.dart';

/// 物件の新規追加・編集フォーム。
class PropertyEditScreen extends StatefulWidget {
  final Property? existing;
  const PropertyEditScreen({super.key, this.existing});

  @override
  State<PropertyEditScreen> createState() => _PropertyEditScreenState();
}

class _PropertyEditScreenState extends State<PropertyEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _rent;
  late final TextEditingController _mgmt;
  late final TextEditingController _deposit;
  late final TextEditingController _keyMoney;
  late final TextEditingController _layout;
  late final TextEditingController _area;
  late final TextEditingController _floor;
  late final TextEditingController _station;
  late final TextEditingController _walk;
  late final TextEditingController _memo;
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _address = TextEditingController(text: e?.address ?? '');
    _rent = TextEditingController(text: e?.rent?.toString() ?? '');
    _mgmt = TextEditingController(text: e?.managementFee?.toString() ?? '');
    _deposit = TextEditingController(text: e?.deposit?.toString() ?? '');
    _keyMoney = TextEditingController(text: e?.keyMoney?.toString() ?? '');
    _layout = TextEditingController(text: e?.layout ?? '');
    _area = TextEditingController(text: e?.area?.toString() ?? '');
    _floor = TextEditingController(text: e?.floor ?? '');
    _station = TextEditingController(text: e?.station ?? '');
    _walk = TextEditingController(text: e?.walkMinutes?.toString() ?? '');
    _memo = TextEditingController(text: e?.memo ?? '');
    _rating = e?.rating ?? 0;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _address, _rent, _mgmt, _deposit, _keyMoney,
      _layout, _area, _floor, _station, _walk, _memo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int? _toInt(TextEditingController c) {
    final t = c.text.trim().replaceAll(',', '');
    return t.isEmpty ? null : int.tryParse(t);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<UchimiruProvider>();
    final e = widget.existing;
    final base = Property(
      id: e?.id ?? '',
      name: _name.text.trim(),
      address: _address.text.trim(),
      rent: _toInt(_rent),
      managementFee: _toInt(_mgmt),
      deposit: _toInt(_deposit),
      keyMoney: _toInt(_keyMoney),
      layout: _layout.text.trim(),
      area: double.tryParse(_area.text.trim()),
      floor: _floor.text.trim(),
      station: _station.text.trim(),
      walkMinutes: _toInt(_walk),
      rating: _rating,
      memo: _memo.text.trim(),
      createdAt: e?.createdAt ?? DateTime.now(),
    );
    if (e == null) {
      await provider.addProperty(base);
    } else {
      await provider.updateProperty(base);
    }
    // ④称号: この操作で解除された称号があれば祝う。
    final unlocked = provider.takePendingUnlocks();
    if (mounted && unlocked.isNotEmpty) {
      await showBadgeUnlockDialog(context, unlocked);
    }
    AdService.instance.maybeShowInterstitial();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? '物件を編集' : '物件を追加')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                  labelText: '物件名 / 部屋番号 *', hintText: '例: ○○ハイツ 301'),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '物件名を入力してください' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _address,
              decoration: const InputDecoration(labelText: '住所'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: _numField(_rent, '家賃（円/月）'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _numField(_mgmt, '管理費（円/月）'),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _numField(_deposit, '敷金（円）')),
              const SizedBox(width: 12),
              Expanded(child: _numField(_keyMoney, '礼金（円）')),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _layout,
                  decoration: const InputDecoration(
                      labelText: '間取り', hintText: '1LDK'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _area,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  decoration: const InputDecoration(
                      labelText: '専有面積（㎡）', hintText: '25.5'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _floor,
                  decoration: const InputDecoration(
                      labelText: '階数', hintText: '3/8'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _numField(_walk, '駅徒歩（分）')),
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _station,
              decoration: const InputDecoration(
                  labelText: '最寄駅', hintText: '例: ○○線 △△駅'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('総合評価',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                ...List.generate(
                  5,
                  (i) => IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _rating = i + 1),
                    icon: Icon(
                      i < _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _memo,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'メモ', alignLabelWithHint: true),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(isEdit ? '更新する' : '追加する'),
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numField(TextEditingController c, String label) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
      );
}
