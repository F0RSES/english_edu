import 'dart:math';

import 'package:english_edu/core/avatar/avatar_storage.dart';
import 'package:english_edu/core/chat_images/chat_image_picker.dart';
import 'package:english_edu/core/chat_images/chat_image_storage.dart';
import 'package:english_edu/core/crash_reporter.dart';
import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/notifications/notification_service.dart';
import 'package:english_edu/core/stt/speech_input_port.dart';
import 'package:english_edu/core/stt/speech_to_text_engine.dart';
import 'package:english_edu/core/tts/local_piper_engine.dart';
import 'package:english_edu/core/tts/piper_tts_service.dart';
import 'package:english_edu/core/tts/tts_service.dart';
import 'package:english_edu/data/ai/ai_client.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/data/db/phrase_seed_loader.dart';
import 'package:english_edu/data/db/story_seed_loader.dart';
import 'package:english_edu/data/export_payload_codec.dart';
import 'package:english_edu/data/repositories/drift_achievement_repository.dart';
import 'package:english_edu/data/repositories/drift_app_meta_repository.dart';
import 'package:english_edu/data/repositories/drift_challenge_streak_repository.dart';
import 'package:english_edu/data/repositories/drift_chat_repository.dart';
import 'package:english_edu/data/repositories/drift_chat_session_repository.dart';
import 'package:english_edu/data/repositories/drift_cloze_task_repository.dart';
import 'package:english_edu/data/repositories/drift_daily_challenge_repository.dart';
import 'package:english_edu/data/repositories/drift_frozen_days_repository.dart';
import 'package:english_edu/data/repositories/drift_game_session_repository.dart';
import 'package:english_edu/data/repositories/drift_inventory_repository.dart';
import 'package:english_edu/data/repositories/drift_phrase_repository.dart';
import 'package:english_edu/data/repositories/drift_progress_repository.dart';
import 'package:english_edu/data/repositories/drift_review_log_repository.dart';
import 'package:english_edu/data/repositories/drift_settings_repository.dart';
import 'package:english_edu/data/repositories/drift_stats_repository.dart';
import 'package:english_edu/data/repositories/drift_story_repository.dart';
import 'package:english_edu/data/repositories/drift_typing_record_repository.dart';
import 'package:english_edu/data/repositories/drift_user_category_repository.dart';
import 'package:english_edu/data/repositories/drift_wallet_repository.dart';
import 'package:english_edu/data/repositories/drift_word_hint_repository.dart';
import 'package:english_edu/data/repositories/drift_word_repository.dart';
import 'package:english_edu/data/repositories/drift_word_translation_repository.dart';
import 'package:english_edu/data/seed_loader.dart';
import 'package:english_edu/data/sync/supabase_cloud_auth_service.dart';
import 'package:english_edu/data/sync/supabase_cloud_sync_service.dart';
import 'package:english_edu/data/sync/supabase_remote_progress_store.dart';
import 'package:english_edu/domain/entities/chat_message.dart';
import 'package:english_edu/domain/entities/chat_session.dart';
import 'package:english_edu/domain/entities/daily_stats.dart';
import 'package:english_edu/domain/entities/phrase.dart';
import 'package:english_edu/domain/entities/story.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/repositories/achievement_repository.dart';
import 'package:english_edu/domain/repositories/app_meta_repository.dart';
import 'package:english_edu/domain/repositories/challenge_streak_repository.dart';
import 'package:english_edu/domain/repositories/chat_repository.dart';
import 'package:english_edu/domain/repositories/chat_session_repository.dart';
import 'package:english_edu/domain/repositories/cloze_task_repository.dart';
import 'package:english_edu/domain/repositories/daily_challenge_repository.dart';
import 'package:english_edu/domain/repositories/frozen_days_repository.dart';
import 'package:english_edu/domain/repositories/game_session_repository.dart';
import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/repositories/phrase_repository.dart';
import 'package:english_edu/domain/repositories/progress_repository.dart';
import 'package:english_edu/domain/repositories/review_log_repository.dart';
import 'package:english_edu/domain/repositories/settings_repository.dart';
import 'package:english_edu/domain/repositories/stats_repository.dart';
import 'package:english_edu/domain/repositories/story_repository.dart';
import 'package:english_edu/domain/repositories/typing_record_repository.dart';
import 'package:english_edu/domain/repositories/user_category_repository.dart';
import 'package:english_edu/domain/repositories/wallet_repository.dart';
import 'package:english_edu/domain/repositories/word_hint_repository.dart';
import 'package:english_edu/domain/repositories/word_repository.dart';
import 'package:english_edu/domain/repositories/word_translation_repository.dart';
import 'package:english_edu/domain/services/chat_generator.dart';
import 'package:english_edu/domain/services/cloud_auth_service.dart';
import 'package:english_edu/domain/services/cloud_sync_service.dart';
import 'package:english_edu/domain/services/cloze_generator.dart';
import 'package:english_edu/domain/services/error_explainer.dart';
import 'package:english_edu/domain/services/error_task_generator.dart';
import 'package:english_edu/domain/services/hint_generator.dart';
import 'package:english_edu/domain/services/sentence_generator.dart';
import 'package:english_edu/domain/services/word_translator.dart';
import 'package:english_edu/domain/srs/sm2_srs_calculator.dart';
import 'package:english_edu/domain/srs/srs_calculator.dart';
import 'package:english_edu/domain/usecases/award_coins.dart';
import 'package:english_edu/domain/usecases/check_achievements.dart';
import 'package:english_edu/domain/usecases/claim_daily_challenge.dart';
import 'package:english_edu/domain/usecases/compute_streak.dart';
import 'package:english_edu/domain/usecases/create_user_category.dart';
import 'package:english_edu/domain/usecases/explain_error.dart';
import 'package:english_edu/domain/usecases/export_progress.dart';
import 'package:english_edu/domain/usecases/extract_unknown_words.dart';
import 'package:english_edu/domain/usecases/flip_memory_card.dart';
import 'package:english_edu/domain/usecases/generate_dictation_queue.dart';
import 'package:english_edu/domain/usecases/generate_error_task.dart';
import 'package:english_edu/domain/usecases/generate_listening_sentence.dart';
import 'package:english_edu/domain/usecases/generate_memory_game.dart';
import 'package:english_edu/domain/usecases/generate_scramble_puzzles.dart';
import 'package:english_edu/domain/usecases/generate_sentence_puzzle.dart';
import 'package:english_edu/domain/usecases/generate_typing_session.dart';
import 'package:english_edu/domain/usecases/get_analytics.dart';
import 'package:english_edu/domain/usecases/get_cloze_task.dart';
import 'package:english_edu/domain/usecases/get_or_create_daily_challenge.dart';
import 'package:english_edu/domain/usecases/get_smart_review_queue.dart';
import 'package:english_edu/domain/usecases/get_today_queue.dart';
import 'package:english_edu/domain/usecases/get_user_categories.dart';
import 'package:english_edu/domain/usecases/get_weak_words_queue.dart';
import 'package:english_edu/domain/usecases/get_word_hint.dart';
import 'package:english_edu/domain/usecases/import_progress.dart';
import 'package:english_edu/domain/usecases/mark_missed_day.dart';
import 'package:english_edu/domain/usecases/purchase_shop_item.dart';
import 'package:english_edu/domain/usecases/record_review.dart';
import 'package:english_edu/domain/usecases/reset_progress.dart';
import 'package:english_edu/domain/usecases/save_typing_record.dart';
import 'package:english_edu/domain/usecases/send_chat_message.dart';
import 'package:english_edu/domain/usecases/submit_typing_answer.dart';
import 'package:english_edu/domain/usecases/translate_word.dart';
import 'package:english_edu/domain/usecases/undo_last_review.dart';
import 'package:english_edu/domain/usecases/update_challenge_progress.dart';
import 'package:english_edu/domain/usecases/update_challenge_streak.dart';
import 'package:english_edu/domain/usecases/update_word_status.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/domain/value_objects/analytics.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';
import 'package:english_edu/domain/value_objects/challenge_streak.dart';
import 'package:english_edu/domain/value_objects/daily_challenge.dart';
import 'package:english_edu/domain/value_objects/daily_goal.dart';
import 'package:english_edu/domain/value_objects/dictionary_entry.dart';
import 'package:english_edu/domain/value_objects/local_date.dart';
import 'package:english_edu/domain/value_objects/review_log_id.dart';
import 'package:english_edu/domain/value_objects/sentence_analysis.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/smart_review_item.dart';
import 'package:english_edu/domain/value_objects/streak_info.dart';
import 'package:english_edu/domain/value_objects/today_queue.dart';
import 'package:english_edu/domain/value_objects/tts_voice.dart';
import 'package:english_edu/domain/value_objects/typing_record.dart';
import 'package:english_edu/domain/value_objects/user_category.dart';
import 'package:english_edu/domain/value_objects/word_category.dart';
import 'package:english_edu/presentation/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Riverpod providers без codegen.
///
/// `riverpod_annotation` появится в 2a.3 (BL-26). Несколько провайдеров
/// намеренно не реализованы и переопределяются в `main`/тестах: база данных,
/// источник идентификаторов логов и отчётчик сбоев.

