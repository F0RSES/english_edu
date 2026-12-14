import 'dart:async';

import 'package:english_edu/core/crash_reporter.dart';
import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/di/review_log_id_generator.dart';
import 'package:english_edu/core/logger.dart';
import 'package:english_edu/core/notifications/notification_service.dart';
import 'package:english_edu/data/db/app_database.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/usecases/compute_streak.dart';
import 'package:english_edu/domain/value_objects/app_theme_mode.dart';
import 'package:english_edu/domain/value_objects/local_date.dart';
import 'package:english_edu/domain/value_objects/streak_rule.dart';
import 'package:english_edu/presentation/router.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Результат [bootstrapApp]: генератор id, отчётчик сбоев и напоминания.
typedef BootstrapResult = ({
  NextReviewLogIdGenerator idGenerator,
  CrashReporter crashReporter,
  NotificationService notificationService,
  bool hasSeenOnboarding,
});

/// Bootstrap: crash reporting → seed (best effort) → стартовый id журнала.
///
/// Падение seed не блокирует запуск: приложение стартует с пустой БД, seed
/// повторится при следующем запуске (`count() == 0`). Тот же принцип для
/// чтения `MAX(id)`: при ошибке генератор начинается с 1.
///
/// Пустой [sentryDsn] отключает отправку сбоев: возвращается
/// [NoOpCrashReporter] (ADR-016). [sentryInit] инжектится тестами, чтобы не
/// поднимать нативную инициализацию SDK.
Future<BootstrapResult> bootstrapApp({
  required AppDatabase db,
  required AssetBundle bundle,
  required Logger logger,
  required String? sentryDsn,
  Future<void> Function(String dsn)? sentryInit,
  Future<NotificationService> Function(Logger logger)?
  notificationServiceBuilder,
}) async {
  final crashReporter = await _initCrashReporter(
    dsn: sentryDsn,
    init: sentryInit,
    logger: logger,
  );
  final notificationService =
      await (notificationServiceBuilder ?? _initNotifications).call(logger);

  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      assetBundleProvider.overrideWithValue(bundle),
      loggerProvider.overrideWithValue(logger),
      crashReporterProvider.overrideWithValue(crashReporter),
      notificationServiceProvider.overrideWithValue(notificationService),
    ],
  );
  // Настройки читаются один раз: из них нужен и флаг онбординга, и напоминания.
  var settings = UserSettings.defaults();
  try {
    await _seed(container, logger, crashReporter);
    await _coverMissedDay(container, logger);
    settings = await _readSettings(container, logger);
    await _scheduleReminderIfEnabled(notificationService, settings, logger);
  } finally {
    container.dispose();
  }

  try {
    final maxRow = await db
        .customSelect('SELECT COALESCE(MAX(id), 0) AS max_id FROM review_logs')
        .getSingle();
    return (
      idGenerator: NextReviewLogIdGenerator(maxRow.read<int>('max_id') + 1),
      crashReporter: crashReporter,
      notificationService: notificationService,
      hasSeenOnboarding: settings.hasSeenOnboarding,
    );
  } on Object catch (error, stack) {
    logger.error('Cannot read max review log id', error, stack);
    await crashReporter.captureException(
      error,
      stackTrace: stack,
      context: 'bootstrap_review_log_id',
    );
    return (
      idGenerator: NextReviewLogIdGenerator(1),
      crashReporter: crashReporter,
      notificationService: notificationService,
      hasSeenOnboarding: settings.hasSeenOnboarding,
    );
  }
}

/// Загружает seed в пустую базу или обновляет устаревший (Phase 39c).
///
/// Падение загрузчика не блокирует запуск: база остаётся как есть, seed
/// повторится при следующем старте.
Future<void> _seed(
  ProviderContainer container,
  Logger logger,
  CrashReporter crashReporter,
) async {
  try {
    await container.read(seedLoaderProvider).syncSeed();
  } on Object catch (error, stack) {
    logger.warn(
      'Seed loader failed, starting with an empty database',
      error,
      stack,
    );
    await crashReporter.captureException(
      error,
      stackTrace: stack,
      context: 'bootstrap_seed',
    );
  }
}

