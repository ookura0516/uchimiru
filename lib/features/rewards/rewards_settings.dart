// うちみる — 横断施策の設定項目: 称号(④) / まとめ(⑥) / アプリロック(⑧)。
// 既存 UI を壊さないよう独立ファイルに分離し、設定リストへ差し込む。
import 'package:flutter/material.dart';
import 'package:ookura_applock/ookura_applock.dart';
import 'package:ookura_compat/ookura_compat.dart';
import 'package:ookura_sharecard/ookura_sharecard.dart';
import 'package:ookura_wrapped/ookura_wrapped.dart';
import 'package:provider/provider.dart';

import '../../providers/uchimiru_provider.dart';
import 'badges_screen.dart';
import 'wrapped_provider.dart';

/// 横断施策のタイル群（表示順）。設定リストへ挿入する。
class RewardsSettingsSection extends StatelessWidget {
  const RewardsSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Divider(height: 32),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('記録とごほうび',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
        _BadgesTile(), // ④称号
        _WrappedTile(), // ⑥今年のまとめ
        _AppLockTile(), // ⑧アプリロック
      ],
    );
  }
}

/// ④称号一覧への導線。
class _BadgesTile extends StatelessWidget {
  const _BadgesTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.emoji_events_outlined),
      title: const Text('称号'),
      subtitle: const Text('内見を重ねて称号を集める'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const BadgesScreen()),
      ),
    );
  }
}

/// ⑥今年のまとめ（Wrapped）。flag ゲート＋データ僅少ガードで表示可否を判定。
class _WrappedTile extends StatelessWidget {
  const _WrappedTile();

  @override
  Widget build(BuildContext context) {
    final properties = context.watch<UchimiruProvider>().properties;
    final year = DateTime.now().year;
    final module = WrappedModule(
      provider: UchimiruWrappedProvider(properties: properties),
      isEnabled: (y) =>
          OokuraCore.instance.flag('wrapped_$y', defaultValue: true),
      year: year,
      minCount: 3,
      stampFor: (i) =>
          'wrapped_${year}_${i}_${DateTime.now().microsecondsSinceEpoch}',
    );
    if (!module.shouldShowEntry) return const SizedBox.shrink();

    return ListTile(
      leading: const Icon(Icons.celebration_outlined),
      title: Text('$year年のまとめ'),
      subtitle: const Text('今年みた物件をふりかえる'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => module.open(
        context,
        ShareCardTheme.fromColorScheme(Theme.of(context).colorScheme),
        const CardFooter(appName: 'うちみる', hashtag: '#うちみる #内見'),
      ),
    );
  }
}

/// ⑧アプリロック（PIN＋生体）のトグル。
class _AppLockTile extends StatelessWidget {
  const _AppLockTile();

  @override
  Widget build(BuildContext context) {
    final controller = AppLockModule.instance?.controller;
    if (controller == null) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => SwitchListTile(
        secondary: const Icon(Icons.lock_outline),
        title: const Text('アプリロック'),
        subtitle: const Text('起動・復帰時に PIN / 生体認証で保護'),
        value: controller.isEnabled,
        onChanged: (on) async {
          if (on) {
            final pin = await _promptPin(context);
            if (pin != null && PinHasher.isValidPin(pin)) {
              await controller.setPin(pin);
            }
          } else {
            await controller.disableLock();
          }
        },
      ),
    );
  }

  Future<String?> _promptPin(BuildContext context) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新しいPIN（4〜6桁）'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: const InputDecoration(hintText: 'PIN'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('キャンセル')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('設定')),
        ],
      ),
    );
  }
}
