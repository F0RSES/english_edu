import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/daily_stats.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/analytics.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/daily_goal.dart';
import 'package:english_edu/domain/value_objects/local_date.dart';
import 'package:english_edu/domain/value_objects/shop_item_type.dart';
import 'package:english_edu/domain/value_objects/streak_info.dart';
import 'package:english_edu/presentation/screens/profile_screen.dart';
import 'package:english_edu/presentation/screens/shop_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../domain/usecases/fakes/fake_achievement_repository.dart';
import '../../domain/usecases/fakes/fake_inventory_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';
import '../../domain/usecases/fakes/fake_wallet_repository.dart';

Widget host({
  UserSettings? settings,
  FakeSettingsRepository? repository,
  Analytics? analytics,
  FakeWalletRepository? wallet,
  FakeInventoryRepository? inventory,
  GoRouter? router,
}) => ProviderScope(
  overrides: [
    walletRepositoryProvider.overrideWithValue(
      wallet ?? FakeWalletRepository(initialCoins: 50),
    ),
    inventoryRepositoryProvider.overrideWithValue(
      inventory ?? FakeInventoryRepository(),
    ),
    settingsRepositoryProvider.overrideWithValue(
      repository ?? FakeSettingsRepository(settings),
    ),
    computeStreakProvider.overrideWith(
      (ref) async => const StreakInfo(count: 5),
    ),
    analyticsProvider.overrideWith(
      (ref) async =>
          analytics ??
          Analytics(
            totalWords: 2071,
            masteredCount: 7,
            learningCount: 3,
            newCount: 2061,
            hardestWords: const [],
            last7Days: const [],
          ),
    ),
    dailyGoalProvider.overrideWith(
      (ref) async => const DailyGoal(stats: null, target: 60),
    ),
    achievementRepositoryProvider.overrideWithValue(
      FakeAchievementRepository(),
    ),
    clockProvider.overrideWithValue(() => DateTime.utc(2024, 5, 15, 12)),
  ],
  child: router != null
      ? MaterialApp.router(routerConfig: router)
      : const MaterialApp(home: ProfileScreen()),
);

