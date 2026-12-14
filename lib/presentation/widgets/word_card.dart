import 'package:english_edu/core/di/providers.dart';
import 'package:english_edu/core/localization/strings.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/value_objects/app_language.dart';
import 'package:english_edu/presentation/widgets/cefr_badge.dart';
import 'package:english_edu/presentation/widgets/ipa_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Карточка слова: до раскрытия виден только термин, после — перевод и пример.
///
/// После раскрытия доступна AI-подсказка (ADR-019): ассоциация запрашивается
/// только по нажатию, ошибка сети не ломает урок.
class WordCard extends ConsumerStatefulWidget {
  /// Создаёт карточку.
  const WordCard({
    required this.word,
    required this.revealed,
    required this.onTap,
    super.key,
  });

  /// Слово, которое показывается.
  final Word word;

  /// Показан ли перевод.
  final bool revealed;

  /// Вызывается по тапу на карточку.
  final VoidCallback onTap;

  @override
  ConsumerState<WordCard> createState() => _WordCardState();
}

class _WordCardState extends ConsumerState<WordCard> {
  String? _association;
  bool _loading = false;

  /// Озвучивает термин экипированным голосом Kokoro (Phase 66); скорость —
  /// из настроек.
  ///
  /// Ошибка движка не должна ломать урок: логируем и показываем SnackBar.
  Future<void> _speak() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    try {
      final voice = await ref.read(equippedVoiceProvider.future);
      final settings = await ref.read(settingsRepositoryProvider).get();
      await ref
          .read(ttsProvider)
          .speak(widget.word.term, voice: voice, speed: settings.ttsSpeed);
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('TTS failed', error, stack);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              S.ttsErrorDetail(error, lang, fallback: S.ttsFailed(lang)),
            ),
          ),
        );
      }
    }
  }

  /// Берёт подсказку из кэша или у AI-прокси (ADR-019).
  ///
  /// Сеть — только по нажатию и только если кэша нет. Ошибка показывается
  /// SnackBar'ом, карточка остаётся рабочей.
  Future<void> _loadAssociation() async {
    final lang = ref.read(languageProvider).value ?? AppLanguage.ru;
    setState(() => _loading = true);
    try {
      final association = await ref
          .read(getWordHintProvider)
          .call(widget.word.id, widget.word.term);
      if (!mounted) {
        return;
      }
      setState(() {
        _association = association;
        _loading = false;
      });
    } on Object catch (error, stack) {
      ref.read(loggerProvider).warn('AI hint failed', error, stack);
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(S.hintFailed(lang))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final word = widget.word;
    final lang = ref.watch(languageProvider).value ?? AppLanguage.ru;
    return GestureDetector(
      onTap: widget.onTap,
      child: Card(
        elevation: 2,
        color: theme.colorScheme.surfaceContainerHighest,
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Text(
                    word.term,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  // Динамик и транскрипция в одном ряду: карточка не выглядит
                  // пустой даже для короткого слова (Phase 27c).
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.volume_up),
                        tooltip: S.speakTooltip(lang),
                        onPressed: _speak,
                      ),
                      if (word.transcription case final transcription?)
                        Flexible(
                          child: IpaText(
                            transcription,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 20,
                              fontStyle: FontStyle.italic,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: widget.revealed
                        ? _Revealed(word: word, lang: lang)
                        : Text(S.tapToReveal(lang)),
                  ),
                  // Подсказка доступна только после раскрытия: до ответа она
                  // подсказывала бы перевод.
                  if (widget.revealed) ...[
                    const SizedBox(height: 12),
                    if (_association case final association?)
                      _AssociationCard(text: association)
                          .animate()
                          .fadeIn(duration: 250.ms)
                          .slideY(
                            begin: 0.2,
                            end: 0,
                            duration: 250.ms,
                            curve: Curves.easeOutCubic,
                          )
                    else
                      TextButton.icon(
                        onPressed: _loading ? null : _loadAssociation,
                        icon: _loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.lightbulb, color: Colors.amber),
                        label: Text(S.hint(lang)),
                      ),
                  ],
                ],
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: CefrBadge(level: word.level, dense: false),
            ),
          ],
        ),
      ),
    );
  }
}

class _Revealed extends StatelessWidget {
  const _Revealed({required this.word, required this.lang});

  final Word word;
  final AppLanguage lang;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Перевод и пример в одном контейнере с лёгким акцентным фоном:
    // блок текста не висит на карточке голым текстом (Phase 27c).
    return Container(
      key: const ValueKey('revealed'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            word.translation,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
            textAlign: TextAlign.center,
          ),
          if (word.exampleSentence != null) ...[
            const SizedBox(height: 12),
            Text(
              '«${word.exampleSentence!}»',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 16,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          Text(
            S.levelLabel(word.level.label, lang),
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Плашка с ассоциацией от AI.
class _AssociationCard extends StatelessWidget {
  const _AssociationCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
