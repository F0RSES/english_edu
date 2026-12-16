import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:english_edu/core/chat_images/image_data_url.dart';
import 'package:english_edu/domain/services/chat_generator.dart';
import 'package:english_edu/domain/services/cloze_generator.dart';
import 'package:english_edu/domain/services/error_explainer.dart';
import 'package:english_edu/domain/services/error_task_generator.dart';
import 'package:english_edu/domain/services/hint_generator.dart';
import 'package:english_edu/domain/services/sentence_generator.dart';
import 'package:english_edu/domain/services/word_translator.dart';
import 'package:english_edu/domain/value_objects/cloze_task.dart';
import 'package:english_edu/domain/value_objects/error_hunter_task.dart';
import 'package:english_edu/domain/value_objects/sentence_analysis.dart';
import 'package:english_edu/domain/value_objects/sentence_puzzle.dart';
import 'package:english_edu/domain/value_objects/word_translation.dart';
import 'package:http/http.dart' as http;

/// Адрес прокси AI-подсказок (ADR-019).
///
/// Прямой доступ к провайдеру модели запрещён: ключ живёт на прокси, клиент его
/// не знает.
const _proxyUrl = 'https://english-edu-ai.forses17.workers.dev/';

/// Таймаут запроса: подсказка не должна держать кадр дольше этого времени.
const _requestTimeout = Duration(seconds: 10);

/// Таймаут задания мини-игры: генерация длиннее, чем подсказка.
const _taskTimeout = Duration(seconds: 15);

/// Значение поля `type`, которое просит прокси вернуть задание игры.
const _errorHunterType = 'error_hunter';

/// Значение поля `type` для задания «Заполни пропуск» (ADR-025).
const _clozeType = 'cloze_test';

/// Значение поля `type` для чата с помощником (ADR-041).
const _chatType = 'chat';

/// Таймаут чата: ответ по контексту длиннее, чем подсказка к одному слову.
const _chatTimeout = Duration(seconds: 30);

/// Значение поля `type` для vision-чата (Phase 76a, ADR-072).
const _visionType = 'chat_vision';

/// Таймаут vision: ответ по изображению дольше текстового (≥35 с по ТЗ).
const _visionTimeout = Duration(seconds: 40);

/// Лимит base64 для vision-запроса (Phase 77a): 2,5 МБ (≈1,8 МБ бинарника).
/// Превышение — [ImageTooLargeException] до отправки, без обращения к Worker.
const int maxVisionBase64Chars = 25 * 1024 * 1024 ~/ 10;

/// Системный промт чата (Phase 46): модель обязана отвечать в Markdown,
/// иначе рендеру ответов (ADR-047) нечего показывать. Передаётся первым
/// сообщением в каждом запросе; в БД не сохраняется и в лимит контекста
/// не входит.
const _chatSystemPrompt =
    'Всегда форматируй свои ответы с помощью Markdown. Используй жирный '
    'шрифт для важных слов, списки (- или 1.) для перечислений и блоки кода '
    '(```) для примеров предложений или кода. Ответ должен быть '
    'структурированным и легко читаемым.';

/// Значение поля `type` для объяснения ошибки в игре (ADR-042).
const _explainType = 'explain_error';

/// Таймаут объяснения: модель разбирает контекст ошибки, ответ не мгновенный.
const _explainTimeout = Duration(seconds: 30);

/// Значение поля `type` для словарного перевода (Phase 28b).
const _translateType = 'translate_word';

/// Таймаут перевода: словарная статья генерируется дольше подсказки.
const _translateTimeout = Duration(seconds: 15);

/// Значение поля `type` для перевода предложения (Phase 53b).
const _translateSentenceType = 'translate_sentence';

/// Таймаут перевода предложения: как у словарного перевода.
const _translateSentenceTimeout = Duration(seconds: 15);

