import 'dart:async';
import 'dart:math';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/usecases/generate_dictation_queue.dart';
import 'package:english_edu/domain/usecases/record_review.dart';
import 'package:english_edu/domain/usecases/update_challenge_progress.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/review_grade.dart';
import 'package:english_edu/domain/value_objects/review_log_id.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/word_id.dart';
import 'package:english_edu/presentation/screens/listening_dictation_screen.dart';
import 'package:english_edu/presentation/widgets/ai_word_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../core/fakes/fake_crash_reporter.dart';
import '../../core/tts/fake_tts_service.dart';
import '../../domain/usecases/fakes/fake_daily_challenge_repository.dart';
import '../../domain/usecases/fakes/fake_frozen_days_repository.dart';
import '../../domain/usecases/fakes/fake_inventory_repository.dart';
import '../../domain/usecases/fakes/fake_progress_repository.dart';
import '../../domain/usecases/fakes/fake_review_log_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';
import '../../domain/usecases/fakes/fake_srs_calculator.dart';
import '../../domain/usecases/fakes/fake_stats_repository.dart';
import '../../domain/usecases/fakes/fake_translation_generator.dart';
import '../../domain/usecases/fakes/fake_word_repository.dart';

final now = DateTime.utc(2024, 5, 15, 12);

Word word(int id, String term, {String? transcription}) => Word(
  id: WordId(id),
  term: term,
  translation: 'перевод$term',
  transcription: transcription,
);

/// Окружение диктанта: словарь, TTS-шпион и настоящий `RecordReview`.
final class Harness {
  Harness({
    List<Word>? words,
    FakeWordRepository? wordRepo,
    int seed = 3,
    AppLanguage lang = AppLanguage.ru,
  }) : wordRepo = wordRepo ?? FakeWordRepository(words ?? [word(1, 'apple')]),
       tts = FakeTtsService() {
    settings = FakeSettingsRepository(
      UserSettings.defaults().copyWith(
        ttsVoice: 'en-GB',
        ttsSpeed: 0.6,
        language: lang,
      ),
    );
    queue = GenerateDictationQueue(
      words: this.wordRepo,
      settings: settings,
      random: Random(seed),
    );
  }

  final FakeWordRepository wordRepo;
  final FakeTtsService tts;
  final FakeProgressRepository progress = FakeProgressRepository();
  final FakeReviewLogRepository logs = FakeReviewLogRepository();
  final FakeStatsRepository stats = FakeStatsRepository();
  late final FakeSettingsRepository settings;
  final FakeCrashReporter crashReporter = FakeCrashReporter();
  late final GenerateDictationQueue queue;

  /// Экипировка магазина для ttsParamsProvider (Phase 65d): id по типам.
  Map<ShopItemType, String> equipped = const {};
  var _nextId = 1;

  Widget app() => ProviderScope(
    overrides: [
      progressRepositoryProvider.overrideWithValue(FakeProgressRepository()),
      wordRepositoryProvider.overrideWithValue(wordRepo),
      generateDictationQueueProvider.overrideWithValue(queue),
      ttsProvider.overrideWithValue(tts),
      settingsRepositoryProvider.overrideWithValue(settings),
      inventoryRepositoryProvider.overrideWithValue(
        FakeInventoryRepository(equipped: equipped),
      ),
      translationGeneratorProvider.overrideWithValue(
        FakeTranslationGenerator(),
      ),
      statsRepositoryProvider.overrideWithValue(stats),
      frozenDaysRepositoryProvider.overrideWithValue(
        FakeFrozenDaysRepository(),
      ),
      crashReporterProvider.overrideWithValue(crashReporter),
      clockProvider.overrideWithValue(() => now),
      recordReviewProvider.overrideWithValue(
        RecordReview(
          progress: progress,
          reviewLog: logs,
          stats: stats,
          words: wordRepo,
          srs: const FakeSrsCalculator(),
          nextLogId: () => ReviewLogId(_nextId++),
          clock: () => now,
          challengeProgress: UpdateChallengeProgress(
            repo: FakeDailyChallengeRepository(),
            clock: () => now,
          ),
        ),
      ),
    ],
    child: const MaterialApp(home: ListeningDictationScreen()),
  );
}

Future<void> typeAndCheck(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('Проверить'));
  await tester.pump();
}

