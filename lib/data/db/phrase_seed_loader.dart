import 'dart:convert';

import 'package:english_edu/domain/entities/phrase.dart';
import 'package:english_edu/domain/repositories/app_meta_repository.dart';
import 'package:english_edu/domain/repositories/phrase_repository.dart';
import 'package:flutter/services.dart';

/// Путь к seed-файлу фраз (Phase 65b: v2 — A1–C2, 7 разделов).
const phraseSeedPath = 'assets/seed/phrasebook_v2.json';

/// Загружает фразы из ассетов в БД при первом обращении (ADR-038).
///
/// Версионирование по паттерну `JsonSeedLoader` (Phase 65b): быстрый путь —
/// таблица не пуста и версия в `app_meta` совпадает; иначе фразы
/// перезаписываются целиком (контент справочный, пользовательских правок
/// нет). Версия пишется только после успеха, поэтому падение повторяется
/// при следующем обращении. Загрузка ленивая — её вызывает провайдер
/// экрана, а не bootstrap.
final class PhraseSeedLoader {
  /// Создаёт загрузчик.
  const PhraseSeedLoader({
    required PhraseRepository phrases,
    required AssetBundle bundle,
    required AppMetaRepository meta,
  }) : _phrases = phrases,
       _bundle = bundle,
       _meta = meta;

  /// Ключ версии seed-фраз в `app_meta`.
  static const _versionKey = 'phrase_seed_version';

  /// Версия контента: 1 — phrases_v1 (209 фраз), 2 — phrasebook_v2
  /// (580 фраз, все уровни A1–C2, Phase 65b).
  static const _version = '2';

  final PhraseRepository _phrases;
  final AssetBundle _bundle;
  final AppMetaRepository _meta;

  /// Загружает фразы, если их нет или версия устарела; возвращает число
  /// загруженных.
  Future<int> load() async {
    final existing = await _phrases.count();
    if (existing > 0 && await _meta.getValue(_versionKey) == _version) {
      return 0;
    }

    final raw = await _bundle.loadString(phraseSeedPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?> || decoded['phrases'] is! List) {
      throw const FormatException(
        'phrasebook_v2.json: ожидался объект с phrases',
      );
    }

    final parsed = <Phrase>[];
    var id = 0;
    for (final item in decoded['phrases']! as List) {
      if (item is! Map<String, Object?>) {
        continue;
      }
      parsed.add(
        Phrase(
          id: ++id,
          phrase: '${item['phrase']}',
          translation: '${item['translation']}',
          category: '${item['category']}',
          level: '${item['level'] ?? 'a1'}',
        ),
      );
    }

    if (existing > 0) {
      await _phrases.clear();
    }
    await _phrases.insertMany(parsed);
    await _meta.setValue(_versionKey, _version);
    return parsed.length;
  }
}
