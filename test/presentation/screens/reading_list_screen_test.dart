import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/domain/entities/story.dart';
import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';
import 'package:english_edu/presentation/screens/reading_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../domain/usecases/fakes/fake_settings_repository.dart';

List<Story> stories() => const [
  Story(
    id: 1,
    title: 'My Morning',
    text: 'I wake up at seven. I eat breakfast.',
    translation: 'Я просыпаюсь в семь. Я завтракаю.',
    level: CefrLevel.a1,
  ),
  Story(
    id: 2,
    title: 'At the Airport',
    text: 'Sarah arrived at the airport. She checked in her luggage.',
    translation: 'Сара приехала в аэропорт. Она сдала багаж.',
    level: CefrLevel.a2,
  ),
];

Widget host({
  List<Story> Function(CefrLevel level)? byLevel,
  UserSettings? settings,
}) => ProviderScope(
  overrides: [
    storiesByLevelProvider.overrideWith(
      (ref, level) async =>
          byLevel?.call(level) ??
          [
            for (final story in stories())
              if (story.level == level) story,
          ],
    ),
    settingsRepositoryProvider.overrideWithValue(
      FakeSettingsRepository(settings),
    ),
  ],
  child: const MaterialApp(home: ReadingListScreen()),
);

void main() {
  testWidgets('renders stories', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('My Morning'), findsOneWidget);
  });

  testWidgets('filters by CEFR', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'A2'));
    await tester.pumpAndSettle();

    expect(find.text('At the Airport'), findsOneWidget);
    expect(find.text('My Morning'), findsNothing);
  });

  testWidgets('empty state', (tester) async {
    await tester.pumpWidget(host(byLevel: (_) => const []));
    await tester.pumpAndSettle();

    expect(find.text('Рассказы не загружены'), findsOneWidget);
  });

  testWidgets('app bar title is Russian by default', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Чтение'), findsOneWidget);
  });

  testWidgets('switches to EN labels when lang=en', (tester) async {
    await tester.pumpWidget(
      host(settings: const UserSettings(language: AppLanguage.en)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reading'), findsOneWidget);
    // Счётчик слов рассказа: EN-единица через readingWordUnit.
    expect(find.textContaining('words'), findsOneWidget);
  });

  testWidgets('C2 chip is available and filters C2 stories (65c)', (
    tester,
  ) async {
    const c2Story = Story(
      id: 3,
      title: 'The Tourist Gaze',
      text: 'A sophisticated text about travel.',
      translation: 'Сложный текст о путешествиях.',
      level: CefrLevel.c2,
    );
    await tester.pumpWidget(
      host(
        byLevel: (level) => level == CefrLevel.c2 ? const [c2Story] : const [],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'C2'));
    await tester.pumpAndSettle();

    expect(find.text('The Tourist Gaze'), findsOneWidget);
  });
}