/// MVP: автоматически покрывает вчерашний пропуск, если есть свободный freeze.
///
/// Условия: вчера нет ответов и вчера ещё не заморожено; серия, какой она была
/// к концу дня перед пропуском, уже заработала заморозку; эта заморозка ещё не
/// потрачена.
///
/// Почему считается серия «до пропуска», а не текущая: `ComputeStreak`
/// останавливается на первом пустом дне, поэтому после пропуска она всегда
/// даёт 1 (или 0) и никогда не покажет заработанный freeze — условие
/// «текущая серия длиннее нуля и есть запас» не сработало бы никогда.
///
/// Полная логика непрерывности и защита от эксплойта (ручное добавление
/// freeze) — Phase 5e (BL-50).
Future<void> _coverMissedDay(ProviderContainer container, Logger logger) async {
  final stats = container.read(statsRepositoryProvider);
  final frozen = container.read(frozenDaysRepositoryProvider);
  final yesterday = LocalDate.fromDateTime(
    container.read(clockProvider)().toLocal(),
  ).addDays(-1);

  try {
    final yesterdayStats = await stats.getForDate(yesterday);
    if ((yesterdayStats?.totalAnswers ?? 0) > 0) {
      return;
    }
    final frozenDates = await frozen.getAll();
    if (frozenDates.contains(yesterday)) {
      return;
    }

    // Серия на конец дня перед пропуском.
    final beforeGap = yesterday.addDays(-1);
    final streakBeforeGap = await ComputeStreak(
      stats: stats,
      frozen: frozen,
      clock: () => _localNoon(beforeGap),
    ).call();

    final earned = StreakRule.frozenEarnedFor(streakBeforeGap.count);
    if (streakBeforeGap.count > 0 && earned > frozenDates.length) {
      await container.read(markMissedDayProvider).call(yesterday);
    }
  } on Object catch (error, stack) {
    logger.warn('Missed-day freeze skipped', error, stack);
  }
}

/// Локальный полдень [date].
///
/// Полдень, а не полночь: `ComputeStreak` читает локальную дату момента, и
/// сдвиг на границе суток/DST не должен менять календарный день.
DateTime _localNoon(LocalDate date) {
  final utcMidnight = DateTime.fromMillisecondsSinceEpoch(
    date.daysSinceEpoch * Duration.millisecondsPerDay,
    isUtc: true,
  );
  return DateTime(utcMidnight.year, utcMidnight.month, utcMidnight.day, 12);
}

/// Инициализирует локальные напоминания (ADR-017).
///
/// Падение инициализации не блокирует запуск: приложение работает без
/// напоминаний, а причина уходит в лог. Частый случай — недоступный
/// `FlutterTimezone` или пустая база таймзон.
Future<NotificationService> _initNotifications(Logger logger) async {
  try {
    tz_data.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone.identifier));

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(settings: initSettings);
    logger.info('Notifications ready');
    return FlutterNotificationService(plugin);
  } on Object catch (error, stack) {
    logger.warn('Notifications init failed, using NoOp', error, stack);
    return const NoOpNotificationService();
  }
}

/// Перепланирует напоминание при старте, если оно включено.
///
/// Разрешение спрашивается здесь только при уже включённых напоминаниях: при
/// первом включении его спрашивает `ProfileScreen`.
/// Читает настройки; при сбое возвращает дефолты, чтобы старт не падал.
Future<UserSettings> _readSettings(
  ProviderContainer container,
  Logger logger,
) async {
  try {
    return await container.read(settingsRepositoryProvider).get();
  } on Object catch (error, stack) {
    logger.warn('Cannot read settings at bootstrap', error, stack);
    return UserSettings.defaults();
  }
}

Future<void> _scheduleReminderIfEnabled(
  NotificationService notificationService,
  UserSettings settings,
  Logger logger,
) async {
  if (notificationService is NoOpNotificationService) {
    return;
  }
  try {
    if (!settings.remindersEnabled) {
      return;
    }
    await notificationService.requestPermission();
    await notificationService.scheduleDailyReminder(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );
  } on Object catch (error, stack) {
    logger.warn('Schedule reminder failed', error, stack);
  }
}

