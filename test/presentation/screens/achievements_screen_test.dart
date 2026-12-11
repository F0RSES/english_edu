import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/achievement.dart';
import 'package:english_edu/domain/value_objects/achievement_type.dart';
import 'package:english_edu/presentation/screens/achievements_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/usecases/fakes/fake_achievement_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';

final moment = DateTime.utc(2024, 5, 15, 12);

Achievement item(AchievementType type, {int progress = 0, bool open = false}) =>
    Achievement(
      type: type,
      progress: progress,
      unlockedAt: open ? moment : null,
      lastUpdatedAt: moment,
    );

Widget host(List<Achievement> items, {UserSettings? settings}) => ProviderScope(
  overrides: [
    achievementsProvider.overrideWith((ref) async => items),
    settingsRepositoryProvider.overrideWithValue(
      FakeSettingsRepository(settings),
    ),
  ],
  child: const MaterialApp(home: AchievementsScreen()),
);

void main() {
  testWidgets('should_show_filters_titles_descriptions_and_rewards', (
    tester,
  ) async {
    await tester.pumpWidget(
      host([
        item(AchievementType.words100, progress: 40),
        item(AchievementType.streak7, progress: 7, open: true),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Все'), findsOneWidget);
    expect(find.text('Разблокированные'), findsOneWidget);
    expect(find.text('Заблокированные'), findsOneWidget);
    expect(find.text('100 слов'), findsOneWidget);
    expect(find.text('7 дней подряд'), findsOneWidget);
    expect(find.text('Изучил 100 слов'), findsOneWidget);
    expect(find.text('Заходил 7 дней подряд'), findsOneWidget);
    expect(find.text('+20 монет'), findsOneWidget);
    expect(find.text('+10 монет'), findsOneWidget);
    expect(find.text('40/100'), findsOneWidget);
    // Дата открытия разблокированного достижения.
    expect(find.textContaining('15.05.2024'), findsOneWidget);
  });

  testWidgets('should_filter_unlocked_only', (tester) async {
    await tester.pumpWidget(
      host([
        item(AchievementType.words100, progress: 40),
        item(AchievementType.streak7, progress: 7, open: true),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Разблокированные'));
    await tester.pumpAndSettle();

    expect(find.text('7 дней подряд'), findsOneWidget);
    expect(find.text('100 слов'), findsNothing);
  });

  testWidgets('should_filter_locked_only', (tester) async {
    await tester.pumpWidget(
      host([
        item(AchievementType.words100, progress: 40),
        item(AchievementType.streak7, progress: 7, open: true),
      ]),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Заблокированные'));
    await tester.pumpAndSettle();

    expect(find.text('100 слов'), findsOneWidget);
    expect(find.text('7 дней подряд'), findsNothing);
  });

  testWidgets('should_render_120_slots_from_empty_storage', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          achievementRepositoryProvider.overrideWithValue(
            FakeAchievementRepository(),
          ),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(),
          ),
        ],
        child: const MaterialApp(home: AchievementsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(
      find.byKey(const Key('achievements-list')),
    );
    expect(list.semanticChildCount, 120);
  });

  testWidgets('should_grey_locked_and_color_unlocked_cards', (tester) async {
    await tester.pumpWidget(
      host([
        item(AchievementType.words100, progress: 40),
        item(AchievementType.streak7, progress: 7, open: true),
      ]),
    );
    await tester.pumpAndSettle();

    final scheme = Theme.of(
      tester.element(find.byKey(const Key('achievement-streak_7'))),
    ).colorScheme;
    final unlocked = tester.widget<Container>(
      find.byKey(const Key('achievement-streak_7')),
    );
    final locked = tester.widget<Container>(
      find.byKey(const Key('achievement-words_100')),
    );
    expect(
      (unlocked.decoration! as BoxDecoration).color,
      scheme.primaryContainer,
    );
    expect(
      (locked.decoration! as BoxDecoration).color,
      scheme.surfaceContainer,
    );
  });
}
