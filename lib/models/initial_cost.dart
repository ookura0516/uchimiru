import 'dart:convert';

/// 入居時にかかる一時金の内訳。
///
/// 家賃だけを並べると「安い部屋」を選び損ねる。礼金ゼロで仲介手数料が満額の
/// 部屋と、礼金1ヶ月で手数料半額の部屋は、2年住むと順位が入れ替わることが
/// ある。ここでは物件ごとに実額を持ち、比較表に総額として出す。
class InitialCost {
  const InitialCost({
    this.deposit,
    this.keyMoney,
    this.agencyFee,
    this.guaranteeFee,
    this.keyExchange,
    this.fireInsurance,
    this.cleaningFee,
    this.otherFee,
    this.renewalFee,
  });

  /// 敷金（円）。退去時に戻ることがあるが、入居時には払う額として数える。
  final int? deposit;

  /// 礼金（円）。
  final int? keyMoney;

  /// 仲介手数料（円）。
  final int? agencyFee;

  /// 保証会社の初回保証料（円）。
  final int? guaranteeFee;

  /// 鍵交換代（円）。
  final int? keyExchange;

  /// 火災保険料（円・契約期間ぶん）。
  final int? fireInsurance;

  /// 室内清掃費（円）。
  final int? cleaningFee;

  /// その他（消毒料など、円）。
  final int? otherFee;

  /// 更新料（円）。2年総額にだけ効く。
  final int? renewalFee;

  static const InitialCost empty = InitialCost();

  List<int?> get _all => [
        deposit,
        keyMoney,
        agencyFee,
        guaranteeFee,
        keyExchange,
        fireInsurance,
        cleaningFee,
        otherFee,
      ];

  /// 1つでも入力されているか。空の物件を「0円」と見せないための判定。
  bool get hasAny => _all.any((v) => v != null) || renewalFee != null;

  /// 入居時に払う総額（更新料は含まない）。
  int get total => _all.fold(0, (sum, v) => sum + (v ?? 0));

  /// 2年住んだときの総額。[monthlyCost] は家賃＋管理費。
  ///
  /// 更新料は2年目の満了時に発生するものなので、24ヶ月ぶんの家賃には
  /// 足すが「2年住んで出る」場合に払うかは契約次第。ここでは入力された
  /// ぶんをそのまま足し、判断は利用者に委ねる。
  int twoYearTotal(int? monthlyCost) =>
      total + (monthlyCost ?? 0) * 24 + (renewalFee ?? 0);

  /// 家賃の◯ヶ月分プリセット。相場のワンタップ入力に使う。
  static int? monthsOf(int? rent, double months) =>
      rent == null ? null : (rent * months).round();

  InitialCost copyWith({
    int? deposit,
    int? keyMoney,
    int? agencyFee,
    int? guaranteeFee,
    int? keyExchange,
    int? fireInsurance,
    int? cleaningFee,
    int? otherFee,
    int? renewalFee,
  }) =>
      InitialCost(
        deposit: deposit ?? this.deposit,
        keyMoney: keyMoney ?? this.keyMoney,
        agencyFee: agencyFee ?? this.agencyFee,
        guaranteeFee: guaranteeFee ?? this.guaranteeFee,
        keyExchange: keyExchange ?? this.keyExchange,
        fireInsurance: fireInsurance ?? this.fireInsurance,
        cleaningFee: cleaningFee ?? this.cleaningFee,
        otherFee: otherFee ?? this.otherFee,
        renewalFee: renewalFee ?? this.renewalFee,
      );

  Map<String, Object?> toMap() => {
        'deposit': deposit,
        'keyMoney': keyMoney,
        'agencyFee': agencyFee,
        'guaranteeFee': guaranteeFee,
        'keyExchange': keyExchange,
        'fireInsurance': fireInsurance,
        'cleaningFee': cleaningFee,
        'otherFee': otherFee,
        'renewalFee': renewalFee,
      };

  factory InitialCost.fromMap(Map<String, Object?> m) => InitialCost(
        deposit: (m['deposit'] as num?)?.toInt(),
        keyMoney: (m['keyMoney'] as num?)?.toInt(),
        agencyFee: (m['agencyFee'] as num?)?.toInt(),
        guaranteeFee: (m['guaranteeFee'] as num?)?.toInt(),
        keyExchange: (m['keyExchange'] as num?)?.toInt(),
        fireInsurance: (m['fireInsurance'] as num?)?.toInt(),
        cleaningFee: (m['cleaningFee'] as num?)?.toInt(),
        otherFee: (m['otherFee'] as num?)?.toInt(),
        renewalFee: (m['renewalFee'] as num?)?.toInt(),
      );

  String encode() => jsonEncode(toMap());

  static InitialCost decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return empty;
      return InitialCost.fromMap(Map<String, Object?>.from(m));
    } on FormatException {
      return empty;
    }
  }
}
