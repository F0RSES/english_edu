import 'package:english_edu/domain/entities/phrase.dart';

/// Справочник фраз (ADR-038).
///
/// Пользователь контент не правит; запись — только загрузка seed.
/// [clear] нужен для обновления seed-контента при смене версии (Phase 65b).
abstract interface class PhraseRepository {
  /// Все фразы в порядке `id`.
  Future<List<Phrase>> getAll();

  /// Фразы выбранной темы.
  Future<List<Phrase>> getByCategory(String category);

  /// Сколько фраз загружено.
  Future<int> count();

  /// Атомарно вставляет фразы (загрузка seed).
  Future<void> insertMany(Iterable<Phrase> phrases);

  /// Удаляет все фразы (перезапись seed при смене версии, Phase 65b).
  Future<void> clear();
}
