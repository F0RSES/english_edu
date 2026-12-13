import 'package:english_edu/domain/entities/chat_message.dart';
import 'package:english_edu/domain/entities/daily_stats.dart';
import 'package:english_edu/domain/entities/review_log.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/entities/word_progress.dart';
import 'package:english_edu/domain/repositories/achievement_repository.dart';
import 'package:english_edu/domain/usecases/award_coins.dart';
import 'package:english_edu/domain/usecases/check_achievements.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/domain/value_objects/app_theme_mode.dart';
import 'package:english_edu/domain/value_objects/card_state.dart';
import 'package:english_edu/domain/value_objects/chat_role.dart';
import 'package:english_edu/domain/value_objects/game_session.dart';
import 'package:english_edu/domain/value_objects/local_date.dart';
import 'package:english_edu/domain/value_objects/review_grade.dart';
import 'package:english_edu/domain/value_objects/review_log_id.dart';
import 'package:english_edu/domain/value_objects/shop_catalog.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/typing_record.dart';
import 'package:english_edu/domain/value_objects/word_id.dart';
import 'package:english_edu/domain/value_objects/word_status.dart';
import 'package:english_edu/domain/value_objects/word_translation.dart';
import 'package:test/test.dart';

import 'fakes/fake_app_meta_repository.dart';
import 'fakes/fake_challenge_streak_repository.dart';
import 'fakes/fake_chat_repository.dart';
import 'fakes/fake_frozen_days_repository.dart';
import 'fakes/fake_game_session_repository.dart';
import 'fakes/fake_inventory_repository.dart';
import 'fakes/fake_progress_repository.dart';
import 'fakes/fake_review_log_repository.dart';
import 'fakes/fake_settings_repository.dart';
import 'fakes/fake_stats_repository.dart';
import 'fakes/fake_typing_record_repository.dart';
import 'fakes/fake_wallet_repository.dart';
import 'fakes/fake_word_repository.dart';
import 'fakes/fake_word_translation_repository.dart';

final now = DateTime.utc(2024, 5, 15, 12);
final today = LocalDate.fromDateTime(now.toLocal());

/// Достижения в памяти: use case проверяется без БД.
final class FakeAchievementRepository implements AchievementRepository {
  final Map<String, Achievement> _items = {};

  @override
  Future<List<Achievement>> getAll() async => _items.values.toList();

  @override
  Future<Achievement?> getByType(AchievementType type) async =>
      _items[type.key];

  @override
  Future<void> save(Achievement achievement) async {
    _items[achievement.type.key] = achievement;
  }
}

/// N подряд идущих активных дней: этого достаточно для серии.
List<DailyStats> activeDays(int count) => [
  for (var offset = 0; offset < count; offset++)
    DailyStats(
      date: today.addDays(-offset),
      newWordsStudied: 1,
      reviewsCompleted: 0,
      xpGained: 10,
      correctAnswers: 1,
    ),
];

CheckAchievements useCase(
  FakeAchievementRepository achievements, {
  int streakDays = 0,
  FakeWalletRepository? wallet,
  FakeInventoryRepository? inventory,
  FakeGameSessionRepository? gameSessions,
  FakeSettingsRepository? settings,
  FakeChatRepository? chat,
  FakeTypingRecordRepository? typing,
  FakeWordRepository? words,
  FakeWordTranslationRepository? wordTranslations,
  FakeAppMetaRepository? appMeta,
  FakeProgressRepository? progress,
}) {
  final coins = wallet ?? FakeWalletRepository();
  return CheckAchievements(
    achievements: achievements,
    stats: FakeStatsRepository(activeDays(streakDays)),
    progress: progress ?? FakeProgressRepository(),
    frozen: FakeFrozenDaysRepository(),
    challengeStreak: FakeChallengeStreakRepository(),
    reviewLogs: FakeReviewLogRepository(),
    chat: chat ?? FakeChatRepository(),
    typing: typing ?? FakeTypingRecordRepository(),
    wallet: coins,
    inventory: inventory ?? FakeInventoryRepository(),
    gameSessions: gameSessions ?? FakeGameSessionRepository(),
    settings: settings ?? FakeSettingsRepository(),
    words: words ?? FakeWordRepository(),
    wordTranslations: wordTranslations ?? FakeWordTranslationRepository(),
    appMeta: appMeta ?? FakeAppMetaRepository(),
    awardCoins: AwardCoins(wallet: coins),
    clock: () => now,
  );
}

