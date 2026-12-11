import 'dart:async';

import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/domain/value_objects/review_grade.dart';
import 'package:english_edu/domain/value_objects/review_outcome.dart';
import 'package:english_edu/domain/value_objects/today_queue.dart';
import 'package:english_edu/domain/value_objects/word_id.dart';
import 'package:english_edu/presentation/achievement_events.dart';
import 'package:english_edu/presentation/widgets/achievement_toast.dart';
import 'package:english_edu/presentation/widgets/session_summary.dart';
import 'package:english_edu/presentation/widgets/swipe_card.dart';
import 'package:english_edu/presentation/widgets/word_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Монеты за завершение SRS-сессии (Phase 57a, ADR-050).
const _sessionCompleteCoins = 5;

/// Причина начисления за завершение SRS-сессии.
const _sessionCompleteReason = 'srs_session_complete';

/// Режим урока (ADR-026).
///
/// Один экран на два сценария: обычная очередь дня и «добить проблемные
/// слова». Дублировать экран ради другого источника очереди — разъезжаться
/// в поведении карточки и отката, поэтому различие сведено к источнику данных
/// и заголовку.
enum LessonMode {
  /// Очередь дня: новые слова и повторения по расписанию SM-2.
  normal,

  /// Только проблемные слова: проваливали или просел ease (ADR-026).
  weak,

  /// Ранжированное повторение по приоритету (ADR-033).
  smart,
}

/// Экран урока: очередь карточек, оценка ответов, итоги.
class LessonScreen extends ConsumerStatefulWidget {
  /// Создаёт экран с очередью дня или с проблемными словами.
  const LessonScreen({super.key, this.mode = LessonMode.normal});

  /// Что показывать: обычную очередь или только проблемные слова.
  final LessonMode mode;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  late final Future<TodayQueue> _queue;
  int _index = 0;
  bool _revealed = false;
  bool _finished = false;
  int _correct = 0;
  int _sessionXp = 0;

  /// Бонус за финиш сессии начисляется один раз: undo последнего ответа
  /// и повторный финиш не дают монеты повторно (Phase 57a).
  bool _sessionRewarded = false;
  WordId? _lastWordId;
  ReviewOutcome? _lastOutcome;

  @override
  void initState() {
    super.initState();
    // Очередь фиксируется на входе в урок: инвалидация провайдера во время
    // сессии не должна подменять карточки под пользователем.
    _queue = switch (widget.mode) {
      LessonMode.normal => ref.read(getTodayQueueProvider.future),
      LessonMode.weak => ref.read(weakWordsQueueProvider.future),
      LessonMode.smart => ref.read(smartReviewTodayQueueProvider.future),
    };
  }

  /// Сбрасывает кэш главного экрана: после ответов изменились серия, прогресс
  /// и дневная цель.
  ///
  /// Работает и в режиме [LessonMode.weak]: ответы пишутся тем же
  /// `RecordReview`, а он поднимает `DailyStats` — значит дневная цель и серия
  /// действительно меняются, и оставлять их устаревшими нельзя.
  ///
  /// `weakWordsQueueProvider` сбрасывается в обоих режимах: после ответов
  /// ease и `lapses` изменились, и счётчик на кнопке «Повторить сложные»
  /// должен пересчитаться, иначе бейдж живёт своей жизнью.
  void _invalidateHome() {
    ref
      ..invalidate(computeStreakProvider)
      ..invalidate(getTodayQueueProvider)
      ..invalidate(weakWordsQueueProvider)
      ..invalidate(smartReviewQueueProvider)
      ..invalidate(smartReviewTodayQueueProvider)
      ..invalidate(dailyGoalProvider)
      // Профиль читает ачивки и аналитику: без сброса они живут своей
      // жизнью после урока (Phase 30a).
      ..invalidate(achievementsProvider)
      ..invalidate(analyticsProvider);
  }

  /// Закрывает урок, предварительно помечая данные главного экрана устаревшими.
  void _close() {
    _invalidateHome();
    context.go('/');
  }

