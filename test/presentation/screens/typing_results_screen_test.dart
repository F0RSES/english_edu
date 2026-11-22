import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/data/ai/ai_client.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/value_objects/typing_record.dart';
import 'package:english_edu/domain/value_objects/typing_result.dart';
import 'package:english_edu/domain/value_objects/word_id.dart';
import 'package:english_edu/presentation/screens/typing_results_screen.dart';
import 'package:english_edu/presentation/widgets/error_helper_button.dart';
import 'package:english_edu/presentation/widgets/word_example_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../domain/usecases/fakes/fake_app_meta_repository.dart';
import '../../domain/usecases/fakes/fake_progress_repository.dart';
import '../../domain/usecases/fakes/fake_settings_repository.dart';
import '../../domain/usecases/fakes/fake_word_repository.dart';

const _apple = Word(
  id: WordId(1),
  term: 'apple',
  translation: 'яблоко',
  exampleSentence: 'I eat an apple.',
);
const _book = Word(
  id: WordId(2),
  term: 'book',
  translation: 'книга',
  exampleSentence: 'Read a book.',
);

final _t0 = DateTime.utc(2026, 11, 21, 12);

final _record = TypingRecord(
  id: 1,
  wordsCount: 2,
  correctCount: 1,
  durationSeconds: 45,
  wpm: 40,
  accuracyPercent: 50,
  score: 100,
  createdAtUtc: _t0,
);

TypingResult _result(Word word, String input, bool correct, int second) =>
    TypingResult(
      word: word,
      userInput: input,
      isCorrect: correct,
      timestamp: _t0.add(Duration(seconds: second)),
    );

Widget _scope(Widget child) => ProviderScope(
  overrides: [
    settingsRepositoryProvider.overrideWithValue(FakeSettingsRepository()),
    aiClientProvider.overrideWithValue(
      AiClient(
        MockClient(
          (_) async => http.Response(
            '{"explanation":"x"}',
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      ),
    ),
    wordRepositoryProvider.overrideWithValue(
      FakeWordRepository([_apple, _book]),
    ),
    progressRepositoryProvider.overrideWithValue(FakeProgressRepository()),
    appMetaRepositoryProvider.overrideWithValue(FakeAppMetaRepository()),
    clockProvider.overrideWithValue(() => _t0),
  ],
  child: child,
);

Widget host(List<TypingResult> results) => _scope(
  MaterialApp(
    home: TypingResultsScreen(results: results, record: _record),
  ),
);

/// Хост с кнопкой, открывающей экран результатов через Navigator.push;
/// результат pop добавляется в [results].
Widget opener(List<bool?> results) => _scope(
  MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () async {
            results.add(
              await TypingResultsScreen.show(
                context,
                results: [_result(_apple, 'apple', true, 0)],
                record: _record,
              ),
            );
          },
          child: const Text('open'),
        ),
      ),
    ),
  ),
);

/// Вертикальная позиция ввода слова — для проверки порядка строк.
double inputDy(WidgetTester tester, String word) =>
    tester.getTopLeft(find.byKey(Key('result-input-$word'))).dy;

