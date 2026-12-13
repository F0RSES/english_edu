import 'dart:convert';

import 'package:english_edu/domain/entities/story.dart';
import 'package:english_edu/domain/repositories/app_meta_repository.dart';
import 'package:english_edu/domain/repositories/story_repository.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';
import 'package:flutter/services.dart';

/// Путь к seed-файлу рассказов (Phase 65c: v2 — A1–C2, 6 тем).
const storySeedPath = 'assets/seed/reading_v2.json';

/// Загружает рассказы из ассетов в БД при первом обращении (ADR-039).
///
/// Версионирование по паттерну `PhraseSeedLoader` (Phase 65b/65c): быстрый
/// путь — таблица не пуста и версия в `app_meta` совпадает; иначе рассказы
/// перезаписываются целиком (контент справочный, пользовательских правок
/// нет). Версия пишется только после успеха, поэтому падение повторяется
/// при следующем обращении. Загрузка ленивая — её вызывает провайдер
/// экрана, а не bootstrap: чтение не нужно для запуска и не должно
/// задерживать старт.
final class StorySeedLoader {
  /// Создаёт загрузчик.
  const StorySeedLoader({
    required StoryRepository stories,
    required AssetBundle bundle,
    required AppMetaRepository meta,
  }) : _stories = stories,
       _bundle = bundle,
       _meta = meta;

  /// Ключ версии seed-рассказов в `app_meta`.
  static const _versionKey = 'story_seed_version';

  /// Версия контента: 1 — stories_v1 (34 демо-текста A1–B1), 2 — reading_v2
  /// (36 текстов 100–200 слов, все уровни A1–C2, Phase 65c).
  static const _version = '2';

  final StoryRepository _stories;
  final AssetBundle _bundle;
  final AppMetaRepository _meta;

  /// Загружает рассказы, если их нет или версия устарела; возвращает число
  /// загруженных.
  Future<int> load() async {
    final existing = await _stories.count();
    if (existing > 0 && await _meta.getValue(_versionKey) == _version) {
      return 0;
    }

    final raw = await _bundle.loadString(storySeedPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?> || decoded['stories'] is! List) {
      throw const FormatException('reading_v2.json: ожидался объект с stories');
    }

    final parsed = <Story>[];
    var id = 0;
    for (final item in decoded['stories']! as List) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      parsed.add(
        Story(
          id: ++id,
          title: '${item['title']}',
          text: '${item['text']}',
          translation: '${item['translation']}',
          level: CefrLevel.fromLabel('${item['level'] ?? 'a1'}'),
        ),
      );
    }

    if (existing > 0) {
      await _stories.clear();
    }
    await _stories.insertMany(parsed);
    await _meta.setValue(_versionKey, _version);
    return parsed.length;
  }
}