/// Озвучивание нейросетевым Piper (Phase 70, ADR-067).
///
/// В тестах переопределяется на фейк: реальный движок требует ассетов
/// моделей и нативной библиотеки. Инициализация ленивая — при первом
/// speak, синтез и воспроизведение идут в изоляте пакета, старт приложения
/// не задерживается.
final ttsProvider = Provider<TtsService>(
  (ref) => PiperTtsService(
    engine: LocalPiperEngine(),
    logger: ref.watch(loggerProvider),
  ),
);

/// Голосовой ввод в чате (Phase 75a, ADR-071).
///
/// В тестах переопределяется фейком: реальный распознаватель требует
/// микрофона и системного сервиса. keepAlive: сессия переживает шторки.
final speechInputProvider = Provider<SpeechInputPort>(
  (ref) => SpeechToTextEngine(),
);

/// Экипированный голос Piper (Phase 66; 70 — Piper, ADR-067).
///
/// Голос магазина важнее настроек; без экипировки — бесплатный Default
/// (`en_US-lessac-medium`). Предмет читается одноразовым `getEquipped`
/// (паттерн 65d: `.future` StreamProvider без слушателя состояния не
/// завершается);
/// watch потока даёт пересчёт при смене экипировки.
final equippedVoiceProvider = FutureProvider<String>((ref) async {
  ref.watch(equippedItemsProvider);
  final equippedId = await ref
      .watch(inventoryRepositoryProvider)
      .getEquipped(ShopItemType.ttsVoice);
  final item = equippedId == null ? null : ShopCatalog.byId(equippedId);
  if (item == null) {
    return TtsVoice.defaultId;
  }
  return TtsVoice.parse(item.data).id;
});

/// Пройден ли онбординг (BL-61).
///
/// Начальное значение приходит из `bootstrapApp` (override в `main`), экран
/// онбординга выставляет `true` перед переходом на главную. Роутер читает
/// значение через `ref.read` в `redirect`, поэтому видит его сразу.
final class OnboardingSeen extends Notifier<bool> {
  /// Создаёт notifier; [seeded] — значение из БД на старте.
  OnboardingSeen({bool seeded = false}) : _seeded = seeded;

  final bool _seeded;

  @override
  bool build() => _seeded;

  /// Помечает онбординг пройденным.
  void markSeen() => state = true;
}

/// Флаг «онбординг пройден».
final onboardingSeenProvider = NotifierProvider<OnboardingSeen, bool>(
  OnboardingSeen.new,
);

/// Локальное хранилище аватаров (ADR-044): файлы в appDocuments/avatars.
final avatarStorageProvider = Provider<AvatarStorage>((ref) => AvatarStorage());

/// Клиент AI-подсказок (ADR-019). Сеть — только по явному действию.
final aiClientProvider = Provider<AiClient>((ref) => AiClient(http.Client()));

/// Генератор подсказок: реализация — `AiClient` (ADR-019).
///
/// Домен зависит от интерфейса, поэтому `http` в domain не протекает.
final hintGeneratorProvider = Provider<HintGenerator>(
  (ref) => ref.watch(aiClientProvider),
);

