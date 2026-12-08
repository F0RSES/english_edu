import 'dart:async';

import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/repositories/drift_wallet_repository.dart';
import 'package:test/test.dart';

void main() {
  late AppDatabase db;
  late DriftWalletRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = DriftWalletRepository(db);
  });

  tearDown(() => db.close());

  test('should_start_with_50_coins_when_database_created', () async {
    expect(await repo.getCoins(), 50);
  });

  test('should_add_coins_when_awarded', () async {
    final balance = await repo.addCoins(3);

    expect(balance, 53);
    expect(await repo.getCoins(), 53);
  });

  test('should_accumulate_when_awarded_several_times', () async {
    await repo.addCoins(1);
    await repo.addCoins(5);

    expect(await repo.getCoins(), 56);
  });

  test('should_track_total_earned_when_coins_added_and_spent', () async {
    await repo.addCoins(10);
    expect(await repo.getTotalEarned(), 10);

    await repo.trySpendCoins(7);

    // Трата уменьшает баланс, но не заработок (ADR-053).
    expect(await repo.getCoins(), 53);
    expect(await repo.getTotalEarned(), 10);
  });

  test('should_emit_new_balance_when_coins_added', () async {
    // Initial query потока асинхронна: UPDATE не должен обогнать первый
    // снимок, иначе drift отдаст только результат после изменения.
    final first = Completer<int>();
    final second = Completer<int>();
    final sub = repo.watchCoins().listen((coins) {
      if (!first.isCompleted) {
        first.complete(coins);
      } else if (!second.isCompleted) {
        second.complete(coins);
      }
    });
    addTearDown(sub.cancel);

    expect(await first.future, 50);

    await repo.addCoins(3);

    expect(await second.future, 53);
  });
}