void main() {
  testWidgets('has a back button in the app bar', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
  });

  testWidgets('shows identity and statistics', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Learner'), findsOneWidget);
    expect(find.textContaining('Уровень:'), findsOneWidget);
    expect(find.text('Серия'), findsOneWidget);
    expect(find.text('Слов'), findsOneWidget);
  });

  testWidgets('should_show_coins_badge_with_balance', (tester) async {
    await tester.pumpWidget(
      host(wallet: FakeWalletRepository(initialCoins: 123)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-coins-badge')), findsOneWidget);
    expect(find.byIcon(Icons.monetization_on), findsOneWidget);
    expect(find.text('123'), findsOneWidget);
  });

  testWidgets('should_show_gold_frame_when_equipped', (tester) async {
    await tester.pumpWidget(
      host(
        inventory: FakeInventoryRepository(
          purchased: ['frame_gold'],
          equipped: {ShopItemType.avatarFrame: 'frame_gold'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final frame = tester.widget<DecoratedBox>(
      find.byKey(const Key('avatar-frame')),
    );
    final decoration = frame.decoration as BoxDecoration;
    final border = decoration.border! as Border;
    // frame_gold: hex '#FFD700', толщина 3 (Phase 57c).
    expect(border.top.color, const Color(0xFFFFD700));
    expect(border.top.width, 3);
    // Padding сохраняет размер аватара: рамка не сжимает CircleAvatar.
    final padding = tester.widget<Padding>(
      find
          .ancestor(
            of: find.byKey(const Key('avatar-frame')),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(padding.padding, const EdgeInsets.all(3));
  });

  testWidgets('should_show_no_frame_when_nothing_equipped', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Рамки нет: DecoratedBox с пустой декорацией (63a).
    final frame = tester.widget<DecoratedBox>(
      find.byKey(const Key('avatar-frame')),
    );
    expect(frame.decoration, const BoxDecoration());
  });

  testWidgets('should_open_shop_stub_when_shop_button_tapped', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
        GoRoute(path: '/shop', builder: (_, _) => const ShopScreen()),
      ],
    );
    await tester.pumpWidget(host(router: router));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('profile-shop-button')));
    await tester.tap(find.byKey(const Key('profile-shop-button')));
    await tester.pumpAndSettle();

    expect(find.byType(ShopScreen), findsOneWidget);
    // Магазин — реальная витрина (Phase 57b): вкладки по типам предметов.
    expect(find.text('Рамки'), findsOneWidget);
  });

  testWidgets('shows the achievements block', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.textContaining('Достижения ('), findsOneWidget);
    expect(find.byTooltip('Все достижения'), findsOneWidget);
    // chevron_right есть и у карточки помощника — проверяем наличие.
    expect(find.byIcon(Icons.chevron_right), findsWidgets);
  });

  testWidgets('words metric shows mastered count, not dictionary size', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // masteredCount = 7, а не 2071 слово словаря (Phase 28a).
    expect(find.text('7'), findsOneWidget);
    expect(find.text('2071'), findsNothing);
  });

  testWidgets('has no analytics block', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Трудные слова'), findsNothing);
    expect(find.text('Пока нет провалов'), findsNothing);
    expect(find.textContaining('Прогноз mastery'), findsNothing);
  });

  testWidgets('has no settings controls', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Настройки переехали в SettingsScreen (Phase 20).
    expect(find.byType(Slider), findsNothing);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Экспорт'), findsNothing);
  });

  testWidgets('shows nickname from settings', (tester) async {
    await tester.pumpWidget(
      host(settings: const UserSettings(nickname: 'Norman')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Norman'), findsOneWidget);
    expect(find.text('Learner'), findsNothing);
  });

  testWidgets('tap edit opens dialog', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Персонализация'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('app-bottom-sheet-handle')), findsOneWidget);
    await tester.tap(find.text('Сменить никнейм'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Сохранить'), findsOneWidget);
  });

  testWidgets('saving nickname updates settings', (tester) async {
    final repository = FakeSettingsRepository();
    await tester.pumpWidget(host(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Персонализация'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сменить никнейм'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Norman');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect((await repository.get()).nickname, 'Norman');
    expect(find.text('Norman'), findsOneWidget);
    expect(find.text('Никнейм сохранён'), findsOneWidget);
  });

  testWidgets('shows the weekly chart with seven bars', (tester) async {
    final today = LocalDate.fromDateTime(DateTime.utc(2024, 5, 15, 12));
    await tester.pumpWidget(
      host(
        analytics: Analytics(
          totalWords: 10,
          masteredCount: 1,
          learningCount: 2,
          newCount: 7,
          hardestWords: const [],
          last7Days: [
            for (var offset = 6; offset >= 0; offset--)
              DailyStats(
                date: today.addDays(-offset),
                newWordsStudied: 1,
                reviewsCompleted: 0,
                xpGained: 0,
                correctAnswers: 1,
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('weekChart')), findsOneWidget);
    expect(find.text('За 7 дней'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) {
        final key = widget.key;
        return key is ValueKey<String> && key.value.startsWith('bar-');
      }),
      findsNWidgets(7),
    );
  });

  testWidgets('weekly chart header switches to English', (tester) async {
    await tester.pumpWidget(
      host(settings: const UserSettings(language: AppLanguage.en)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Last 7 days'), findsOneWidget);
  });

  testWidgets('single edit button', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.edit), findsOneWidget);
  });

  testWidgets('sheet contains changeNickname', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Персонализация'));
    await tester.pumpAndSettle();

    expect(find.text('Сменить никнейм'), findsOneWidget);
    expect(find.text('Галерея'), findsOneWidget);
  });

  testWidgets('renders 0/120 if none unlocked', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Достижения (0/120)'), findsOneWidget);
    expect(find.text('Пока нет достижений. Выполняй задания!'), findsOneWidget);
  });
}