/// Значение поля `type` для разбора предложения (Phase 54c).
const _analyzeSentenceType = 'analyze_sentence';

/// Таймаут разбора предложения: как у перевода.
const _analyzeSentenceTimeout = Duration(seconds: 15);

/// Значение поля `type` для задания «Собери предложение» (Phase 35).
const _sentenceType = 'sentence_builder';

/// Минимум слов в предложении задания (Phase 65a): однословные и короткие
/// ответы прокси делают игру бессмысленной.
const _minSentenceWords = 4;

/// Ошибка AI-подсказки: сеть, статус ответа или неожиданный формат.
///
/// Отдельный тип нужен, чтобы UI отличал «нет подсказки» от прочих сбоев и не
/// показывал пользователю текст исключения.
final class AiException implements Exception {
  /// Создаёт ошибку с [message]; [statusCode] заполняется для ответов прокси.
  const AiException(this.message, {this.statusCode});

  /// Человекочитаемая причина для логов.
  final String message;

  /// HTTP-статус ответа, если запрос дошёл до прокси.
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'AiException($message)'
      : 'AiException($message, status: $statusCode)';
}

/// Клиент AI-ассоциаций через прокси (ADR-019).
///
/// Реализует доменный [HintGenerator]: домен не знает про HTTP.
/// Сеть используется только по явному действию пользователя (кнопка
/// «Подсказка»): учебный цикл остаётся офлайн.
final class AiClient
    implements
        HintGenerator,
        ErrorTaskGenerator,
        ClozeGenerator,
        ChatGenerator,
        ErrorExplainer,
        TranslationGenerator,
        SentenceGenerator {
  /// Создаёт клиент поверх переданного `http.Client`: тесты подставляют
  /// `MockClient`, приложение — реальный клиент. [random] инжектится для
  /// детерминированной перемешки слов в заданиях (Phase 35).
  AiClient(this._client, {Random? random}) : _random = random ?? Random();

  final http.Client _client;
  final Random _random;

  /// Запрашивает ассоциацию для [word] (контракт [HintGenerator]).
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустой
  /// ответ; таймаут пробрасывается как [TimeoutException].
  @override
  Future<String> generate(String word) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'word': word}),
        )
        .timeout(_requestTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final association = decoded['association'];
    if (association is! String || association.trim().isEmpty) {
      throw const AiException('AI proxy returned no association');
    }
    return association;
  }

  /// Запрашивает задание «Охота на ошибки» для [word] уровня [level] (Phase 8).
  ///
  /// Уровень уходит в поле `word` вместе со словом: прокси принимает только
  /// это поле (Phase 27a). Бросает [AiException] на неуспешный статус,
  /// неверный JSON или задание, не прошедшее валидацию схемы.
  @override
  Future<ErrorHunterTask> generateErrorTask(
    String word, {
    required String level,
  }) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'type': _errorHunterType,
            'word': '$level - $word',
          }),
        )
        .timeout(_taskTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    try {
      return ErrorHunterTask.fromJson(decoded);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned a malformed task: ${error.message}');
    }
  }

  /// Запрашивает задание «Заполни пропуск» для [word] уровня [level] (ADR-025).
  ///
  /// Уровень уходит в поле `word` вместе со словом: прокси принимает только
  /// это поле (Phase 27a). Бросает [AiException] на неуспешный статус,
  /// неверный JSON или задание, не прошедшее валидацию схемы.
  @override
  Future<ClozeTask> generateCloze(String word, {required String level}) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'type': _clozeType, 'word': '$level - $word'}),
        )
        .timeout(_taskTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    try {
      return ClozeTask.fromJson(decoded);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned a malformed task: ${error.message}');
    }
  }

  /// Отправляет контекст чата и уровень пользователя, возвращает ответ
  /// помощника (контракт [ChatGenerator], ADR-041).
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустой
  /// ответ; таймаут пробрасывается как [TimeoutException].
  @override
  Future<String> sendChat({
    required List<({String role, String content})> messages,
    required String level,
  }) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'type': _chatType,
            'messages': [
              // Системная инструкция — в каждом запросе (Phase 46).
              {'role': 'system', 'content': _chatSystemPrompt},
              for (final message in messages)
                {'role': message.role, 'content': message.content},
            ],
            'word': level,
          }),
        )
        .timeout(_chatTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final message = decoded['message'];
    if (message is! String || message.trim().isEmpty) {
      throw const AiException('AI proxy returned no chat message');
    }
    return message;
  }

  /// Отправляет изображение с подписью через Worker (Phase 76a, ADR-072).
  ///
  /// [imageBase64] — data-URL (`data:image/...;base64,...`). Ошибки Worker
  /// (503/500/504/413 и прочие non-200) пробрасываются как [AiException]
  /// с текстом из тела ответа, если Worker его вернул. Base64 длиннее
  /// [maxVisionBase64Chars] — [ImageTooLargeException] без отправки (77a).
  @override
  Future<String> sendVisionMessage(String text, String imageBase64) async {
    if (imageBase64.length > maxVisionBase64Chars) {
      throw ImageTooLargeException(imageBase64.length);
    }
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'type': _visionType,
            'word': text,
            'imageBase64': imageBase64,
          }),
        )
        .timeout(_visionTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        _workerErrorText(response.body) ?? 'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final message = decoded['message'];
    if (message is! String || message.trim().isEmpty) {
      throw const AiException('AI proxy returned no chat message');
    }
    return message;
  }

  /// Текст ошибки из тела ответа Worker (поля error/message), если есть.
  String? _workerErrorText(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) {
        final error = decoded['error'];
        if (error is String && error.trim().isNotEmpty) {
          return error;
        }
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message;
        }
      }
    } on FormatException {
      // Тело не JSON (например, HTML-страница ошибки) — generic-текст.
    }
    return null;
  }

  /// Объясняет ошибку в мини-игре (контракт [ErrorExplainer], ADR-042).
  ///
  /// [gameType] в payload отдельно не уходит: use case уже включает игру
  /// в [context], а прокси принимает только поле `word`. Уровень [level]
  /// добавляется к контексту префиксом (Phase 27a).
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустой
  /// ответ; таймаут пробрасывается как [TimeoutException].
  @override
  Future<String> explain({
    required String gameType,
    required String context,
    required String level,
  }) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'type': _explainType, 'word': '$level - $context'}),
        )
        .timeout(_explainTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final explanation = decoded['explanation'];
    if (explanation is! String || explanation.trim().isEmpty) {
      throw const AiException('AI proxy returned no explanation');
    }
    return explanation;
  }

  /// Запрашивает словарный перевод [word] (контракт [TranslationGenerator],
  /// Phase 28b).
  ///
  /// В отличие от [generate], возвращает перевод, пригодный для сохранения
  /// в словарь. Необязательные поля (`partOfSpeech`, `transcription`,
  /// `example`) отсутствуют или пусты — null.
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустой
  /// перевод; таймаут пробрасывается как [TimeoutException].
  @override
  Future<WordTranslation> translate(String word) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'type': _translateType, 'word': word}),
        )
        .timeout(_translateTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final translation = decoded['translation'];
    if (translation is! String || translation.trim().isEmpty) {
      throw const AiException('AI proxy returned no translation');
    }
    return WordTranslation(
      text: translation,
      partOfSpeech: _optionalText(decoded['partOfSpeech']),
      transcription: _optionalText(decoded['transcription']),
      example: _optionalText(decoded['example']),
      // Phase 51: RU-перевод примера; Worker возвращает его после
      // обновления промпта (на стороне владельца).
      exampleRu: _optionalText(decoded['exampleRu']),
    );
  }

  /// Переводит предложение [sentence] на русский (Phase 53b).
  ///
  /// Контракт: `{'type': 'translate_sentence', 'sentence': sentence}` →
  /// `{'translation': '...'}`. Type добавляет владелец Worker (прецедент
  /// Phase 51); до обновления прокси перевод показывает ошибку.
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустой
  /// перевод; таймаут пробрасывается как [TimeoutException].
  Future<String> translateSentence(String sentence) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'type': _translateSentenceType,
            'sentence': sentence,
          }),
        )
        .timeout(_translateSentenceTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final translation = decoded['translation'];
    if (translation is! String || translation.trim().isEmpty) {
      throw const AiException('AI proxy returned no sentence translation');
    }
    return translation;
  }

  /// Разбирает предложение [sentence]: перевод и грамматическое время
  /// (Phase 54c).
  ///
  /// Контракт: `{'type': 'analyze_sentence', 'sentence': sentence}` →
  /// `{'translation': '...', 'tense': '...'}`. Type добавляет владелец
  /// Worker (прецедент Phase 51/53b); до обновления шторка показывает ошибку.
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустые
  /// поля; таймаут пробрасывается как [TimeoutException].
  Future<SentenceAnalysis> analyzeSentence(String sentence) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'type': _analyzeSentenceType,
            'sentence': sentence,
          }),
        )
        .timeout(_analyzeSentenceTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final translation = decoded['translation'];
    final tense = decoded['tense'];
    if (translation is! String || translation.trim().isEmpty) {
      throw const AiException('AI proxy returned no sentence translation');
    }
    if (tense is! String || tense.trim().isEmpty) {
      throw const AiException('AI proxy returned no tense');
    }
    return SentenceAnalysis(translation: translation, tense: tense);
  }

  /// Запрашивает задание «Собери предложение» для [word] уровня [level]
  /// (контракт [SentenceGenerator], Phase 35).
  ///
  /// Уровень уходит в поле `word` вместе со словом: прокси принимает только
  /// это поле (паттерн Phase 27a). Слова перемешиваются здесь — домен
  /// получает готовое задание.
  ///
  /// Бросает [AiException] на неуспешный статус, неверный JSON или пустые
  /// поля; таймаут пробрасывается как [TimeoutException].
  @override
  Future<SentencePuzzle> generateSentencePuzzle(
    String word, {
    required String level,
  }) async {
    final response = await _client
        .post(
          Uri.parse(_proxyUrl),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'type': _sentenceType, 'word': '$level - $word'}),
        )
        .timeout(_taskTimeout);

    if (response.statusCode != 200) {
      throw AiException(
        'AI proxy returned a non-200 status',
        statusCode: response.statusCode,
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException catch (error) {
      throw AiException('AI proxy returned invalid JSON: ${error.message}');
    }
    if (decoded is! Map<String, Object?>) {
      throw const AiException('AI proxy returned a non-object payload');
    }
    final sentence = decoded['sentence'];
    final translation = decoded['translation'];
    if (sentence is! String || sentence.trim().isEmpty) {
      throw const AiException('AI proxy returned no sentence');
    }
    if (translation is! String || translation.trim().isEmpty) {
      throw const AiException('AI proxy returned no translation');
    }
    // Перевод всего предложения, а не одного слова (Phase 67).
    if (translation.trim().split(RegExp(r'\s+')).length < 2) {
      throw const AiException('AI proxy returned a single-word translation');
    }
    final tokens = sentence.trim().split(RegExp(r'\s+'));
    // Полное предложение, а не одно слово: иначе игра бессмысленна (65a).
    if (tokens.length < _minSentenceWords) {
      throw const AiException('AI proxy returned a too short sentence');
    }
    return SentencePuzzle(
      sentence: tokens.join(' '),
      shuffledWords: [...tokens]..shuffle(_random),
      translation: translation,
    );
  }

  /// Необязательное поле ответа: не-строка или пустая строка — отсутствие.
  static String? _optionalText(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;
}