/// Выбирает отчётчик сбоев: Sentry при непустом DSN, иначе заглушку.
/// Сбой инициализации Sentry не должен ронять старт приложения: в этом случае
/// сбои уходят в лог, а приложение работает без crash reporting.
Future<CrashReporter> _initCrashReporter({
  required String? dsn,
  required Future<void> Function(String dsn)? init,
  required Logger logger,
}) async {
  if (dsn == null || dsn.isEmpty) {
    logger.warn('Sentry disabled (no DSN)');
    return const NoOpCrashReporter();
  }
  try {
    await (init ?? _defaultSentryInit)(dsn);
  } on Object catch (error, stack) {
    logger.error('Sentry init failed', error, stack);
    return const NoOpCrashReporter();
  }
  logger.info('Sentry enabled');
  return const SentryCrashReporter();
}

/// Настройки Sentry по умолчанию (ADR-016).
///
/// Performance-трейсы выключены: `tracesSampleRate` — это трейсы, а не доля
/// ошибок; доля ошибок задаётся `sampleRate`.
Future<void> _defaultSentryInit(String dsn) async {
  await SentryFlutter.init((options) {
    options
      ..dsn = dsn
      ..sendDefaultPii = false
      ..sampleRate = kReleaseMode ? 0.2 : 1.0
      ..tracesSampleRate = 0
      ..attachStacktrace = true;
  });
}

/// Точка входа приложения.
///
/// DSN приходит только через `--dart-define=SENTRY_DSN=...`; в коде, pubspec и
/// ассетах его быть не может.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inter лежит в ассетах: сеть за шрифтами не ходим (offline-first).
  GoogleFonts.config.allowRuntimeFetching = false;

  const logger = DebugLogger();
  const dsn = String.fromEnvironment('SENTRY_DSN');
  await _initCloud(logger);
  final db = AppDatabase();
  final bootstrap = await bootstrapApp(
    db: db,
    bundle: rootBundle,
    logger: logger,
    sentryDsn: dsn.isEmpty ? null : dsn,
  );

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        nextReviewLogIdProvider.overrideWithValue(bootstrap.idGenerator.next),
        loggerProvider.overrideWithValue(logger),
        crashReporterProvider.overrideWithValue(bootstrap.crashReporter),
        onboardingSeenProvider.overrideWith(
          () => OnboardingSeen(seeded: bootstrap.hasSeenOnboarding),
        ),
        notificationServiceProvider.overrideWithValue(
          bootstrap.notificationService,
        ),
      ],
      child: const EnglishEduApp(),
    ),
  );
}

/// Поднимает Supabase, если ключи пришли через `--dart-define` (ADR-022).
///
/// Падение инициализации не блокирует запуск: облако останется недоступным,
/// а уроки, повторение и прогресс работают офлайн.
Future<void> _initCloud(Logger logger) async {
  if (!isCloudConfigured) {
    return;
  }
  try {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  } on Object catch (error, stack) {
    logger.warn('Supabase init failed, cloud sync disabled', error, stack);
  }
}

/// Корневой виджет приложения.
///
/// Слушает lifecycle (Phase 68): при уходе в фон/закрытии немедленно
/// освобождает движок TTS — 92-МБ модель не держится в памяти без нужды.
class EnglishEduApp extends ConsumerStatefulWidget {
  /// Создаёт корневой виджет.
  const EnglishEduApp({super.key});

  @override
  ConsumerState<EnglishEduApp> createState() => _EnglishEduAppState();
}

class _EnglishEduAppState extends ConsumerState<EnglishEduApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  void _onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(ttsProvider).disposeNow());
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final themeMode = switch (settings?.appThemeMode ?? AppThemeMode.system) {
      AppThemeMode.system => ThemeMode.system,
      AppThemeMode.light => ThemeMode.light,
      AppThemeMode.dark => ThemeMode.dark,
    };
    return MaterialApp.router(
      title: 'English Edu',
      theme: ref.watch(appThemeProvider),
      darkTheme: ref.watch(appDarkThemeProvider),
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