void main() {
  testWidgets('renders loading state', (tester) async {
    final pending = Completer<void>();
    final repo = FakeWordRepository([word(1, 'apple')])
      ..beforeGetByLevel = () => pending.future;

    await tester.pumpWidget(Harness(wordRepo: repo).app());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Введите слово...'), findsNothing);

    pending.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('speaks word via TTS on load', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // Голос Piper по умолчанию (без экипировки), скорость из настроек.
    expect(harness.tts.lastText, 'apple');
    expect(harness.tts.lastVoice, 'en_US-lessac-medium');
    expect(harness.tts.lastSpeed, 0.6);
  });

  testWidgets('speaks with equipped shop voice over settings (66)', (
    tester,
  ) async {
    final harness = Harness()..equipped = {ShopItemType.ttsVoice: 'voice_deep'};
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // Экипированный voice_deep (алиас lessac, 70) важнее настроек;
    // скорость — из настроек.
    expect(harness.tts.lastText, 'apple');
    expect(harness.tts.lastVoice, 'en_US-lessac-medium');
    expect(harness.tts.lastSpeed, 0.6);
  });

  testWidgets('tap speaker speaks again', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(harness.tts.speakCount, 1);

    await tester.tap(find.byIcon(Icons.volume_up));
    await tester.pumpAndSettle();

    expect(harness.tts.speakCount, 2);
  });

  testWidgets('correct answer shows success', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'Apple');

    // Успех — pulse поля, без SnackBar (Phase 29b).
    expect(find.byType(SnackBar), findsNothing);

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  });

  testWidgets('wrong answer reveals correct word', (tester) async {
    final harness = Harness(words: [word(1, 'apple', transcription: '/ˈæpl/')]);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'aple');

    // Карточка «Неверно» удалена; у раскрытого слова — бот (Phase 30c).
    expect(find.text('Неверно'), findsNothing);
    expect(find.text('apple'), findsWidgets);
    // Phase 52a: транскрипция без обрамляющих слэшей.
    expect(find.text('ˈæpl'), findsOneWidget);
    expect(find.text('Следующее слово'), findsOneWidget);
    expect(find.byType(AiWordHelper), findsOneWidget);

    // Доанимация раскрытого ответа: иначе остаётся pending timer.
    await tester.pumpAndSettle();
  });

  testWidgets('correct answer records SRS good grade', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'apple');
    await tester.pump();

    final log = (await harness.logs.getAll()).single;
    expect(log.grade, ReviewGrade.good);
    expect(log.wordId, const WordId(1));

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  });

  testWidgets('wrong answer records SRS again grade', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'nope');
    await tester.pump();

    final log = (await harness.logs.getAll()).single;
    expect(log.grade, ReviewGrade.again);

    await tester.pumpAndSettle();
  });

  testWidgets('advances to next word after success', (tester) async {
    final harness = Harness(words: [word(1, 'apple'), word(2, 'book')]);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    final first = harness.tts.lastText;
    await typeAndCheck(tester, first ?? 'apple');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('2/2'), findsOneWidget);
    // Следующее слово читается само.
    expect(harness.tts.lastText, isNot(first));
  });

  testWidgets('does not record twice for the same word', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'apple');
    await tester.pump();
    // Повторный Enter по тому же слову не должен перезаписать прогресс.
    await tester.tap(find.byType(TextField));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(await harness.logs.getAll(), hasLength(1));

    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  });

  testWidgets('session complete shows dialog', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    await typeAndCheck(tester, 'apple');
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('Сессия завершена'), findsOneWidget);
    expect(find.text('Верно: 1 из 1'), findsOneWidget);
  });

  testWidgets('parse-word button opens word sheet', (tester) async {
    final harness = Harness();
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    // Кнопка видна всегда, под полем ввода (Phase 30c).
    expect(find.text('Разобрать слово'), findsOneWidget);

    await tester.tap(find.text('Разобрать слово'));
    await tester.pumpAndSettle();

    expect(find.text('apple'), findsOneWidget);
    expect(find.text('учреждение'), findsOneWidget);
  });

  testWidgets('app bar title is Russian by default', (tester) async {
    await tester.pumpWidget(Harness().app());
    await tester.pumpAndSettle();

    expect(find.text('Аудио-диктант'), findsOneWidget);
  });

  testWidgets('switches to EN labels when lang=en', (tester) async {
    await tester.pumpWidget(Harness(lang: AppLanguage.en).app());
    await tester.pumpAndSettle();

    expect(find.text('Dictation'), findsOneWidget);
    expect(find.text('Check'), findsOneWidget);
    expect(find.text('Enter the word...'), findsOneWidget);
    expect(find.text('Tap to hear it again'), findsOneWidget);
  });
}
