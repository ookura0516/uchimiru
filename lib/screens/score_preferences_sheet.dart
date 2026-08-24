import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/score_preferences.dart';
import '../providers/uchimiru_provider.dart';

/// 希望条件（上限）と重みの入力シート。比較表の総合スコアに反映される。
class ScorePreferencesSheet extends StatefulWidget {
  const ScorePreferencesSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const ScorePreferencesSheet(),
    );
  }

  @override
  State<ScorePreferencesSheet> createState() => _ScorePreferencesSheetState();
}

class _ScorePreferencesSheetState extends State<ScorePreferencesSheet> {
  late final ScorePreferences _base =
      context.read<UchimiruProvider>().scorePrefs;

  late final _budget = TextEditingController(
      text: _base.budgetMax?.toString() ?? '');
  late final _area = TextEditingController(text: _base.areaMin?.toString() ?? '');
  late final _walk = TextEditingController(text: _base.walkMax?.toString() ?? '');
  late final _noise =
      TextEditingController(text: _base.noiseMax?.toString() ?? '');

  late int _budgetWeight = _base.budgetWeight;
  late int _areaWeight = _base.areaWeight;
  late int _walkWeight = _base.walkWeight;
  late int _noiseWeight = _base.noiseWeight;

  @override
  void dispose() {
    _budget.dispose();
    _area.dispose();
    _walk.dispose();
    _noise.dispose();
    super.dispose();
  }

  ScorePreferences get _current => ScorePreferences(
        budgetMax: int.tryParse(_budget.text.replaceAll(',', '')),
        areaMin: double.tryParse(_area.text),
        walkMax: int.tryParse(_walk.text),
        noiseMax: int.tryParse(_noise.text),
        budgetWeight: _budgetWeight,
        areaWeight: _areaWeight,
        walkWeight: _walkWeight,
        noiseWeight: _noiseWeight,
      );

  Future<void> _save() async {
    await context.read<UchimiruProvider>().saveScorePreferences(_current);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('希望条件と重み',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '入力した条件だけで総合スコア（◯=100・△=50・✕=0 の加重平均）を採点します。\n'
              'こだわらない項目は空欄のままでOK。',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _criterion(
              controller: _budget,
              label: '予算上限（家賃＋管理費）',
              suffix: '円/月',
              weight: _budgetWeight,
              onWeight: (w) => setState(() => _budgetWeight = w),
            ),
            _criterion(
              controller: _area,
              label: '最低面積',
              suffix: '㎡',
              decimal: true,
              weight: _areaWeight,
              onWeight: (w) => setState(() => _areaWeight = w),
            ),
            _criterion(
              controller: _walk,
              label: '駅徒歩の上限',
              suffix: '分',
              weight: _walkWeight,
              onWeight: (w) => setState(() => _walkWeight = w),
            ),
            _criterion(
              controller: _noise,
              label: '騒音の上限（目安: 40=静か / 55=やや静か）',
              suffix: 'dB',
              weight: _noiseWeight,
              onWeight: (w) => setState(() => _noiseWeight = w),
            ),
            const SizedBox(height: 8),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }

  Widget _criterion({
    required TextEditingController controller,
    required String label,
    required String suffix,
    required int weight,
    required ValueChanged<int> onWeight,
    bool decimal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.numberWithOptions(decimal: decimal),
              inputFormatters: [
                if (decimal)
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                else
                  FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                labelText: label,
                suffixText: suffix,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('低')),
              ButtonSegment(value: 2, label: Text('中')),
              ButtonSegment(value: 3, label: Text('高')),
            ],
            selected: {weight},
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onSelectionChanged: (s) => onWeight(s.first),
          ),
        ],
      ),
    );
  }
}