void main() {
  test('should_unlock_streak_achievement_at_goal', () async {
    final repo = FakeAchievementRepository();

    final unlocked = await useCase(repo, streakDays: 7)();

    expect(
      unlocked.map((item) => item.type),
      contains(AchievementType.streak7),
    );
    expect((await repo.getByType(AchievementType.streak7))!.isUnlocked, isTrue);
  });

  test('should_not_unlock_twice', () async {
    final repo = FakeAchievementRepository();
    await useCase(repo, streakDays: 7)();

    final second = await useCase(repo, streakDays: 7)();

    expect(second, isEmpty);
  });

  test('should_record_progress_without_unlocking', () async {
    final repo = FakeAchievementRepository();

    await useCase(repo, streakDays: 3)();

    final stored = await repo.getByType(AchievementType.streak7);
    expect(stored!.progress, 3);
    expect(stored.isUnlocked, isFalse);
  });

  test('should_unlock_first_lesson_on_first_answer', () async {
    final repo = FakeAchievementRepository();
    final check = CheckAchievements(
      achievements: repo,
      stats: FakeStatsRepository(),
      progress: FakeProgressRepository(),
      frozen: FakeFrozenDaysRepository(),
      challengeStreak: FakeChallengeStreakRepository(),
      reviewLogs: FakeReviewLogRepository([
        ReviewLog(
          id: const ReviewLogId(1),
          wordId: const WordId(1),
          reviewedAt: now,
          grade: ReviewGrade.good,
          previousCardState: CardState.initial(now),
          newCardState: CardState.initial(now),
        ),
      ]),
      chat: FakeChatRepository(),
      typing: FakeTypingRecordRepository(),
      wallet: FakeWalletRepository(),
      inventory: FakeInventoryRepository(),
      gameSessions: FakeGameSessionRepository(),
      settings: FakeSettingsRepository(),
      words: FakeWordRepository(),
      wordTranslations: FakeWordTranslationRepository(),
      appMeta: FakeAppMetaRepository(),
      awardCoins: AwardCoins(wallet: FakeWalletRepository()),
      clock: () => now,
    );

    final unlocked = await check();

    expect(
      unlocked.map((item) => item.type),
      contains(AchievementType.firstLesson),
    );
    expect(
      (await repo.getByType(AchievementType.firstLesson))!.isUnlocked,
      isTrue,
    );
  });

  test('should_award_coins_once_when_achievement_unlocked', () async {
    final repo = FakeAchievementRepository();
    final wallet = FakeWalletRepository();
    await wallet.addCoins(1);

    // firstCoin открывается один раз: 1 заработана + 10 награда.
    final first = await useCase(repo, wallet: wallet)();
    expect(first.map((a) => a.type), contains(AchievementType.firstCoin));
    expect(wallet.coins, 11);

    // Повторный вызов: firstCoin уже открыто, награда не дублируется.
    final second = await useCase(repo, wallet: wallet)();
    expect(second, isEmpty);
    expect(wallet.coins, 11);

    final third = await useCase(repo, wallet: wallet)();
    expect(third, isEmpty);
    expect(wallet.coins, 11);
  });

  test('should_unlock_first_coin_when_coins_earned', () async {
    final repo = FakeAchievementRepository();
    final wallet = FakeWalletRepository();
    await wallet.addCoins(1);

    final unlocked = await useCase(repo, wallet: wallet)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.firstCoin));
    // 1 заработана + 10 награда.
    expect(wallet.coins, 11);
  });

  test('should_not_unlock_first_coin_from_starting_bonus', () async {
    final repo = FakeAchievementRepository();
    final wallet = FakeWalletRepository(initialCoins: 50);

    final unlocked = await useCase(repo, wallet: wallet)();

    expect(
      unlocked.map((a) => a.type),
      isNot(contains(AchievementType.firstCoin)),
    );
  });

  test('should_unlock_collector_when_balance_reaches_500', () async {
    final repo = FakeAchievementRepository();
    final wallet = FakeWalletRepository();
    await wallet.addCoins(500);

    final unlocked = await useCase(repo, wallet: wallet)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.collector));
    // Тем же вызовом открываются firstCoin (заработок ≥ 1) и earned500.
    expect(
      wallet.coins,
      500 +
          AchievementType.collector.rewardCoins +
          AchievementType.firstCoin.rewardCoins +
          AchievementType.earned500.rewardCoins,
    );
  });

  test('should_unlock_shopaholic_after_five_purchases', () async {
    final repo = FakeAchievementRepository();
    final inventory = FakeInventoryRepository(
      purchased: [
        'frame_bronze',
        'frame_silver',
        'frame_gold',
        'theme_ocean',
        'font_serif',
      ],
    );

    final unlocked = await useCase(repo, inventory: inventory)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.shopaholic));
  });

  test('should_unlock_stylish_when_frame_equipped', () async {
    final repo = FakeAchievementRepository();
    final inventory = FakeInventoryRepository(
      purchased: ['frame_gold'],
      equipped: {ShopItemType.avatarFrame: 'frame_gold'},
    );

    final unlocked = await useCase(repo, inventory: inventory)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.stylish));
  });

  test('should_unlock_dark_side_when_dark_theme_set', () async {
    final repo = FakeAchievementRepository();
    final settings = FakeSettingsRepository(
      const UserSettings(appThemeMode: AppThemeMode.dark),
    );

    final unlocked = await useCase(repo, settings: settings)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.darkSide));
  });

  test('should_unlock_polyglot_after_b1_lesson', () async {
    final repo = FakeAchievementRepository();
    final sessions = FakeGameSessionRepository([
      GameSession(gameType: 'lesson', completedAt: now, level: 'b1'),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.polyglotB1));
  });

  test('should_unlock_speedster_on_perfect_typing', () async {
    final repo = FakeAchievementRepository();
    final typing = FakeTypingRecordRepository([
      TypingRecord(
        id: 1,
        wordsCount: 10,
        correctCount: 10,
        durationSeconds: 60,
        wpm: 10,
        accuracyPercent: 100,
        score: 100,
        createdAtUtc: now,
      ),
    ]);

    final unlocked = await useCase(repo, typing: typing)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.speedster));
  });

  test('should_unlock_perfectionist_on_perfect_cloze', () async {
    final repo = FakeAchievementRepository();
    final sessions = FakeGameSessionRepository([
      GameSession(gameType: 'cloze', completedAt: now, accuracyPercent: 100),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(
      unlocked.map((a) => a.type),
      contains(AchievementType.perfectionist),
    );
  });

  test('should_unlock_champion_after_all_twelve_games', () async {
    final repo = FakeAchievementRepository();
    const types = [
      'lesson',
      'cloze',
      'scramble',
      'dictation',
      'listeningV2',
      'memory',
      'typing',
      'errorHunter',
      'sentenceBuilder',
      'reading',
      'phrasebook',
      'chat',
    ];
    final sessions = FakeGameSessionRepository([
      for (final type in types) GameSession(gameType: type, completedAt: now),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.champion));
  });

  test('should_unlock_muffin_fan_after_fifty_messages', () async {
    final repo = FakeAchievementRepository();
    final chat = FakeChatRepository([
      for (var i = 0; i < 50; i++)
        ChatMessage(
          id: i + 1,
          sessionId: 1,
          role: ChatRole.user,
          content: 'msg $i',
          createdAtUtc: now,
        ),
    ]);

    final unlocked = await useCase(repo, chat: chat)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.muffinFan));
  });

  test('should_unlock_streak3_at_three_days', () async {
    final repo = FakeAchievementRepository();

    final unlocked = await useCase(repo, streakDays: 3)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.streak3));
  });

  test('should_unlock_lessons10_after_ten_lessons', () async {
    final repo = FakeAchievementRepository();
    final sessions = FakeGameSessionRepository([
      for (var i = 0; i < 10; i++)
        GameSession(gameType: 'lesson', completedAt: now),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.lessons10));
  });

  test('should_unlock_perfect_lessons5', () async {
    final repo = FakeAchievementRepository();
    final sessions = FakeGameSessionRepository([
      for (var i = 0; i < 5; i++)
        GameSession(gameType: 'lesson', completedAt: now, accuracyPercent: 100),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(
      unlocked.map((a) => a.type),
      contains(AchievementType.perfectLessons5),
    );
  });

  test('should_unlock_food_words20', () async {
    final repo = FakeAchievementRepository();
    final words = FakeWordRepository([
      for (var i = 1; i <= 20; i++)
        Word(id: WordId(i), term: 'f$i', translation: 'е$i', category: 'food'),
    ]);
    final progress = FakeProgressRepository([
      for (var i = 1; i <= 20; i++)
        WordProgress(
          wordId: WordId(i),
          cardState: CardState.initial(now),
          status: WordStatus.mastered,
          firstSeenAt: now,
        ),
    ]);

    final unlocked = await useCase(repo, words: words, progress: progress)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.foodWords20));
  });

  test('should_unlock_typing_fast', () async {
    final repo = FakeAchievementRepository();
    final typing = FakeTypingRecordRepository([
      TypingRecord(
        id: 1,
        wordsCount: 10,
        correctCount: 10,
        durationSeconds: 25,
        wpm: 24,
        accuracyPercent: 100,
        score: 240,
        createdAtUtc: now,
      ),
    ]);

    final unlocked = await useCase(repo, typing: typing)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.typingFast));
  });

  test('should_unlock_custom50', () async {
    final repo = FakeAchievementRepository();
    final words = FakeWordRepository([
      for (var i = 11; i <= 60; i++)
        Word(id: WordId(i), term: 'c$i', translation: 'с$i'),
    ]);
    final appMeta = FakeAppMetaRepository({'seed_max_id': '10'});

    final unlocked = await useCase(repo, words: words, appMeta: appMeta)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.custom50));
  });

  test('should_unlock_categories3', () async {
    final repo = FakeAchievementRepository();
    final words = FakeWordRepository([
      const Word(id: WordId(1), term: 'a', translation: 'а', category: 'food'),
      const Word(
        id: WordId(2),
        term: 'b',
        translation: 'б',
        category: 'animals',
      ),
      const Word(id: WordId(3), term: 'c', translation: 'в', category: 'home'),
    ]);
    final progress = FakeProgressRepository([
      for (var i = 1; i <= 3; i++)
        WordProgress(
          wordId: WordId(i),
          cardState: CardState.initial(now),
          status: WordStatus.mastered,
          firstSeenAt: now,
        ),
    ]);

    final unlocked = await useCase(repo, words: words, progress: progress)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.categories3));
  });

  test('should_unlock_coins1000', () async {
    final repo = FakeAchievementRepository();
    final wallet = FakeWalletRepository();
    await wallet.addCoins(1000);

    final unlocked = await useCase(repo, wallet: wallet)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.coins1000));
  });

  test('should_unlock_all_themes', () async {
    final repo = FakeAchievementRepository();
    final inventory = FakeInventoryRepository(
      purchased: ShopCatalog.items
          .where((item) => item.type == ShopItemType.appTheme)
          .map((item) => item.id)
          .toList(),
    );

    final unlocked = await useCase(repo, inventory: inventory)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.allThemes));
  });

  test('should_unlock_full_set', () async {
    final repo = FakeAchievementRepository();
    final inventory = FakeInventoryRepository(
      purchased: [
        'frame_gold',
        'theme_ocean',
        'font_serif',
        'text_teal',
        'voice_standard',
      ],
      equipped: {
        ShopItemType.avatarFrame: 'frame_gold',
        ShopItemType.appTheme: 'theme_ocean',
        ShopItemType.font: 'font_serif',
        ShopItemType.textColor: 'text_teal',
        ShopItemType.ttsVoice: 'voice_standard',
      },
    );

    final unlocked = await useCase(repo, inventory: inventory)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.fullSet));
  });

  test('should_unlock_word_parse50', () async {
    final repo = FakeAchievementRepository();
    final translations = FakeWordTranslationRepository({
      for (var i = 0; i < 50; i++) 'w$i': WordTranslation(text: 't$i'),
    });

    final unlocked = await useCase(repo, wordTranslations: translations)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.wordParse50));
  });

  test('should_unlock_sentence_analysis20', () async {
    final repo = FakeAchievementRepository();
    final sessions = FakeGameSessionRepository([
      for (var i = 0; i < 20; i++)
        GameSession(gameType: 'sentenceAnalysis', completedAt: now),
    ]);

    final unlocked = await useCase(repo, gameSessions: sessions)();

    expect(
      unlocked.map((a) => a.type),
      contains(AchievementType.sentenceAnalysis20),
    );
  });

  test('should_unlock_avatar_and_nickname', () async {
    final repo = FakeAchievementRepository();
    final settings = FakeSettingsRepository(
      const UserSettings(avatarPath: '/a.jpg', nickname: 'Norman'),
    );

    final unlocked = await useCase(repo, settings: settings)();

    expect(unlocked.map((a) => a.type), contains(AchievementType.avatarSet));
    expect(unlocked.map((a) => a.type), contains(AchievementType.nicknameSet));
  });

  test('should_unlock_ten_in_a_day', () async {
    final repo = FakeAchievementRepository();
    // 10 достижений уже открыты в один день (now).
    for (final type in AchievementType.values.take(10)) {
      await repo.save(
        Achievement(
          type: type,
          progress: type.goal,
          unlockedAt: now,
          lastUpdatedAt: now,
        ),
      );
    }

    final unlocked = await useCase(repo)();

    expect(
      unlocked.map((a) => a.type),
      contains(AchievementType.achievementsDay10),
    );
  });
}
