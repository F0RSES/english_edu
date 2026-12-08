import 'package:meta/meta.dart';

DateTime _requireUtc(DateTime value, String name) {
  if (!value.isUtc) {
    throw ArgumentError.value(value, name, 'must be UTC');
  }
  return value;
}

/// Завершённая сессия игры (Phase 57d, ADR-053).
///
/// Источник метрик достижений: «Чемпион» (разные типы), «Полиглот»
/// (урок на уровне B1), «Перфекционист» (Cloze без ошибок). Для игр без
/// финала (reading, phrasebook) сессия — факт участия.
@immutable
final class GameSession {
  /// Создаёт запись; [completedAt] должен быть в UTC.
  GameSession({
    required this.gameType,
    required DateTime completedAt,
    this.accuracyPercent,
    this.level,
  }) : assert(gameType != '', 'gameType must not be empty'),
       completedAt = _requireUtc(completedAt, 'completedAt');

  /// Тип игры: 'lesson', 'cloze', 'scramble', 'typing' и т.д.
  final String gameType;

  /// Момент завершения, UTC.
  final DateTime completedAt;

  /// Точность 0..100, если игра её считает; null — не применимо.
  final int? accuracyPercent;

  /// Уровень CEFR сессии ('b1'), если применимо; null — нет.
  final String? level;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameSession &&
          gameType == other.gameType &&
          completedAt == other.completedAt &&
          accuracyPercent == other.accuracyPercent &&
          level == other.level;

  @override
  int get hashCode =>
      Object.hash(gameType, completedAt, accuracyPercent, level);

  @override
  String toString() => 'GameSession($gameType, $completedAt)';
}
