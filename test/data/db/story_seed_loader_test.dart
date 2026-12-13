import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/db/story_seed_loader.dart';
import 'package:english_edu/data/repositories/drift_app_meta_repository.dart';
import 'package:english_edu/data/repositories/drift_story_repository.dart';
import 'package:flutter/services.dart';
import 'package:test/test.dart';

/// Отдаёт содержимое файла как ассет (паттерн phrase_seed_loader_test).
final class FileAssetBundle extends AssetBundle {
  FileAssetBundle(this.path);

  final String path;

  @override
  Future<ByteData> load(String key) async {
    final bytes = File(path).readAsBytesSync();
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

/// Отдаёт заранее подготовленный JSON.
final class JsonAssetBundle extends AssetBundle {
  JsonAssetBundle(this.json);

  final String json;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(json)));
}

const _seedPath = 'assets/seed/reading_v2.json';
const _levels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
const _topics = [
  'Путешествие',
  'Семья',
  'Технологии',
  'Природа',
  'Еда',
  'Работа',
];
const _versionKey = 'story_seed_version';
const _storyCount = 36;

void main() {
  late AppDatabase db;
  late DriftStoryRepository stories;
  late DriftAppMetaRepository meta;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    stories = DriftStoryRepository(db);
    meta = DriftAppMetaRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  StorySeedLoader loaderOf(AssetBundle bundle) =>
      StorySeedLoader(stories: stories, bundle: bundle, meta: meta);

  test('loads stories for every level including C2 (65c)', () async {
    final loaded = await loaderOf(FileAssetBundle(_seedPath)).load();

    expect(loaded, _storyCount);
    final all = await stories.getAll();
    expect(
      all.map((s) => s.level.label.toLowerCase()).toSet(),
      _levels.toSet(),
    );
    // Каждый уровень: минимум 3 текста (фактически 6 — по одному на тему).
    for (final level in _levels) {
      final count = all
          .where((s) => s.level.label.toLowerCase() == level)
          .length;
      expect(count, greaterThanOrEqualTo(3), reason: level);
    }
    // Тексты соответствуют объёму уровня: 100–200 слов.
    for (final story in all) {
      expect(story.wordCount, inInclusiveRange(100, 200), reason: story.title);
    }
    expect(await meta.getValue(_versionKey), '2');
  });

  test('skips reload when version matches', () async {
    final loader = loaderOf(FileAssetBundle(_seedPath));
    await loader.load();

    expect(await loader.load(), 0);
    expect(await stories.count(), _storyCount);
  });

  test('reloads and replaces content when version is stale', () async {
    final loader = loaderOf(FileAssetBundle(_seedPath));
    await loader.load();
    await meta.setValue(_versionKey, '1');

    expect(await loader.load(), _storyCount);
    // Старые тексты удалены, дублей нет.
    expect(await stories.count(), _storyCount);
    expect(await meta.getValue(_versionKey), '2');
  });

  test('loads when table is empty even if version matches', () async {
    final loader = loaderOf(FileAssetBundle(_seedPath));
    await loader.load();
    await stories.clear();

    expect(await loader.load(), _storyCount);
    expect(await stories.count(), _storyCount);
  });

  test('throws FormatException on malformed payload', () async {
    await expectLater(
      loaderOf(JsonAssetBundle('[]')).load(),
      throwsFormatException,
    );
    expect(await stories.count(), 0);
  });

  test('reading_v2.json content is complete and valid', () {
    final decoded =
        jsonDecode(File(_seedPath).readAsStringSync()) as Map<String, Object?>;
    expect(decoded['schemaVersion'], 2);
    final items = decoded['stories']! as List;
    expect(items, hasLength(_storyCount));
    final ids = <int>{};
    final cells = <String>{};
    for (final item in items.cast<Map<String, Object?>>()) {
      expect('${item['title']}'.trim(), isNotEmpty);
      expect('${item['text']}'.trim(), isNotEmpty);
      expect('${item['translation']}'.trim(), isNotEmpty);
      expect(_levels, contains(item['level']));
      expect(_topics, contains(item['topic']));
      expect(ids.add(item['id']! as int), isTrue, reason: 'duplicate id');
      cells.add('${item['level']}|${item['topic']}');
    }
    // Каждая ячейка уровень × тема наполнена (6 × 6 = 36).
    for (final level in _levels) {
      for (final topic in _topics) {
        expect(cells, contains('$level|$topic'), reason: '$level/$topic');
      }
    }
  });
}
