import 'package:english_edu/domain/repositories/wallet_repository.dart';

/// Начисляет монеты за учебные события (Phase 57a, ADR-050).
///
/// Причина (`reason`) — идентификатор события ('cloze_correct',
/// 'srs_session_complete' и т.п.): валидируется, но не персистится — аудит
/// начислений отдельной задачей. Начисление не должно ломать игру:
/// вызывающий экран логирует сбой и продолжает.
final class AwardCoins {
  /// Создаёт use case поверх кошелька.
  const AwardCoins({required WalletRepository wallet}) : _wallet = wallet;

  final WalletRepository _wallet;

  /// Добавляет [amount] монет с причиной [reason]; возвращает новый баланс.
  ///
  /// Бросает [ArgumentError] при неположительной сумме или пустой причине:
  /// защита баланса от отрицательных начислений.
  Future<int> call(int amount, String reason) async {
    if (amount <= 0) {
      throw ArgumentError.value(amount, 'amount', 'must be positive');
    }
    if (reason.isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'must not be empty');
    }
    return await _wallet.addCoins(amount);
  }
}
