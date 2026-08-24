import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/database_helper.dart';
import '../features/rewards/rewards_settings.dart';
import '../monetize/pro_upgrade_tile.dart';
import '../providers/uchimiru_provider.dart';
import '../services/db_backup_service.dart';
import 'score_preferences_sheet.dart';
import 'package:ookura_compat/ookura_compat.dart';

/// 物件・内見記録（SQLite）のバックアップ。
/// properties（親）→ checklist_items / measurements / photos（子）の親子順。
/// ※ photos は画像のファイルパスのみ保存（写真本体は端末内）のためメタデータのみ。
final _backupService = DbBackupService(
  appId: 'uchimiru',
  tables: ['properties', 'checklist_items', 'measurements', 'photos'],
  openDb: () => DatabaseHelper.instance.database,
);

/// 設定画面。Pro（広告非表示）アップグレードとアプリ情報を表示する。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _exportBackup(BuildContext context) async {
    try {
      await _backupService.share();
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('書き出しに失敗しました')));
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('バックアップから復元'),
        content: const Text(
            '現在の物件・内見記録はバックアップの内容で置き換えられます。よろしいですか？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('キャンセル')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('復元する')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (!context.mounted) return;
      final provider = context.read<UchimiruProvider>();
      final messenger = ScaffoldMessenger.of(context);
      final result = await _backupService.importViaPicker();
      if (result == null) return;
      await provider.load();
      messenger.showSnackBar(
          SnackBar(content: Text('バックアップを復元しました（${result.restoredRows} 件）')));
    } on BackupException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('復元に失敗しました')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const NoticeBanner(),
          const MoreAppsTile(),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Pro',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const ProUpgradeTile(),
          // 横断施策: 称号(④) / 今年のまとめ(⑥) / アプリロック(⑧)。
          const RewardsSettingsSection(),
          const Divider(height: 32),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('比較',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          ListTile(
            leading: Icon(Icons.tune, color: scheme.primary),
            title: const Text('希望条件と重み'),
            subtitle: const Text('予算・面積・徒歩・騒音の上限と優先度。\n比較表の「総合スコア」と◯△✕の色分けに使われます'),
            onTap: () => ScorePreferencesSheet.show(context),
          ),
          const Divider(height: 32),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('データ',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          ListTile(
            leading: Icon(Icons.ios_share, color: scheme.primary),
            title: const Text('バックアップを書き出す'),
            subtitle:
                const Text('物件・内見記録を JSON ファイルに保存・共有\n※写真は含まれません（端末内に残ります）'),
            onTap: () => _exportBackup(context),
          ),
          ListTile(
            leading:
                Icon(Icons.settings_backup_restore, color: scheme.primary),
            title: const Text('バックアップから復元'),
            subtitle: const Text('書き出したファイルを読み込んで復元'),
            onTap: () => _importBackup(context),
          ),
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
