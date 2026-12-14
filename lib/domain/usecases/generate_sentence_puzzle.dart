import 'dart:math';

import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/repositories/settings_repository.dart';
import 'package:english_edu/domain/repositories/word_repository.dart';
import 'package:english_edu/domain/services/sentence_generator.dart';
import 'package:english_edu/domain/value_objects/sentence_puzzle.dart';

/// Собирает задание «Собери предложение» (Phase 35; 67 — перевод предложения).
///
/// Основной путь — AI: задание и перевод ВСЕГО предложения приходят из
/// ответа `sentence_builder` (Phase 67: перевод одного слова из словаря
/// вводил в заблуждение — «фамилия» вместо перевода примера). Офлайн-фолбэк
/// при недоступности AI: пример словаря не короче [_minSentenceWords] слов;
/// переводов примеров в seed нет, поэтому подсказкой остаётся перевод слова
/// (ограничение BL-157). Короткие примеры (2–3 слова) делают игру бессмысленной
/// и пропускаются (Phase 65a). `Random` приходит снаружи: тесты подставляют
/// `Random(seed)`, иначе перестановка недетерминирована.
final class GenerateSentencePuzzle {
  /// Создаёт генератор.
  const GenerateSentencePuzzle({
    required WordRepository words,
    required SentenceGenerator generator,
    required SettingsRepository settings,
    required Random random,
  }) : _words = words,
       _generator = generator,
       _settings = settings,
       _random = random;

  /// Сколько попыток перемешать, прежде чем сдаться (паттерн Scramble).
  ///
  /// У примера из одного слова перестановка физически совпадает с решением.
  static const _maxShuffleAttempts = 10;

  /// Минимум слов в примере для задания (Phase 65a): короткие примеры
  /// (2–3 слова) не тренируют порядок слов и пропускаются.
  static const _minSentenceWords = 4;

  final WordRepository _words;
  final SentenceGenerator _generator;
  final SettingsRepository _settings;
  final Random _random;

  /// Возвращает задание по случайному слову выбранного уровня.
  ///
  /// Пустой словарь — [StateError]: экран покажет состояние ошибки с retry,
  /// а не пустую игру. Ошибка AI без подходящего офлайн-примера пробрасывается.
  Future<SentencePuzzle> call() async {
    final level = (await _settings.get()).preferredLevel;
    final allWords = await _words.getByLevel(level);
    if (allWords.isEmpty) {
      throw StateError('dictionary is empty');
    }
    final word = allWords[_random.nextInt(allWords.length)];
    try {
      // Основной путь — AI: перевод всего предложения, а не слова (67).
      return await _generator.generateSentencePuzzle(
        word.term,
        level: level.label,
      );
    } on Object {
      // Офлайн-фолбэк: полный пример словаря, подсказка — перевод слова.
      final suitable = allWords
          .where((w) => _exampleTokens(w).length >= _minSentenceWords)
          .toList();
      if (suitable.isEmpty) {
        rethrow;
      }
      final offlineWord = suitable[_random.nextInt(suitable.length)];
      return _offlinePuzzle(offlineWord, _exampleTokens(offlineWord));
    }
  }

  /// Токены примера слова; пустой или отсутствующий пример — пустой список.
  List<String> _exampleTokens(Word word) {
    final example = word.exampleSentence?.trim() ?? '';
    if (example.isEmpty) {
      return const [];
    }
    return example.split(RegExp(r'\s+'));
  }

  /// Задание из примера словаря: пробелы нормализуются, чтобы собранный
  /// ответ можно было сравнить с решением пословно.
  SentencePuzzle _offlinePuzzle(Word word, List<String> tokens) {
    final sentence = tokens.join(' ');
    var shuffled = [...tokens]..shuffle(_random);
    var attempts = 1;
    while (shuffled.join(' ') == sentence && attempts < _maxShuffleAttempts) {
      shuffled = [...tokens]..shuffle(_random);
      attempts++;
    }
    return SentencePuzzle(
      sentence: sentence,
      shuffledWords: shuffled,
      translation: word.translation,
    );
  }
}
