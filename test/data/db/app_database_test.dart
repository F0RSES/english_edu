import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:test/test.dart';

const _nowMs = 1715774400000; // 2024-05-15T12:00:00Z

AppDatabase openDb() => AppDatabase.forTesting(NativeDatabase.memory());

Future<void> insertWord(AppDatabase db, int id, {String term = 'hello'}) => db
    .into(db.words)
    .insert(
      WordsCompanion.insert(id: Value(id), term: term, translation: 'привет'),
    );

Future<void> insertProgress(AppDatabase db, int wordId) => db
    .into(db.wordProgresses)
    .insert(
      WordProgressesCompanion.insert(
        wordId: Value(wordId),
        easePermille: 2500,
        intervalDays: 1,
        repetitions: 1,
        lapses: 0,
        dueAtUtc: _nowMs,
        status: 'learning',
        firstSeenAtUtc: _nowMs,
      ),
    );

Future<void> insertLog(AppDatabase db, int wordId) => db
    .into(db.reviewLogs)
    .insert(
      ReviewLogsCompanion.insert(
        id: const Value(1),
        wordId: wordId,
        reviewedAtUtc: _nowMs,
        grade: 'good',
        prevEasePermille: 2500,
        prevIntervalDays: 1,
        prevRepetitions: 0,
        prevLapses: 0,
        prevDueAtUtc: _nowMs,
        newEasePermille: 2500,
        newIntervalDays: 6,
        newRepetitions: 1,
        newLapses: 0,
        newDueAtUtc: _nowMs,
      ),
    );

