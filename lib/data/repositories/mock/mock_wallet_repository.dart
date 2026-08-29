import '../../data_exception.dart';
import '../../models/wallet.dart';
import '../wallet_repository.dart';

class MockWalletRepository implements WalletRepository {
  MockWalletRepository({this.latency = Duration.zero});

  final Duration latency;
  WalletSummary _summary = WalletSummary(
    creditBalance: 250,
    currencyCode: 'TRY',
    promotions: <Promotion>[
      Promotion(
        code: 'VAN20',
        title: 'Van’a özel %20',
        description: 'İlk saatlik kiralamada demo indirimi.',
        expiresAt: DateTime.utc(2027, 1),
      ),
    ],
  );

  @override
  Future<WalletSummary> getWalletSummary() async {
    await Future<void>.delayed(latency);
    return _summary;
  }

  @override
  Future<WalletSummary> applyPromotionCode(String code) async {
    await Future<void>.delayed(latency);
    final normalized = code.trim().toUpperCase();
    final index = _summary.promotions.indexWhere(
      (Promotion promotion) => promotion.code == normalized,
    );
    if (index < 0) {
      throw const DataException(
        'Promosyon kodu bulunamadı.',
        code: 'promotion_not_found',
      );
    }
    final promotions = List<Promotion>.of(_summary.promotions);
    promotions[index] = promotions[index].copyWith(isApplied: true);
    _summary = _summary.copyWith(
      promotions: List<Promotion>.unmodifiable(promotions),
    );
    return _summary;
  }
}
