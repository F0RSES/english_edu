import 'dart:math';

import 'package:english_edu/domain/entities/user_settings.dart';
import 'package:english_edu/domain/entities/word.dart';
import 'package:english_edu/domain/usecases/generate_sentence_puzzle.dart';
import 'package:english_edu/domain/value_objects/cefr_level.dart';
import 'package:english_edu/domain/value_objects/word_id.dart';
import 'package:test/test.dart';

import 'fakes/fake_sentence_generator.dart';
import 'fakes/fake_settings_repository.dart';
import 'fakes/fake_word_repository.dart';

Word word(
  int id,
  String term, {
  String? example = 'I eat an apple every day',
  CefrLevel level = CefrLevel.a1,
}) => Word(
  id: WordId(id),
  term: term,
  translation: 'перевод$term',
  exampleSentence: example,
  level: level,
);

GenerateSentencePuzzle generatorOf(
  List<Word> words, {
  FakeSentenceGenerator? generator,
  UserSettings? settings,
  int seed = 7,
}) => GenerateSentencePuzzle(
  words: FakeWordRepository(words),
  generator: generator ?? FakeSentenceGenerator(),
  settings: FakeSettingsRepository(settings),
  random: Random(seed),
);

void main() {
  group('GenerateSentencePuzzle', () {
    test('uses AI puzzle with full sentence translation (67)', () async {
      final generator = FakeSentenceGenerator();

      final puzzle = await generatorOf([
        word(1, 'apple'),
      ], generator: generator).call();

      expect(puzzle, generator.puzzle);
      expect(generator.calls, 1);
      // Заголовок — перевод всего предложения (несколько слов), а не
      // перевод слова из словаря (Phase 67).
      expect(puzzle.translation, 'Я ем яблоко каждый день');
      expect(puzzle.translation.split(' ').length, greaterThan(1));
      expect(puzzle.translation, isNot('переводapple'));
    });

    test('shuffled words are the same multiset as the sentence', () async {
      final puzzle = await generatorOf([word(1, 'apple')]).call();

      final expected = puzzle.sentence.split(' ')..sort();
      expect([...puzzle.shuffledWords]..sort(), expected);
    });

    test('shuffled order differs from the sentence when possible', () async {
      final puzzle = await generatorOf([word(1, 'apple')]).call();

      expect(puzzle.shuffledWords.join(' '), isNot(puzzle.sentence));
    });

    test('calls AI even when exampleSentence is null (67)', () async {
      final generator = FakeSentenceGenerator();

      final puzzle = await generatorOf([
        word(1, 'apple', example: null),
      ], generator: generator).call();

      expect(puzzle, generator.puzzle);
      expect(generator.calls, 1);
      expect(generator.words, ['apple']);
      expect(generator.levels, ['A1']);
    });

    test('calls AI even when exampleSentence is blank (67)', () async {
      final generator = FakeSentenceGenerator();

      await generatorOf([
        word(1, 'apple', example: '   '),
      ], generator: generator).call();

      expect(generator.calls, 1);
    });

    test('uses only preferred level words', () async {
      final generator = FakeSentenceGenerator();

      await generatorOf(
        [
          word(1, 'apple'),
          word(
            2,
            'facility',
            example: 'The facility is new',
            level: CefrLevel.b2,
          ),
        ],
        generator: generator,
        settings: const UserSettings(preferredLevel: CefrLevel.b2),
      ).call();

      expect(generator.levels, ['B2']);
    });

    test('uses provided Random (deterministic)', () async {
      final words = [
        word(1, 'apple'),
        word(2, 'book', example: 'I read a book'),
      ];

      final first = await generatorOf(words, seed: 42).call();
      final second = await generatorOf(words, seed: 42).call();

      expect(first, second);
    });

    test('normalizes whitespace in offline fallback (67)', () async {
      final generator = FakeSentenceGenerator(error: Exception('offline'));

      final puzzle = await generatorOf([
        word(1, 'apple', example: 'I  eat   an apple.'),
      ], generator: generator).call();

      expect(puzzle.sentence, 'I eat an apple.');
    });

    test('offline fallback keeps word translation hint (67)', () async {
      final generator = FakeSentenceGenerator(error: Exception('offline'));

      final puzzle = await generatorOf([
        word(1, 'apple'),
      ], generator: generator).call();

      expect(puzzle.sentence, 'I eat an apple every day');
      // Переводов примеров в seed нет: офлайн-подсказка — перевод слова
      // (ограничение BL-157), основной путь — AI с переводом предложения.
      expect(puzzle.translation, 'переводapple');
    });

    test('throws StateError when the dictionary is empty', () async {
      final generator = FakeSentenceGenerator();

      await expectLater(
        generatorOf(const [], generator: generator).call(),
        throwsStateError,
      );
      expect(generator.calls, 0);
    });

    test('offline fallback skips short examples (65a, 67)', () async {
      final generator = FakeSentenceGenerator(error: Exception('offline'));

      final puzzle = await generatorOf([
        word(1, 'it', example: 'It is cold.'),
        word(2, 'apple'),
      ], generator: generator).call();

      // Короткий пример (3 слова) не становится заданием.
      expect(puzzle.sentence, 'I eat an apple every day');
      expect(generator.calls, 1);
    });

    test('rethrows AI error when no suitable offline example (67)', () async {
      final generator = FakeSentenceGenerator(error: Exception('AI down'));

      await expectLater(
        generatorOf([
          word(1, 'it', example: 'It is cold.'),
          word(2, 'i', example: 'I am here.'),
        ], generator: generator).call(),
        throwsException,
      );
      expect(generator.calls, 1);
    });
  });
}
