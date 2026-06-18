import 'package:flutter/material.dart';

import '../monetize/pro_upgrade_tile.dart';

/// 設定画面。Pro（広告非表示）アップグレードとアプリ情報を表示する。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Pro',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const ProUpgradeTile(),
          const Divider(height: 32),
          ListTile(
            leading: Icon(Icons.info_outline, color: scheme.primary),
            title: const Text('うちみる'),
            subtitle: const Text(
                '内見の記録・比較を端末内だけで管理する賃貸・物件内見チェッカー。\n'
                '写真・センサーデータはすべて端末内のみに保存されます。'),
          ),
        ],
      ),
    );
  }
}
