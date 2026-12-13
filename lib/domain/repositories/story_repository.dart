import 'package:english_edu/domain/entities/story.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';

/// Рассказы для чтения (ADR-039).
///
/// Пользователь контент не правит; запись — только загрузка seed.
/// [clear] нужен для обновления seed-контента при смене версии (Phase 65c).
abstract interface class StoryRepository {
  /// Все рассказы в порядке `id`.
  Future<List<Story>> getAll();

  /// Рассказы выбранного уровня CEFR.
  Future<List<Story>> getByLevel(CefrLevel level);

  /// Сколько рассказов загружено.
  Future<int> count();

  /// Атомарно вставляет рассказы (загрузка seed).
  Future<void> insertMany(Iterable<Story> stories);

  /// Удаляет все рассказы (перезапись seed при смене версии, Phase 65c).
  Future<void> clear();
}
