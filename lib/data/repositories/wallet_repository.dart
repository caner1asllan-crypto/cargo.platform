import '../models/wallet.dart';

abstract interface class WalletRepository {
  Future<WalletSummary> getWalletSummary();
  Future<WalletSummary> applyPromotionCode(String code);
}
