import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/db/phrase_seed_loader.dart';
import 'package:english_edu/data/repositories/drift_app_meta_repository.dart';
import 'package:english_edu/data/repositories/drift_phrase_repository.dart';
import 'package:flutter/services.dart';
import 'package:test/test.dart';

/// Отдаёт содержимое файла как ассет (паттерн seed_loader_test).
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

const _seedPath = 'assets/seed/phrasebook_v2.json';
const _levels = ['a1', 'a2', 'b1', 'b2', 'c1', 'c2'];
const _versionKey = 'phrase_seed_version';

void main() {
  late AppDatabase db;
  late DriftPhraseRepository phrases;
  late DriftAppMetaRepository meta;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    phrases = DriftPhraseRepository(db);
    meta = DriftAppMetaRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  PhraseSeedLoader loaderOf(AssetBundle bundle) =>
      PhraseSeedLoader(phrases: phrases, bundle: bundle, meta: meta);

  test('loads phrases for every level and category (65b)', () async {
    final loaded = await loaderOf(FileAssetBundle(_seedPath)).load();

    expect(loaded, 580);
    final all = await phrases.getAll();
    expect(all.map((p) => p.level).toSet(), _levels.toSet());
    final categories = all.map((p) => p.category).toSet();
    expect(categories.length, greaterThanOrEqualTo(7));
    // Каждая ячейка уровень × раздел наполнена (минимум 10 фраз).
    for (final level in _levels) {
      for (final category in categories) {
        final count = all
            .where((p) => p.level == level && p.category == category)
            .length;
        expect(count, greaterThanOrEqualTo(10), reason: '$level/$category');
      }
    }
    expect(await meta.getValue(_versionKey), '2');
  });

  test('skips reload when version matches', () async {
    final loader = loaderOf(FileAssetBundle(_seedPath));
    await loader.load();

    expect(await loader.load(), 0);
    expect(await phrases.count(), 580);
  });

  test('reloads and replaces content when version is stale', () async {
    final loader = loaderOf(FileAssetBundle(_seedPath));
    await loader.load();
    await meta.setValue(_versionKey, '1');

    expect(await loader.load(), 580);
    // Старые фразы удалены, дублей нет.
    expect(await phrases.count(), 580);
    expect(await meta.getValue(_versionKey), '2');
  });

  test('throws FormatException on malformed payload', () async {
    await expectLater(
      loaderOf(JsonAssetBundle('[]')).load(),
      throwsFormatException,
    );
    expect(await phrases.count(), 0);
  });

  test('phrasebook_v2.json content is complete and valid', () {
    final decoded =
        jsonDecode(File(_seedPath).readAsStringSync()) as Map<String, Object?>;
    expect(decoded['schemaVersion'], 2);
    final items = decoded['phrases']! as List;
    expect(items, hasLength(580));
    final ids = <int>{};
    for (final item in items.cast<Map<String, Object?>>()) {
      expect('${item['phrase']}'.trim(), isNotEmpty);
      expect('${item['translation']}'.trim(), isNotEmpty);
      expect(_levels, contains(item['level']));
      expect(ids.add(item['id']! as int), isTrue, reason: 'duplicate id');
    }
  });
}