/// Генератор заданий мини-игры; реализация — `AiClient` (Phase 8).
final errorTaskGeneratorProvider = Provider<ErrorTaskGenerator>(
  (ref) => ref.watch(aiClientProvider),
);

/// Задание «Охоты на ошибки» с повторными попытками (Phase 26a).
final generateErrorTaskProvider = Provider<GenerateErrorTask>(
  (ref) => GenerateErrorTask(
    generator: ref.watch(errorTaskGeneratorProvider),
    settings: ref.watch(settingsRepositoryProvider),
  ),
);

/// Генератор заданий «Заполни пропуск»; реализация — `AiClient` (ADR-025).
final clozeGeneratorProvider = Provider<ClozeGenerator>(
  (ref) => ref.watch(aiClientProvider),
);

/// Генератор ответов чата; реализация — `AiClient` (ADR-041).
final chatGeneratorProvider = Provider<ChatGenerator>(
  (ref) => ref.watch(aiClientProvider),
);

/// Объяснение ошибок в играх; реализация — `AiClient` (ADR-042).
final errorExplainerProvider = Provider<ErrorExplainer>(
  (ref) => ref.watch(aiClientProvider),
);

/// Словарный перевод слова: кэш → AI → кэш (BL-96, schema v20).
///
/// UI читает этот же провайдер (Phase 28b), поэтому кэш подключается без
/// правок виджетов и их тестовых override.
final translationGeneratorProvider = Provider<TranslationGenerator>(
  (ref) => TranslateWord(
    translations: ref.watch(wordTranslationRepositoryProvider),
    generator: ref.watch(aiClientProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Перевод предложения (Phase 53b): in-memory кэш на сессию.
///
/// Ключ — текст предложения; `FutureProvider.family` не autoDispose,
/// поэтому повторное открытие шторки примера не ходит в сеть. Запрос
/// уходит только по явному нажатию «Перевести» (ADR-019). Постоянный
/// кэш — отдельная задача: схема БД в Phase 53b не менялась.
final FutureProviderFamily<String, String> sentenceTranslationProvider =
    FutureProvider.family<String, String>(
      (ref, sentence) =>
          ref.watch(aiClientProvider).translateSentence(sentence),
      // Повтор — только вручную по кнопке (ADR-019): дефолтный авто-retry
      // Riverpod (10 попыток с backoff) молча ходил бы в сеть после ошибки.
      // null из retry-функции = не повторять (retry: null ушёл бы в дефолт).
      retry: (_, _) => null,
    );

/// Разбор предложения (Phase 54c): in-memory кэш на сессию.
///
/// Ключ — текст предложения; повторное открытие шторки не ходит в сеть.
/// Запрос уходит при открытии шторки (явное действие). Авто-retry отключён:
/// повтор вручную кнопкой «Повторить» (invalidate).
final FutureProviderFamily<SentenceAnalysis, String> sentenceAnalysisProvider =
    FutureProvider.family<SentenceAnalysis, String>(
      (ref, sentence) => ref.watch(aiClientProvider).analyzeSentence(sentence),
      retry: (_, _) => null,
    );

/// Кэш заданий «Заполни пропуск» (ADR-025, schema v7).
final clozeTaskRepositoryProvider = Provider<ClozeTaskRepository>(
  (ref) => DriftClozeTaskRepository(ref.watch(appDatabaseProvider)),
);

/// Задание «Заполни пропуск»: кэш → AI → кэш (ADR-025).
final getClozeTaskProvider = Provider<GetClozeTask>(
  (ref) => GetClozeTask(
    tasks: ref.watch(clozeTaskRepositoryProvider),
    generator: ref.watch(clozeGeneratorProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Хранилище AI-подсказок (ADR-019, schema v4).
final wordHintRepositoryProvider = Provider<WordHintRepository>(
  (ref) => DriftWordHintRepository(ref.watch(appDatabaseProvider)),
);

/// Подсказка к слову: кэш → AI → кэш (ADR-019).
final getWordHintProvider = Provider<GetWordHint>(
  (ref) => GetWordHint(
    hints: ref.watch(wordHintRepositoryProvider),
    generator: ref.watch(hintGeneratorProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Кэш словарных переводов (BL-96, schema v20).
final wordTranslationRepositoryProvider = Provider<WordTranslationRepository>(
  (ref) => DriftWordTranslationRepository(ref.watch(appDatabaseProvider)),
);

/// Логгер приложения.
final loggerProvider = Provider<Logger>((ref) => const DebugLogger());

/// Локальные напоминания. Переопределяется в `main` (ADR-017).
final notificationServiceProvider = Provider<NotificationService>((ref) {
  throw UnimplementedError('Override notificationServiceProvider in main');
});

/// Отчётчик сбоев. Переопределяется в `main` (ADR-016).
///
/// По умолчанию не реализован намеренно: без явного выбора между Sentry и
/// заглушкой сбой ушёл бы «в никуда» молча.
final crashReporterProvider = Provider<CrashReporter>((ref) {
  throw UnimplementedError('Override crashReporterProvider in main');
});

/// Открытая база данных приложения. Переопределяется в `main`.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Override appDatabaseProvider in main');
});

/// Часы приложения. В тестах переопределяются на фиксированные.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Бандл ассетов. Переопределяется в тестах, чтобы подменить seed-файл.
final assetBundleProvider = Provider<AssetBundle>((ref) => rootBundle);

/// Источник идентификаторов журнала. Переопределяется в `main`.
///
/// В `main` подставляется `NextReviewLogIdGenerator(maxId + 1)` (ADR-009).
/// После `ImportProgress` счётчик нужно пересчитать: провайдер инвалидируется
/// и создаётся заново от нового `max(id)`. Пока импорт в UI не вызывается —
/// пересчёт отложен до Phase 5 (BL-36).
final nextReviewLogIdProvider = Provider<ReviewLogId Function()>((ref) {
  throw UnimplementedError('Override nextReviewLogIdProvider in main');
});

/// Реализация SM-2.
final srsCalculatorProvider = Provider<SrsCalculator>(
  (ref) => const Sm2SrsCalculator(),
);

/// Доступ к словарю.
final wordRepositoryProvider = Provider<WordRepository>(
  (ref) => DriftWordRepository(ref.watch(appDatabaseProvider)),
);

/// Доступ к прогрессу.
final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => DriftProgressRepository(ref.watch(appDatabaseProvider)),
);

/// Доступ к журналу ответов.
final reviewLogRepositoryProvider = Provider<ReviewLogRepository>(
  (ref) => DriftReviewLogRepository(ref.watch(appDatabaseProvider)),
);

/// Доступ к настройкам.
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Настройки пользователя как async-данные (Phase 27a).
///
/// AppBar главной показывает отсюда уровень; после сохранения настроек
/// провайдер инвалидируется, чтобы селектор не показывал старое значение.
final settingsProvider = FutureProvider<UserSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).get(),
);

/// Язык интерфейса (Phase 27b).
///
/// UI смотрит отсюда язык; при смене языка провайдер инвалидируется
/// вместе с `settingsProvider`. Пока настройки не прочитаны — ru.
final languageProvider = FutureProvider<AppLanguage>((ref) async {
  final settings = await ref.watch(settingsRepositoryProvider).get();
  return settings.language;
});

/// Доступ к дневной статистике.
final statsRepositoryProvider = Provider<StatsRepository>(
  (ref) => DriftStatsRepository(ref.watch(appDatabaseProvider)),
);

/// Доступ к заморозкам серии (ADR-015).
final frozenDaysRepositoryProvider = Provider<FrozenDaysRepository>(
  (ref) => DriftFrozenDaysRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Пометка пропущенного дня заморозкой (ADR-015).
final markMissedDayProvider = Provider<MarkMissedDay>(
  (ref) => MarkMissedDay(frozen: ref.watch(frozenDaysRepositoryProvider)),
);

/// Служебные метаданные приложения (Phase 39c).
final appMetaRepositoryProvider = Provider<AppMetaRepository>(
  (ref) => DriftAppMetaRepository(ref.watch(appDatabaseProvider)),
);

/// Кошелёк монет (Phase 57a, ADR-050).
final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => DriftWalletRepository(ref.watch(appDatabaseProvider)),
);

/// Начисление монет за учебные события (Phase 57a).
final awardCoinsProvider = Provider<AwardCoins>(
  (ref) => AwardCoins(wallet: ref.watch(walletRepositoryProvider)),
);

/// Баланс монет как поток: UI обновляется реактивно при начислении.
final userWalletProvider = StreamProvider<int>(
  (ref) => ref.watch(walletRepositoryProvider).watchCoins(),
);

/// Инвентарь купленных предметов (Phase 57b, ADR-051).
final inventoryRepositoryProvider = Provider<InventoryRepository>(
  (ref) => DriftInventoryRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Журнал игровых сессий для достижений (Phase 57d, ADR-053).
final gameSessionRepositoryProvider = Provider<GameSessionRepository>(
  (ref) => DriftGameSessionRepository(ref.watch(appDatabaseProvider)),
);

/// Покупка предмета магазина: проверка, списание, запись.
final purchaseShopItemProvider = Provider<PurchaseShopItem>(
  (ref) => PurchaseShopItem(
    wallet: ref.watch(walletRepositoryProvider),
    inventory: ref.watch(inventoryRepositoryProvider),
  ),
);

/// Купленные предметы как поток: витрина реагирует на покупки.
final inventoryProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(inventoryRepositoryProvider).watchAllPurchased(),
);

/// Активные предметы по типам как поток: витрина и тема реагируют на
/// экипировку. itemId разрешается в товар каталога (Phase 57c, ADR-052).
final equippedItemsProvider = StreamProvider<Map<ShopItemType, ShopItem>>(
  (ref) =>
      ref.watch(inventoryRepositoryProvider).watchEquipped().map((equipped) {
        final items = <ShopItemType, ShopItem>{};
        for (final entry in equipped.entries) {
          final item = ShopCatalog.byId(entry.value);
          if (item != null) {
            items[entry.key] = item;
          }
        }
        return items;
      }),
);

/// Итоговая светлая тема с учётом экипированных предметов (Phase 57c).
///
/// Композиционный корень: DI собирает тему из presentation/theme.dart и
/// доменного каталога — экраны получают готовую ThemeData. Превью магазина
/// (60a, ADR-057) живёт локально в шторке осмотра и тему приложения не меняет.
final appThemeProvider = Provider<ThemeData>((ref) {
  final equipped = {...?ref.watch(equippedItemsProvider).value};
  return buildLightTheme(equipped: equipped);
});

/// Итоговая тёмная тема с учётом экипированных предметов (Phase 57c).
final appDarkThemeProvider = Provider<ThemeData>((ref) {
  final equipped = {...?ref.watch(equippedItemsProvider).value};
  return buildDarkTheme(equipped: equipped);
});

/// Загрузчик seed-контента.
final seedLoaderProvider = Provider<SeedLoader>(
  (ref) => JsonSeedLoader(
    words: ref.watch(wordRepositoryProvider),
    bundle: ref.watch(assetBundleProvider),
    meta: ref.watch(appMetaRepositoryProvider),
  ),
);

/// Очередь на сегодня: use case.
///
/// Отдельно от [getTodayQueueProvider], чтобы тесты подменяли реализацию
/// (`overrideWithValue`) без пересчёта async-состояния.
final getTodayQueueUseCaseProvider = Provider<GetTodayQueue>(
  (ref) => GetTodayQueue(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Очередь на сегодня как async-данные экрана.
///
/// `FutureProvider`, а не будущий объект в `build`: состоянием владеет
/// провайдер, поэтому `ref.invalidate` действительно запускает пересчёт —
/// иначе главный экран показывал бы прогресс до урока.
final getTodayQueueProvider = FutureProvider<TodayQueue>(
  (ref) => ref.watch(getTodayQueueUseCaseProvider)(),
);

/// Хранилище ежедневных заданий (ADR-030, schema v8).
final dailyChallengeRepositoryProvider = Provider<DailyChallengeRepository>(
  (ref) => DriftDailyChallengeRepository(ref.watch(appDatabaseProvider)),
);

/// Задание дня: возвращает существующее или создаёт новое (ADR-030).
final getOrCreateDailyChallengeProvider = Provider<GetOrCreateDailyChallenge>(
  (ref) => GetOrCreateDailyChallenge(
    repo: ref.watch(dailyChallengeRepositoryProvider),
    clock: ref.watch(clockProvider),
    // `Random()` без seed: тип задания должен меняться от дня ко дню.
    random: Random(),
  ),
);

/// Прогресс задания дня после ответа (ADR-030).
final updateChallengeProgressProvider = Provider<UpdateChallengeProgress>(
  (ref) => UpdateChallengeProgress(
    repo: ref.watch(dailyChallengeRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Награда за выполненное задание дня (ADR-030).
final claimDailyChallengeProvider = Provider<ClaimDailyChallenge>(
  (ref) => ClaimDailyChallenge(
    challenges: ref.watch(dailyChallengeRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    streaks: ref.watch(updateChallengeStreakProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Smart Review: ранжированная очередь повтора (ADR-033).
final getSmartReviewQueueProvider = Provider<GetSmartReviewQueue>(
  (ref) => GetSmartReviewQueue(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Очередь умного повторения с причинами.
final smartReviewQueueProvider = FutureProvider<List<SmartReviewItem>>(
  (ref) => ref.watch(getSmartReviewQueueProvider)(),
);

/// Сколько слов попадёт в умное повторение — для бейджа на главной.
final smartReviewCountProvider = FutureProvider<int>(
  (ref) async => (await ref.watch(smartReviewQueueProvider.future)).length,
);

/// Умное повторение как очередь урока.
///
/// `LessonScreen` работает с `TodayQueue`, поэтому причины и score остаются
/// в domain-провайдере, а экран получает привычный тип. `newWords` пуст: это
/// режим повторения.
final smartReviewTodayQueueProvider = FutureProvider<TodayQueue>((ref) async {
  final items = await ref.watch(smartReviewQueueProvider.future);
  return TodayQueue(
    due: [for (final item in items) item.word],
    newWords: const [],
  );
});

/// Хранилище серии выполненных заданий (ADR-032, schema v9).
final challengeStreakRepositoryProvider = Provider<ChallengeStreakRepository>(
  (ref) => DriftChallengeStreakRepository(ref.watch(appDatabaseProvider)),
);

/// Обновление серии при выдаче награды (ADR-032).
final updateChallengeStreakProvider = Provider<UpdateChallengeStreak>(
  (ref) => UpdateChallengeStreak(
    repo: ref.watch(challengeStreakRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Серия выполненных заданий как async-данные карточки.
///
/// Пустое хранилище отдаётся нулевой серией: бейджу нужно число, а не
/// обработка null в виджете.
final challengeStreakProvider = FutureProvider<ChallengeStreak>(
  (ref) async =>
      await ref.watch(challengeStreakRepositoryProvider).get() ??
      ChallengeStreak.empty(DateTime.utc(1970)),
);

/// Задание дня как async-данные главного экрана.
///
/// `FutureProvider`, а не future из `build`: после награды `ref.invalidate`
/// перечитывает задание, и карточка показывает «Выполнено».
final dailyChallengeProvider = FutureProvider<DailyChallenge>(
  (ref) => ref.watch(getOrCreateDailyChallengeProvider)(),
);

/// Запись ответа.
final recordReviewProvider = Provider<RecordReview>(
  (ref) => RecordReview(
    progress: ref.watch(progressRepositoryProvider),
    reviewLog: ref.watch(reviewLogRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    words: ref.watch(wordRepositoryProvider),
    srs: ref.watch(srsCalculatorProvider),
    nextLogId: ref.watch(nextReviewLogIdProvider),
    clock: ref.watch(clockProvider),
    challengeProgress: ref.watch(updateChallengeProgressProvider),
    checkAchievements: ref.watch(checkAchievementsProvider),
  ),
);

/// Проблемные слова для отдельного повторения (ADR-026).
final getWeakWordsQueueProvider = Provider<GetWeakWordsQueue>(
  (ref) => GetWeakWordsQueue(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
  ),
);

/// Очередь проблемных слов как async-данные урока.
///
/// `FutureProvider`, а не future из `build`: экран урока читает `.future`,
/// а `ref.invalidate` после сессии пересчитывает её.
final weakWordsQueueProvider = FutureProvider<TodayQueue>(
  (ref) => ref.watch(getWeakWordsQueueProvider)(),
);

/// Количество проблемных слов для бейджа на кнопке (ADR-026).
final weakWordsCountProvider = FutureProvider<int>(
  (ref) async => (await ref.watch(weakWordsQueueProvider.future)).due.length,
);

/// Генератор очереди аудио-диктанта (ADR-028).
///
/// `Random()` без seed: порядок слов должен меняться от сессии к сессии.
/// Тесты подменяют провайдер целиком.
final generateDictationQueueProvider = Provider<GenerateDictationQueue>(
  (ref) => GenerateDictationQueue(
    words: ref.watch(wordRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Генератор заданий «Собери слово» (ADR-027).
///
/// `Random()` без seed: в приложении перестановка должна отличаться от раза к
/// разу. Тесты подменяют провайдер целиком, поэтому seed здесь не нужен.
final generateScramblePuzzlesProvider = Provider<GenerateScramblePuzzles>(
  (ref) => GenerateScramblePuzzles(
    words: ref.watch(wordRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Генератор заданий «Собери предложение»; реализация — `AiClient`
/// (Phase 35). Вызывается только когда у слова нет exampleSentence.
final sentenceGeneratorProvider = Provider<SentenceGenerator>(
  (ref) => ref.watch(aiClientProvider),
);

/// Задание «Собери предложение»: exampleSentence офлайн, иначе AI
/// (Phase 35).
///
/// `Random()` без seed: порядок слов должен меняться от сессии к сессии.
/// Тесты подменяют провайдер целиком, поэтому seed здесь не нужен.
final generateSentencePuzzleProvider = Provider<GenerateSentencePuzzle>(
  (ref) => GenerateSentencePuzzle(
    words: ref.watch(wordRepositoryProvider),
    generator: ref.watch(sentenceGeneratorProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Задание «Аудио-диктант предложений»: exampleSentence офлайн, иначе AI
/// (Phase 36b). Без перемешивания: предложение вводится целиком.
///
/// `Random()` без seed: предложения должны меняться от сессии к сессии.
/// Тесты подменяют провайдер целиком.
final generateListeningSentenceProvider = Provider<GenerateListeningSentence>(
  (ref) => GenerateListeningSentence(
    words: ref.watch(wordRepositoryProvider),
    generator: ref.watch(sentenceGeneratorProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Сводка для экрана аналитики (ADR-021).
final getAnalyticsProvider = Provider<GetAnalytics>(
  (ref) => GetAnalytics(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Аналитика как async-данные экрана.
///
/// `FutureProvider`, а не future из `build`: иначе любой rebuild
/// перезапускал бы три запроса к БД (BL-41).
final analyticsProvider = FutureProvider<Analytics>(
  (ref) => ref.watch(getAnalyticsProvider)(),
);

/// Расчёт серии: use case.
///
/// Отдельно от [computeStreakProvider] — тесты подменяют реализацию.
final computeStreakUseCaseProvider = Provider<ComputeStreak>(
  (ref) => ComputeStreak(
    stats: ref.watch(statsRepositoryProvider),
    frozen: ref.watch(frozenDaysRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Серия дней как async-данные экрана.
///
/// `FutureProvider`: кэшем владеет провайдер, `ref.invalidate` пересчитывает
/// серию после урока.
final computeStreakProvider = FutureProvider<StreakInfo>(
  (ref) => ref.watch(computeStreakUseCaseProvider)(),
);

/// План и факт ответов на сегодня.
///
/// Статистика дня и настройки читаются параллельно: карточке цели нужны оба
/// значения, а последовательное ожидание удвоило бы время до первого кадра.
final dailyGoalProvider = FutureProvider<DailyGoal>((ref) async {
  final today = LocalDate.fromDateTime(ref.watch(clockProvider)().toLocal());
  final results = await Future.wait<Object?>([
    ref.watch(statsRepositoryProvider).getForDate(today),
    ref.watch(settingsRepositoryProvider).get(),
  ]);
  final settings = results[1]! as UserSettings;
  return DailyGoal(
    stats: results[0] as DailyStats?,
    target: settings.dailyNewLimit + settings.dailyReviewLimit,
  );
});

/// Экспорт состояния.
final exportProgressProvider = Provider<ExportProgress>(
  (ref) => ExportProgress(
    settings: ref.watch(settingsRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    reviewLog: ref.watch(reviewLogRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    words: ref.watch(wordRepositoryProvider),
    frozen: ref.watch(frozenDaysRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// JSON-кодек снимка состояния (схема v5 — актуально).
///
/// Живёт в data-слое, но экраны получают его через DI: presentation не должен
/// импортировать data напрямую.
final payloadCodecProvider = Provider<ExportPayloadCodec>(
  (ref) => ExportPayloadCodec(logger: ref.watch(loggerProvider)),
);

/// Сброс прогресса обучения (ADR-013).
final resetProgressProvider = Provider<ResetProgress>(
  (ref) => ResetProgress(
    progress: ref.watch(progressRepositoryProvider),
    reviewLog: ref.watch(reviewLogRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    frozen: ref.watch(frozenDaysRepositoryProvider),
  ),
);

/// Ручное управление статусом слова из словаря (Phase 39e).
final updateWordStatusProvider = Provider<UpdateWordStatus>(
  (ref) => UpdateWordStatus(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    meta: ref.watch(appMetaRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Импорт состояния.
final importProgressProvider = Provider<ImportProgress>(
  (ref) => ImportProgress(
    words: ref.watch(wordRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    reviewLog: ref.watch(reviewLogRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    frozen: ref.watch(frozenDaysRepositoryProvider),
  ),
);

/// Поисковый запрос словаря.
///
/// Riverpod 3: `StateProvider` ушёл в legacy, поэтому используется `Notifier`.
final class DictionarySearchQuery extends Notifier<String> {
  @override
  String build() => '';

  /// Заменяет текущий запрос.
  // Намеренно не сеттер: вызов из UI не должен читаться как присваивание
  // состояния виджета, а `set query` для Notifier выглядит именно так.
  // ignore: use_setters_to_change_properties
  void update(String value) => state = value;
}

/// Выбранный уровень фильтра словаря; null — «Все уровни» (Phase 39a).
final class DictionaryLevelFilter extends Notifier<CefrLevel?> {
  @override
  CefrLevel? build() => null;

  /// Заменяет выбранный уровень.
  // Намеренно не сеттер: паттерн DictionarySearchQuery.
  // ignore: use_setters_to_change_properties
  void update(CefrLevel? value) => state = value;
}

/// Выбранная категория фильтра словаря; all — фильтр выключен (Phase 39a).
final class DictionaryCategoryFilter extends Notifier<WordCategory> {
  @override
  WordCategory build() => WordCategory.all;

  /// Заменяет выбранную категорию.
  // Намеренно не сеттер: паттерн DictionarySearchQuery.
  // ignore: use_setters_to_change_properties
  void update(WordCategory value) => state = value;
}

/// Сборка партии «Memory» (ADR-036).
///
/// `Random()` без seed: расклад должен меняться от партии к партии.
final generateMemoryGameProvider = Provider<GenerateMemoryGame>(
  (ref) => GenerateMemoryGame(
    words: ref.watch(wordRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Правило хода в «Memory»: чистая функция, состояние приходит снаружи.
final flipMemoryCardProvider = Provider<FlipMemoryCard>(
  (ref) => const FlipMemoryCard(),
);

/// Справочник фраз (ADR-038, schema v13).
final phraseRepositoryProvider = Provider<PhraseRepository>(
  (ref) => DriftPhraseRepository(ref.watch(appDatabaseProvider)),
);

/// Загрузчик фраз из ассетов.
final phraseSeedLoaderProvider = Provider<PhraseSeedLoader>(
  (ref) => PhraseSeedLoader(
    phrases: ref.watch(phraseRepositoryProvider),
    bundle: ref.watch(assetBundleProvider),
    meta: ref.watch(appMetaRepositoryProvider),
  ),
);

/// Фразы для экрана; при первом обращении таблица наполняется из ассетов.
final phrasesProvider = FutureProvider<List<Phrase>>((ref) async {
  final repo = ref.watch(phraseRepositoryProvider);
  await ref.watch(phraseSeedLoaderProvider).load();
  return await repo.getAll();
});

/// Рассказы для чтения (ADR-039, schema v14).
final storyRepositoryProvider = Provider<StoryRepository>(
  (ref) => DriftStoryRepository(ref.watch(appDatabaseProvider)),
);

/// Загрузчик рассказов из ассетов.
final storySeedLoaderProvider = Provider<StorySeedLoader>(
  (ref) => StorySeedLoader(
    stories: ref.watch(storyRepositoryProvider),
    bundle: ref.watch(assetBundleProvider),
    meta: ref.watch(appMetaRepositoryProvider),
  ),
);

/// Рассказы для экрана; при первом обращении таблица наполняется из ассетов.
final storiesProvider = FutureProvider<List<Story>>((ref) async {
  await ref.watch(storySeedLoaderProvider).load();
  return await ref.watch(storyRepositoryProvider).getAll();
});

/// Рассказы одного уровня CEFR.
final FutureProviderFamily<List<Story>, CefrLevel> storiesByLevelProvider =
    FutureProvider.family<List<Story>, CefrLevel>((ref, level) async {
      await ref.watch(storySeedLoaderProvider).load();
      return await ref.watch(storyRepositoryProvider).getByLevel(level);
    });

/// Незнакомые слова текста рассказа (ADR-039).
final extractUnknownWordsProvider = Provider<ExtractUnknownWords>(
  (ref) => ExtractUnknownWords(words: ref.watch(wordRepositoryProvider)),
);

/// Хранилище рекордов «Typing Speed» (ADR-037, schema v12).
final typingRecordRepositoryProvider = Provider<TypingRecordRepository>(
  (ref) => DriftTypingRecordRepository(ref.watch(appDatabaseProvider)),
);

/// Сборка заезда: 10 случайных слов.
final generateTypingSessionProvider = Provider<GenerateTypingSession>(
  (ref) => GenerateTypingSession(
    words: ref.watch(wordRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    random: Random(),
  ),
);

/// Проверка ввода: чистая функция.
final submitTypingAnswerProvider = Provider<SubmitTypingAnswer>(
  (ref) => const SubmitTypingAnswer(),
);

/// Сохранение результата заезда.
final saveTypingRecordProvider = Provider<SaveTypingRecord>(
  (ref) => SaveTypingRecord(
    records: ref.watch(typingRecordRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Лучший результат для AppBar.
final bestTypingRecordProvider = FutureProvider<TypingRecord?>(
  (ref) => ref.watch(typingRecordRepositoryProvider).getBest(),
);

/// Хранилище достижений (ADR-035, schema v11).
final achievementRepositoryProvider = Provider<AchievementRepository>(
  (ref) => DriftAchievementRepository(ref.watch(appDatabaseProvider)),
);

/// Пересчёт достижений после ответа или награды (ADR-035, ADR-053).
final checkAchievementsProvider = Provider<CheckAchievements>(
  (ref) => CheckAchievements(
    achievements: ref.watch(achievementRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
    progress: ref.watch(progressRepositoryProvider),
    frozen: ref.watch(frozenDaysRepositoryProvider),
    challengeStreak: ref.watch(challengeStreakRepositoryProvider),
    reviewLogs: ref.watch(reviewLogRepositoryProvider),
    chat: ref.watch(chatRepositoryProvider),
    typing: ref.watch(typingRecordRepositoryProvider),
    wallet: ref.watch(walletRepositoryProvider),
    inventory: ref.watch(inventoryRepositoryProvider),
    gameSessions: ref.watch(gameSessionRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    words: ref.watch(wordRepositoryProvider),
    wordTranslations: ref.watch(wordTranslationRepositoryProvider),
    appMeta: ref.watch(appMetaRepositoryProvider),
    awardCoins: ref.watch(awardCoinsProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Достижения как async-данные экрана: всегда все типы (ADR-035, Phase 30a).
///
/// БД хранит только достижения с ненулевым прогрессом; недостающие
/// дополняются нулевыми в памяти, чтобы UI показывал «N/40» и заблокированные
/// карточки, а не «0/0» на пустой базе. Один запрос + мерж в памяти, без N+1.
final achievementsProvider = FutureProvider<List<Achievement>>((ref) async {
  final stored = await ref.watch(achievementRepositoryProvider).getAll();
  final byKey = {for (final item in stored) item.type.key: item};
  final now = ref.watch(clockProvider)().toUtc();
  return [
    for (final type in AchievementType.values)
      byKey[type.key] ??
          Achievement(type: type, progress: 0, lastUpdatedAt: now),
  ];
});

/// Хранилище категорий слов (ADR-034, schema v10).
final userCategoryRepositoryProvider = Provider<UserCategoryRepository>(
  (ref) => DriftUserCategoryRepository(
    ref.watch(appDatabaseProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Список категорий для фильтра и диалогов.
final getUserCategoriesProvider = Provider<GetUserCategories>(
  (ref) => GetUserCategories(repo: ref.watch(userCategoryRepositoryProvider)),
);

/// Создание пользовательской категории с проверками имени.
final createUserCategoryProvider = Provider<CreateUserCategory>(
  (ref) => CreateUserCategory(repo: ref.watch(userCategoryRepositoryProvider)),
);

/// Категории как async-данные экрана.
///
/// `FutureProvider`, а не future из `build`: после создания или удаления
/// `ref.invalidate` перечитывает список, и чипы обновляются сразу.
final userCategoriesProvider = FutureProvider<List<UserCategory>>(
  (ref) => ref.watch(getUserCategoriesProvider)(),
);

/// Текст поиска по словарю.
final dictionarySearchQueryProvider =
    NotifierProvider<DictionarySearchQuery, String>(DictionarySearchQuery.new);

/// Выбранный уровень фильтра словаря (Phase 39a).
final dictionaryLevelFilterProvider =
    NotifierProvider<DictionaryLevelFilter, CefrLevel?>(
      DictionaryLevelFilter.new,
    );

/// Выбранная категория фильтра словаря (Phase 39a).
final dictionaryCategoryFilterProvider =
    NotifierProvider<DictionaryCategoryFilter, WordCategory>(
      DictionaryCategoryFilter.new,
    );

/// Словарь с прогрессом по каждому слову.
///
/// Поиск идёт через контракт `WordRepository.search`, а не локальным фильтром:
/// правило сравнения живёт в data-слое. Уровень и категория (Phase 39a)
/// складываются по AND и применяются здесь, чтобы список всегда соответствовал
/// обоим фильтрам, независимо от вкладки статуса.
final dictionaryEntriesProvider = FutureProvider<List<DictionaryEntry>>((
  ref,
) async {
  final query = ref.watch(dictionarySearchQueryProvider);
  final level = ref.watch(dictionaryLevelFilterProvider);
  final category = ref.watch(dictionaryCategoryFilterProvider);
  final wordsRepo = ref.watch(wordRepositoryProvider);
  final words = query.isEmpty
      ? await wordsRepo.getAll()
      : await wordsRepo.search(query);
  final progress = await ref.watch(progressRepositoryProvider).getAll();
  final statusById = {for (final item in progress) item.wordId: item.status};
  return [
    for (final word in words)
      if ((level == null || word.level == level) &&
          category.matches(
            category: word.category,
            partOfSpeech: word.partOfSpeech,
          ))
        DictionaryEntry(word: word, status: statusById[word.id]),
  ];
});

/// Откат последнего ответа в активной сессии (ADR-010).
final undoLastReviewProvider = Provider<UndoLastReview>(
  (ref) => UndoLastReview(
    progress: ref.watch(progressRepositoryProvider),
    reviewLog: ref.watch(reviewLogRepositoryProvider),
    stats: ref.watch(statsRepositoryProvider),
  ),
);

/// История чата с AI-помощником (ADR-041, schema v15).
final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => DriftChatRepository(ref.watch(appDatabaseProvider)),
);

/// Сессии чата (Phase 42, ADR-046, schema v23).
final chatSessionRepositoryProvider = Provider<ChatSessionRepository>(
  (ref) => DriftChatSessionRepository(ref.watch(appDatabaseProvider)),
);

/// Список сессий для drawer истории; инвалидируется после создания,
/// переименования, закрепления, удаления и отправки сообщения.
final chatSessionsProvider = FutureProvider<List<ChatSession>>(
  (ref) => ref.watch(chatSessionRepositoryProvider).getAll(),
);

/// Отправка сообщения помощнику: последние 10 сообщений сессии в контекст
/// (ADR-041); без sessionId создаётся новая сессия (ADR-046).
final sendChatMessageProvider = Provider<SendChatMessage>(
  (ref) => SendChatMessage(
    chat: ref.watch(chatRepositoryProvider),
    sessions: ref.watch(chatSessionRepositoryProvider),
    ai: ref.watch(chatGeneratorProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// Выбор изображения для чата (Phase 76a, ADR-072); в тестах — фейк.
final chatImagePickerProvider = Provider<ChatImagePickerPort>(
  (ref) => PluginChatImagePicker(),
);

/// Локальное хранилище изображений чата (Phase 76a, ADR-072).
final chatImageStorageProvider = Provider<ChatImageStoragePort>(
  (ref) => ChatImageStorage(),
);

/// История сессии для экрана; инвалидируется после отправки и очистки.
final FutureProviderFamily<List<ChatMessage>, int> chatHistoryProvider =
    FutureProvider.family<List<ChatMessage>, int>(
      (ref, sessionId) =>
          ref.watch(chatRepositoryProvider).getBySession(sessionId),
    );

/// Объяснение ошибки с уровнем пользователя для тона (ADR-042).
final explainErrorProvider = Provider<ExplainError>(
  (ref) => ExplainError(
    explainer: ref.watch(errorExplainerProvider),
    settings: ref.watch(settingsRepositoryProvider),
  ),
);

/// URL проекта Supabase (`--dart-define=SUPABASE_URL=...`, ADR-022).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

/// Публичный anon key Supabase (`--dart-define=SUPABASE_ANON_KEY=...`).
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Настроено ли облако.
///
/// Без ключей приложение работает ровно как раньше: офлайн, без синхронизации.
bool get isCloudConfigured =>
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

/// Настроено ли облако (для провайдеров и тестов).
final isCloudConfiguredProvider = Provider<bool>((ref) => isCloudConfigured);

/// Клиент Supabase или null, когда облако не настроено.
///
/// `Supabase.instance` доступен только после `Supabase.initialize` в `main`,
/// поэтому флаг конфигурации проверяется до обращения к нему.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!ref.watch(isCloudConfiguredProvider)) {
    return null;
  }
  return Supabase.instance.client;
});

/// Авторизация в облаке (ADR-022).
final cloudAuthServiceProvider = Provider<CloudAuthService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null
      ? const UnavailableCloudAuthService()
      : SupabaseCloudAuthService(client);
});

/// Email текущего пользователя облака; null — не авторизован.
///
/// Сначала отдаётся сохранённая сессия, затем поток изменений: экран не мигает
/// «войдите» при каждом открытии профиля.
final cloudEmailProvider = StreamProvider<String?>((ref) async* {
  final auth = ref.watch(cloudAuthServiceProvider);
  yield auth.email;
  if (auth.isAvailable) {
    yield* auth.authChanges;
  }
});

/// Синхронизация прогресса с облаком (ADR-022).
final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const UnavailableCloudSyncService();
  }
  return SupabaseCloudSyncService(
    local: ref.watch(progressRepositoryProvider),
    remote: SupabaseRemoteProgressStore(client),
  );
});
