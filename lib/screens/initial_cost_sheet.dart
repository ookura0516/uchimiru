import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../format.dart';
import '../models/initial_cost.dart';
import '../models/property.dart';
import '../providers/uchimiru_provider.dart';

/// 初期費用の入力シート。家賃の◯ヶ月分をワンタップで入れられる。
class InitialCostSheet extends StatefulWidget {
  const InitialCostSheet({super.key, required this.property});
  final Property property;

  static Future<void> show(BuildContext context, Property property) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => InitialCostSheet(property: property),
    );
  }

  @override
  State<InitialCostSheet> createState() => _InitialCostSheetState();
}

class _InitialCostSheetState extends State<InitialCostSheet> {
  late final InitialCost _base =
      context.read<UchimiruProvider>().initialCost(widget.property.id);

  late final Map<String, TextEditingController> _c = {
    'deposit': _ctl(_base.deposit),
    'keyMoney': _ctl(_base.keyMoney),
    'agencyFee': _ctl(_base.agencyFee),
    'guaranteeFee': _ctl(_base.guaranteeFee),
    'keyExchange': _ctl(_base.keyExchange),
    'fireInsurance': _ctl(_base.fireInsurance),
    'cleaningFee': _ctl(_base.cleaningFee),
    'otherFee': _ctl(_base.otherFee),
    'renewalFee': _ctl(_base.renewalFee),
  };

  TextEditingController _ctl(int? v) =>
      TextEditingController(text: v?.toString() ?? '');

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  int? _v(String key) => int.tryParse(_c[key]!.text.replaceAll(',', ''));

  InitialCost get _current => InitialCost(
        deposit: _v('deposit'),
        keyMoney: _v('keyMoney'),
        agencyFee: _v('agencyFee'),
        guaranteeFee: _v('guaranteeFee'),
        keyExchange: _v('keyExchange'),
        fireInsurance: _v('fireInsurance'),
        cleaningFee: _v('cleaningFee'),
        otherFee: _v('otherFee'),
        renewalFee: _v('renewalFee'),
      );

  Future<void> _save() async {
    await context
        .read<UchimiruProvider>()
        .saveInitialCost(widget.property.id, _current);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final rent = widget.property.rent;
    final cost = _current;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('初期費用',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              rent == null
                  ? '家賃を登録すると「◯ヶ月分」で入力できます'
                  : '家賃 ${formatYen(rent)} / 月',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            _field('deposit', '敷金', rent, const [1, 2]),
            _field('keyMoney', '礼金', rent, const [1, 2]),
            _field('agencyFee', '仲介手数料', rent, const [0.55, 1.1]),
            _field('guaranteeFee', '保証会社', rent, const [0.5, 1]),
            _field('keyExchange', '鍵交換', null, const []),
            _field('fireInsurance', '火災保険', null, const []),
            _field('cleaningFee', '清掃費', null, const []),
            _field('otherFee', 'その他', null, const []),
            const Divider(height: 28),
            _field('renewalFee', '更新料（2年後）', rent, const [1]),
            const SizedBox(height: 16),
            _Summary(cost: cost, monthlyCost: widget.property.monthlyCost),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('保存')),
          ],
        ),
      ),
    );
  }

  Widget _field(String key, String label, int? rent, List<num> monthPresets) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: TextField(
              controller: _c[key],
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: label,
                suffixText: '円',
                isDense: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (rent != null)
            for (final m in monthPresets)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: ActionChip(
                  label: Text('${_monthLabel(m)}ヶ月'),
                  onPressed: () => setState(() {
                    _c[key]!.text =
                        '${InitialCost.monthsOf(rent, m.toDouble())}';
                  }),
                ),
              ),
        ],
      ),
    );
  }

  String _monthLabel(num m) =>
      m == m.roundToDouble() ? m.toInt().toString() : m.toString();
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cost, required this.monthlyCost});
  final InitialCost cost;
  final int? monthlyCost;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _line('入居時の総額', formatYen(cost.total), bold: true),
          const SizedBox(height: 6),
          _line(
            '2年間の総額',
            monthlyCost == null
                ? '家賃未入力'
                : formatYen(cost.twoYearTotal(monthlyCost)),
          ),
          const SizedBox(height: 4),
          Text('※ 入居時総額＋(家賃＋管理費)×24ヶ月＋更新料',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool bold = false}) => Row(
        children: [
          Text(label),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: bold ? 18 : 14,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      );
}
