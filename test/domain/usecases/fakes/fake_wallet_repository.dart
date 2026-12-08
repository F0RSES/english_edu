import 'dart:async';

import 'package:english_edu/domain/repositories/wallet_repository.dart';

/// In-memory wallet repository for tests.
final class FakeWalletRepository implements WalletRepository {
  /// Creates a wallet with [initialCoins] balance.
  FakeWalletRepository({int initialCoins = 0}) : _coins = initialCoins;

  int _coins;
  int _totalEarned = 0;
  final StreamController<int> _controller = StreamController<int>.broadcast();

  /// Current balance for assertions.
  int get coins => _coins;

  /// Total earned for assertions.
  int get totalEarned => _totalEarned;

  @override
  Future<int> addCoins(int amount) async {
    _coins += amount;
    _totalEarned += amount;
    _controller.add(_coins);
    return _coins;
  }

  @override
  Future<int> getTotalEarned() async => _totalEarned;

  @override
  Future<int> getCoins() async => _coins;

  @override
  Future<bool> trySpendCoins(int amount) async {
    if (_coins < amount) {
      return false;
    }
    _coins -= amount;
    _controller.add(_coins);
    return true;
  }

  @override
  Stream<int> watchCoins() async* {
    yield _coins;
    yield* _controller.stream;
  }
}
