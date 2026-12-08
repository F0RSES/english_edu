import 'package:english_edu/domain/entities/review_log.dart';
import 'package:english_edu/domain/repositories/achievement_repository.dart';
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
import 'package:english_edu/domain/usecases/award_coins.dart';
import 'package:english_edu/domain/usecases/compute_streak.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/domain/value_objects/app_theme_mode.dart';
import 'package:english_edu/domain/value_objects/chat_role.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/word_status.dart';

/// Пересчитывает достижения и открывает новые (ADR-035, ADR-053).
///
/// Вызывается после событий, меняющих метрики: ответ урока, покупка,
/// экипировка, финиш игры, смена темы. Возвращает только **только что**
/// открытые достижения — по ним показывается тост/SnackBar.
///
/// При открытии начисляет награду [AchievementType.rewardCoins] через
/// [AwardCoins] — строго один раз: уже открытые достижения пропускаются
/// до начисления. Сбой награды не откатывает открытие (паттерн ADR-035).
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
    final mastered = (await _progress.getAll())
        .where((item) => item.status == WordStatus.mastered)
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
    // Метрики экономики и кастомизации (Phase 57d, ADR-053).
    final totalEarned = await _wallet.getTotalEarned();
    final balance = await _wallet.getCoins();
    final purchased = (await _inventory.getAllPurchased()).length;
    final frameEquipped =
        await _inventory.getEquipped(ShopItemType.avatarFrame) != null ? 1 : 0;
    final themeDark = (await _settings.get()).appThemeMode == AppThemeMode.dark
        ? 1
        : 0;
    final sessions = await _gameSessions.getAll();
    final b1Sessions = sessions
        .where((s) => s.gameType == 'lesson' && s.level == 'b1')
        .length;
    final clozePerfect = sessions
        .where((s) => s.gameType == 'cloze' && s.accuracyPercent == 100)
        .length;
    final playedTypes = sessions.map((s) => s.gameType).toSet().length;

    final unlocked = <Achievement>[];
    for (final type in AchievementType.values) {
      final current = _metricFor(
        type,
        streak: streak,
        mastered: mastered,
        perfect: perfect,
        daily: daily,
        totalAnswers: totalAnswers,
        totalCorrect: totalCorrect,
        totalXp: totalXp,
        chatCount: chatCount,
        typingCount: typingCount,
        typingPerfect: typingPerfect,
        totalEarned: totalEarned,
        balance: balance,
        purchased: purchased,
        frameEquipped: frameEquipped,
        themeDark: themeDark,
        b1Sessions: b1Sessions,
        clozePerfect: clozePerfect,
        playedTypes: playedTypes,
      );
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

  int _metricFor(
    AchievementType type, {
    required int streak,
    required int mastered,
    required int perfect,
    required int daily,
    required int totalAnswers,
    required int totalCorrect,
    required int totalXp,
    required int chatCount,
    required int typingCount,
    required int typingPerfect,
    required int totalEarned,
    required int balance,
    required int purchased,
    required int frameEquipped,
    required int themeDark,
    required int b1Sessions,
    required int clozePerfect,
    required int playedTypes,
  }) => switch (type) {
    AchievementType.streak7 ||
    AchievementType.streak30 ||
    AchievementType.streak100 ||
    AchievementType.streak14 ||
    AchievementType.streak60 ||
    AchievementType.streak365 => streak,
    AchievementType.words100 ||
    AchievementType.words500 ||
    AchievementType.words1000 ||
    AchievementType.words2000 ||
    AchievementType.words5000 => mastered,
    AchievementType.perfect10 ||
    AchievementType.perfect50 ||
    AchievementType.perfect100 => perfect,
    AchievementType.daily7 || AchievementType.daily30 => daily,
    AchievementType.firstLesson ||
    AchievementType.answers100 ||
    AchievementType.answers500 ||
    AchievementType.answers1000 ||
    AchievementType.answers5000 => totalAnswers,
    AchievementType.correct100 || AchievementType.correct500 => totalCorrect,
    AchievementType.xp1000 ||
    AchievementType.xp5000 ||
    AchievementType.xp10000 => totalXp,
    AchievementType.chat10 ||
    AchievementType.chat50 ||
    AchievementType.chat100 ||
    AchievementType.muffinFan => chatCount,
    AchievementType.typing10 => typingCount,
    AchievementType.firstCoin => totalEarned,
    AchievementType.shopaholic => purchased,
    AchievementType.stylish => frameEquipped,
    AchievementType.darkSide => themeDark,
    AchievementType.polyglotB1 => b1Sessions,
    AchievementType.speedster => typingPerfect,
    AchievementType.collector => balance,
    AchievementType.perfectionist => clozePerfect,
    AchievementType.champion => playedTypes,
  };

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
