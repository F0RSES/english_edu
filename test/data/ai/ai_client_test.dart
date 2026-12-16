import 'dart:convert';
import 'dart:math';

import 'package:english_edu/core/chat_images/image_data_url.dart';
import 'package:english_edu/data/ai/ai_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

/// Ответ прокси: JSON с явным UTF-8.
///
/// Без charset `http.Response` кодирует тело в latin1 и кириллица падает ещё
/// до клиента — это ограничение тестового двойника, а не продакшн-кода.
http.Response jsonResponse(Object? body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: const {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test('returns the association and posts the word to the proxy', () async {
    Uri? capturedUrl;
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedUrl = request.url;
        capturedBody = jsonDecode(request.body);
        return jsonResponse({'association': 'представь приветствие'}, 200);
      }),
    );

    final association = await client.generate('hello');

    expect(association, 'представь приветствие');
    expect(
      capturedUrl.toString(),
      'https://english-edu-ai.forses17.workers.dev/',
    );
    expect(capturedBody, {'word': 'hello'});
  });

  test('throws AiException with the status on a server error', () async {
    final client = AiClient(
      MockClient((_) async => http.Response('boom', 500)),
    );

    await expectLater(
      client.generate('hello'),
      throwsA(
        isA<AiException>().having((error) => error.statusCode, 'status', 500),
      ),
    );
  });

  test('throws AiException when the payload has no association', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'oops': true}, 200)),
    );

    await expectLater(client.generate('hello'), throwsA(isA<AiException>()));
  });

  test('throws AiException on invalid JSON', () async {
    final client = AiClient(
      MockClient((_) async => http.Response('not json', 200)),
    );

    await expectLater(client.generate('hello'), throwsA(isA<AiException>()));
  });

  test('generateCloze parses JSON and posts the cloze type', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({
          'sentence': 'I ___ apples every day.',
          'correctWord': 'eat',
          'options': ['eat', 'eats', 'ate', 'eating', 'eaten'],
        }, 200);
      }),
    );

    final task = await client.generateCloze('eat', level: 'A1');

    expect(capturedBody, {'type': 'cloze_test', 'word': 'A1 - eat'});
    expect(task.sentence, 'I ___ apples every day.');
    expect(task.correctWord, 'eat');
    expect(task.options, ['eat', 'eats', 'ate', 'eating', 'eaten']);
  });

  test('generateCloze throws on a malformed payload', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'sentence': 'no answer'}, 200)),
    );

    await expectLater(
      client.generateCloze('eat', level: 'A1'),
      throwsA(isA<AiException>()),
    );
  });

  test('generateCloze throws AiException when options are missing', () async {
    final client = AiClient(
      MockClient(
        (_) async => jsonResponse({
          'sentence': 'I ___ apples every day.',
          'correctWord': 'eat',
        }, 200),
      ),
    );

    await expectLater(
      client.generateCloze('eat', level: 'A1'),
      throwsA(isA<AiException>()),
    );
  });

  test('generateCloze throws AiException when options are not five', () async {
    final client = AiClient(
      MockClient(
        (_) async => jsonResponse({
          'sentence': 'I ___ apples every day.',
          'correctWord': 'eat',
          'options': ['eat', 'eats', 'ate'],
        }, 200),
      ),
    );

    await expectLater(
      client.generateCloze('eat', level: 'A1'),
      throwsA(isA<AiException>()),
    );
  });

  test('sendChat posts the chat type, messages and level', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({'message': 'Привет! Чем помочь?'}, 200);
      }),
    );

    final reply = await client.sendChat(
      messages: const [
        (role: 'user', content: 'Привет'),
        (role: 'assistant', content: 'Здравствуйте!'),
      ],
      level: 'A2',
    );

    expect(reply, 'Привет! Чем помочь?');
    expect(capturedBody, {
      'type': 'chat',
      'messages': [
        {'role': 'system', 'content': contains('Markdown')},
        {'role': 'user', 'content': 'Привет'},
        {'role': 'assistant', 'content': 'Здравствуйте!'},
      ],
      'word': 'A2',
    });
  });

  test(
    'sendChat prepends the Markdown system prompt to every request',
    () async {
      final bodies = <Object?>[];
      final client = AiClient(
        MockClient((request) async {
          bodies.add(jsonDecode(request.body));
          return jsonResponse({'message': 'ok'}, 200);
        }),
      );

      await client.sendChat(
        messages: const [(role: 'user', content: 'Первый')],
        level: 'A1',
      );
      await client.sendChat(
        messages: const [(role: 'user', content: 'Второй')],
        level: 'B1',
      );

      // Инструкция уходит в каждом запросе, первым сообщением.
      for (final body in bodies) {
        expect(body, {
          'type': 'chat',
          'messages': [
            {
              'role': 'system',
              'content': allOf(
                contains('Markdown'),
                contains('жирный'),
                contains('списки'),
                contains('блоки кода'),
              ),
            },
            containsPair('role', 'user'),
          ],
          'word': anyOf('A1', 'B1'),
        });
      }
    },
  );

  test('sendChat throws AiException when the payload has no message', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'oops': true}, 200)),
    );

    await expectLater(
      client.sendChat(
        messages: const [(role: 'user', content: 'hi')],
        level: 'A1',
      ),
      throwsA(isA<AiException>()),
    );
  });

  test('explain() posts correct payload', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({
          'explanation': 'Глагол go в Past Simple — went.',
        }, 200);
      }),
    );

    await client.explain(
      gameType: 'cloze_test',
      context: 'Игра: cloze_test. Ошибка.',
      level: 'A1',
    );

    expect(capturedBody, {
      'type': 'explain_error',
      'word': 'A1 - Игра: cloze_test. Ошибка.',
    });
  });

  test('explain() parses response', () async {
    final client = AiClient(
      MockClient(
        (_) async => jsonResponse({'explanation': 'Объяснение ошибки'}, 200),
      ),
    );

    final result = await client.explain(
      gameType: 'typing',
      context: 'контекст',
      level: 'A1',
    );

    expect(result, 'Объяснение ошибки');
  });

  test('explain() throws AiException on 500', () async {
    final client = AiClient(
      MockClient((_) async => http.Response('boom', 500)),
    );

    await expectLater(
      client.explain(gameType: 'listening', context: 'контекст', level: 'A1'),
      throwsA(isA<AiException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test('translate parses JSON and posts the translate_word type', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({
          'translation': 'учреждение',
          'partOfSpeech': 'noun',
          'transcription': '/fəˈsɪləti/',
          'example': 'The facility is new.',
          'exampleRu': 'Учреждение новое.',
        }, 200);
      }),
    );

    final result = await client.translate('facility');

    expect(capturedBody, {'type': 'translate_word', 'word': 'facility'});
    expect(result.text, 'учреждение');
    expect(result.partOfSpeech, 'noun');
    expect(result.transcription, '/fəˈsɪləti/');
    expect(result.example, 'The facility is new.');
    expect(result.exampleRu, 'Учреждение новое.');
  });

  test('translate treats absent optional fields as null', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'translation': 'учреждение'}, 200)),
    );

    final result = await client.translate('facility');

    expect(result.text, 'учреждение');
    expect(result.partOfSpeech, isNull);
    expect(result.transcription, isNull);
    expect(result.example, isNull);
    expect(result.exampleRu, isNull);
  });

  test('translateSentence posts the sentence and parses translation', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({'translation': 'Кот спит.'}, 200);
      }),
    );

    final result = await client.translateSentence('The cat sleeps.');

    expect(capturedBody, {
      'type': 'translate_sentence',
      'sentence': 'The cat sleeps.',
    });
    expect(result, 'Кот спит.');
  });

  test('translateSentence throws AiException without translation', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'other': 'поле'}, 200)),
    );

    await expectLater(
      client.translateSentence('The cat sleeps.'),
      throwsA(isA<AiException>()),
    );
  });

  test('translateSentence throws on network failure', () async {
    final client = AiClient(
      MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(
      client.translateSentence('The cat sleeps.'),
      throwsA(isA<http.ClientException>()),
    );
  });

  test('translate throws AiException on 500', () async {
    final client = AiClient(
      MockClient((_) async => http.Response('boom', 500)),
    );

    await expectLater(
      client.translate('facility'),
      throwsA(isA<AiException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test(
    'generateSentencePuzzle parses JSON and posts the sentence type',
    () async {
      Object? capturedBody;
      final client = AiClient(
        MockClient((request) async {
          capturedBody = jsonDecode(request.body);
          return jsonResponse({
            'sentence': 'I eat an apple every day',
            'translation': 'Я ем яблоко каждый день',
          }, 200);
        }),
        random: Random(3),
      );

      final puzzle = await client.generateSentencePuzzle('eat', level: 'A1');

      expect(capturedBody, {'type': 'sentence_builder', 'word': 'A1 - eat'});
      expect(puzzle.sentence, 'I eat an apple every day');
      expect(puzzle.translation, 'Я ем яблоко каждый день');
      final expected = puzzle.sentence.split(' ')..sort();
      expect([...puzzle.shuffledWords]..sort(), expected);
    },
  );

  test('generateSentencePuzzle throws on missing translation', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'sentence': 'I eat apples'}, 200)),
    );

    await expectLater(
      client.generateSentencePuzzle('eat', level: 'A1'),
      throwsA(isA<AiException>()),
    );
  });

  test(
    'generateSentencePuzzle throws on single-word translation (67)',
    () async {
      final client = AiClient(
        MockClient(
          (_) async => jsonResponse({
            'sentence': 'Please write your surname on the form.',
            'translation': 'фамилия',
          }, 200),
        ),
      );

      await expectLater(
        client.generateSentencePuzzle('surname', level: 'B1'),
        throwsA(isA<AiException>()),
      );
    },
  );

  test('generateSentencePuzzle throws AiException on 500', () async {
    final client = AiClient(
      MockClient((_) async => http.Response('boom', 500)),
    );

    await expectLater(
      client.generateSentencePuzzle('eat', level: 'A1'),
      throwsA(isA<AiException>().having((e) => e.statusCode, 'status', 500)),
    );
  });

  test('generateSentencePuzzle throws on too short sentence (65a)', () async {
    // Прокси вернул одно слово вместо предложения — игра бессмысленна.
    final client = AiClient(
      MockClient(
        (_) async =>
            jsonResponse({'sentence': 'Apple', 'translation': 'Яблоко'}, 200),
      ),
    );

    await expectLater(
      client.generateSentencePuzzle('eat', level: 'A1'),
      throwsA(isA<AiException>()),
    );
  });

  test('sendVisionMessage posts chat_vision with word and data-URL', () async {
    Object? capturedBody;
    final client = AiClient(
      MockClient((request) async {
        capturedBody = jsonDecode(request.body);
        return jsonResponse({'message': 'На фото кот'}, 200);
      }),
    );

    final reply = await client.sendVisionMessage(
      'Опиши изображение',
      'data:image/jpeg;base64,AAAA',
    );

    expect(reply, 'На фото кот');
    expect(capturedBody, {
      'type': 'chat_vision',
      'word': 'Опиши изображение',
      'imageBase64': startsWith('data:image/'),
    });
  });

  test('sendVisionMessage surfaces worker error text on non-200', () async {
    final client = AiClient(
      MockClient((_) async => jsonResponse({'error': 'image too large'}, 413)),
    );

    await expectLater(
      client.sendVisionMessage('текст', 'data:image/jpeg;base64,AAAA'),
      throwsA(
        isA<AiException>()
            .having((e) => e.message, 'message', 'image too large')
            .having((e) => e.statusCode, 'statusCode', 413),
      ),
    );
  });

  test(
    'sendVisionMessage rejects oversized base64 without HTTP call (77a)',
    () async {
      var called = false;
      final client = AiClient(
        MockClient((_) async {
          called = true;
          return jsonResponse({'message': 'ok'}, 200);
        }),
      );
      final oversized =
          'data:image/jpeg;base64,${'A' * (maxVisionBase64Chars + 1)}';

      await expectLater(
        client.sendVisionMessage('текст', oversized),
        throwsA(isA<ImageTooLargeException>()),
      );
      // Лимит проверяется до POST: Worker не получает огромный запрос.
      expect(called, isFalse);
    },
  );
}