void main() {
  late AppDatabase db;

  setUp(() => db = openDb());
  tearDown(() => db.close());

  test('migration v3 to v4 creates the word_hints table', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v4');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v3 = текущая схема без кэша подсказок.
    final v3 = AppDatabase.forTesting(NativeDatabase(file));
    await v3
        .into(v3.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'book',
            translation: 'книга',
            category: const Value('Быт'),
          ),
        );
    await v3.customStatement('DROP TABLE word_hints');
    await v3.customStatement(
      'ALTER TABLE user_settings DROP COLUMN has_seen_onboarding',
    );
    await v3.customStatement('ALTER TABLE words DROP COLUMN level');
    await v3.customStatement(
      'ALTER TABLE user_settings DROP COLUMN preferred_level',
    );
    await v3.customStatement('DROP TABLE cloze_tasks');
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final v4 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v4.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v4.select(v4.wordHints).get(), isEmpty);
    // Данные v3 пережили миграцию, включая category из v3.
    final row = (await v4.select(v4.words).get()).single;
    expect(row.term, 'book');
    expect(row.category, 'Быт');
  });

  test('migration v4 to v5 adds the onboarding flag', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v5');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v4 = текущая схема без флага онбординга.
    final v4 = AppDatabase.forTesting(NativeDatabase(file));
    await v4
        .into(v4.userSettingsTable)
        .insert(
          UserSettingsTableCompanion.insert(
            id: const Value(1),
            updatedAtUtc: _nowMs,
          ),
        );
    await v4.customStatement(
      'ALTER TABLE user_settings DROP COLUMN has_seen_onboarding',
    );
    await v4.customStatement('ALTER TABLE words DROP COLUMN level');
    await v4.customStatement(
      'ALTER TABLE user_settings DROP COLUMN preferred_level',
    );
    await v4.customStatement('DROP TABLE cloze_tasks');
    await v4.customStatement('PRAGMA user_version = 4');
    await v4.close();

    final v5 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v5.close);

    // Колонка появилась миграцией; старая строка получила дефолт false.
    final row = (await v5.select(v5.userSettingsTable).get()).single;
    expect(row.hasSeenOnboarding, isFalse);
    expect(row.updatedAtUtc, _nowMs);
  });

  test('migration v5 to v6 adds level and preferred_level columns', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v6');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v5 = текущая схема без уровней CEFR.
    final v5 = AppDatabase.forTesting(NativeDatabase(file));
    await v5
        .into(v5.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'book',
            translation: 'книга',
          ),
        );
    await v5
        .into(v5.userSettingsTable)
        .insert(
          UserSettingsTableCompanion.insert(
            id: const Value(1),
            updatedAtUtc: _nowMs,
          ),
        );
    await v5.customStatement('ALTER TABLE words DROP COLUMN level');
    await v5.customStatement(
      'ALTER TABLE user_settings DROP COLUMN preferred_level',
    );
    await v5.customStatement('DROP TABLE cloze_tasks');
    await v5.customStatement('PRAGMA user_version = 5');
    await v5.close();

    final v6 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v6.close);

    // DEFAULT 'a1' в DDL: старые строки получают A1, а не пустую строку.
    final word = (await v6.select(v6.words).get()).single;
    expect(word.level, 'a1');
    final settings = (await v6.select(v6.userSettingsTable).get()).single;
    expect(settings.preferredLevel, 'a1');
  });

  test('migration v6 to v7 creates the cloze_tasks table', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v7');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v6 = текущая схема без кэша заданий.
    final v6 = AppDatabase.forTesting(NativeDatabase(file));
    await v6
        .into(v6.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'apple',
            translation: 'яблоко',
          ),
        );
    await v6.customStatement('DROP TABLE cloze_tasks');
    await v6.customStatement('PRAGMA user_version = 6');
    await v6.close();

    final v7 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v7.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v7.select(v7.clozeTasks).get(), isEmpty);
    // Данные v6 пережили миграцию.
    expect((await v7.select(v7.words).get()).single.term, 'apple');
  });

  test('migration v7 to v8 creates the daily_challenges table', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v8');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v7 = текущая схема без ежедневных заданий.
    final v7 = AppDatabase.forTesting(NativeDatabase(file));
    await v7
        .into(v7.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'apple',
            translation: 'яблоко',
          ),
        );
    await v7.customStatement('DROP TABLE daily_challenges');
    await v7.customStatement('PRAGMA user_version = 7');
    await v7.close();

    final v8 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v8.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v8.select(v8.dailyChallenges).get(), isEmpty);
    // Данные v7 пережили миграцию.
    expect((await v8.select(v8.words).get()).single.term, 'apple');
  });

  test('migration v8 to v9 creates challenge_streaks', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v9');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v8 = текущая схема без серии выполненных заданий.
    final v8 = AppDatabase.forTesting(NativeDatabase(file));
    await v8
        .into(v8.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'apple',
            translation: 'яблоко',
          ),
        );
    await v8.customStatement('DROP TABLE challenge_streaks');
    await v8.customStatement('PRAGMA user_version = 8');
    await v8.close();

    final v9 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v9.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v9.select(v9.challengeStreaks).get(), isEmpty);
    // Данные v8 пережили миграцию.
    expect((await v9.select(v9.words).get()).single.term, 'apple');
  });

  test('migration v9 to v10 creates user_categories with defaults', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v10');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v9 = текущая схема без пользовательских категорий.
    final v9 = AppDatabase.forTesting(NativeDatabase(file));
    await v9
        .into(v9.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'apple',
            translation: 'яблоко',
          ),
        );
    await v9.customStatement('DROP TABLE user_categories');
    await v9.customStatement('PRAGMA user_version = 9');
    await v9.close();

    final v10 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v10.close);

    // Миграция создала таблицу и вставила четыре базовые категории.
    final categories = await v10.select(v10.userCategories).get();
    expect(categories, hasLength(4));
    expect(
      categories.map((row) => row.name),
      containsAll(<String>['Бизнес', 'IT', 'Путешествия', 'Быт']),
    );
    // Данные v9 пережили миграцию.
    expect((await v10.select(v10.words).get()).single.term, 'apple');
  });

  test('migration v10 to v11 creates achievements', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v11');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final v10 = AppDatabase.forTesting(NativeDatabase(file));
    await v10.customStatement('DROP TABLE achievements');
    await v10.customStatement('PRAGMA user_version = 10');
    await v10.close();

    final v11 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v11.close);

    expect(await v11.select(v11.achievements).get(), isEmpty);
  });

  test('migration v11 to v12 creates typing_records', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v12');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final v11 = AppDatabase.forTesting(NativeDatabase(file));
    await v11.customStatement('DROP TABLE typing_records');
    await v11.customStatement('PRAGMA user_version = 11');
    await v11.close();

    final v12 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v12.close);

    expect(await v12.select(v12.typingRecords).get(), isEmpty);
  });

  test('migration v12 to v13 creates phrases', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v13');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final v12 = AppDatabase.forTesting(NativeDatabase(file));
    await v12.customStatement('DROP TABLE phrases');
    await v12.customStatement('PRAGMA user_version = 12');
    await v12.close();

    final v13 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v13.close);

    expect(await v13.select(v13.phrases).get(), isEmpty);
  });

  test('migration v13 to v14 creates stories', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v14');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final v13 = AppDatabase.forTesting(NativeDatabase(file));
    await v13.customStatement('DROP TABLE stories');
    await v13.customStatement('PRAGMA user_version = 13');
    await v13.close();

    final v14 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v14.close);

    expect(await v14.select(v14.stories).get(), isEmpty);
  });

  test('migration v14 to v15 creates chat_messages', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_v15');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    final v14 = AppDatabase.forTesting(NativeDatabase(file));
    await v14.customStatement('DROP TABLE chat_messages');
    await v14.customStatement('PRAGMA user_version = 14');
    await v14.close();

    final v15 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v15.close);

    expect(await v15.select(v15.chatMessages).get(), isEmpty);
  });

  test('migration v15 to v16 adds the cloze options column', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v16',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v15 = текущая схема без cloze_tasks.options.
    final v15 = AppDatabase.forTesting(NativeDatabase(file));
    await v15
        .into(v15.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'eat',
            translation: 'есть',
          ),
        );
    await v15
        .into(v15.clozeTasks)
        .insert(
          ClozeTasksCompanion.insert(
            wordId: const Value(1),
            sentence: 'I ___ apples.',
            answer: 'eat',
            createdAtUtc: _nowMs,
          ),
        );
    await v15.customStatement('ALTER TABLE cloze_tasks DROP COLUMN options');
    await v15.customStatement('PRAGMA user_version = 15');
    await v15.close();

    final v16 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v16.close);

    // Колонка появилась миграцией v15→v16.
    final info = await v16
        .customSelect("PRAGMA table_info('cloze_tasks')")
        .get();
    expect(info.any((row) => row.read<String>('name') == 'options'), isTrue);
    // Дочистка v19: устаревший кэш не переживает апгрейд (Phase 32).
    expect(await v16.select(v16.clozeTasks).get(), isEmpty);
  });

  test('migration v16 to v17 adds the language column', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v17',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v16 = текущая схема без user_settings.language.
    final v16 = AppDatabase.forTesting(NativeDatabase(file));
    await v16.customStatement(
      'INSERT INTO user_settings (id, daily_new_limit, daily_review_limit, '
      'reminders_enabled, reminder_hour, reminder_minute, tts_voice, '
      'tts_speed, has_seen_onboarding, preferred_level, language, '
      "updated_at_utc) VALUES (1, 10, 50, 0, 9, 0, 'en-US', 0.5, 0, 'a1', "
      "'en', 0)",
    );
    await v16.customStatement('ALTER TABLE user_settings DROP COLUMN language');
    await v16.customStatement('PRAGMA user_version = 16');
    await v16.close();

    final v17 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v17.close);

    final row = (await v17.select(v17.userSettingsTable).get()).single;
    // Колонка появилась миграцией; старая строка получает дефолт 'ru'.
    expect(row.language, 'ru');
    expect(row.preferredLevel, 'a1');
  });

  test('migration v17 to v18 adds nickname and avatar_path', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v18',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v17 = текущая схема без user_settings.nickname/avatar_path.
    final v17 = AppDatabase.forTesting(NativeDatabase(file));
    await v17.customStatement(
      'INSERT INTO user_settings (id, daily_new_limit, daily_review_limit, '
      'reminders_enabled, reminder_hour, reminder_minute, tts_voice, '
      'tts_speed, has_seen_onboarding, preferred_level, language, '
      "updated_at_utc) VALUES (1, 10, 50, 0, 9, 0, 'en-US', 0.5, 0, 'a1', "
      "'ru', 0)",
    );
    await v17.customStatement('ALTER TABLE user_settings DROP COLUMN nickname');
    await v17.customStatement(
      'ALTER TABLE user_settings DROP COLUMN avatar_path',
    );
    await v17.customStatement('PRAGMA user_version = 17');
    await v17.close();

    final v18 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v18.close);

    final row = (await v18.select(v18.userSettingsTable).get()).single;
    // Колонки появились миграцией; старая строка без профиля (null).
    expect(row.nickname, isNull);
    expect(row.avatarPath, isNull);
    expect(row.language, 'ru');
  });

  test('migration v18 to v19 clears the cloze cache', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v19',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v18 = текущая схема со старым заданием в кэше.
    final v18 = AppDatabase.forTesting(NativeDatabase(file));
    await v18
        .into(v18.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'apple',
            translation: 'яблоко',
          ),
        );
    await v18
        .into(v18.clozeTasks)
        .insert(
          ClozeTasksCompanion.insert(
            wordId: const Value(1),
            sentence: 'I have ___ apples.',
            answer: 'five',
            options: const Value('["five","two","three","four","six"]'),
            createdAtUtc: _nowMs,
          ),
        );
    await v18.customStatement('PRAGMA user_version = 18');
    await v18.close();

    final v19 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v19.close);

    // Кэш очищен: новые задания придут от обновлённого AI-промпта.
    expect(await v19.select(v19.clozeTasks).get(), isEmpty);
    // Словарь очистка не затрагивает.
    expect(await v19.select(v19.words).get(), hasLength(1));
  });

  test('migration v19 to v20 creates the word_translations table', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v20',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v19 = текущая схема без кэша переводов.
    final v19 = AppDatabase.forTesting(NativeDatabase(file));
    await v19.customStatement('DROP TABLE word_translations');
    await v19.customStatement('PRAGMA user_version = 19');
    await v19.close();

    final v20 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v20.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v20.select(v20.wordTranslations).get(), isEmpty);
  });

  test('migration v20 to v21 adds the synonyms column', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v21',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v20 = текущая схема без колонки синонимов.
    final v20 = AppDatabase.forTesting(NativeDatabase(file));
    await v20
        .into(v20.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'meal',
            translation: 'еда',
          ),
        );
    await v20.customStatement('ALTER TABLE words DROP COLUMN synonyms');
    await v20.customStatement('PRAGMA user_version = 20');
    await v20.close();

    final v21 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v21.close);

    final row = (await v21.select(v21.words).get()).single;
    // Колонка появилась миграцией; старое слово без синонимов (null).
    expect(row.synonyms, isNull);
    expect(row.term, 'meal');
  });

  test('migration v21 to v22 creates the app_meta table', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v22',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v21 = текущая схема без таблицы app_meta.
    final v21 = AppDatabase.forTesting(NativeDatabase(file));
    await v21.customStatement('DROP TABLE app_meta');
    await v21.customStatement('PRAGMA user_version = 21');
    await v21.close();

    final v22 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v22.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v22.select(v22.appMeta).get(), isEmpty);
  });

  test('creates all tables on open', () async {
    expect(await db.select(db.words).get(), isEmpty);
    expect(await db.select(db.wordProgresses).get(), isEmpty);
    expect(await db.select(db.reviewLogs).get(), isEmpty);
    expect(await db.select(db.userSettingsTable).get(), isEmpty);
    expect(await db.select(db.dailyStatsTable).get(), isEmpty);
    expect(await db.select(db.frozenDays).get(), isEmpty);
    expect(await db.select(db.wordHints).get(), isEmpty);
    expect(await db.select(db.clozeTasks).get(), isEmpty);
    expect(await db.select(db.dailyChallenges).get(), isEmpty);
    expect(await db.select(db.challengeStreaks).get(), isEmpty);
    expect(await db.select(db.userCategories).get(), isEmpty);
    expect(await db.select(db.achievements).get(), isEmpty);
    expect(await db.select(db.typingRecords).get(), isEmpty);
    expect(await db.select(db.phrases).get(), isEmpty);
    expect(await db.select(db.stories).get(), isEmpty);
    expect(await db.select(db.chatMessages).get(), isEmpty);
    expect(await db.select(db.wordTranslations).get(), isEmpty);
    expect(await db.select(db.userInventory).get(), isEmpty);
    expect(await db.select(db.gameSessions).get(), isEmpty);
    // Кошелёк создаётся со стартовым бонусом (Phase 57a, ADR-050).
    final wallet = (await db.select(db.userWallet).get()).single;
    expect(wallet.id, 1);
    expect(wallet.coins, 50);
  });

  test('migration v1 to v2 creates the frozen_days table', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v1 = текущая схема без всего, что добавили v2 и v3: DDL остальных
    // таблиц остаётся настоящим, правим только отличия версий.
    final v1 = AppDatabase.forTesting(NativeDatabase(file));
    await v1.customStatement('DROP TABLE frozen_days');
    await v1.customStatement('DROP TABLE word_hints');
    await v1.customStatement('ALTER TABLE words DROP COLUMN category');
    await v1.customStatement('ALTER TABLE words DROP COLUMN level');
    await v1.customStatement(
      'ALTER TABLE user_settings DROP COLUMN preferred_level',
    );
    await v1
        .into(v1.dailyStatsTable)
        .insert(
          DailyStatsTableCompanion.insert(dateEpochDays: const Value(19723)),
        );
    await v1.customStatement(
      'ALTER TABLE user_settings DROP COLUMN has_seen_onboarding',
    );
    await v1.customStatement('DROP TABLE cloze_tasks');
    await v1.customStatement('PRAGMA user_version = 1');
    await v1.close();

    final v2 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v2.close);

    // Таблица создана миграцией: запрос не падает и возвращает пусто.
    expect(await v2.select(v2.frozenDays).get(), isEmpty);
    // Данные v1 пережили миграцию.
    expect(await v2.select(v2.dailyStatsTable).get(), hasLength(1));
  });

  test('migration v2 to v3 adds the category column', () async {
    final dir = Directory.systemTemp.createTempSync('english_edu_migration_v3');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v2 = текущая схема без words.category.
    final v2 = AppDatabase.forTesting(NativeDatabase(file));
    await v2
        .into(v2.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'book',
            translation: 'книга',
          ),
        );
    await v2.customStatement('DROP TABLE word_hints');
    await v2.customStatement('ALTER TABLE words DROP COLUMN category');
    await v2.customStatement('ALTER TABLE words DROP COLUMN level');
    await v2.customStatement(
      'ALTER TABLE user_settings DROP COLUMN preferred_level',
    );
    await v2.customStatement(
      'ALTER TABLE user_settings DROP COLUMN has_seen_onboarding',
    );
    await v2.customStatement('DROP TABLE cloze_tasks');
    await v2.customStatement('PRAGMA user_version = 2');
    await v2.close();

    final v3 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v3.close);

    final row = (await v3.select(v3.words).get()).single;
    // Колонка появилась миграцией и у старой строки она null.
    expect(row.category, isNull);
    expect(row.term, 'book');
  });

  test(
    'migration v22 to v23 attaches old messages to a default session',
    () async {
      final dir = Directory.systemTemp.createTempSync(
        'english_edu_migration_v23',
      );
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      // v22 = текущая схема без сессий: chat_messages пересоздаётся без
      // session_id (FK-колонку нельзя DROP COLUMN), chat_sessions удаляется.
      final v22 = AppDatabase.forTesting(NativeDatabase(file));
      await v22.customStatement('DROP TABLE chat_messages');
      await v22.customStatement('DROP TABLE chat_sessions');
      await v22.customStatement(
        'CREATE TABLE chat_messages ( '
        'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'role TEXT NOT NULL, content TEXT NOT NULL, '
        'created_at_utc INTEGER NOT NULL)',
      );
      await v22.customStatement(
        'CREATE INDEX idx_chat_messages_created '
        'ON chat_messages (created_at_utc)',
      );
      const firstMessage = 'Hello world, this is the first user message';
      await v22.customStatement(
        'INSERT INTO chat_messages (role, content, created_at_utc) '
        'VALUES (?, ?, ?)',
        ['user', firstMessage, _nowMs],
      );
      await v22.customStatement(
        'INSERT INTO chat_messages (role, content, created_at_utc) '
        'VALUES (?, ?, ?)',
        ['assistant', 'Hi!', _nowMs + 60000],
      );
      await v22.customStatement('PRAGMA user_version = 22');
      await v22.close();

      final v23 = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(v23.close);

      // Дефолтная сессия создана: заголовок из первого user-сообщения (30
      // символов), время — min/max сообщений.
      final sessions = await v23.select(v23.chatSessions).get();
      expect(sessions, hasLength(1));
      final session = sessions.single;
      expect(session.title, firstMessage.substring(0, 30));
      expect(session.isPinned, isFalse);
      expect(session.createdAtUtc, _nowMs);
      expect(session.updatedAtUtc, _nowMs + 60000);

      // Старые сообщения не потеряны и привязаны к дефолтной сессии.
      final messages = await v23.select(v23.chatMessages).get();
      expect(messages, hasLength(2));
      expect(messages.every((m) => m.sessionId == session.id), isTrue);
    },
  );

  test(
    'migration v22 to v23 with empty chat creates no default session',
    () async {
      final dir = Directory.systemTemp.createTempSync(
        'english_edu_migration_v23_empty',
      );
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/app.sqlite');

      final v22 = AppDatabase.forTesting(NativeDatabase(file));
      await v22.customStatement('DROP TABLE chat_messages');
      await v22.customStatement('DROP TABLE chat_sessions');
      await v22.customStatement(
        'CREATE TABLE chat_messages ( '
        'id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, '
        'role TEXT NOT NULL, content TEXT NOT NULL, '
        'created_at_utc INTEGER NOT NULL)',
      );
      await v22.customStatement('PRAGMA user_version = 22');
      await v22.close();

      final v23 = AppDatabase.forTesting(NativeDatabase(file));
      addTearDown(v23.close);

      expect(await v23.select(v23.chatSessions).get(), isEmpty);
      expect(await v23.select(v23.chatMessages).get(), isEmpty);
      // Колонка на месте: новая сессия и сообщение сохраняются после апгрейда.
      final sessionId = await v23
          .into(v23.chatSessions)
          .insert(
            ChatSessionsCompanion.insert(
              title: 'Новый',
              createdAtUtc: _nowMs,
              updatedAtUtc: _nowMs,
            ),
          );
      await v23
          .into(v23.chatMessages)
          .insert(
            ChatMessagesCompanion.insert(
              sessionId: sessionId,
              role: 'user',
              content: 'Привет',
              createdAtUtc: _nowMs,
            ),
          );
      expect(
        (await v23.select(v23.chatMessages).get()).single.sessionId,
        sessionId,
      );
    },
  );

  test('deletes chat messages together with their session (cascade)', () async {
    final sessionId = await db
        .into(db.chatSessions)
        .insert(
          ChatSessionsCompanion.insert(
            title: 'Чат',
            createdAtUtc: _nowMs,
            updatedAtUtc: _nowMs,
          ),
        );
    await db
        .into(db.chatMessages)
        .insert(
          ChatMessagesCompanion.insert(
            sessionId: sessionId,
            role: 'user',
            content: 'Привет',
            createdAtUtc: _nowMs,
          ),
        );
    expect(await db.select(db.chatMessages).get(), hasLength(1));

    await (db.delete(
      db.chatSessions,
    )..where((t) => t.id.equals(sessionId))).go();

    expect(await db.select(db.chatSessions).get(), isEmpty);
    expect(await db.select(db.chatMessages).get(), isEmpty);
  });

  test('inserts and reads a word with every column', () async {
    await db
        .into(db.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'hello',
            translation: 'привет',
            transcription: const Value('/həˈləʊ/'),
            partOfSpeech: const Value('noun'),
            exampleSentence: const Value('Hello, world!'),
          ),
        );

    final words = await db.select(db.words).get();
    expect(words, hasLength(1));
    final word = words.single;
    expect(word.id, 1);
    expect(word.term, 'hello');
    expect(word.translation, 'привет');
    expect(word.transcription, '/həˈləʊ/');
    expect(word.partOfSpeech, 'noun');
    expect(word.exampleSentence, 'Hello, world!');
  });

  test('deletes progress together with its word (cascade)', () async {
    await insertWord(db, 1);
    await insertProgress(db, 1);
    expect(await db.select(db.wordProgresses).get(), hasLength(1));

    await (db.delete(db.words)..where((t) => t.id.equals(1))).go();

    expect(await db.select(db.words).get(), isEmpty);
    expect(await db.select(db.wordProgresses).get(), isEmpty);
  });

  test('keeps review logs after the word is deleted', () async {
    await insertWord(db, 1);
    await insertLog(db, 1);

    await (db.delete(db.words)..where((t) => t.id.equals(1))).go();

    final logs = await db.select(db.reviewLogs).get();
    expect(logs, hasLength(1));
    expect(logs.single.wordId, 1);
  });

  test('allows only one user settings row', () async {
    await db
        .into(db.userSettingsTable)
        .insert(
          UserSettingsTableCompanion.insert(
            id: const Value(1),
            updatedAtUtc: _nowMs,
          ),
        );
    expect(await db.select(db.userSettingsTable).get(), hasLength(1));

    await expectLater(
      db
          .into(db.userSettingsTable)
          .insert(
            UserSettingsTableCompanion.insert(
              id: const Value(2),
              updatedAtUtc: _nowMs,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('rejects duplicate daily stats for the same day', () async {
    await db
        .into(db.dailyStatsTable)
        .insert(
          DailyStatsTableCompanion.insert(dateEpochDays: const Value(19723)),
        );
    expect(await db.select(db.dailyStatsTable).get(), hasLength(1));

    await expectLater(
      db
          .into(db.dailyStatsTable)
          .insert(
            DailyStatsTableCompanion.insert(dateEpochDays: const Value(19723)),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('migration v23 to v24 creates wallet with starting bonus', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v24',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v23 = текущая схема без таблиц экономики.
    final v23 = AppDatabase.forTesting(NativeDatabase(file));
    await v23.customStatement('DROP TABLE user_wallet');
    await v23.customStatement('DROP TABLE user_inventory');
    await v23
        .into(v23.words)
        .insert(
          WordsCompanion.insert(
            id: const Value(1),
            term: 'book',
            translation: 'книга',
          ),
        );
    await v23.customStatement('PRAGMA user_version = 23');
    await v23.close();

    final v24 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v24.close);

    // Кошелёк создан миграцией со стартовым бонусом; инвентарь пуст.
    final wallet = (await v24.select(v24.userWallet).get()).single;
    expect(wallet.id, 1);
    expect(wallet.coins, 50);
    expect(await v24.select(v24.userInventory).get(), isEmpty);
    // Данные v23 пережили миграцию.
    expect((await v24.select(v24.words).get()).single.term, 'book');
  });

  test('allows only one wallet row', () async {
    await expectLater(
      db
          .into(db.userWallet)
          .insert(
            UserWalletCompanion.insert(
              id: const Value(2),
              coins: const Value(0),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('rejects negative wallet balance', () async {
    await expectLater(
      db.customUpdate(
        'UPDATE user_wallet SET coins = -1 WHERE id = 1',
        updates: {db.userWallet},
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('stores and reads an inventory item', () async {
    await db
        .into(db.userInventory)
        .insert(
          UserInventoryCompanion.insert(
            itemId: 'frame_gold',
            purchasedAtUtc: _nowMs,
          ),
        );

    final row = (await db.select(db.userInventory).get()).single;
    expect(row.itemId, 'frame_gold');
    expect(row.isEquipped, isFalse);
    expect(row.purchasedAtUtc, _nowMs);
  });

  test('migration v24 to v25 adds economy columns and game sessions', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v25',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v24 = текущая схема без колонок и таблицы v25.
    final v24 = AppDatabase.forTesting(NativeDatabase(file));
    await v24.customStatement('DROP TABLE game_sessions');
    await v24.customStatement(
      'ALTER TABLE user_wallet DROP COLUMN total_earned',
    );
    await v24.customStatement(
      'ALTER TABLE user_settings DROP COLUMN theme_mode',
    );
    await v24.customStatement('PRAGMA user_version = 24');
    await v24.close();

    final v25 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v25.close);

    expect(await v25.select(v25.gameSessions).get(), isEmpty);
    final wallet = (await v25.select(v25.userWallet).get()).single;
    // Заработок существующих пользователей оценён по балансу.
    expect(wallet.totalEarned, wallet.coins);
    final info = await v25
        .customSelect("PRAGMA table_info('user_settings')")
        .get();
    expect(info.any((row) => row.read<String>('name') == 'theme_mode'), isTrue);
  });

  test('migration v25 to v26 adds chat_messages.image_path', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v26',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v25 = текущая схема без колонки v26 (паттерн v24→v25).
    final v25 = AppDatabase.forTesting(NativeDatabase(file));
    await v25.customStatement(
      'ALTER TABLE chat_messages DROP COLUMN image_path',
    );
    await v25.customStatement('PRAGMA user_version = 25');
    await v25.close();

    final v26 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v26.close);

    final info = await v26
        .customSelect("PRAGMA table_info('chat_messages')")
        .get();
    expect(info.any((row) => row.read<String>('name') == 'image_path'), isTrue);
    // Существующие сообщения переживают миграцию (image_path = null).
    expect(await v26.select(v26.chatMessages).get(), isEmpty);
  });

  test('migration v26 to v27 adds user_settings.voice_mode', () async {
    final dir = Directory.systemTemp.createTempSync(
      'english_edu_migration_v27',
    );
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/app.sqlite');

    // v26 = текущая схема без колонки v27 (паттерн v25→v26).
    final v26 = AppDatabase.forTesting(NativeDatabase(file));
    await v26.customStatement(
      'ALTER TABLE user_settings DROP COLUMN voice_mode',
    );
    await v26.customStatement('PRAGMA user_version = 26');
    await v26.close();

    final v27 = AppDatabase.forTesting(NativeDatabase(file));
    addTearDown(v27.close);

    final info = await v27
        .customSelect("PRAGMA table_info('user_settings')")
        .get();
    expect(info.any((row) => row.read<String>('name') == 'voice_mode'), isTrue);
    // Существующие настройки переживают миграцию: голосовой режим выключен.
    final settings = await v27.select(v27.userSettingsTable).get();
    for (final row in settings) {
      expect(row.voiceMode, isFalse);
    }
  });
}
