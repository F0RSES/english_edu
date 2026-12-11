import 'package:english_edu/domain/entities/review_log.dart';
import 'package:english_edu/domain/repositories/achievement_repository.dart';
import 'package:english_edu/domain/repositories/app_meta_repository.dart';
import 'package:english_edu/domain/repositories/challenge_streak_repository.dart';
import 'package:english_edu/domain/repositories/chat_repository.dart';
import 'package:english_edu/domain/repositories/frozen_days_repository.dart';
import 'package:english_edu/domain/repositories/game_session_repository.dart';
import 'package:english_edu/domain/repositories/inventory_repository.dart';
import 'package:english_edu/domain/repositories/progress_repository.dart';
import 'package:english_edu/domain/repositories/review_log_repository.dart';
import 'package:english_edu/domain/repositories/settings_repository.dart';
import 'package:english_edu/domain/repositories/stats_repository.dart';
import 'package:english_edu/domain/repositories/typing_record_repository.dart';
import 'package:english_edu/domain/repositories/wallet_repository.dart';
import 'package:english_edu/domain/repositories/word_repository.dart';
import 'package:english_edu/domain/repositories/word_translation_repository.dart';
import 'package:english_edu/domain/usecases/award_coins.dart';
import 'package:english_edu/domain/usecases/compute_streak.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/domain/value_objects/app_theme_mode.dart';
import 'package:english_edu/domain/value_objects/chat_role.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/word_status.dart';

/// Пересчитывает достижения и открывает новые (ADR-035, ADR-053, ADR-054).
///
/// Вызывается после событий, меняющих метрики: ответ урока, покупка,
/// экипировка, финиш игры, смена темы. Возвращает только **только что**
/// открытые достижения. Каталог — 120 достижений; метрики берутся из
/// существующих источников (журнал, статистика, кошелёк, инвентарь,
/// game_sessions, кэш переводов), отдельно не хранятся.
///
/// При открытии начисляет [AchievementType.rewardCoins] через [AwardCoins]
/// строго один раз (открытые пропускаются до начисления); сбой награды не
/// откатывает открытие.
final class CheckAchievements {
  /// Создаёт use case.
  const CheckAchievements({
    required AchievementRepository achievements,
    required StatsRepository stats,
    required ProgressRepository progress,
    required FrozenDaysRepository frozen,
    required ChallengeStreakRepository challengeStreak,
    required ReviewLogRepository reviewLogs,
    required ChatRepository chat,
    required TypingRecordRepository typing,
    required WalletRepository wallet,
    required InventoryRepository inventory,
    required GameSessionRepository gameSessions,
    required SettingsRepository settings,
    required WordRepository words,
    required WordTranslationRepository wordTranslations,
    required AppMetaRepository appMeta,
    required AwardCoins awardCoins,
    required DateTime Function() clock,
  }) : _achievements = achievements,
       _stats = stats,
       _progress = progress,
       _frozen = frozen,
       _challengeStreak = challengeStreak,
       _reviewLogs = reviewLogs,
       _chat = chat,
       _typing = typing,
       _wallet = wallet,
       _inventory = inventory,
       _gameSessions = gameSessions,
       _settings = settings,
       _words = words,
       _wordTranslations = wordTranslations,
       _appMeta = appMeta,
       _awardCoins = awardCoins,
       _clock = clock;

  final AchievementRepository _achievements;
  final StatsRepository _stats;
  final ProgressRepository _progress;
  final FrozenDaysRepository _frozen;
  final ChallengeStreakRepository _challengeStreak;
  final ReviewLogRepository _reviewLogs;
  final ChatRepository _chat;
  final TypingRecordRepository _typing;
  final WalletRepository _wallet;
  final InventoryRepository _inventory;
  final GameSessionRepository _gameSessions;
  final SettingsRepository _settings;
  final WordRepository _words;
  final WordTranslationRepository _wordTranslations;
  final AppMetaRepository _appMeta;
  final AwardCoins _awardCoins;
  final DateTime Function() _clock;

