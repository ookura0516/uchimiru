import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uchimiru/core/share/share_card_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('未マウントの boundaryKey では安全に false を返す', () async {
    final ok = await ShareCardHelper.shareBoundary(GlobalKey());
    expect(ok, false);
  });
}
