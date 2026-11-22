import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/core/theme/app_colors.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/typing_record.dart';
import 'package:english_edu/domain/value_objects/typing_result.dart';
import 'package:english_edu/presentation/widgets/app_bottom_sheet.dart';
import 'package:english_edu/presentation/widgets/error_helper_button.dart';
import 'package:english_edu/presentation/widgets/word_example_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Фильтр порядка строк результатов (Phase 56b).
enum _ResultFilter { order, correctFirst, wrongFirst }

/// Полноэкранные результаты заезда «Typing Speed» (Phase 56b).
///
/// Заменяет шторку 55b: отдельный экран через `Navigator.push` с AppBar
/// («Результаты» + крестик), шапкой из трёх контейнеров (точность /
/// прогресс / время, без WPM), фильтром-чипами и списком в три колонки
/// (мой ответ / правильный / перевод) с действиями Маффин и словарь.
/// Внизу закреплены «Ещё раз» (true) и «Закрыть» (false).
class TypingResultsScreen extends ConsumerStatefulWidget {
  /// Создаёт экран результатов для [results] со сводкой [record].
  const TypingResultsScreen({
    required this.results,
    required this.record,
    this.lang = AppLanguage.ru,
    super.key,
  });

  /// Ответы заезда в порядке ввода.
  final List<TypingResult> results;

  /// Сводка заезда (точность, счётчик, длительность).
  final TypingRecord record;

  /// Язык интерфейса.
  final AppLanguage lang;

  /// Открывает экран результатов; возвращает true для «Ещё раз».
  static Future<bool?> show(
    BuildContext context, {
    required List<TypingResult> results,
    required TypingRecord record,
    AppLanguage lang = AppLanguage.ru,
  }) => Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) =>
          TypingResultsScreen(results: results, record: record, lang: lang),
    ),
  );

  @override
  ConsumerState<TypingResultsScreen> createState() =>
      _TypingResultsScreenState();
}

class _TypingResultsScreenState extends ConsumerState<TypingResultsScreen> {
  _ResultFilter _filter = _ResultFilter.order;

  /// Копия списка, отсортированная по выбранному фильтру.
  List<TypingResult> get _sorted {
    final list = [...widget.results];
    int byTime(TypingResult a, TypingResult b) =>
        a.timestamp.compareTo(b.timestamp);
    list.sort((a, b) {
      switch (_filter) {
        case _ResultFilter.order:
          return byTime(a, b);
        case _ResultFilter.correctFirst:
          final c = (b.isCorrect ? 1 : 0) - (a.isCorrect ? 1 : 0);
          return c != 0 ? c : byTime(a, b);
        case _ResultFilter.wrongFirst:
          final c = (a.isCorrect ? 1 : 0) - (b.isCorrect ? 1 : 0);
          return c != 0 ? c : byTime(a, b);
      }
    });
    return list;
  }

  /// Длительность в формате M:SS.
  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  /// Подпись фильтра для чипа.
  String _filterLabel(_ResultFilter filter) => switch (filter) {
    _ResultFilter.order => S.typingFilterOrder(widget.lang),
    _ResultFilter.correctFirst => S.typingFilterCorrect(widget.lang),
    _ResultFilter.wrongFirst => S.typingFilterWrong(widget.lang),
  };

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final sorted = _sorted;
    return Scaffold(
      appBar: AppBar(
        title: Text(S.typingResults(widget.lang)),
        // Единственный явный выход — крестик; системный back тоже закрывает.
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            key: const Key('results-close-icon'),
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _statBlock(
                      icon: Icons.track_changes,
                      text: '${record.accuracyPercent}%',
                    ),
                    const SizedBox(width: 8),
                    _statBlock(
                      icon: Icons.check_circle_outline,
                      text: '${record.correctCount} / ${record.wordsCount}',
                      big: true,
                    ),
                    const SizedBox(width: 8),
                    _statBlock(
                      icon: Icons.timer_outlined,
                      text: _formatTime(record.durationSeconds),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _filterChips(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.separated(
              key: const Key('results-list'),
              itemCount: sorted.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, indent: 24, endIndent: 24),
              itemBuilder: (context, index) => _row(sorted[index]),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const Key('results-again'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(S.commonAgain(widget.lang)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('results-close'),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(S.close(widget.lang)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Фильтр порядка: чипы, как CEFR-фильтр словаря (Phase 56b).
  Widget _filterChips() => SingleChildScrollView(
    key: const Key('results-filter'),
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final filter in _ResultFilter.values)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_filterLabel(filter)),
              selected: _filter == filter,
              onSelected: (_) => setState(() => _filter = filter),
            ),
          ),
      ],
    ),
  );

  /// Строка в три колонки: мой ответ / правильный / перевод + действия.
  Widget _row(TypingResult result) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              result.userInput.isEmpty ? '—' : result.userInput,
              key: Key('result-input-${result.correctWord}'),
              style: TextStyle(
                color: result.isCorrect ? scheme.onSurface : scheme.error,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: Text(
              result.correctWord,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.accentPurple(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: Text(
              result.translation,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          ErrorHelperButton(
            gameType: 'typing',
            compact: true,
            context:
                'Слово: "${result.correctWord}". '
                'Перевод: "${result.translation}". '
                'Пользователь ввёл: "${result.userInput}".',
          ),
          IconButton(
            key: Key('result-dictionary-${result.correctWord}'),
            tooltip: result.correctWord,
            icon: const Icon(Icons.bookmark_add_outlined),
            onPressed: () => AppBottomSheet.show<void>(
              context,
              WordExampleSheet(word: result.word, lang: widget.lang),
            ),
          ),
        ],
      ),
    );
  }

  /// Контейнер статистики: иконка + текст (Phase 56b).
  Widget _statBlock({
    required IconData icon,
    required String text,
    bool big = false,
  }) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style:
                    (big
                            ? theme.textTheme.titleLarge
                            : theme.textTheme.titleMedium)
                        ?.copyWith(fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
