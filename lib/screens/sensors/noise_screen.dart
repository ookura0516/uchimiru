import 'dart:async';

import 'package:flutter/material.dart';
import 'package:noise_meter/noise_meter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../format.dart';
import '../../models/measurement.dart';
import '../../providers/uchimiru_provider.dart';

/// マイクで簡易騒音測定（相対 dB）。室内・窓際などで数十秒測って記録する。
class NoiseScreen extends StatefulWidget {
  final String propertyId;
  const NoiseScreen({super.key, required this.propertyId});

  @override
  State<NoiseScreen> createState() => _NoiseScreenState();
}

class _NoiseScreenState extends State<NoiseScreen> {
  NoiseMeter? _meter;
  StreamSubscription<NoiseReading>? _sub;
  bool _recording = false;
  double _current = 0;
  double _max = 0;
  double _sum = 0;
  int _count = 0;
  String? _error;
  final _labelCtrl = TextEditingController(text: '室内');

  double get _avg => _count == 0 ? 0 : _sum / _count;

  Future<void> _toggle() async {
    if (_recording) {
      await _stop();
    } else {
      await _start();
    }
  }

  Future<void> _start() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      setState(() => _error = 'マイクの使用が許可されていません。設定から許可してください。');
      return;
    }
    setState(() {
      _error = null;
      _current = 0;
      _max = 0;
      _sum = 0;
      _count = 0;
    });
    try {
      _meter ??= NoiseMeter();
      _sub = _meter!.noise.listen((reading) {
        final db = reading.meanDecibel;
        if (db.isNaN || db.isInfinite) return;
        setState(() {
          _current = db;
          if (db > _max) _max = db;
          _sum += db;
          _count++;
        });
      }, onError: (e) {
        setState(() {
          _error = '測定エラー: $e';
          _recording = false;
        });
      });
      setState(() => _recording = true);
    } catch (e) {
      setState(() => _error = '測定を開始できませんでした: $e');
    }
  }

  Future<void> _stop() async {
    await _sub?.cancel();
    _sub = null;
    setState(() => _recording = false);
  }

  Future<void> _save() async {
    await _stop();
    if (_count == 0 || !mounted) return;
    await context.read<UchimiruProvider>().addMeasurement(Measurement(
          id: '',
          propertyId: widget.propertyId,
          type: MeasurementType.noise,
          label: _labelCtrl.text.trim(),
          value: _avg,
          unit: 'dB',
          memo: '最大${_max.toStringAsFixed(0)}dB',
          createdAt: DateTime.now(),
        ));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('平均${_avg.toStringAsFixed(0)}dBを記録しました')));
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _labelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('騒音測定')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('マイクで周囲の音の大きさを測ります。測定値は機種により多少前後する相対値です。',
                style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5)),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_current.toStringAsFixed(0),
                        style: TextStyle(
                            fontSize: 88,
                            fontWeight: FontWeight.bold,
                            color: _recording
                                ? scheme.primary
                                : scheme.onSurfaceVariant)),
                    Text('dB（相対）',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    if (_count > 0)
                      Text(
                          '平均 ${_avg.toStringAsFixed(0)} ／ 最大 ${_max.toStringAsFixed(0)} dB',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    if (_recording)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(noiseLabel(_current),
                            style: TextStyle(color: scheme.primary)),
                      ),
                  ],
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!,
                    style: TextStyle(color: scheme.error)),
              ),
            TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(
                  labelText: '計測ラベル', hintText: '例: 室内 / 窓を開けて'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _toggle,
                    icon: Icon(_recording ? Icons.stop : Icons.mic),
                    label: Text(_recording ? '停止' : '測定開始'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _count == 0 ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('記録'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
