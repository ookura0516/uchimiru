import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../format.dart';
import '../../models/measurement.dart';
import '../../providers/uchimiru_provider.dart';

/// 駅から物件までの「実歩タイマー」。物件情報の徒歩◯分との差を測れる。
class WalkTimerScreen extends StatefulWidget {
  final String propertyId;
  final String station;
  const WalkTimerScreen(
      {super.key, required this.propertyId, this.station = ''});

  @override
  State<WalkTimerScreen> createState() => _WalkTimerScreenState();
}

class _WalkTimerScreenState extends State<WalkTimerScreen> {
  final _stopwatch = Stopwatch();
  Timer? _ticker;
  late final TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    _labelCtrl = TextEditingController(
        text: widget.station.isEmpty ? '駅→物件' : '${widget.station}→物件');
  }

  void _toggle() {
    setState(() {
      if (_stopwatch.isRunning) {
        _stopwatch.stop();
        _ticker?.cancel();
      } else {
        _stopwatch.start();
        _ticker = Timer.periodic(
            const Duration(milliseconds: 200), (_) => setState(() {}));
      }
    });
  }

  void _reset() {
    setState(() {
      _stopwatch.stop();
      _stopwatch.reset();
      _ticker?.cancel();
    });
  }

  Future<void> _save() async {
    _stopwatch.stop();
    _ticker?.cancel();
    final seconds = _stopwatch.elapsed.inSeconds;
    if (seconds == 0) return;
    final minutes = (seconds / 60).ceil();
    await context.read<UchimiruProvider>().addMeasurement(Measurement(
          id: '',
          propertyId: widget.propertyId,
          type: MeasurementType.walk,
          label: _labelCtrl.text.trim(),
          value: seconds.toDouble(),
          unit: '秒',
          memo: '実測 約$minutes分',
          createdAt: DateTime.now(),
        ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${formatDuration(seconds)} を記録しました')));
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final seconds = _stopwatch.elapsed.inSeconds;
    final running = _stopwatch.isRunning;
    return Scaffold(
      appBar: AppBar(title: const Text('駅からの実歩タイマー')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('改札を出たらスタート。物件に着いたら停止して、実際の徒歩時間を記録します。',
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5)),
            Expanded(
              child: Center(
                child: Text(
                  formatDuration(seconds),
                  style: TextStyle(
                      fontSize: 80,
                      fontFeatures: const [],
                      fontWeight: FontWeight.bold,
                      color: running ? scheme.primary : scheme.onSurface),
                ),
              ),
            ),
            TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(labelText: '計測ラベル'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh),
                    label: const Text('リセット'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.tonalIcon(
                    onPressed: _toggle,
                    icon: Icon(running ? Icons.pause : Icons.play_arrow),
                    label: Text(running ? '停止' : 'スタート'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: seconds == 0 ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('この時間を記録'),
              style:
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      ),
    );
  }
}
