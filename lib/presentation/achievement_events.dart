import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/game_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Проверяет достижения и сообщает о наградах монетами (Phase 57d, ADR-053).
///
/// Вызывается после событий, меняющих метрики: ответ урока, покупка,
/// экипировка, финиш игры, смена темы. SnackBar «Достижение: X! +N монет» —
/// по одному на открытие; сбой проверки логируется и не ломает экран.
Future<void> checkAndShowAchievements(
  BuildContext context,
  WidgetRef ref,
) async {
  final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
  final List<Achievement> unlocked;
  try {
    unlocked = await ref.read(checkAchievementsProvider)();
  } on Object catch (error, stack) {
    ref.read(loggerProvider).error('CheckAchievements failed', error, stack);
    return;
  }
  if (unlocked.isEmpty) {
    return;
  }
  ref.invalidate(achievementsProvider);
  if (!context.mounted) {
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  for (final achievement in unlocked) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          S.achievementReward(
            S.achievementTitle(achievement.type, lang),
            achievement.type.rewardCoins,
            lang,
          ),
        ),
      ),
    );
  }
}

/// Записывает завершённую сессию игры для достижений (Phase 57d, ADR-053).
///
/// Сбой записи логируется: журнал вспомогательный, игру он не ломает.
Future<void> recordGameSession(
  WidgetRef ref, {
  required String gameType,
  int? accuracyPercent,
  String? level,
}) async {
  try {
    await ref
        .read(gameSessionRepositoryProvider)
        .record(
          GameSession(
            gameType: gameType,
            completedAt: ref.read(clockProvider)().toUtc(),
            accuracyPercent: accuracyPercent,
            level: level,
          ),
        );
  } on Object catch (error, stack) {
    ref.read(loggerProvider).error('GameSession record failed', error, stack);
  }
}
