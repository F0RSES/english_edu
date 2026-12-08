import 'package:drift/drift.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/domain/repositories/wallet_repository.dart';

/// Идентификатор единственной строки кошелька (CHECK id = 1).
const _walletId = 1;

/// `WalletRepository` поверх Drift (Phase 57a, ADR-050).
final class DriftWalletRepository implements WalletRepository {
  /// Создаёт репозиторий поверх открытой базы.
  const DriftWalletRepository(this._db);

  final AppDatabase _db;

  @override
  Future<int> getCoins() async {
    final row = await (_db.select(
      _db.userWallet,
    )..where((t) => t.id.equals(_walletId))).getSingleOrNull();
    return row?.coins ?? 0;
  }

  @override
  Stream<int> watchCoins() =>
      (_db.select(_db.userWallet)..where((t) => t.id.equals(_walletId)))
          .watchSingleOrNull()
          .map((row) => row?.coins ?? 0);

  @override
  Future<int> addCoins(int amount) async {
    // Атомарный инкремент в SQL: параллельные начисления не теряют updates
    // (чтение-модификация-запись в Dart потеряла бы одно из начислений).
    // updates обязателен: без него drift не уведомит watchCoins-поток.
    // total_earned растёт вместе с балансом и не уменьшается при тратах
    // (Phase 57d, ADR-053).
    await _db.customUpdate(
      'UPDATE user_wallet SET coins = coins + ?, '
      'total_earned = total_earned + ? WHERE id = $_walletId',
      variables: [Variable.withInt(amount), Variable.withInt(amount)],
      updates: {_db.userWallet},
    );
    return await getCoins();
  }

  @override
  Future<int> getTotalEarned() async {
    final row = await (_db.select(
      _db.userWallet,
    )..where((t) => t.id.equals(_walletId))).getSingleOrNull();
    return row?.totalEarned ?? 0;
  }

  @override
  Future<bool> trySpendCoins(int amount) async {
    // Условный UPDATE: проверка баланса и списание — один запрос.
    // updates обязателен: без него drift не уведомит watchCoins-поток.
    final affected = await _db.customUpdate(
      'UPDATE user_wallet SET coins = coins - ? '
      'WHERE id = $_walletId AND coins >= ?',
      variables: [Variable.withInt(amount), Variable.withInt(amount)],
      updates: {_db.userWallet},
    );
    return affected > 0;
  }
}
