import 'package:flutter_test/flutter_test.dart';
import 'package:uchimiru/models/initial_cost.dart';

void main() {
  group('InitialCost', () {
    test('an untouched cost is empty, not zero yen', () {
      expect(InitialCost.empty.hasAny, isFalse);
      expect(InitialCost.empty.total, 0);
    });

    test('total sums the move-in items and leaves the renewal fee out', () {
      const c = InitialCost(
        deposit: 80000,
        keyMoney: 80000,
        agencyFee: 88000,
        guaranteeFee: 40000,
        keyExchange: 16500,
        fireInsurance: 20000,
        cleaningFee: 33000,
        otherFee: 11000,
        renewalFee: 80000,
      );
      expect(c.total, 368500);
    });

    test('the two-year total adds 24 months of rent and the renewal fee', () {
      const c = InitialCost(deposit: 80000, renewalFee: 80000);
      expect(c.twoYearTotal(85000), 80000 + 85000 * 24 + 80000);
    });

    test('a missing monthly cost does not silently become zero rent', () {
      const c = InitialCost(deposit: 80000);
      // 家賃未入力のときは UI 側が「家賃未入力」を出す前提で、
      // 計算そのものは初期費用だけを返す。
      expect(c.twoYearTotal(null), 80000);
    });

    test('a renewal fee alone still counts as entered', () {
      expect(const InitialCost(renewalFee: 80000).hasAny, isTrue);
    });

    test('month presets scale the rent and round to yen', () {
      expect(InitialCost.monthsOf(80000, 1), 80000);
      expect(InitialCost.monthsOf(80000, 1.1), 88000);
      expect(InitialCost.monthsOf(85000, 0.55), 46750);
      expect(InitialCost.monthsOf(null, 1), isNull);
    });

    test('survives an encode/decode round trip', () {
      const c = InitialCost(deposit: 80000, agencyFee: 88000, renewalFee: 1);
      final back = InitialCost.decode(c.encode());
      expect(back.deposit, 80000);
      expect(back.agencyFee, 88000);
      expect(back.renewalFee, 1);
      expect(back.keyMoney, isNull);
    });

    test('decoding junk gives an empty cost instead of throwing', () {
      expect(InitialCost.decode(null).hasAny, isFalse);
      expect(InitialCost.decode('').hasAny, isFalse);
      expect(InitialCost.decode('not json').hasAny, isFalse);
    });
  });
}