  /// Возвращает достижения, открытые этим вызовом.
  Future<List<Achievement>> call() async {
    final now = _clock().toUtc();
    final stored = await _achievements.getAll();
    final byKey = {for (final item in stored) item.type.key: item};

    final streak = (await ComputeStreak(
      stats: _stats,
      frozen: _frozen,
      clock: _clock,
    )()).count;
    final progressAll = await _progress.getAll();
    final masteredItems = progressAll
        .where((item) => item.status == WordStatus.mastered)
        .toList();
    final mastered = masteredItems.length;
    final learning = progressAll
        .where((item) => item.status == WordStatus.learning)
        .length;
    final logs = await _reviewLogs.getAll();
    final perfect = _longestPerfectRun(logs);
    final totalAnswers = logs.length;
    final totalCorrect = logs.where((l) => !l.grade.isFailure).length;
    final daily = (await _challengeStreak.get())?.best ?? 0;
    final allStats = await _stats.getAll();
    final totalXp = allStats.fold<int>(0, (sum, s) => sum + s.xpGained);
    final chatCount = (await _chat.getAll())
        .where((m) => m.role == ChatRole.user)
        .length;
    final typingRecords = await _typing.getTop(limit: 10000);
    final typingCount = typingRecords.length;
    final typingPerfect = typingRecords
        .where((r) => r.accuracyPercent == 100)
        .length;
    final typingFast = typingRecords.any((r) => r.durationSeconds <= 30)
        ? 1
        : 0;

    // Экономика и кастомизация (ADR-053).
    final totalEarned = await _wallet.getTotalEarned();
    final balance = await _wallet.getCoins();
    final purchasedList = await _inventory.getAllPurchased();
    final purchased = purchasedList.length;
    final purchasedSet = purchasedList.toSet();
    final frameEquipped =
        await _inventory.getEquipped(ShopItemType.avatarFrame) != null ? 1 : 0;
    var equippedTypes = 0;
    for (final type in ShopItemType.values) {
      if (await _inventory.getEquipped(type) != null) {
        equippedTypes++;
      }
    }
    final fullSet = equippedTypes == ShopItemType.values.length ? 1 : 0;
    bool ownsAll(ShopItemType type) => ShopCatalog.items
        .where((item) => item.type == type)
        .every((item) => purchasedSet.contains(item.id));
    final allThemes = ownsAll(ShopItemType.appTheme) ? 1 : 0;
    final allFrames = ownsAll(ShopItemType.avatarFrame) ? 1 : 0;
    final purchasesAll =
        ShopCatalog.items.every((item) => purchasedSet.contains(item.id))
        ? 1
        : 0;
    final settings = await _settings.get();
    final themeDark = settings.appThemeMode == AppThemeMode.dark ? 1 : 0;
    final avatarSet = settings.avatarPath != null ? 1 : 0;
    final nicknameSet = (settings.nickname?.trim().isNotEmpty ?? false) ? 1 : 0;

    // Сессии игр (ADR-053/054).
    final sessions = await _gameSessions.getAll();
    int sessionsOf(String type) =>
        sessions.where((s) => s.gameType == type).length;
    int perfectOf(String type) => sessions
        .where((s) => s.gameType == type && s.accuracyPercent == 100)
        .length;
    final lessonSessions = sessionsOf('lesson');
    final perfectLessons = perfectOf('lesson');
    final clozeSessions = sessionsOf('cloze');
    final clozePerfect = perfectOf('cloze');
    final scrambleSessions = sessionsOf('scramble');
    final memorySessions = sessionsOf('memory');
    final dictationSessions = sessionsOf('dictation');
    final listeningSessions = sessionsOf('listeningV2');
    final errorHunterSessions = sessionsOf('errorHunter');
    final sentenceBuilderSessions = sessionsOf('sentenceBuilder');
    final readingSessions = sessionsOf('reading');
    final phrasebookSessions = sessionsOf('phrasebook');
    final sentenceAnalysisSessions = sessionsOf('sentenceAnalysis');
    final b1Sessions = sessions
        .where((s) => s.gameType == 'lesson' && s.level == 'b1')
        .length;
    final anyPerfect = sessions.where((s) => s.accuracyPercent == 100).length;
    final totalSessions = sessions.length;
    final playedTypes = sessions.map((s) => s.gameType).toSet().length;

    // Слова: категории и кастомные (ADR-054).
    final allWords = await _words.getAll();
    final categoryById = {for (final w in allWords) w.id.value: w.category};
    final masteredCategories = <String>{};
    var foodMastered = 0;
    var animalsMastered = 0;
    for (final item in masteredItems) {
      final category = categoryById[item.wordId.value];
      if (category == null) {
        continue;
      }
      masteredCategories.add(category);
      if (category == 'food') {
        foodMastered++;
      } else if (category == 'animals') {
        animalsMastered++;
      }
    }
    final seedMaxIdRaw = await _appMeta.getValue(
      AppMetaRepository.seedMaxIdKey,
    );
    final seedMaxId = int.tryParse(seedMaxIdRaw ?? '');
    final customWords = seedMaxId == null
        ? 0
        : allWords.where((w) => w.id.value > seedMaxId).length;
    final wordParseCount = await _wordTranslations.count();

    // Социум: открытые достижения и максимум за день (ADR-054).
    final unlockedStored = stored.where((a) => a.isUnlocked).toList();
    final unlockedCount = unlockedStored.length;
    final perDay = <String, int>{};
    for (final achievement in unlockedStored) {
      final local = achievement.unlockedAt!.toLocal();
      final dayKey = '${local.year}-${local.month}-${local.day}';
      perDay[dayKey] = (perDay[dayKey] ?? 0) + 1;
    }
    final maxUnlockedPerDay = perDay.values.fold<int>(
      0,
      (max, value) => value > max ? value : max,
    );

    final metrics = <AchievementType, int>{
      AchievementType.streak7: streak,
      AchievementType.streak30: streak,
      AchievementType.streak100: streak,
      AchievementType.streak14: streak,
      AchievementType.streak60: streak,
      AchievementType.streak365: streak,
      AchievementType.words100: mastered,
      AchievementType.words500: mastered,
      AchievementType.words1000: mastered,
      AchievementType.words2000: mastered,
      AchievementType.words5000: mastered,
      AchievementType.perfect10: perfect,
      AchievementType.perfect50: perfect,
      AchievementType.perfect100: perfect,
      AchievementType.daily7: daily,
      AchievementType.daily30: daily,
      AchievementType.firstLesson: totalAnswers,
      AchievementType.answers100: totalAnswers,
      AchievementType.answers500: totalAnswers,
      AchievementType.answers1000: totalAnswers,
      AchievementType.answers5000: totalAnswers,
      AchievementType.correct100: totalCorrect,
      AchievementType.correct500: totalCorrect,
      AchievementType.xp1000: totalXp,
      AchievementType.xp5000: totalXp,
      AchievementType.xp10000: totalXp,
      AchievementType.chat10: chatCount,
      AchievementType.chat50: chatCount,
      AchievementType.chat100: chatCount,
      AchievementType.typing10: typingCount,
      AchievementType.firstCoin: totalEarned,
      AchievementType.shopaholic: purchased,
      AchievementType.stylish: frameEquipped,
      AchievementType.darkSide: themeDark,
      AchievementType.polyglotB1: b1Sessions,
      AchievementType.speedster: typingPerfect,
      AchievementType.muffinFan: chatCount,
      AchievementType.collector: balance,
      AchievementType.perfectionist: clozePerfect,
      AchievementType.champion: playedTypes,
      AchievementType.streak3: streak,
      AchievementType.streak21: streak,
      AchievementType.streak90: streak,
      AchievementType.streak180: streak,
      AchievementType.reviews10: totalAnswers,
      AchievementType.reviews50: totalAnswers,
      AchievementType.reviews250: totalAnswers,
      AchievementType.reviews2000: totalAnswers,
      AchievementType.reviews10000: totalAnswers,
      AchievementType.correct1000: totalCorrect,
      AchievementType.correct5000: totalCorrect,
      AchievementType.perfect25: perfect,
      AchievementType.perfect200: perfect,
      AchievementType.lessons10: lessonSessions,
      AchievementType.lessons50: lessonSessions,
      AchievementType.lessons100: lessonSessions,
      AchievementType.perfectLessons5: perfectLessons,
      AchievementType.perfectLessons20: perfectLessons,
      AchievementType.foodWords20: foodMastered,
      AchievementType.animalWords20: animalsMastered,
      AchievementType.cloze10: clozeSessions,
      AchievementType.cloze50: clozeSessions,
      AchievementType.clozePerfect10: clozePerfect,
      AchievementType.scramble10: scrambleSessions,
      AchievementType.scramble50: scrambleSessions,
      AchievementType.typing25: typingCount,
      AchievementType.typing100: typingCount,
      AchievementType.typingFast: typingFast,
      AchievementType.typingPerfect5: typingPerfect,
      AchievementType.memory10: memorySessions,
      AchievementType.memory50: memorySessions,
      AchievementType.dictation10: dictationSessions,
      AchievementType.dictation50: dictationSessions,
      AchievementType.listening10: listeningSessions,
      AchievementType.errorHunter10: errorHunterSessions,
      AchievementType.errorHunter50: errorHunterSessions,
      AchievementType.sentenceBuilder10: sentenceBuilderSessions,
      AchievementType.sentenceBuilder50: sentenceBuilderSessions,
      AchievementType.gamesPerfect25: anyPerfect,
      AchievementType.gamesSessions100: totalSessions,
      AchievementType.words50: mastered,
      AchievementType.words250: mastered,
      AchievementType.words750: mastered,
      AchievementType.words1500: mastered,
      AchievementType.words3000: mastered,
      AchievementType.learning100: learning,
      AchievementType.custom10: customWords,
      AchievementType.custom50: customWords,
      AchievementType.custom100: customWords,
      AchievementType.stories5: readingSessions,
      AchievementType.stories15: readingSessions,
      AchievementType.storiesAll: readingSessions,
      AchievementType.phrasebook10: phrasebookSessions,
      AchievementType.categories3: masteredCategories.length,
      AchievementType.categories6: masteredCategories.length,
      AchievementType.coins1000: balance,
      AchievementType.coins2500: balance,
      AchievementType.earned500: totalEarned,
      AchievementType.earned2000: totalEarned,
      AchievementType.earned5000: totalEarned,
      AchievementType.purchases10: purchased,
      AchievementType.allThemes: allThemes,
      AchievementType.allFrames: allFrames,
      AchievementType.fullSet: fullSet,
      AchievementType.purchasesAll: purchasesAll,
      AchievementType.chat25: chatCount,
      AchievementType.chat200: chatCount,
      AchievementType.chat500: chatCount,
      AchievementType.chat1000: chatCount,
      AchievementType.wordParse10: wordParseCount,
      AchievementType.wordParse50: wordParseCount,
      AchievementType.wordParse100: wordParseCount,
      AchievementType.sentenceAnalysis5: sentenceAnalysisSessions,
      AchievementType.sentenceAnalysis20: sentenceAnalysisSessions,
      AchievementType.sentenceAnalysis50: sentenceAnalysisSessions,
      AchievementType.avatarSet: avatarSet,
      AchievementType.nicknameSet: nicknameSet,
      AchievementType.achievements10: unlockedCount,
      AchievementType.achievements50: unlockedCount,
      AchievementType.achievementsDay10: maxUnlockedPerDay,
    };

    final unlocked = <Achievement>[];
    for (final type in AchievementType.values) {
      final current = metrics[type] ?? 0;
      final existing = byKey[type.key];

      if (existing?.isUnlocked ?? false) {
        continue;
      }

      final reached = current >= type.goal;
      if (!reached && current <= (existing?.progress ?? 0)) {
        continue;
      }

      final updated = Achievement(
        type: type,
        progress: current,
        unlockedAt: reached ? now : null,
        lastUpdatedAt: now,
      );
      await _achievements.save(updated);
      if (reached) {
        unlocked.add(updated);
        // Награда строго один раз: открытые достижения отсечены выше.
        try {
          await _awardCoins(type.rewardCoins, 'achievement_${type.key}');
        } on Object {
          // Сбой начисления не откатывает открытие достижения.
        }
      }
    }
    return unlocked;
  }

  /// Самая длинная серия верных ответов в журнале.
  ///
  /// Журнал append-only и уже отсортирован по вставке, поэтому одного прохода
  /// достаточно; провал (`again`) обрывает серию.
  int _longestPerfectRun(List<ReviewLog> logs) {
    var best = 0;
    var current = 0;
    for (final log in logs) {
      if (log.grade.isFailure) {
        current = 0;
      } else {
        current++;
        if (current > best) {
          best = current;
        }
      }
    }
    return best;
  }
}
