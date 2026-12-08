import 'package:english_edu/domain/usecases/award_coins.dart';
import 'package:test/test.dart';

import 'fakes/fake_wallet_repository.dart';

void main() {
  test('should_add_coins_when_amount_positive', () async {
    final wallet = FakeWalletRepository(initialCoins: 10);
    final award = AwardCoins(wallet: wallet);

    final balance = await award(5, 'cloze_correct');

    expect(balance, 15);
    expect(wallet.coins, 15);
  });

  test('should_accumulate_coins_when_awarded_twice', () async {
    final wallet = FakeWalletRepository(initialCoins: 50);
    final award = AwardCoins(wallet: wallet);

    await award(1, 'typing_correct');
    await award(5, 'srs_session_complete');

    expect(wallet.coins, 56);
  });

  test('should_throw_when_amount_negative', () async {
    final wallet = FakeWalletRepository(initialCoins: 10);
    final award = AwardCoins(wallet: wallet);

    await expectLater(award(-1, 'typing_correct'), throwsArgumentError);
    expect(wallet.coins, 10);
  });

  test('should_throw_when_amount_zero', () async {
    final wallet = FakeWalletRepository(initialCoins: 10);
    final award = AwardCoins(wallet: wallet);

    await expectLater(award(0, 'typing_correct'), throwsArgumentError);
    expect(wallet.coins, 10);
  });

  test('should_throw_when_reason_empty', () async {
    final wallet = FakeWalletRepository(initialCoins: 10);
    final award = AwardCoins(wallet: wallet);

    await expectLater(award(1, ''), throwsArgumentError);
    expect(wallet.coins, 10);
  });
}
