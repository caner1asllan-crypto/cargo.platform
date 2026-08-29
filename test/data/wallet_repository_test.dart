import 'package:cargo_mobile/data/data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('wallet exposes credit and applies a valid promotion', () async {
    final repository = MockWalletRepository();

    final initial = await repository.getWalletSummary();
    final updated = await repository.applyPromotionCode('van20');

    expect(initial.creditBalance, 250);
    expect(initial.currencyCode, 'TRY');
    expect(updated.promotions.single.isApplied, isTrue);
  });
}
