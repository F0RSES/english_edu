import 'package:english_edu/domain/value_objects/game_session.dart';

/// Журнал завершённых игровых сессий (Phase 57d, ADR-053).
///
/// Только добавление: история нужна для достижений («Чемпион», «Полиглот»,
/// «Перфекционист»), перезапись скрыла бы факт игры.
abstract interface class GameSessionRepository {
  /// Записывает завершённую сессию.
  Future<void> record(GameSession session);

  /// Все сессии в порядке записи.
  Future<List<GameSession>> getAll();
}