void main() {
  testWidgets('should_render_full_screen_with_stats_header', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_apple, 'apple', true, 0),
        _result(_book, 'bok', false, 1),
      ]),
    );
    await tester.pumpAndSettle();

    // Экран занимает весь viewport, заголовок — в AppBar.
    expect(
      tester.getSize(find.byType(TypingResultsScreen)),
      const Size(800, 600),
    );
    expect(find.text('Результаты'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('0:45'), findsOneWidget);
    expect(find.byIcon(Icons.track_changes), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    // WPM полностью убран с экрана результатов (Phase 56b).
    expect(find.textContaining('WPM'), findsNothing);
    expect(find.text('bok'), findsOneWidget);
    expect(find.text('book'), findsOneWidget);
  });

  testWidgets('should_open_full_screen_via_navigator_push', (tester) async {
    await tester.pumpWidget(opener(<bool?>[]));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(TypingResultsScreen), findsOneWidget);
    expect(
      tester.getSize(find.byType(TypingResultsScreen)),
      const Size(800, 600),
    );
    // Непрозрачный route: открывший экран полностью перекрыт.
    expect(find.text('open'), findsNothing);
  });

  testWidgets('should_show_three_columns_with_expected_colors', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_apple, 'apple', true, 0),
        _result(_book, 'bok', false, 1),
      ]),
    );
    await tester.pumpAndSettle();

    final row = tester.widget<Row>(
      find
          .ancestor(
            of: find.byKey(const Key('result-input-book')),
            matching: find.byType(Row),
          )
          .first,
    );
    final columns = row.children.whereType<Expanded>().toList();
    expect(columns, hasLength(3));
    expect(columns.map((column) => column.flex), everyElement(2));

    final theme = Theme.of(tester.element(find.text('bok')));
    // Колонка 1: ошибка — error, верный ответ — onSurface.
    expect(
      tester.widget<Text>(find.text('bok')).style?.color,
      theme.colorScheme.error,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('result-input-apple')))
          .style
          ?.color,
      theme.colorScheme.onSurface,
    );
    // Колонка 2: фиолетовый акцент, по центру.
    final correctWord = tester.widget<Text>(find.text('book'));
    expect(correctWord.style?.color, AppColors.accentPurpleLight);
    expect(correctWord.textAlign, TextAlign.center);
    // Колонка 3: серый bodySmall.
    final translation = tester.widget<Text>(find.text('книга'));
    expect(translation.style?.color, theme.colorScheme.onSurfaceVariant);
    expect(translation.style?.fontSize, theme.textTheme.bodySmall?.fontSize);
  });

  testWidgets('should_use_choice_chips_instead_of_dropdown', (tester) async {
    await tester.pumpWidget(host([_result(_apple, 'apple', true, 0)]));
    await tester.pumpAndSettle();

    expect(find.byType(ChoiceChip), findsNWidgets(3));
    expect(
      find.byWidgetPredicate((widget) => widget is DropdownButton),
      findsNothing,
    );
  });

  testWidgets('should_sort_correct_first_when_chip_selected', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_book, 'bok', false, 0),
        _result(_apple, 'apple', true, 1),
      ]),
    );
    await tester.pumpAndSettle();

    // По очереди: неверный book (t0) раньше верного apple (t1).
    expect(inputDy(tester, 'book'), lessThan(inputDy(tester, 'apple')));

    // Чип может быть за краем горизонтального скролла на узком экране.
    await tester.ensureVisible(find.text('Сначала правильные'));
    await tester.tap(find.text('Сначала правильные'));
    await tester.pumpAndSettle();

    expect(inputDy(tester, 'apple'), lessThan(inputDy(tester, 'book')));
  });

  testWidgets('should_sort_wrong_first_when_chip_selected', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_apple, 'apple', true, 0),
        _result(_book, 'bok', false, 1),
      ]),
    );
    await tester.pumpAndSettle();

    expect(inputDy(tester, 'apple'), lessThan(inputDy(tester, 'book')));

    // Чип может быть за краем горизонтального скролла на узком экране.
    await tester.ensureVisible(find.text('Сначала неправильные'));
    await tester.tap(find.text('Сначала неправильные'));
    await tester.pumpAndSettle();

    expect(inputDy(tester, 'book'), lessThan(inputDy(tester, 'apple')));
  });

  testWidgets('should_show_ai_and_dictionary_buttons', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_apple, 'apple', true, 0),
        _result(_book, 'bok', false, 1),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorHelperButton), findsNWidgets(2));
    expect(find.byIcon(Icons.bookmark_add_outlined), findsNWidgets(2));
  });

  testWidgets('should_open_word_example_sheet_when_dictionary_tapped', (
    tester,
  ) async {
    await tester.pumpWidget(host([_result(_apple, 'apple', true, 0)]));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('result-dictionary-apple')));
    await tester.pumpAndSettle();

    expect(find.byType(WordExampleSheet), findsOneWidget);
    expect(find.byKey(const Key('example-status-button')), findsOneWidget);
  });

  testWidgets('should_show_dividers_between_rows', (tester) async {
    await tester.pumpWidget(
      host([
        _result(_apple, 'apple', true, 0),
        _result(_book, 'bok', false, 1),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Divider), findsOneWidget);
  });

  testWidgets('should_return_true_when_again_pressed', (tester) async {
    final results = <bool?>[];
    await tester.pumpWidget(opener(results));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('results-again')));
    await tester.pumpAndSettle();

    expect(results.single, true);
  });

  testWidgets('should_return_false_when_close_pressed', (tester) async {
    final results = <bool?>[];
    await tester.pumpWidget(opener(results));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('results-close')));
    await tester.pumpAndSettle();

    expect(results.single, false);
  });

  testWidgets('should_return_false_when_close_icon_pressed', (tester) async {
    final results = <bool?>[];
    await tester.pumpWidget(opener(results));

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('results-close-icon')));
    await tester.pumpAndSettle();

    expect(results.single, false);
  });
}
