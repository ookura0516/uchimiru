import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:provider/provider.dart';

import '../../format.dart';
import '../../models/measurement.dart';
import '../../providers/uchimiru_provider.dart';

/// コンパスで「日当たり方角」を計測する。窓やベランダにスマホを向けて記録。
class CompassScreen extends StatefulWidget {
  final String propertyId;
  const CompassScreen({super.key, required this.propertyId});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  double? _heading;
  StreamSubscription? _sub;
  final _labelCtrl = TextEditingController(text: 'リビングの窓');

  @override
  void initState() {
    super.initState();
    final events = FlutterCompass.events;
    if (events != null) {
      _sub = events.listen((event) {
        if (mounted) setState(() => _heading = event.heading);
      });
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final h = _heading;
    if (h == null) return;
    final normalized = (h % 360 + 360) % 360;
    await context.read<UchimiruProvider>().addMeasurement(Measurement(
          id: '',
          propertyId: widget.propertyId,
          type: MeasurementType.compass,
          label: _labelCtrl.text.trim(),
          value: normalized,
          unit: '度',
          createdAt: DateTime.now(),
        ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${compassDirection(normalized)}向きを記録しました')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final heading = _heading;
    final available = FlutterCompass.events != null;
    return Scaffold(
      appBar: AppBar(title: const Text('日当たり方角')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('窓やベランダにスマホの上端を向けると、その方角がわかります。',
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5)),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: !available
                    ? const Text('この端末ではコンパスを利用できません')
                    : heading == null
                        ? const CircularProgressIndicator()
                        : _CompassDial(heading: heading),
              ),
            ),
            if (heading != null) ...[
              Text(
                '${compassDirection(heading)}向き',
                style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: scheme.primary),
              ),
              Text('${((heading % 360 + 360) % 360).toStringAsFixed(0)}°',
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(
                  labelText: '計測ラベル', hintText: '例: リビングの窓'),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: heading == null ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('この方角を記録'),
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompassDial extends StatelessWidget {
  final double heading;
  const _CompassDial({required this.heading});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outlineVariant, width: 2),
              color: scheme.surface,
            ),
          ),
          // 方位文字を回転させて常に北を上に保つ
          Transform.rotate(
            angle: -heading * math.pi / 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                _label('北', Alignment.topCenter, scheme.error),
                _label('南', Alignment.bottomCenter, scheme.onSurface),
                _label('東', Alignment.centerRight, scheme.onSurface),
                _label('西', Alignment.centerLeft, scheme.onSurface),
                Icon(Icons.navigation, size: 64, color: scheme.error),
              ],
            ),
          ),
          // 端末の向き（上端＝計測方向）
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child:
                  Icon(Icons.arrow_drop_up, size: 32, color: scheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text, Alignment alignment, Color color) => Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text(text,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 18, color: color)),
        ),
      );
}
