class Promotion {
  const Promotion({
    required this.code,
    required this.title,
    required this.description,
    required this.expiresAt,
    this.isApplied = false,
  });

  final String code;
  final String title;
  final String description;
  final DateTime expiresAt;
  final bool isApplied;

  Promotion copyWith({bool? isApplied}) => Promotion(
    code: code,
    title: title,
    description: description,
    expiresAt: expiresAt,
    isApplied: isApplied ?? this.isApplied,
  );
}

class WalletSummary {
  const WalletSummary({
    required this.creditBalance,
    required this.currencyCode,
    required this.promotions,
  });

  final int creditBalance;
  final String currencyCode;
  final List<Promotion> promotions;

  WalletSummary copyWith({int? creditBalance, List<Promotion>? promotions}) =>
      WalletSummary(
        creditBalance: creditBalance ?? this.creditBalance,
        currencyCode: currencyCode,
        promotions: promotions ?? this.promotions,
      );
}
