import 'package:flutter/material.dart';

import 'iap_service.dart';

/// 設定画面などに置く「Pro（広告非表示）」セクション。
/// 状態管理に依存せず、購入済みなら自動でサンクスメッセージに切り替わる。
class ProUpgradeTile extends StatelessWidget {
  const ProUpgradeTile({super.key, this.accentColor});

  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final iap = IapService.instance;
    final accent = accentColor ?? Theme.of(context).colorScheme.primary;
    return ValueListenableBuilder<bool>(
      valueListenable: iap.isPro,
      builder: (context, isPro, _) {
        if (isPro) {
          return ListTile(
            leading: Icon(Icons.verified, color: accent),
            title: const Text('Pro をご利用中'),
            subtitle: const Text('広告は表示されません。ありがとうございます！'),
          );
        }
        final priceLabel = iap.product?.price;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.workspace_premium, color: accent),
              title: const Text('Pro にアップグレード（広告を消す）'),
              subtitle: Text(
                priceLabel != null ? '$priceLabel・買い切り' : '広告を非表示にできます',
              ),
              trailing: FilledButton(
                onPressed: () async {
                  final ok = await iap.buyPro();
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('購入を開始できませんでした')),
                    );
                  }
                },
                child: const Text('購入'),
              ),
            ),
            TextButton(
              onPressed: () => iap.restore(),
              child: const Text('購入を復元'),
            ),
          ],
        );
      },
    );
  }
}