  /// Записывает ответ. Возвращает `false`, если сохранить не удалось.
  Future<bool> _grade(Word word, ReviewGrade grade, int total) async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    try {
      final outcome = await ref.read(recordReviewProvider).call(word.id, grade);
      if (!mounted) {
        return false;
      }
      setState(() {
        _lastWordId = word.id;
        _lastOutcome = outcome;
        if (outcome.isCorrect) {
          _correct++;
        }
        _sessionXp += outcome.xpGained;
        _index++;
        _revealed = false;
        _finished = _index >= total;
      });
      // сессия закончилась — главный экран должен увидеть новые числа
      if (_finished) {
        unawaited(HapticFeedback.mediumImpact());
        _invalidateHome();
        if (!_sessionRewarded) {
          _sessionRewarded = true;
          unawaited(_award(_sessionCompleteCoins, _sessionCompleteReason));
        }
        // Журнал сессии для «Полиглота»/«Чемпиона» + проверка наград.
        unawaited(
          recordGameSession(
            ref,
            gameType: 'lesson',
            accuracyPercent: total == 0
                ? null
                : (_correct / total * 100).round(),
            level: ref
                .read(settingsProvider)
                .value
                ?.preferredLevel
                .label
                .toLowerCase(),
          ),
        );
        unawaited(checkAndShowAchievements(context, ref));
      }
      // Новый snackbar заменяет предыдущий, иначе он перекрывает кнопки.
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(S.xpGained(outcome.xpGained, lang)),
            duration: const Duration(milliseconds: 800),
          ),
        );
      // Достижения — поверх экрана: SnackBar внизу перекрыл бы кнопки.
      for (final achievement in outcome.newlyUnlockedAchievements) {
        AchievementToast.show(context, achievement, lang: lang);
      }
      return true;
    } on Object catch (error, stack) {
      ref.read(loggerProvider).error('RecordReview failed', error, stack);
      await ref
          .read(crashReporterProvider)
          .captureException(error, stackTrace: stack, context: 'record_review');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(S.answerSaveFailed(lang))));
      }
      return false;
    }
  }

  /// Начисление монет не должно ломать урок: сбой только логируется
  /// (Phase 57a, ADR-050).
  Future<void> _award(int amount, String reason) async {
    try {
      await ref.read(awardCoinsProvider)(amount, reason);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).error('AwardCoins failed', error, stack);
    }
  }

  Future<void> _undo() async {
    final wordId = _lastWordId;
    final outcome = _lastOutcome;
    if (wordId == null || outcome == null) {
      return;
    }
    final undone = await ref.read(undoLastReviewProvider).call(wordId);
    if (!mounted || !undone) {
      return;
    }
    setState(() {
      _index--;
      _finished = false;
      _revealed = false;
      if (outcome.isCorrect) {
        _correct--;
      }
      _sessionXp -= outcome.xpGained;
      _lastWordId = null;
      _lastOutcome = null;
    });
  }

  /// Заголовок экрана: в режимах повторения своя подпись.
  String get _title {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    return switch (widget.mode) {
      LessonMode.normal => S.lessonTitle(lang),
      LessonMode.weak => S.lessonWeak(lang),
      LessonMode.smart => S.lessonSmart(lang),
    };
  }

  /// Идёт ли сессия: есть ответы или уже показан итог.
  ///
  /// Нужно для `PopScope`: пока сессия не начата, выход не требует вопроса.
  bool get _hasProgress => _index > 0 || _finished;

  /// Спрашивает подтверждение выхода из незавершённой сессии (BL-43).
  Future<void> _confirmExit() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.exitTitle(lang)),
        content: Text(S.exitBody(lang)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(S.cancel(lang)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(S.exitAction(lang)),
          ),
        ],
      ),
    );
    if (shouldPop != true || !mounted) {
      return;
    }
    _invalidateHome();
    Navigator.of(context).pop();
  }

  /// Экран урока поверх очереди дня.
  ///
  /// Пока сессия не начата, системный «назад» закрывает экран сразу. Если
  /// ответы уже есть — сначала вопрос: записи сохранены, но остаток очереди
  /// пользователь увидит только в следующем заходе.
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_hasProgress,
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop) {
        _invalidateHome();
        return;
      }
      await _confirmExit();
    },
    child: FutureBuilder<TodayQueue>(
      future: _queue,
      builder: (context, snapshot) {
        final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
        if (snapshot.connectionState != ConnectionState.done) {
          return _scaffold(
            _title,
            const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _scaffold(
            _title,
            Center(child: Text(S.queueLoadFailed(lang))),
          );
        }
        final queue = snapshot.data;
        if (queue == null || queue.all.isEmpty) {
          return _scaffold(
            _title,
            Center(child: Text(S.allDoneForToday(lang))),
          );
        }
        final words = queue.all;
        if (_finished) {
          return _scaffold(
            _title,
            Center(
              child: SessionSummary(
                actualXp: _sessionXp,
                correct: _correct,
                total: words.length,
                lang: lang,
              ),
            ),
          );
        }
        return _scaffold(
          // В режимах повторения счётчик не показывается: заголовок задаёт
          // режим, а прогресс виден по карточкам (ADR-026, ADR-033).
          widget.mode == LessonMode.normal
              ? '${_index + 1}/${words.length}'
              : _title,
          _card(words[_index], words.length, lang),
        );
      },
    ),
  );

  Widget _scaffold(String title, Widget body) => Scaffold(
    appBar: AppBar(
      leading: IconButton(icon: const Icon(Icons.close), onPressed: _close),
      title: Text(title),
      actions: [
        IconButton(
          icon: const Icon(Icons.undo),
          onPressed: _lastWordId == null || _finished ? null : _undo,
        ),
      ],
    ),
    body: body,
  );

  Widget _card(Word word, int total, AppLanguage lang) => Column(
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SwipeCard(
            key: ValueKey('card-${word.id.value}-$_index'),
            onSwiped: (direction) => unawaited(
              _grade(
                word,
                direction > 0 ? ReviewGrade.good : ReviewGrade.again,
                total,
              ),
            ),
            child: WordCard(
              word: word,
              revealed: _revealed,
              onTap: () => setState(() => _revealed = true),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _grade(word, ReviewGrade.again, total),
                child: Text(S.dontKnow(lang)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: () => _grade(word, ReviewGrade.good, total),
                child: Text(S.know(lang)),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
